# Verifikations-Report: slice-299 — 2026-11-29

**Rolle:** Verifier (Modul 8/11), frischer Kontext. Frage: Ist erfüllt, was DoD und Plan verlangen?

**Gegenstand:** slice-299, Diff `203a4937..442a4f5d` (7 Commits), samt den drei Plan-Änderungen im Slice-Plan.

**Eingang:** Slice-Plan, Review-Report vom 2026-11-29 (Diff bis `53f76a4a`, nicht committet), `ADR-0118`
(`Proposed`), Architect-Verdikt zu den Pins von wave-99.

**Modell:** claude-sonnet-5-5.

## Verdikt

Die drei Liefer-Punkte **A1, A5 und A8 sind erfüllt**, `make gates` ist grün, der Review-Report liegt vor. Offen sind
die Closure-Pflichten (Closure-Notiz, Register, Risiko-Ausgänge, Paarungen); sie gehören zur Closure und sind noch
nicht fällig. Ich fand keine DoD-Verletzung. Zwei Risiko-Texte in §6 stimmen nicht ganz mit dem Gegenstand überein.

## Umgebung und Verfahren

Docker 29.10.0, Image-Store containerd. Läufe nacheinander, nur `make` und `docker`. Gegenproben in einem
Wegwerf-Klon des Stands `442a4f5d` mit eigenem Image-Namen; Klon und Probe-Images sind entfernt.

## Eigene Läufe am Repo

| Kommando | Exit | Ergebnis |
|---|---|---|
| `make gates` | 0 | zehn Glieder grün; `pinsync: 3 Pin(s) geprüft, 7 Quelle(n) gelesen`; Coverage 94,90 % bei Schwelle 93 % |
| `make archive-wave-test PROGRESS_FLAG='--progress=plain --no-cache-filter test'` | 0 | Test-Stufe neu ausgeführt, `ok archive-wave`; Frontend `a57df69d…`, Basis `golang:1.27.4@sha256:5f1b98fa…` |
| `make image-test` | 0 | Akzeptanzkriterien amd64 erfüllt |
| `make trace-check RANGE=203a4937..442a4f5d` | 0 | 7 Commits, 0 Befunde |
| `make adr-check RANGE=203a4937..442a4f5d` | 0 | 0 Befunde |
| `make go-base-digest` | 0 | Pin entspricht upstream |
| `make nightly-state` | 0 | beide Nachtläufe grün (2026-11-28) |
| `make freshness-go GO_VERSION=1.0.0` | 2 (gewollt) | neuer Hinweistext nennt `tools/archive-wave/Dockerfile` und `make tidy` |

## DoD je Punkt

### A1 — Digests für Frontend und `make tidy`: erfüllt

| Beleg | Ergebnis |
|---|---|
| `git grep -n '^# syntax='` | zwei Zeilen, beide mit `@sha256:a57df69d…` |
| `Makefile` (`tidy`) gegen `Dockerfile` (`FROM`) | derselbe Digest `5f1b98fa…` |
| `docker buildx imagetools inspect` für `docker/dockerfile:1.7` und `golang:1.27.4` (heute neu) | `a57df69d…` und `5f1b98fa…`, beide Index-Digests |
| `make tidy` (Klon) | Exit 0, `git status` leer |
| `docker run … golang:1.27.4@sha256:5f1b98fa… go version` | `go1.27.4` |
| Gegenprobe: Digest am `tidy`-Rezept verfälscht, `make tidy` | Exit 2, `not found` |
| Gegenprobe: Digest der `syntax`-Zeile verfälscht, `make compile` | Exit 2, Frontend `not found` |

Beide Pins werden also wirklich aufgelöst und stehen nicht nur im Text.

### A5 — Beleg-Datei: erfüllt

| Beleg | Ergebnis |
|---|---|
| Datei-Inhalt gegen `docker image inspect d-check:latest --format '{{.Id}}'` | gleich, nach `make gates` und nach drei weiteren `make build` |
| `git status --porcelain`, `git check-ignore -v` | Datei nicht gezeigt; Treffer in `.gitignore` |
| Eintrag in `.dockerignore`, Absatz in `harness/README.md` | vorhanden |
| dreimal `make build` direkt nach `make gates` | `COPY . .` und Übersetzung jedes Mal `CACHED`; die Image-ID wechselt trotzdem |
| Gegenprobe ohne `--iidfile` | keine Datei |
| Gegenprobe ohne `.gitignore`-Zeile | `git status` zeigt die Datei, der Stop-Hook blockt; mit Zeile `approve` |
| Folge `build`, `compile`, `build`, `compile` mit `.dockerignore` | letzter Lauf `CACHED` |
| dieselbe Folge ohne `.dockerignore` | letzter Lauf übersetzt neu |
| Folge der `ADR-0118`: `compile`, `build`, `compile` | mit Zeile `CACHED`, ohne Zeile neu übersetzt |
| zweimal `make build` ohne `.dockerignore` | zweiter Lauf `CACHED` — dieser Beleg allein prüft die Zeile nicht |

### A8 — `tools/archive-wave` und `pinsync`-Pin: erfüllt

