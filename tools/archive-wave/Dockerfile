# syntax=docker/dockerfile:1.29@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183

# ---------------------------------------------------------------------------
# archive-wave — Wellen-Archivierungs-Werkzeug (Baseline-Regelwerk
# modul-06-roadmap.md §Wellen-Closure-Prozedur, Schritt 4).
#
# Eigenstaendiges Modul, portabel: kein Import aus d-checks internen
# Paketen. Baubar mit demselben Docker/make-only-Workflow wie d-check
# selbst (AGENTS.md §3.1) -- jedes Repo mit demselben Planning-Layout kann
# dieses Verzeichnis unveraendert uebernehmen und mit `docker build` bauen.
#
# Build-Kontext ist DIESES Verzeichnis (tools/archive-wave/), nicht die
# Repo-Wurzel -- siehe das `archive-wave`-Target im Wurzel-Makefile.
# ---------------------------------------------------------------------------

ARG GO_VERSION=1.27.4

# ---- deps -------------------------------------------------------------------
FROM golang:${GO_VERSION}@sha256:5f1b98fa02fe396ebce2a0227a0e08309e11792915b9dd2e1f71053d7e7e6666 AS deps

WORKDIR /src
ENV GOFLAGS="-mod=readonly -buildvcs=false" \
    GOMODCACHE=/go/pkg/mod \
    GOCACHE=/root/.cache/go-build

COPY go.mod ./
COPY go.su[m] ./
RUN mkdir -p "$GOMODCACHE" && go mod download

# ---- test ---------------------------------------------------------------
# Eigenes Ziel, weil test/build getrennte Stages im Docker/make-only-Workflow
# sind (dasselbe Muster wie d-checks eigenes Dockerfile) -- die Fixture-
# Verifikation und die Umkehr-Proben laufen hier, nicht nur einmalig von Hand.
FROM deps AS test

COPY . .
RUN CGO_ENABLED=0 go test ./...

# ---- build --------------------------------------------------------------
FROM deps AS build

COPY . .
RUN CGO_ENABLED=0 go build -o /out/archive-wave .

# ---- runtime ---------------------------------------------------------------
# Dasselbe Basis-Image + Digest wie d-checks eigenes Runtime-Image (ADR-0002,
# ADR-0011) -- der im Image erklaerte "nonroot"-User ist nur ein Default;
# `docker run -u $(id -u):$(id -g)` (im Makefile-Target) ueberschreibt ihn
# zur Laufzeit, damit geschriebene Dateien dem aufrufenden Bediener gehoeren,
# nicht einer festen Image-UID -- dieses Werkzeug schreibt bewusst in das
# gemountete Repo, anders als d-checks eigenes Read-Only-Image.
FROM gcr.io/distroless/static-debian12:nonroot@sha256:afa5c872c891853ca7fcf1f12c3edb23f7eeef36189728842dd51042ff57f7ab AS runtime

COPY --from=build /out/archive-wave /archive-wave

ENTRYPOINT ["/archive-wave"]
