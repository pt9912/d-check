# Verifikations-Report: slice-302 — 2026-11-30

**Frage:** Bauen wir es richtig? (gegen Plan und DoD, Baseline-Regelwerk `modul-11-verification.md`).

**Gegenstand:** Diff `d6d67e01..e5cd875a`, Slice-Plan slice-302, Review-Report vom selben Tag
(`2026-11-30-slice-302-review.md`, beim Lauf noch nicht committet). **Modell:** claude-sonnet-5-5.

ADR-0119 ist `Proposed`. Dieser Lauf hat weder Status noch Inhalt noch Index geändert.

## Verdikt

Die zwei Liefer-Punkte **Sicht** und **Reviewer-Skill** sind erfüllt. `make gates` ist grün. Der Punkt **ADR** bleibt
**offen**: Die Annahme steht aus. Der Slice ist noch nicht abschlussreif.

An der ADR stimmen die nachgemessenen Aussagen. Eine Bedingung fehlt im CI-Rezept (V-1); sie sollte vor der Annahme
hinein.

## DoD

| Punkt | Stand | Beleg |
|---|---|---|
| Sicht | erfüllt | `spec/architecture.md` §6, 12 Zeilen, Spalten wie in der Vorlage, fünf Grenzen, zwei Sätze davor. Suche in §6 nach Modul-Pfaden, `ADR-`, `LH-`, Slice-, Wellen-Kennungen und Daten: 0 Treffer. Keine neue Kennung. §1 bis §5 und der Frische-Marker unverändert. Eigener Commit `9a8c32c3`, nur diese Datei; die Plan-Änderungen stehen jeweils davor. Reihenfolge: V-3. |
| Reviewer-Skill (1) | erfüllt | Frage 22 mit „Nur Plan- und Design-Review“, „ja“ ist ein Finding, MEDIUM. Zweite Ebene: Befund nennt die Bedrohung, „Auflösungs-Trigger: permanent“. |
| Reviewer-Skill (2) | erfüllt | Eingangs-Kontext nennt Sicht, aktive ADRs über `Schärft:`, Slices in `open/`, Grenze mit Kommando. Das Kommando läuft; es trifft heute ADR-0112 und ADR-0119, keinen Slice in `open/`. |
| Reviewer-Skill (3) | erfüllt | `grep -rn zwanzig .harness/skills .claude/agents`: kein Treffer. Version 1.21.0, Datum 2026-11-30. |
| ADR zu T1 bis T3 | **offen** | ADR-0119 mit `Schärft:`, Re-Evaluierungs-Triggern und Index-Zeile liegt als `Proposed` vor. Die Annahme ist ein eigener Schritt. Mit ihr braucht es auch das Ja zu den hingenommenen Punkten 5 bis 7 (Review F-8). |
| `make gates` grün | erfüllt | selbst gefahren, unten |
| Review | liegt vor, mit Lücke | Report mit 0 HIGH, 4 MEDIUM, 2 LOW, 3 INFO. Er ist nicht committet. Den Commit `e5cd875a` hat kein Review gesehen. |
| Closure-Notiz, Register, Risiko-Ausgänge, Paarungen | offen | stehen vor der Closure an |

Kein DoD-Punkt beruft sich auf einen Test; ein Rot-Beleg war hier nicht zu führen.

## Sensor-Belege

`make gates`, Exit 0, Stand `e5cd875a` samt dem uncommitteten Review-Report:

- `d-check: 1394 Datei(en) geprüft, 0 Befund(e)` (Doku-Läufe)
- Linter `0 issues.`; a-check `gesamt: 0 Befund(e)`
- `coverage-gate: OK — Coverage 94.90% erfüllt Schwelle 93%`
- semgrep `Ran 55 rules on 75 files: 0 findings.`
- Schlusszeile: `[gates] baseline-verify + workflow-pins + doc-check + lint + test + arch-check + coverage-gate +
  semgrep + gate-consistency + planning-check green`

## Grenzen-Tabelle gegen den Code

| Zeile | Beleg | Ergebnis |
|---|---|---|
| `ARC-001` | `cmd/d-check/main.go` (Argumente), `cli.go` (Standardeingabe, Message-Datei). Proxy am lokal gebauten Image, `--network none`: `external` und `sources` melden `proxyconnect` mit `HTTP_PROXY`, ohne Variable nicht | trifft zu |
| `ARC-003` | `adapter/driven/fs`: `Lstat`, `ReadFile`, `ReadDir` | trifft zu |
| `ARC-006` / `ARC-008` | `loadConfig` in `cli.go`; `--config` weist Links in jedem Pfadteil ab | trifft zu |
| `ARC-004` / `ARC-009` | `httpcheck.go`: Status, Weiterleitung, Body; kein eigener Transport | trifft zu |
| `ARC-005` / `ARC-010` | `git.go`: `Storer.Index`, Commits, Pfade, Messages | trifft zu |

Die vier Ports unter `internal/hexagon/port/driven` sind gedeckt (der Workflow-Port bekommt Daten aus dem
Filesystem-Port). Eine sechste Grenze habe ich nicht gefunden. `ARC-002`, `ARC-007` und `ARC-011` stehen zu Recht
ohne Zeile. Nicht gemessen: ein `.git` als Verweis-Datei, Alternates.

Hinweis zum Risiko 2 aus §6 des Plans („Tabelle wird als vollständig gelesen“): §6 der Sicht nennt eine Grenze (was
nur hinausgeht). Dass andere Umgebungsvariablen nicht gemessen sind, steht nur im Plan (Review F-5, LOW; das Image
setzt selbst `SSL_CERT_FILE`). Der Ausgang *entfallen* folgt also nicht von selbst.

