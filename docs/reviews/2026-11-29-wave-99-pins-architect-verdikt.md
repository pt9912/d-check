# Architect-Verdikt — wave-99, Pins und Image-Hash-Beleg, Plan gegen Entscheidungslage

**Rolle:** Architect (Modul 8), frischer Kontext, **vor** Code. Rolleninhaber: pt9912.
**Gegenstand:** Plan `slice-299` (Digests, Image-Hash-Beleg, `tools/archive-wave`) in
[wave-99](../plan/planning/done/wave-99/wave-99-v700-adoption-and-version.md), Stand `f4eaa2c5`.
**Datum:** 2026-11-29.
**Geändert:** Folge-ADR [ADR-0118](../plan/adr/0118-image-hash-lokaler-beleg-ohne-ci-gate.md) (`Proposed`) samt
Index-Zeile. Kein Code, kein Makefile, kein Plan. Die Plan-Änderungen unten trägt der Planner ein.

Der Name dieser Datei nennt den Slice bewusst nicht: Sie ist kein Review und soll nicht als Review-Report zählen.

Verdikt-Kürzel (Modul 8, Konflikt-Pfad): **V1** = Entscheidung gilt, Plan hat falsch behauptet oder ausgelassen ·
**V2** = Folge-Entscheidung nötig · **V3** = Lockerung legitim, aber undokumentiert · **E** = Frage beantwortet,
kein Konflikt.

## Gesamturteil

Der Plan trägt. Er kann beansprucht werden, wenn die Änderungen unter *Plan* eingetragen sind. Eine Folge-ADR ist
nötig (Frage 3), sonst keine. Eine Stelle fehlte im Plan und hätte weh getan: `.dockerignore`.

## Messungen

Nur lesend am Repo; gebaut wurde an Kopien außerhalb des Repos mit eigenen Tags (danach entfernt). Docker 29.10.0,
buildx 0.39.1, Image-Store containerd.

| Nr | Messung | Ergebnis |
|---|---|---|
| M1 | `docker buildx imagetools inspect golang:1.27.4` und `golang:1.27.0` | `sha256:5f1b98fa…` = 1.27.4 (Wurzel-`Dockerfile`), `sha256:4013ae0f…` = 1.27.0 (`tools/archive-wave`); beides Index-Digests, `GOLANG_VERSION` in der Image-Konfiguration passt (amd64 und arm64) |
| M2 | lokaler Tag `golang:1.27.4` auf diesem Rechner | `sha256:205c7636…`, **nicht** der Digest des Baus: `make tidy` läuft heute hier mit einem anderen Image |
| M3 | `imagetools inspect docker/dockerfile:1.7`, `:1.7.1`, `:1` | `1.7` = `1.7.1` = `sha256:a57df69d0ea827fb7266491f2813635de6f17269be881f696fbfdf2d83dda33e` (Index); `1` trägt einen anderen Digest |
| M4 | Bau mit `# syntax=docker/dockerfile:1.7@sha256:a57df69d…` (Wurzel-`Dockerfile`, `linux/amd64`) | Exit 0, das Frontend wird über den Digest geladen |
| M5 | Test-Stufe von `tools/archive-wave` mit Frontend-Digest, Go 1.27.4 und Digest der Wurzel | Exit 0 (`ok archive-wave`) |
| M6 | `pinsync` mit drei Quellen (zwei `Dockerfile`, `Makefile`) an Kopien | heutiger Stand: `pinsync-mismatch` (archive-wave) und `pinsync-no-match` (Makefile); alle gleich: 0 Befunde; nur Makefile abweichend: `pinsync-mismatch` |
| M7 | Image-ID zweier Bauten ohne Änderung | mit den heutigen Optionen **verschieden**; mit `--provenance=false` gleich; zweimal ohne Cache: Binary byte-gleich, ID verschieden |
| M8 | geschriebene Beleg-Datei im Build-Kontext | ohne `.dockerignore` wird die Go-Stufe bei jedem Bau neu übersetzt (rund 7 s); mit Eintrag Cache-Treffer |
| M9 | `--iidfile` | Inhalt = `docker image inspect … --format '{{.Id}}'`, ohne Zeilenende; nach einem roten Bau ist die Datei weg |

Nicht gemessen: Bau mit leerem Layer-Cache für das Frontend, Multi-Plattform-Bau, `make tidy` selbst.

## Frage 1 — ADR für den neuen `pinsync`-Pin? — **E**

**Nein.** [`AGENTS.md`](../../AGENTS.md) §3.6 verlangt eine ADR für eine Senkung, eine neue Fehlerklasse, einen neuen
Scope eines Wächters oder einen Widerspruch zu einer ADR. Ein weiterer Pin ist eine Verschärfung in der
Konfiguration: gleiches Modul, gleiches Target (`make doc-check`), gleiche Befund-Klasse.
[ADR-0113](../plan/adr/0113-pinsync-modul.md) nennt in ihrer Fitness Function zwei Doppel-Pins; ein dritter Pin
widerspricht dem nicht. Der Kommentar am `pinsync`-Block in [`.d-check.yml`](../../.d-check.yml) sagt heute „nicht
die Digests der Basis-Images“; er wird mitgezogen und zeigt auf ADR-0113 und
[ADR-0011](../plan/adr/0011-digest-pins-build-gate-images.md).

