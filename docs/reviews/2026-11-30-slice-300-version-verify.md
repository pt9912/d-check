# Verifikation: slice-300 (`--version`) — 2026-11-30

**Rolle:** Verifier (Modul 11), frischer Kontext, nicht Autor und nicht Reviewer.

**Gegenstand:** Diff `8ba3003f..1c0f063c` (8 Commits) gegen Slice-Plan slice-300, Stand `1c0f063c`. Die Commits
`68421448`, `82e30ad6`, `30e399c5` und `1c0f063c` hat kein Review gesehen; sie sind hier mitgeprüft.

**Ergebnis:** Die drei Liefer-Punkte, `make gates` und der Review-Report sind erfüllt. Die Closure-Pflichten stehen
noch aus (Planner). Zwei Sachen muss der Planner entscheiden: den Ausgang von Risiko 1 (V-1) und den Satz im
Lastenheft, der für `--help` nicht gilt (V-2).

## Eigene Läufe

| Lauf | Ergebnis |
|---|---|
| `make gates` | Exit 0; Coverage 94,90 % bei Schwelle 93 %, semgrep 0 Befunde, Schlusszeile „… planning-check green“ |
| `make image-test` | Exit 0; „(10) --version — d-check 0.0.0-dev, gleich dem Image-Label, Exit 0“ |
| `make test` (Wegwerf-Klon, unverändert) | Exit 0 |
| `make abdeckung` (Wegwerf-Klon) | Exit 0, `git status` leer: die Abdeckungs-Dateien sind nachgezogen |
| `make trace-check`, `make adr-check` mit `RANGE=8ba3003f..1c0f063c` | je 0 Befunde |
| `make review-coverage` | 0 Befunde |
| `make image-test-arm64` | nicht gelaufen (kein binfmt auf diesem Rechner, nichts eingerichtet) |

## DoD je Punkt

| DoD-Punkt | Urteil | Beleg |
|---|---|---|
| Anforderung und Spezifikation | erfüllt | Lastenheft 0.116.1: Beschreibung (zwei Sätze, die DoD sagt „einen Satz“), zwei Kriterien, Out-of-Scope, zwei Historie-Zeilen. Spezifikation: Reihenfolge in `DC-FA-CLI-001.a`, Ausnahme in `DC-FA-CLI-005.a`, zwei Historie-Zeilen. Wortlaut gegen das Image gehalten (unten) |
| Verhalten und Test | erfüllt | vier Tests mit `DC-FA-CLI-001` im Doc-Kommentar, Block (10) in `tools/image-test.sh`, Rot-Belege unten, `make abdeckung` ohne Änderung |
| Hilfe und Handbuch | erfüllt | `--help` führt `-version`; Zeile in der Optionen-Tabelle; Absatz unter Handbuch §2 *Versionen und Tags* ohne Image-Tag und ohne feste Nummer |
| `make gates` grün | erfüllt | oben |
| Review durchgeführt | erfüllt | Report vom 2026-11-30 liegt vor, noch **nicht committet** |
| Closure-Notiz, Register, Risiko-Ausgänge, Paarungen | offen | Planner bei der Closure; §7 ist leer |

Abgrenzung §1 gehalten: keine weiteren Angaben, kein anderes Format, keine Kurzform (`-v` gibt Exit 2), kein
`CHANGELOG.md`, keine READMEs. Der Diff berührt nur die Dateien der Plan-Tabelle und den Plan selbst.

## Rot ohne die Änderung

Jede Mutation im Wegwerf-Klon, danach `make test`. Jedes Mal wurde die Meldung gelesen.

| Mutation an `cli.go` | Rot, aus welchem Grund |
|---|---|
| Stand `8ba3003f` (ohne Änderung) | `VersionOhneScan`, `VersionVorrang`, `HilfeFuehrtVersion`: „flag provided but not defined: -version“. `VersionNutzungsfehler` bleibt grün (er hält Bestehendes) |
| Fall hinter `--print-mk` | `VersionVorrang`: `--manual`, `--print-config`, `--print-mk` liefern ihre eigene Ausgabe |
| Fall hinter `--manual` | `VersionVorrang`: `--manual` |
| Version vor dem Parser entschieden | `VersionNutzungsfehler`: alle acht Zeilen geben Exit 0; `HilfeFuehrtVersion`: „die Hilfe geht vor“ |
| vor der Pfadzahl-Prüfung | zweiter Pfad, leeres `--config`, leerer `--manual`-Begriff, `--json --yaml` |
| vor der Prüfung auf leeres `--config` | leeres `--config`, leerer `--manual`-Begriff, `--json --yaml` |
| vor `comboError` | leerer `--manual`-Begriff, `--json --yaml` |
| nach `openRoot` | `VersionOhneScan`: „Scan-Wurzel nicht gefunden“ |
| nach `loadConfig` | zusätzlich „Config ungültig“ und „fehlende Config-Datei“ |
| nach der Modul-Auflösung | zusätzlich „unbekanntes Modul“ |
| Zeile auf stderr dazu | `VersionOhneScan`, `VersionVorrang` (stderr nicht leer) |
| Format `d-check v…` | dieselben zwei (stdout) |
| Hilfe ohne `-version` | `HilfeFuehrtVersion`: „Hilfe ohne -version“ |

| Image-Test (`IMAGE=` eigener Name) | Ergebnis |
|---|---|
| `cli.go` von `8ba3003f` | Block (10) rot: „Exit 2 ohne Mount … -version“; Blöcke davor grün |
| `VERSION=9.9.9`, unverändert | grün, `d-check 9.9.9` (ohne `v`, wie `release.yml` den Wert übergibt) |
| `VERSION=9.9.9`, Pfad in `-X` verfälscht | Block (10) rot: „Ausgabe 'd-check 0.0.0-dev', want 'd-check 9.9.9'“ |
| ohne `VERSION`, Pfad verfälscht | grün — die Grenze 4 der Sensor-Seite stimmt |