## ADR-0119: Stichproben nach `e5cd875a`

Veröffentlichtes Image `v0.93.0` (`sha256:f7fb9080…`), eigene Wegwerf-Verzeichnisse, `--network none`.

| Aussage | Ergebnis |
|---|---|
| Docker hängt `hostname`, `hosts`, `resolv.conf` ein; Such-Domäne; `mountinfo` nennt den Repo-Pfad; ein Link liest `resolv.conf` | stimmt |
| `proxies` der Client-Konfiguration kommt samt Zugangsdaten als `HTTP_PROXY` an, ein Link liest es; ohne `proxies` nicht | stimmt |
| `--disable` beider Module: Exit 0; nur eines: das andere fragt an; `/dev/zero` mit 256 MiB: Exit 137 | stimmt |
| Eigene Konfiguration: fremde `modules: []`, `external`, `scan.ignore` wirken nicht | stimmt |
| Eigene Konfiguration: Direktive im Inhalt liest über einen Link; `d-check:ignore` wirkt an `codepaths`, nicht an `links`; eigenes `external` fragt Adressen aus dem Inhalt ab | stimmt |
| `--json`: ESC maskiert; DEL, U+009B, U+202E roh. `--yaml`: nur U+202E roh. `--doctor`, `--trace` roh | stimmt |
| Exit 2: Zeilenumbruch und ESC aus der Konfiguration und Zeilenumbruch aus einem Dateinamen roh, auch mit `--json`/`--yaml`; `::error::` am Zeilenanfang; auch mit eigener `citations`-Konfiguration | stimmt |
| `workflows.dir`, `reviews.done-dir`, `metrics.plans-dir` lesen mit `..` außerhalb der Wurzel; `targets`, `scan.roots` weisen ab | stimmt (`reviews.reviews-dir` nimmt `..` an; ausgegebene Namen habe ich daraus nicht erzeugt) |
| Image ohne Datei `*.yml`, `*.yaml`, `slice-*.md` | stimmt |
| `--config` nimmt keinen Link; `cp` ohne Löschen schreibt durch einen Link nach außen | stimmt |
| Eigene Datei über `.d-check.yml` eingehängt: bei Link wirken die Vorgaben; ohne `.d-check.yml` startet der Container nicht | stimmt |
| `--print-mk`: jeder Aufruf mit `--network none`, nur das Repository; ohne `--json`, `--config`, Speicher-Grenze | stimmt |

Nicht nachgemessen: Versionsnummer und mehrzeiliger Wert aus `environ`, die Link-Abweisung von `pinsync`, das Folgen
von `targets` und `versions`. `citations` prüft Zitate unter 16 Zeichen nicht; Proben mit kürzeren Zitaten sagen
nichts.

## Findings

### V-1 — MEDIUM: Dem CI-Rezept fehlt eine Bedingung

- **Stelle:** ADR-0119, Entscheidung, „**Eigene Konfiguration:** … Die CI löscht nach dem Checkout, was unter dem
  gewählten Namen in der Wurzel liegt (`rm -rf`), kopiert ihre Datei von außerhalb dorthin“.
- **Befund:** Das Rezept ist nur sicher, wenn der Name **keinen Verzeichnisanteil** hat. `--config` erlaubt auch
  `ci/own.yml`. Ist `ci` im fremden Baum ein Link, folgen `rm -rf ci/own.yml` und `cp` ihm. Gemessen: Eine
  gleichnamige Datei außerhalb des Baums war danach durch die kopierte ersetzt. Erst dann meldet `d-check` Exit 2.
- **Folge:** „in der Wurzel“ lässt sich so lesen, sagt die Bedingung aber nicht. Nach der Annahme ist die ADR
  unveränderlich.
- **Vorschlag an den Architect:** „ein Dateiname direkt in der Wurzel, ohne Verzeichnisanteil“.

### V-2 — INFO: Ein INFO-Befund ist eingearbeitet

`e5cd875a` arbeitet neben den vier MEDIUM auch F-7 ein (Satz „Angenommen sind nur T1 bis T3 …“). Der Plan §5 nennt als
Vorgabe der Welle nur HIGH und MEDIUM. Der Satz verengt die Annahme und widerspricht dem Plan §1 nicht.

### V-3 — INFO: „Sicht zuerst“ gilt nicht wörtlich

Der Plan §2 verlangt die Sicht „zuerst, eigener Commit“. Den eigenen Commit gibt es (`9a8c32c3`). Davor liegt aber
schon `d6d67e01` mit ADR-0119 (10:16 gegen 10:21 Uhr); der Diff-Bereich dieses Laufs beginnt erst danach. Eine
Auswirkung auf den Inhalt habe ich nicht gefunden: `Schärft:` zeigt auf `ARC-*` aus §1, nicht auf §6. Die Closure
sollte die Abweichung nennen.

## Plan gegen Diff

Berührt sind die Dateien aus §3 des Plans. Kein Produktcode. Die vier MEDIUM des Reviews (F-1 bis F-4) sind in
ADR-0119 eingearbeitet. Die Tabelle in §1 des Plans führt Proxy und Index-Stände nicht; sie stehen in der
Plan-Änderung in §3. Die Rückführung „weitere Bedrohung“ (§4) habe ich nicht neu bewertet; die ADR legt die Punkte 5
bis 7 für die Annahme offen vor.