## Frage 2 — der Digest an `make tidy` als dritte Quelle? — **E**

**Ja, in denselben Pin.** Sonst entsteht eine vierte Schreibstelle des Go-Digests, die nichts hält; M2 zeigt, dass
die Stelle ohne Digest schon heute abweicht. Mit dem Pin hängt sie an der Wurzel, und die liest `make go-base-digest`.

Kleinste Form: `golang:$(GO_VERSION)@sha256:…` direkt in der Rezept-Zeile von `tidy`. An Kopien erprobt (M6), Name
frei:

- Quelle `Dockerfile` und `tools/archive-wave/Dockerfile`: `^FROM .*golang:\$\{GO_VERSION\}@(sha256:[0-9a-f]{64})`
- Quelle `Makefile`: `golang:\$\(GO_VERSION\)@(sha256:[0-9a-f]{64})` (genau eine Zeile darf treffen, auch kein
  Kommentar)

**Akzeptiertes Negativ:** Der Pin hält die Digests gleich, nicht die Version zum Digest. Wer `GO_VERSION` ohne Digest
hebt oder beim Aufruf überschreibt, bekommt weiter die Version des Digests. Das gilt für die Wurzel schon heute.
**Nur benannt:** die zwei Versions-Zeilen in `tools/archive-wave` als weitere Quellen des Pins `GO_VERSION`; ein
zweiter Pin über den `distroless`-Digest beider `Dockerfile`; ein Pin über die zwei `syntax`-Zeilen.

## Frage 3 — `harness/image-hash.txt` — **V3** (vollzogen: ADR-0118, `Proposed`) <!-- d-check:ignore (Beleg-Datei, nicht versioniert) -->

- **Ignoriert, nicht committet.** Die ID ändert sich auf dem gemessenen Rechner bei jedem Bau (M7). Committet wäre der Baum nach jedem
  `make gates` verändert.
- **Schreiber ist `make build`** (`docker build … --iidfile`, M9). `build` ist Voraussetzung der Gate-Targets, die
  `d-check:latest` fahren; die Datei nennt damit das Image, das gerade geprüft hat. `make fullbuild` gibt denselben
  Wert weiter aus.
- **`.dockerignore` dazu** (neue Datei, eine Zeile), sonst bricht der Layer-Cache (M8).
- **Was ADR-0002 ankündigt:** unter §Fitness Function die Datei **und** ein CI-Gate auf digest-stabilen Bau. Das Gate
  wäre mit der heutigen Bau-Form in der gemessenen Umgebung rot (M7). Die ADR ist `Accepted` und bleibt; deshalb löst
  **ADR-0118** genau diesen Punkt ab.
- **Kein Adaptions-Eintrag.** Das Regelwerk verlangt die Datei und ihre Nennung in `harness/README.md`; beides
  kommt. Ob sie versioniert ist, schreibt es nicht vor. Es gibt keine Abweichung von der Baseline.

## Frage 4 — Re-Evaluierungs-Trigger von ADR-0011 — **E**: bestätigt, keine Folge-ADR

Der Trigger („Image-Update → Digest mitheben“) ist an `tools/archive-wave` fällig. Die Entscheidung gilt, der Stand
weicht ab (M1): Der Aufruf nennt 1.27.4, gebaut wird 1.27.0. A8 hebt den Digest und die Versions-Zeilen, der Pin aus
Frage 2 hält die Digests ab dann gleich. Das ist Entscheidung 2 und 4 der ADR, nicht ihre Änderung.

Frontend und `make tidy` nennt das Feld `Schärft:` der ADR nicht. A1 pinnt sie dennoch, im Sinn des ersten Satzes
von Entscheidung 1 und mit dem Index-Digest nach Entscheidung 3. **Akzeptiertes Negativ:** Das Feld und
`make versions` führen die zwei Stellen weiter nicht; sie stehen im Klartext in den Dateien.

## Frage 5 — Rest des Plans — **V1**

Kein Widerspruch zu [ADR-0002](../plan/adr/0002-distribution-ghcr-image.md) (außer Frage 3),
[ADR-0102](../plan/adr/0102-multi-arch-index-und-spiegel-per-index-digest.md) und
[ADR-0113](../plan/adr/0113-pinsync-modul.md). Es fehlen Stellen:

### Plan (trägt der Planner ein)

1. **Bezug:** [ADR-0118](../plan/adr/0118-image-hash-lokaler-beleg-ohne-ci-gate.md) ergänzen.
2. **§1:** Die Frische-Achse gehört dem Folge-Slice (unten), nicht „keinem“. Das CI-Gate wird nicht gebaut
   (ADR-0118), statt nur „nicht eingelöst“.