| Beleg | Ergebnis |
|---|---|
| Version und Digest in `tools/archive-wave` | 1.27.4 und `5f1b98fa…`; `go.mod` des Werkzeugs unverändert (`go 1.27.0`) |
| `.d-check.yml` | ein Pin `GO_IMAGE_DIGEST` mit drei Quellen |
| rot: `tools/archive-wave` auf Stand `203a4937`, Rest neu, `make doc-check` | Exit 2, ein `pinsync-mismatch` an `tools/archive-wave/Dockerfile:19` (`4013ae0f…` gegen `5f1b98fa…`) |
| gehoben, `make doc-check` | Exit 0, 0 Befunde |
| derselbe alte Stand **ohne** den neuen Pin | Exit 0 — der Befund kommt allein vom neuen Pin |
| nur `tidy`-Digest abweichend; nur Wurzel-`Dockerfile` abweichend | je `pinsync-mismatch` |
| `make archive-wave-test` | Exit 0 (siehe oben) |

### Übrige Punkte

| Punkt | Stand |
|---|---|
| `make gates` grün | erfüllt |
| Review-Report liegt vor | erfüllt; noch nicht committet, und er endet bei `53f76a4a` |
| Closure-Notiz mit Lerneintrag | offen (§7 leer) |
| Beobachtungs-Register fortgeschrieben | offen; `digest-pin-ohne-frische-achse` hat 2 Belege, keinen aus diesem Slice |
| Ausgang je Risiko | offen; nur Risiko 1 steht fest |
| Drei Paarungen | trägt die Welle-Closure |

## `ADR-0118` nach der Berichtigung (`442a4f5d`)

Dieser Commit lag nicht im Review. Gegen den Gegenstand nachgemessen und bestätigt: `make compile` übersetzt ohne
`.dockerignore` nach einem `make build` neu; `make build` selbst trifft den Cache auch ohne die Zeile; nach einem
Commit, nach neu geschriebenem Git-Index und nach neuem Inhalt unter `.harness/state/` übersetzt `make build` neu, auch
mit der Zeile; die ID wechselt bei Cache-Treffern. Die dritte Regel der Fitness Function ist ohne die Zeile rot und mit
ihr grün. Die ADR ist `Proposed`, der Index sagt dasselbe.

## `make image-test-arm64`

Kein DoD-Punkt hängt davon ab: weder §2 noch §5 des Plans nennen den Lauf. Hier: Exit 2. Der Bau von
`linux/arm64` gelingt (ohne Cache); der Abbruch kommt erst im Test („binfmt/QEMU für arm64 fehlt“). Am Host wurde
nichts eingerichtet. Die Ausführung auf arm64 bleibt ungeprüft; sie bindet an `release.yml`.

## Risiken aus §6 gegen den Gegenstand

| Nr | Risiko | Befund | möglicher Ausgang |
|---|---|---|---|
| 1 | Frontend-Digest ohne Leser | stimmt; slice-305 liegt in `open/` und nennt die beiden `syntax`-Zeilen | *eingetreten* → slice-305 |
| 2 | Tests von `tools/archive-wave` | Exit 0 | *entfallen* |
| 3 | leerer Layer-Cache, beide Plattformen | ein Aufruf mit `linux/amd64,linux/arm64` und `--no-cache`: Exit 0 (nicht gepusht). Ein **leerer** Layer-Cache (Basis-Images und Frontend nicht lokal) ist nicht gefahren | *weiter offen* für den leeren Cache |
| 4 | Beleg-Datei und Gate-Nachweis, Cache | Baum sauber, Stop-Hook `approve`, zweiter Bau `CACHED`. **Zwei Sätze zu weit:** „ohne `.dockerignore` übersetzt die Go-Stufe bei jedem Bau neu“ trifft nicht zu (zweimal `make build` ohne Zeile: `CACHED`). „Der zweite Bau übersetzt nichts neu“ gilt nur für direkt folgende Bauten ohne Commit, Index-Schreiben oder neuen Inhalt unter `.harness/state/` | *entfallen*, mit dieser Bedingung im Wortlaut |
| 5 | Spiegel der Pin-Zahl bleibt stehen | `README.md` („paired pins“) und `README.de.md` („Doppel-Pins“) stehen noch, bewusst auf die Release-Prep geschoben; Review F-6 sah sie auch | nach dem Wortlaut des Risikos *eingetreten* |

## Plan gegen Diff

- Jede Zeile der Plan-Tabelle ist umgesetzt, außer der Closure-Zeile (`ADR-0118` auf `Accepted`, Index, Geschichte von
  `ADR-0002`). Keine Datei außerhalb des Plans geändert.
- Abgrenzung §1 eingehalten: kein neues Target, kein neues Gate, kein Pin über Versionszeilen von
  `tools/archive-wave`, `distroless` oder `syntax`.
- Die drei Plan-Änderungen stehen vor ihren Code-Commits.
- Abweichung ohne Folge für die DoD: `ADR-0118` wurde vor der Closure geändert (Antwort auf Review F-1, ADR
  `Proposed`). Der Satz in der dritten Plan-Änderung, die ADR sage noch „bei jedem Bau neu übersetzt“, ist damit
  überholt.

## Neu bemerkt (für den Planner, kein DoD-Bruch)

- **LOW:** `make build IMAGE=<anderer Name>` überschreibt die Beleg-Datei mit der ID dieses anderen Images. Gemessen:
  Datei gleich `ver299probe:latest`, ungleich `d-check:latest`; ein normaler `make build` hat den Zustand
  wiederhergestellt. `ADR-0118` Entscheidung 1 und der Absatz in `harness/README.md` nennen nur `d-check:latest`; als
  Grenze steht der Fall nirgends.
- `harness/README.md` nennt auch nicht, dass ein roter `make build` die Datei entfernt, während das alte Image bleibt
  (nachgestellt; Review F-5).
- Nicht belegt: ein CI-Lauf auf diesen Commits (nicht gepusht) und `--iidfile` auf einem klassischen Image-Store.