## Wortlaut gegen das Image

Lokales Image aus diesem Stand, `--network none`.

- **Exit-2-Liste** (Lastenheft, Spezifikation Punkt 2, `operations.md`): gehalten. Geprüft: unbekannte und falsch
  geschriebene Option; Option ohne Wert für alle acht wertnehmenden Flags; ungültiger Schalter-Wert; zweiter Pfad;
  leeres `--config`; leerer und nur aus Weißraum bestehender `--manual`-Begriff; jede Regel aus `comboError`,
  `gitComboError` und `manualComboError`. Immer Exit 2, stdout leer. Einen Exit 2 mit `--version` außerhalb der Liste
  habe ich nicht gefunden.
- **Versions-Zeile** (Punkt 3): gehalten für alle genannten Modi, `--doctor`, `--repair`, `--json`, `--yaml`,
  `--range`, `--staged`, unbekanntes Modul, fehlende oder außen liegende `--config`-Datei, fehlende Quelle,
  ungültiges `--id-prefix`; mit ungültiger Config, leerer Wurzel, ohne Mount, mit fremdem Benutzer und `--read-only`.
  stdout genau eine Zeile, stderr leer.
- **`--help`** (Punkt 1) und der Satz in `DC-FA-CLI-005.a`: gehalten.
- **Handbuch §2:** gehalten.

## Befunde

- **V-1 — zugesagte Randformen ohne Test.** Zwei Mutationen bleiben bei `make test` **grün**: `--version` verliert den
  Vorrang vor `--trace`, `--suggest-config` und `--commit-msg`; ebenso vor `--json`, `--yaml`, `--doctor`, `--repair`,
  `--range`, `--staged`. Die Spezifikation sagt den Vorrang vor den ersten drei namentlich zu, die übrigen fallen
  unter „Prüflauf“. Ohne eigenen Test sind auch „fehlende Quelle“, „ungültiges `--id-prefix`“ und der Satz zu dem,
  was vor `--help` Exit 2 bleibt. Das Verhalten stimmt (oben); es ist nur nicht festgehalten. Keine DoD-Verletzung:
  DoD 2 verlangt den Vorrang nur gegen `--manual` und `--print-config`.
- **V-2 — Lastenheft weiter als das Verhalten** (Review F-2, nicht eingearbeitet). „Given `--version` zusammen mit
  einem anderen Modus …, then nur die Versions-Zeile“: `d-check --version --help` gibt die Hilfe und keine
  Versions-Zeile. `DC-FA-CLI-010` nennt `--help` den „Hilfe-Modus“. Die Spezifikation führt den Vorrang von `--help`,
  das höherrangige Lastenheft nicht. Nach [`AGENTS.md`](../../AGENTS.md) §1 ist der Widerspruch zu melden.
- **V-3 — Hinweis.** Die Zeile `--manual` in `operations.md` und Handbuch §4.24 sagen „ein weiterer Modus ⇒
  Exit 2“; `--manual x --version` gibt Exit 0. `DC-FA-CLI-013` und `DC-FA-CLI-013.a` zählen die Optionen einzeln auf
  und stimmen. Das Verdikt hat die zwei Stellen bewusst ausgenommen.

## Für den Planner bei der Closure

1. **Risiko 1 (Randform ohne Test):** Nach dem Wortlaut der Bedingung („zu jedem Kriterium einen Test mit
   Rot-Beleg“) haben beide Kriterien Tests. Nach der Überschrift des Risikos und der Register-Beschreibung ist es
   **eingetreten** (V-1). Ich empfehle *eingetreten*: Das Kriterium „Kombination“ spricht von jedem anderen Modus,
   belegt sind nur `--manual`, `--print-config` und `--print-mk`.
2. **Register-Zahl veraltet:** `BEO-ALL/spec-randbedingung-ohne-test` hat schon drei Belege (slice-184, slice-292,
   slice-305) und steht „offen, über der Schwelle“. §6 und §8 sagen zwei; ein Beleg aus diesem Slice wäre der vierte.
3. **Risiko 2 (globaler Ausschluss):** *entfallen* — Lastenheft §5 gelesen, kein Punkt trifft.
4. **Risiko 3 (Spec-Arbeit wächst):** *entfallen* — geändert ist nur, was DoD 1 nennt. Das Kriterium „Kombination“
   ist durch F-1 länger geworden (Plan-Änderung ist eingetragen).
5. **Review-Reste:** F-2 (V-2) und F-3 (Zeile `make image-test` in `harness/README.md` ohne `DC-FA-CLI-001`) als
   bewusst offen notieren. F-1 ist mit `82e30ad6` eingearbeitet, Wortlaut hier bestätigt.
6. **DoD-Wortlaut:** DoD 2 sagt weiter „Ein Nutzungsfehler bleibt Exit 2“. Abgehakt ist das im engeren Sinn der
   Plan-Änderung: Fehler, die schon das Lesen der Optionen erkennt.
7. **Nicht gelaufen:** Block (10) gegen `linux/arm64`. Er läuft erst in `release.yml`.
8. **Release:** Das Handbuch auf `main` beschreibt eine Option, die erst das nächste Image hat; `CHANGELOG.md` muss
   `--version` in der Release-Prep nennen.
9. **Committen:** Review-Report und dieser Bericht sind uncommittet.
