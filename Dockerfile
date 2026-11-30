# syntax=docker/dockerfile:1.29@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183

# ---------------------------------------------------------------------------
# d-check — Doc-Referenz-Checker.
#
# Docker-only-Workflow (AGENTS.md §3.1; Vorbild:
# https://github.com/pt9912/u-boot): das Repo hat
# keine Host-Go-Anforderung. Build/Lint/Test laufen über
# `docker build --target <stage>` und sind im Makefile gewrappt;
# das Architektur-Gate (make arch-check) läuft seit ADR-0029 über das
# digest-gepinnte a-check-Image (a-check.mk + .a-check.yml).
#
# Stages:
#   deps       — Go-Modul-Auflösung (Cache-Layer).
#   compile    — schnelles Compile-Feedback ohne Tests/Lint.
#   lint       — golangci-lint mit dem Projekt-Profil.
#   test       — `go test ./...`.
#   coverage   — `go test -coverpkg` + tools/coverage-gate.sh
#                (Kalibrierungs-Bindung, harness/README §Sensors).
#   build      — statisch gelinktes Binary (CGO=0, -ldflags "-s -w").
#   runtime    — distroless/static:nonroot (ADR-0002).
#
# Pin-Politik (u-boot-Konvention): GO_VERSION und
# GOLANGCI_LINT_VERSION sind Routine-Pins (Tag); zusätzlich ist jede
# FROM-Zeile per @sha256:-Digest gepinnt (ADR-0011, ADR-0002 §1) — der
# Digest ist die Wahrheit, der Tag bleibt lesbar daneben. Eine Hebung
# (Version UND Digest gemeinsam) ist ein bewusster Commit, Begründung
# im Body.
# ---------------------------------------------------------------------------

ARG GO_VERSION=1.27.4
ARG GOLANGCI_LINT_VERSION=v2.15.0

# ---- deps ------------------------------------------------------------------
# Die Go-Stufen laufen auf der Build-Plattform (kein QEMU) und kompilieren
# in `build` für die Ziel-Plattform; erst die Runtime-Stufe trägt die
# Ziel-Plattform (DC-FA-DIST-001, ADR-0102).
FROM --platform=$BUILDPLATFORM golang:${GO_VERSION}@sha256:5f1b98fa02fe396ebce2a0227a0e08309e11792915b9dd2e1f71053d7e7e6666 AS deps

WORKDIR /src
ENV GOFLAGS="-mod=readonly -buildvcs=false" \
    GOMODCACHE=/go/pkg/mod \
    GOCACHE=/root/.cache/go-build

COPY go.mod ./
# go.su[m]-Trick (u-boot/k-deskflight): matcht go.sum, falls vorhanden,
# und still nichts im Bootstrap-Zustand vor `go mod tidy`.
COPY go.su[m] ./

RUN mkdir -p "$GOMODCACHE" && go mod download

# ---- compile ---------------------------------------------------------------
FROM deps AS compile

COPY . .
RUN CGO_ENABLED=0 go build -o /tmp/d-check ./cmd/d-check

# ---- lint ------------------------------------------------------------------
FROM golangci/golangci-lint:${GOLANGCI_LINT_VERSION}@sha256:fbfcfd12a6f8d7f1b97b3362ca80fc2a244d46863148c73cb88e7793af96c481 AS lint

WORKDIR /src
COPY --from=deps /go/pkg/mod /go/pkg/mod
COPY . .
RUN golangci-lint run ./...

# ---- test ------------------------------------------------------------------
FROM deps AS test

COPY . .
RUN CGO_ENABLED=0 go test ./...

# ---- abdeckung -------------------------------------------------------------
# Schreibt die Abdeckungs-Dateien der RTM (`make abdeckung`, ADR-0104);
# Kopplung: TestAbdeckungsDateienFolgenIhrerAbleitung schreibt mit
# ABDECKUNG_ZIEL statt zu vergleichen.
FROM deps AS abdeckung-gen

COPY . .
RUN mkdir -p /out && ABDECKUNG_ZIEL=/out CGO_ENABLED=0 go test -count=1 \
    -run '^TestAbdeckungsDateienFolgenIhrerAbleitung$' ./internal/adapter/driven/configyaml/

FROM scratch AS abdeckung
COPY --from=abdeckung-gen /out/ /

# ---- coverage --------------------------------------------------------------
# Schwelle, Messbasis und Randformen: spec/spezifikation.md §7 (SPEC-089);
# Verfehlung ⇒ Carveout-Pflicht, Senkung nur per ADR.
# `-coverpkg` misst über die Paketgrenzen von ./internal/... (u-boot-
# Muster) — sonst zählt nur paket-lokale Abdeckung.
# `pipefail` via SHELL, damit `go test … | tee` den Exit-Code nicht
# maskiert.
FROM deps AS coverage

SHELL ["/bin/bash", "-eo", "pipefail", "-c"]

ARG COVERAGE_THRESHOLD=93
ENV COVERAGE_THRESHOLD=${COVERAGE_THRESHOLD}

COPY . .
RUN mkdir -p /out && \
    COVERPKG=$(go list ./internal/... | tr '\n' ',' | sed 's/,$//') && \
    CGO_ENABLED=0 go test \
        -coverpkg="$COVERPKG" \
        -coverprofile=/out/coverage.out \
        -covermode=atomic \
        ./... && \
    go tool cover -func=/out/coverage.out | tee /out/coverage-func.txt && \
    bash tools/coverage-gate.sh /out/coverage-func.txt "$COVERAGE_THRESHOLD"

# ---- build -----------------------------------------------------------------
FROM deps AS build

ARG TARGETOS
ARG TARGETARCH

# VERSION (Git-Tag) ins Binary einbetten — zwei Leser: die Zeile von
# `--version` (DC-FA-CLI-001) und der Image-Ref in `--print-mk`
# (DC-FA-CLI-010). Default für Dev-/Gate-Builds; die Release-Pipeline setzt
# den Tag (make ci VERSION=…).
ARG VERSION=0.0.0-dev
COPY . .
RUN CGO_ENABLED=0 GOOS=${TARGETOS} GOARCH=${TARGETARCH} go build \
    -ldflags="-s -w -X 'github.com/pt9912/d-check/internal/adapter/driving/cli.version=${VERSION}'" \
    -o /out/d-check \
    ./cmd/d-check

# ---- runtime ---------------------------------------------------------------
FROM gcr.io/distroless/static-debian12:nonroot@sha256:afa5c872c891853ca7fcf1f12c3edb23f7eeef36189728842dd51042ff57f7ab AS runtime

# VERSION wird von der Release-Pipeline aus dem Git-Tag durchgereicht
# (make ci VERSION=…); der Workflow pinnt das Label gegen den Tag —
# ein Build mit Version-Drift darf nicht shippen (release.yml).
ARG VERSION=0.0.0-dev

LABEL org.opencontainers.image.source="https://github.com/pt9912/d-check" \
      org.opencontainers.image.description="d-check — Doc-Referenz-Checker für Markdown-Dokumentation." \
      org.opencontainers.image.title="d-check" \
      org.opencontainers.image.vendor="pt9912" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.version="${VERSION}"

COPY --from=build /out/d-check /d-check

USER 65532:65532
# Default-Befehl: Prüfung von /repo; CLI-Optionen werden als
# Container-Argumente angehängt (DC-FA-DIST-001, ADR-0002).
ENTRYPOINT ["/d-check", "/repo"]