3. **DoD A1:** Frontend `docker/dockerfile:1.7@sha256:a57df69d…` (M3) in beiden `Dockerfile`; an `make tidy`
   derselbe Digest wie in der `FROM`-Zeile der Wurzel. Beim Umsetzen neu nachsehen.
4. **DoD A5:** `make build` schreibt die Datei; `.gitignore` und `.dockerignore`. Belege: Inhalt gleich der
   Image-ID; `git status` zeigt sie nicht; ein zweiter `make build` ohne Änderung übersetzt nichts neu.
5. **DoD A8:** **ein** Pin mit **drei** Quellen. Beleg rot: Pin und Digest an `make tidy` stehen, `tools/archive-wave`
   noch alt ⇒ `pinsync-mismatch`; nach dem Heben 0 Befunde; `make archive-wave-test` Exit 0. `go.mod` des Werkzeugs
   bleibt.
6. **Plan-Tabelle ergänzen:**
   - `.dockerignore` (neu); `.gitignore` ohne „ggf.“.
   - [`.d-check.yml`](../../.d-check.yml): auch der Kommentar über dem `pinsync`-Block.
   - [`harness/sensors/doc-check.md`](../../harness/sensors/doc-check.md): Grenze 5 („zwei Paare“, „Digests der
     Basis-Images … ungeprüft“).
   - [`harness/README.md`](../../harness/README.md): Zeile `make doc-check` („die zwei Doppel-Pins“), Nennung der
     Beleg-Datei mit `d-check:ignore`-Marker (im frischen Klon fehlt sie vor dem ersten Bau).
   - ADR-0118 auf `Accepted` bei der Closure (Architect), mit Index und einer Zeile in `## Geschichte` von ADR-0002.
7. **§4 Start:** beantwortet durch dieses Verdikt.
8. **§6:** Risiko 1 bekommt den Folge-Slice als Ausgang. Risiko 2 und 4 sind vorab an Kopien gemessen (M5, M8), im
   Repo noch zu belegen.
9. **Welle:** Folge-Slice in §1, §4 und §5 aufnehmen (sieben Slices, auch in §3); der Satz „Ein eigener Slice ist
   nicht freigegeben“ in §5 und die Frische-Achse unter §6 Out-of-Scope sind überholt; die Architect-Zeile zu 299
   ist beantwortet.

## Aufteilung: dieser Slice und der Folge-Slice „Frische-Achse“

**In slice-299:** die Pins selbst, der `pinsync`-Pin, die Beleg-Datei. Keine neuen `*-digest`-Targets.

**In den Folge-Slice**
([`BEO-ALL/digest-pin-ohne-frische-achse`](../plan/planning/observations/BEO-ALL/digest-pin-ohne-frische-achse/observation.md)):
meldende Digest-Achsen für

1. `docker/dockerfile:1.7` — beide `syntax`-Zeilen;
2. `moby/buildkit` und 3. `tonistiigi/binfmt` in `release.yml`;
4. den `distroless`-Digest in `tools/archive-wave/Dockerfile` (`make runtime-base-digest` liest nur die Wurzel).

Der Go-Digest in `tools/archive-wave` und an `make tidy` braucht keine eigene Achse: Der Pin hält ihn an der Wurzel.
Mitzuziehen sind [`SPEC-099`](../../spec/specification.md#7-festlegungen-der-harness-werkzeuge) samt Historie-Zeile,
die Schritte und der Kopfkommentar in `upstream-drift.yml`, die Werkzeug-Zeile in `harness/README.md` und
[`harness/sensors/runtime-base-digest.md`](../../harness/sensors/runtime-base-digest.md) („Sechs Achsen“).

**Der Folge-Slice braucht keine ADR:** meldende Werkzeuge, kein Gate, keine Senkung, kein Widerspruch zu
[ADR-0011](../plan/adr/0011-digest-pins-build-gate-images.md). Den Vertrag trägt `SPEC-099`.
**Akzeptiertes Negativ:** [ADR-0102](../plan/adr/0102-multi-arch-index-und-spiegel-per-index-digest.md) nennt unter
§Konsequenzen die fehlende Achse für die Builder-Images; der Satz beschreibt den Stand bei ihrer Annahme und wird
nicht abgelöst.
**Nur benannt:** Versions-Achsen für diese Images. Eine Digest-Achse meldet nicht, dass es eine neuere Version gibt
(M3: `docker/dockerfile:1` ist schon ein anderer Stand als `1.7`).

## Beim Auftraggeber

1. **ADR-0118:** Das angekündigte CI-Gate auf digest-stabilen Bau fällt. Bis zur Closure ist die ADR `Proposed`; ein
   Nein ist bis dahin ohne Folge-ADR möglich.
2. **Ausgang der Beobachtung:** Der Folge-Slice deckt den neueren Bau desselben Tags, nicht die neuere Version.
