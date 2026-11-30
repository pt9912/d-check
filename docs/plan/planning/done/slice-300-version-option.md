# Slice slice-300: `d-check --version` gibt die Version aus

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.
Übernimmt ein anderer Slice den Gegenstand oder entfällt er, geht diese Datei
aus `open/` oder `next/` nach `done/` — §7 nennt in der Zeile `Gegenstand:`
Kennung oder Grund, die Liefer-Punkte der DoD bleiben leer
(§Ein Slice, dessen Gegenstand ein anderer übernimmt).

**Welle:** [`wave-99-v700-adoption-and-version`](../wave-99-v700-adoption-and-version.md).

**Bezug:** [`DC-FA-CLI-001`](../../../../spec/lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel) (`--version` wird ein
Kriterium dieser Anforderung, keine neue Anforderung),
[`DC-FA-CLI-005`](../../../../spec/lastenheft.md#dc-fa-cli-005--konfigurations-gerüst-ausgeben) (ein Satz der
Spezifikation zieht mit),
[`DC-FA-CLI-013`](../../../../spec/lastenheft.md#dc-fa-cli-013--handbuch-und-spezifikation-aus-dem-werkzeug-lesen)
(bleibt unverändert),
[`DC-QA-02`](../../../../spec/lastenheft.md#dc-qa-02--determinismus),
[`DC-QA-03`](../../../../spec/lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit);
[Architect-Verdikt](../../../reviews/2026-11-30-wave-99-version-option-architect-verdikt.md) (keine ADR).

**Berührte Spec-Stellen:** [`DC-FA-CLI-001`](../../../../spec/lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel),
[`DC-FA-CLI-001.a`](../../../../spec/specification.md#dc-fa-cli-001a--ablauf-eines-prüflaufs),
[`DC-FA-CLI-005.a`](../../../../spec/specification.md#dc-fa-cli-005a--konfigurations-gerüst).

**Verantwortlich:** pt9912

**Autor:** pt9912. **Datum:** 2026-11-29.

---

## 1. Ziel und Abgrenzung

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Slice — Schnitt nach Lieferwert, nicht nach Schichten; jeder Slice
ist einzeln lieferbar. **§1 nennt Ziel und Abgrenzung** (Out-of-Scope-Disziplin
des Lastenhefts, auf den Slice-Plan angewandt); die vier Klassen des
Ausschlusses stehen in **eben diesem Abschnitt** des Baseline-Regelwerks,
zusammen mit der Begründungs-Pflicht je Punkt.

**Ziel:** `d-check --version` schreibt eine Zeile auf stdout und endet mit Exit 0, ohne etwas zu scannen.

Grundlage ist die Freigabe des Auftraggebers vom 2026-11-29: „kleinste Fassung: eine Zeile `d-check 0.93.0` (der
vorhandene Wert `cli.version`) auf stdout, Exit 0, es wird nichts gescannt.“ Der Wert kommt aus dem Bau: Ein Release
setzt ihn aus dem Tag ohne führendes `v`, ein lokaler Bau trägt `0.0.0-dev`. Die Option wirkt für Konsumenten mit dem
nächsten Release. Bis dahin beschreibt das Handbuch auf `main` eine Option, die das empfohlene Image noch nicht hat.

**Ausdrücklich NICHT in diesem Slice:**

- Keine weiteren Angaben (Commit, Go-Version, Digest), kein anderes Ausgabeformat, keine Kurzform — nicht freigegeben.
- Kein Release; `CHANGELOG.md`, READMEs und Handbuch-Kopf entstehen in der Release-Prep
  ([`AGENTS.md`](../../../../AGENTS.md) §5 Regel 17).

## 2. Definition of Done

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Slice — **≤ 3 Liefer-Punkte**; mehr heißt: der Slice ist zu groß und
gehört zurück zur Zerlegung. Gezählt wird nur, was mit dem Umfang wächst — die
Gate-Läufe und die fünf Closure-Pflichten darunter zählen nicht mit.

- [x] **Anforderung und Spezifikation:** Das Lastenheft trägt an
      [`DC-FA-CLI-001`](../../../../spec/lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel) einen Satz, zwei
      Kriterien, den Out-of-Scope-Zusatz, Version und Historie. Die Spezifikation trägt die Reihenfolge (§3) in
      [`DC-FA-CLI-001.a`](../../../../spec/specification.md#dc-fa-cli-001a--ablauf-eines-prüflaufs), die Ausnahme in
      [`DC-FA-CLI-005.a`](../../../../spec/specification.md#dc-fa-cli-005a--konfigurations-gerüst) (`--version`,
      `--help`, Nutzungsfehler) und die Historie. So kurz wie möglich.
      **Zum Haken:** Die Beschreibung hat zwei Sätze statt einem
      ([Verifikation](../../../reviews/2026-11-30-slice-300-version-verify.md)).
- [x] **Verhalten und Test:** Die Option ist gebaut; die Tests nennen
      [`DC-FA-CLI-001`](../../../../spec/lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel) in ihrem Doc-Kommentar,
      jeder mit Rot-Beleg; `make abdeckung` ist nachgezogen.
  - Zeile exakt, stderr leer, Exit 0, mit Pfad vor der Option; die Wurzel fehlt oder trägt eine ungültige Config.
  - Vorrang gegen `--manual` und gegen `--print-config` (rot, wenn der neue Fall hinter ihnen steht).
  - Ein Nutzungsfehler bleibt Exit 2 (zweiter Pfad oder `--json --yaml`).
  - `--help` führt `-version`.
  - Ein Block in `tools/image-test.sh`: `--version` des Images ist gleich `d-check` plus Leerzeichen plus Label
    `org.opencontainers.image.version`.
  - **Zum Haken:** „Ein Nutzungsfehler bleibt Exit 2“ ist nur im engeren Sinn der Plan-Änderung in §3 abgehakt: Exit 2
    bleiben die Fehler, die schon das Lesen der Optionen erkennt. Ein unbekannter Modulname oder eine fehlende
    `--config`-Datei geben mit `--version` die Versions-Zeile und Exit 0.
- [x] **Hilfe und Handbuch:** `--help` führt die Option; die Optionen-Tabelle in `docs/user/operations.md` und
      Benutzerhandbuch §2 *Versionen und Tags* nennen sie — im Handbuch ohne Image-Tag und ohne feste Nummer.
- [x] `make gates` grün.
- [x] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — Rollenwechsel nach Schritt 8 des
      Minimal Agent Workflow (`AGENTS.md` §6), kein Self-Review (Modul 8).
- [x] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [x] Beobachtungs-Register (`../observations/`) fortgeschrieben — neues Verzeichnis `BEO-<KUERZEL>/<slug>/` oder eine weitere Datei in dessen `evidence/`; **kein Zaehler wird gesetzt**, er folgt aus den Dateien. Keine Beobachtung angefallen ist ebenfalls eine Antwort und wird in §7 notiert.
- [x] Jedes Risiko aus §6 trägt einen Ausgang (eingetreten / entfallen / weiter offen).
- [x] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen — im Repo **ohne** Wellen-Betrieb hier geprüft, im Repo **mit** Wellen von der nächsten Welle-Closure (auch für Slices ohne Wellen-Zugehörigkeit).

## 3. Plan (vor Code)

Regeln dieser Sektion: Baseline-Regelwerk `grundlagen-bootstrap.md`
§Was ist eine Sub-Area? — diese Liste liefert die **Pfad-Kandidaten** für §8,
nicht die Antwort: Pfad-Berührung ist nicht hinreichend, und eine
Aussagen-Berührung steht hier gar nicht.

Spiegel ([`MR-025`](../../../../harness/conventions.md#mr-025)): Der Implementer leitet sie vor dem Editieren per
`grep` nach `--print-mk` ab. Die Liste des Architect, auch was nicht mitzieht, steht im
[Verdikt](../../../reviews/2026-11-30-wave-99-version-option-architect-verdikt.md), Frage 4.

Wortlaut-Vorschlag für das Lastenheft: dort Frage 1. Randformen: dort Frage 2. Die Reihenfolge, wörtlich:

<!-- d-check:cite docs/reviews/2026-11-30-wave-99-version-option-architect-verdikt.md:71-75 -->

> 1. `-h`/`--help` gewinnt wie heute (der Parser bricht dort ab, M9). Dafür ist nichts zu bauen.
> 2. **Nutzungsfehler bleiben Exit 2** ohne Versions-Zeile: unbekannte Option, Option ohne Wert, zweites
>    Pfad-Argument, leeres `--config`, jede heute schon unzulässige Kombination.
> 3. Sonst gewinnt `--version`: vor `--manual`, `--print-config`, `--print-mk`, `--suggest-config`, `--trace`,
>    `--commit-msg` und dem Prüflauf. Keine Scan-Wurzel, keine Config, kein git, kein Netz; stderr bleibt leer.

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `spec/lastenheft.md` | update | Kriterium an [`DC-FA-CLI-001`](../../../../spec/lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel), Version, Historie |
| `spec/specification.md` | update | [`DC-FA-CLI-001.a`](../../../../spec/specification.md#dc-fa-cli-001a--ablauf-eines-prüflaufs), [`DC-FA-CLI-005.a`](../../../../spec/specification.md#dc-fa-cli-005a--konfigurations-gerüst), Historie |
| `internal/adapter/driving/cli/cli.go` | update | Option, erster Fall in `earlyGenerators`; Kommentare zu den repo-freien Modi |
| `internal/adapter/driving/cli/print_mk.go`, `Dockerfile` | update (Kommentar) | der eingebettete Wert hat danach zwei Leser |
| Testdatei unter `internal/adapter/driving/cli/` | neu / update | Tests nach §2 |
| `tools/image-test.sh` | update | Block `--version` gegen Label, Kopfkommentar, Schlusszeile |
| `harness/sensors/image-test.md` | update | der Sensor prüft einen Block mehr |
| `docs/user/abdeckung-tests.md`, `docs/user/abdeckung-e2e.md` | update | `make abdeckung` |
| `docs/user/benutzerhandbuch.md`, `docs/user/operations.md` | update | Nutzer-Doku |

**Zähl-Notiz (2026-11-30)** zur Reihenfolge in der Spezifikation, am Code `internal/adapter/driving/cli/cli.go` gezählt:

- Nutzungsfehler vor `--version`: 4 Ausgänge (`grep -c 'return options{}, 2, true' internal/adapter/driving/cli/cli.go`:
  Parse-Fehler samt fehlendem Wert · zweites Pfad-Argument · leeres `--config` · Kombination).
- Modi hinter `--version`: 3 im Frühzweig neben ihm (`--manual`, `--print-config`, `--print-mk`;
  `awk '/^func earlyGenerators/,/^}/' … | grep -c 'case o\.'` = 4 samt `--version`) und 3 in `Run`
  (`--suggest-config`, `--trace`, `--commit-msg`; `awk '/^func Run\(/,/^}/' … | grep -n 'if opts\.[A-Za-z]* '` nennt
  genau diese drei und die verschachtelte `--id-prefix`-Prüfung), dazu der Prüflauf.
- Gate-Index [`harness/README.md`](../../../../harness/README.md), Zeile `make image-test`: bleibt unverändert, ihre
  Kennungs-Liste führt die Sensor-Seite.

**Plan-Änderung (2026-11-30, Review-Befund F-1):** „Ein Nutzungsfehler bleibt Exit 2“ ist zu weit; mit `--version`
bleiben nur die Fehler Exit 2, die schon das Lesen der Optionen erkennt. Nur der Wortlaut ändert sich. Die Aussage
steht in `spec/lastenheft.md` (Kriterium; Version und Historie nach
[`MR-032`](../../../../harness/conventions.md#mr-032)), `spec/specification.md`
([`DC-FA-CLI-001.a`](../../../../spec/specification.md#dc-fa-cli-001a--ablauf-eines-prüflaufs),
[`DC-FA-CLI-005.a`](../../../../spec/specification.md#dc-fa-cli-005a--konfigurations-gerüst), Historie),
`docs/user/operations.md` und im Kommentar über `TestCLI001_VersionNutzungsfehler`
(`grep -rniI 'nutzungsfehler' spec docs/user internal`). DoD und das Verdikt-Zitat oben bleiben, wie sie sind.

Gezählt am Code unter `internal/adapter/driving/cli/`:

- 4 Ausgänge mit Exit 2 vor `--version` (`grep -c 'return options{}, 2, true' cli.go`): Parser, zweites Pfad-Argument,
  leeres `--config`, Kombination.
- Kombination: 7 Fälle in `comboError` und `gitComboError`
  (`awk '/^func comboError\(/,/^}/;/^func gitComboError\(/,/^}/' cli.go | grep -c 'case o\.'`), dazu 2 in
  `manualComboError` (`awk '/^func manualComboError\(/,/^}/' manual.go | grep -c 'return "--manual'`: leerer Begriff,
  anderer Modus).
- Die Arten des Parsers (unbekannte oder falsch geschriebene Option, Option ohne Wert, ungültiger Wert eines
  Schalters) stammen aus der Go-Standardbibliothek und sind am Image gemessen, nicht am Repo-Code gezählt.

Dazu kommen Testzeilen in `internal/adapter/driving/cli/cli_version_test.go` für Zusagen, die keinen eigenen Test
haben (leerer `--manual`-Begriff, `--json=ja`, falsch geschriebene Option; unbekannter Modulname und fehlende
`--config`-Datei geben die Versions-Zeile). Kein Produktcode.

**Plan-Änderung (2026-11-30, Review F-2 und Verifikation V-2, vom Auftraggeber freigegeben):** Das Kriterium
„Version (Kombination)“ in `spec/lastenheft.md` (Version und Historie) und die Zeile in `docs/user/operations.md`
nennen, dass `-h`/`--help` vorgeht. `spec/specification.md` führt das schon.

## 4. Trigger

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Trigger je Lifecycle-Übergang und WIP-Limit.

**Start** (`next` → `in-progress`): `slice-299` liegt in `done/`. Das Architect-Verdikt beantwortet: eigene
Anforderung oder Kriterium an einer bestehenden? Was gilt, wenn `--version` mit anderen Optionen zusammensteht — und
zieht dann die Liste der Modus-Optionen in
[`DC-FA-CLI-013`](../../../../spec/lastenheft.md#dc-fa-cli-013--handbuch-und-spezifikation-aus-dem-werkzeug-lesen)
mit? Beantwortet im [Verdikt](../../../reviews/2026-11-30-wave-99-version-option-architect-verdikt.md): Kriterium an
einer bestehenden Anforderung, die Liste zieht nicht mit.

**Rückführungen:**

- `in-progress` → `next`: Die Antwort zu den Kombinationen verlangt Änderungen an mehr als einer bestehenden
  Anforderung.
- `in-progress` → `open`: Das Verdikt steht aus.

## 5. Closure-Trigger

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Closure- und Lerneintrag-Regeln — zwei beobachtbare Kriterien **und** ein
Lerneintrag; ohne ihn ist der Slice nur abgelegt.

DoD vollständig (§2); Review- und Verifikations-Report liegen unter `docs/reviews/`; Closure-Notiz mit Lerneintrag.
**Vorgabe der Welle:** höchstens zwei Review-Runden, eingearbeitet werden nur HIGH und MEDIUM.

## 6. Risiken und offene Punkte

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Offene Risiken werden bei Closure aufgelöst — **jedes** Risiko bekommt genau
**einen** Ausgang, und kein Slice geht nach `done/`, während eines ohne Ausgang
dasteht.

- Eine zugesagte Randform hat keinen eigenen Test
  ([`BEO-ALL/spec-randbedingung-ohne-test`](../observations/BEO-ALL/spec-randbedingung-ohne-test/observation.md),
  zwei Belege). — **Ausgang:** *entfallen*, wenn die Verifikation zu jedem Kriterium einen Test mit Rot-Beleg findet;
  sonst *eingetreten* (dann 3×).
  **Befund bei der Closure:** *eingetreten.* Nach dem Wortlaut der Bedingung träfe *entfallen* zu: Beide Kriterien haben
  Tests mit Rot-Beleg. Das Risiko selbst ist aber eingetreten
  ([Verifikation](../../../reviews/2026-11-30-slice-300-version-verify.md), V-1). Der Vorrang vor `--trace`,
  `--suggest-config`, `--commit-msg`, `--json`, `--yaml`, `--doctor`, `--repair`, `--range` und `--staged` lässt sich
  entfernen, ohne dass `make test` rot wird; ohne eigenen Test sind auch „fehlende Quelle“, „ungültiges `--id-prefix`“
  und der Satz zu dem, was vor `--help` Exit 2 bleibt. Dazu kommt mit `631e714f` der Vorrang von `-h`/`--help`:
  Einen Test hat nur `--version --help`, nicht `--help --version`, `--version -h` und `-h --version`. Der Beleg ist
  nicht der dritte, sondern der vierte: Der Eintrag hatte seit `slice-305` schon drei. Es gibt weder Carveout noch
  Folge-Slice-Kennung, und die Closure legt keinen Slice an
  ([`BEO-ALL/eingetreten-ohne-folge-kennung`](../observations/BEO-ALL/eingetreten-ohne-folge-kennung/observation.md));
  die Tests fehlen weiter.
- Die Anforderung trifft einen globalen Ausschluss im Lastenheft §5
  ([`BEO-ALL/neue-anforderung-gegen-globalen-ausschluss-ungeprueft`](../observations/BEO-ALL/neue-anforderung-gegen-globalen-ausschluss-ungeprueft/observation.md)).
  — **Ausgang:** *entfallen*, wenn §5 gelesen ist und kein Punkt trifft; sonst *eingetreten*. Stand: §5 ist im
  [Verdikt](../../../reviews/2026-11-30-wave-99-version-option-architect-verdikt.md) (Frage 3) gelesen, kein Treffer;
  den Ausgang setzt die Closure.
  **Befund bei der Closure:** *entfallen.* §5 ist im Verdikt und in der
  [Verifikation](../../../reviews/2026-11-30-slice-300-version-verify.md) gelesen, kein Punkt trifft.
- Die Spec-Arbeit wächst über die kleinste Fassung hinaus. — **Ausgang:** *entfallen*, wenn nur das in §2 Genannte
  geändert ist; sonst *eingetreten*.
  **Befund bei der Closure:** *entfallen.* Geändert sind nur die in §2 genannten Stellen. Sie sind gewachsen: Die
  Beschreibung hat zwei Sätze statt einem, das Kriterium „Version (Kombination)“ ist länger, und das Lastenheft hat drei
  Versionen (0.116.0 bis 0.116.2) statt einer; die zwei Nachträge stehen als Plan-Änderung in §3.

## 7. Closure-Notiz

Regeln dieser Sektion: Baseline-Regelwerk `modul-06-roadmap.md`
§Das Beobachtungs-Register (vorhandene `BEO-<KUERZEL>/<slug>` **zitieren** statt neu
formulieren — sonst zählt das Register zwei Namen getrennt) ·
`grundlagen-traceability.md` §Herkunfts-Anker für Steering-Loop-Regeln (das
Feld `liegt in` steht **nur**, wenn mit diesem Slice wirklich etwas verkörpert
wurde; Feld und Zielort auf **einer** Zeile, Sektionsangabe innerhalb der
Backticks). Ging der Gegenstand an einen anderen Slice oder entfiel er, trägt
diese Sektion die Zeile `Gegenstand:` mit Kennung oder Grund und jedes Risiko
aus §6 seinen Ausgang; die Liefer-Punkte der DoD bleiben leer
(`modul-05-planning-harness.md` §Ein Slice, dessen Gegenstand ein anderer
übernimmt).

- **Geliefert:** `d-check --version` schreibt die Zeile `d-check <version>` auf stdout und endet mit Exit 0, ohne zu
  scannen (Umsetzung `235b9a27`, Nutzer-Doku `36425378`).
  [`DC-FA-CLI-001`](../../../../spec/lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel) und die Spezifikation führen
  sie, vier Tests und Block (10) in `tools/image-test.sh` halten sie. Belege:
  [Review](../../../reviews/2026-11-30-slice-300-review.md) (eine Runde, 0 HIGH, 1 MEDIUM, 1 LOW, 1 INFO) und
  [Verifikation](../../../reviews/2026-11-30-slice-300-version-verify.md) (Stand `1c0f063c`, keine DoD-Verletzung,
  `make gates` und `make image-test` Exit 0).
- **Nach Review und Verifikation:** `631e714f` hat weder Review noch Verifikation gesehen. Der Auftraggeber hat am
  2026-11-30 freigegeben, im Lastenheft-Kriterium `-h`/`--help` auszunehmen (Review F-2, Verifikation V-2). Geändert
  sind das Lastenheft (0.116.2) und die Zeile in `docs/user/operations.md`, kein Code. Bei der Closure gemessen, Stand
  `631e714f`: `make gates` Exit 0; am Image daraus geben `--help --version`, `--version --help`, `--version -h` und
  `-h --version` die Hilfe auf stderr, nichts auf stdout, Exit 0. Das ist kein Review.
- **Was hat funktioniert:** Die Plan-Änderungen standen vor den Fixes im Repo. Wo ein Test oder Block (10) eine Zusage
  hält, wurde er bei der Mutation der Verifikation aus dem erwarteten Grund rot. Nicht jede Mutation wurde rot: die zu
  V-1 blieben grün, ebenso der verfälschte `-X`-Pfad ohne gesetzte Version.
- **Was ging anders als geplant:** Das Kriterium „Version (Kombination)“ war zweimal weiter als das Verhalten. „Ein
  Nutzungsfehler bleibt Exit 2“ galt nicht für Fehler, die erst nach dem Lesen der Optionen auffallen (F-1, behoben mit
  `82e30ad6`; diesen Commit hat die Verifikation geprüft, kein Review). „Zusammen mit einem anderen Modus nur die
  Versions-Zeile“ galt nicht für `--help` (F-2, behoben mit `631e714f`). §6 und §8 nennen für
  `spec-randbedingung-ohne-test` zwei Belege; seit der Closure von `slice-305` waren es drei.
- **Steering-Loop-Eintrag:** **Neuer Sensor:** Block (10) in `tools/image-test.sh` hält die Ausgabe von `--version` im
  Image gegen das Label `org.opencontainers.image.version`. Ohne gesetzte Version sieht er einen falschen Pfad im `-X`
  des Baus nicht (`harness/sensors/image-test.md`). Er stammt aus dem Plan, nicht aus dem Steering-Loop; deshalb steht
  kein Zielort-Feld.
  **Lernsignal, mit Ursache:** Beide Fehler im Kriterium entstanden, **weil** es mit Sammelwörtern zusagte („ein
  Nutzungsfehler“, „ein anderer Modus“). Das [Verdikt](../../../reviews/2026-11-30-wave-99-version-option-architect-verdikt.md)
  nannte in seiner Antwort zu den Kombinationen die Fehlerarten einzeln und den Vorrang von `--help`; sein
  Wortlaut-Vorschlag für das Lastenheft führte beides nicht mit, und der Slice übernahm den Vorschlag. Ein
  Wortlaut-Vorschlag wird vor der Übernahme gegen die Randform-Liste desselben Verdikts gehalten: Jede Aufzählung und
  jede Ausnahme dort steht auch im Kriterium.
- **Befunde ohne Umsetzung** (V- aus der Verifikation, F- aus dem Review):

  | Befund | Was offen bleibt |
  |---|---|
  | V-1 | Zugesagte Randformen ohne eigenen Test, Liste in §6 (Risiko 1). Das Verhalten stimmt, es ist nur nicht festgehalten. |
  | V-3, Hinweis | Die Zeile `--manual` in `docs/user/operations.md` und Handbuch §4.24 sagen „ein weiterer Modus ⇒ Exit 2“; `--manual x --version` gibt Exit 0. Das Verdikt hat die zwei Stellen ausgenommen. |
  | F-3, INFO | Die Zeile `make image-test` in `harness/README.md` führt [`DC-FA-CLI-001`](../../../../spec/lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel) nicht in ihrer Kennungs-Liste (so geplant, §3). |

- **Nicht belegt:** Block (10) gegen `linux/arm64` (läuft erst in `release.yml`) und ein CI-Lauf auf diesen Commits
  (nicht gepusht).
- **Release:** keiner mit diesem Slice. **Hinweis an die Release-Prep:** `CHANGELOG.md` muss `--version` nennen. Bis
  zum nächsten Release beschreiben Handbuch und `docs/user/operations.md` auf `main` eine Option, die das empfohlene
  Image noch nicht hat.
- **Beobachtungs-Register (`../observations/`):** kein neues Verzeichnis. Je eine `evidence/slice-300.md` in
  [`BEO-ALL/spec-randbedingung-ohne-test`](../observations/BEO-ALL/spec-randbedingung-ohne-test/observation.md)
  (`offen`, über der Schwelle; V-1),
  [`BEO-ALL/eingetreten-ohne-folge-kennung`](../observations/BEO-ALL/eingetreten-ohne-folge-kennung/observation.md)
  (`offen`, über der Schwelle; Risiko 1) und
  [`BEO-ALL/grenz-aussage-ohne-ihre-bedingung`](../observations/BEO-ALL/grenz-aussage-ohne-ihre-bedingung/observation.md)
  (`verkörpert`: erneut nach der Regel; F-1, F-2).
- **Trigger:** Der Diff ändert weder `AGENTS.md` noch eine ADR noch `.github/`; `docs/plan/carveouts/` führt keinen
  offenen Carveout. Das volle Trigger-Audit macht die Closure der Welle.
- **Aufgaben für die Closure von [`wave-99`](../wave-99-v700-adoption-and-version.md):** Ausgang für
  `spec-randbedingung-ohne-test` und `eingetreten-ohne-folge-kennung`; dort entscheidet sich auch, ob die fehlenden
  Tests aus V-1 einen eigenen Vorgang bekommen. Den Hinweis an die Release-Prep in die Ergebnisnotiz übernehmen.
- **Folge-Slices:** keine neuen.
- **Risiken aus §6:** 1 *eingetreten*, 2 *entfallen*, 3 *entfallen* — Begründung je Risiko in §6.
- **Paarungen:** kein Zielort-Feld, kein genannter Folge-Slice; die drei genannten Register-Verzeichnisse bestehen und
  führen Belege. Die Welle-Closure prüft sie noch einmal.

## 8. Sub-Area-Prüfungen und Modus-Begründung

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Sub-Area-Modus-Begründung — dort die **zwei vorgelagerten
Schritte** (sie stehen in jedem Slice-Plan, unabhängig von Modus und
Slice-Typ) und die **vier Pflichtkriterien** (Konventionen-Dichte ·
Phase-Reife · Evidenz-/Diskrepanz-Risiko · Reconciliation-Aufwand), vier und
nicht mehr.

**Der Abschnitt selbst entfällt nie.** Die zwei vorgelagerten Prüfungen laufen
in **jedem** Slice-Plan — sie hängen weder am Modus noch am Slice-Typ. Bedingt
ist allein der Modus-Begründungsblock am Ende; deshalb nennt der Titel beide
Hälften.

<!-- d-check:cite .harness/baseline/v7.0.0/regelwerk/modul-05-planning-harness.md:416-417 -->

> **Sub-Area-Wahl prüfen.** Jede Sub-Area, die der Slice als berührt führt,
> muss das Inklusionskriterium erfüllen — drei Achsen, Schwelle ≥ 2

**Vorgelagert — Sub-Area-Wahl prüfen:** berührt ist nur der Default `*` (`spec/`, `internal/`, `docs/user/`, `tools/`,
`harness/`, `Dockerfile`). `tools/harness/` wird nicht berührt.

<!-- d-check:cite .harness/baseline/v7.0.0/regelwerk/modul-05-planning-harness.md:422-422 -->

> **Offene Beobachtungen sichten.** Das

**Vorgelagert — offene Beobachtungen sichten:** Register durchgegangen (Stand 2026-11-29). Treffer:
[`BEO-ALL/spec-randbedingung-ohne-test`](../observations/BEO-ALL/spec-randbedingung-ohne-test/observation.md) (offen,
2×),
[`BEO-ALL/neue-anforderung-gegen-globalen-ausschluss-ungeprueft`](../observations/BEO-ALL/neue-anforderung-gegen-globalen-ausschluss-ungeprueft/observation.md)
(offen, 1×),
[`BEO-ALL/testfall-faehrt-seine-regel-nicht`](../observations/BEO-ALL/testfall-faehrt-seine-regel-nicht/observation.md)
(verkörpert, 3×),
[`BEO-ALL/semantic-change-body-only-edges-stale`](../observations/BEO-ALL/semantic-change-body-only-edges-stale/observation.md)
(verkörpert, 22×).

**Vorgelagert — Nachtlauf-Stand lesen** ([`MR-053`](../../../../harness/conventions.md#mr-053)):
`make nightly-state` beim Beanspruchen am 2026-11-30: `upstream-drift` grün (Lauf 2026-11-29T08:12:17Z), `image-scan`
grün (Lauf 2026-11-29T11:59:29Z). Der `upstream-drift`-Lauf liegt vor dem Einbau der neuen Frische-Achsen.

**Modus-Begründungsblock:** alle berührten Sub-Areas GF.
