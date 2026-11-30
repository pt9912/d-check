# Architect-Verdikt — wave-99, `--version`, Plan gegen Entscheidungslage

**Rolle:** Architect (Modul 8), frischer Kontext, **vor** der Beanspruchung. Rolleninhaber: pt9912.
**Gegenstand:** Plan `slice-300` (`d-check --version`) in
[wave-99](../plan/planning/done/wave-99/wave-99-v700-adoption-and-version.md), Stand `721e4011`.
**Datum:** 2026-11-30.
**Geändert:** nur diese Datei. Keine ADR, kein Code, kein Lastenheft, keine Spezifikation, kein Plan. Die
Plan-Änderungen unten trägt der Planner ein.

Der Name dieser Datei nennt den Slice bewusst nicht: Sie ist kein Review und soll nicht als Review-Report zählen.

Verdikt-Kürzel (Modul 8, Konflikt-Pfad): **V1** = Entscheidung gilt, Plan hat falsch behauptet oder ausgelassen ·
**E** = Frage beantwortet, kein Konflikt.

## Gesamturteil

Der Plan trägt. **Keine ADR**, keine Frage an den Auftraggeber. `--version` wird ein **Kriterium an
[`DC-FA-CLI-001`](../../spec/lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel)**, keine neue Anforderung. Die
Liste in [`DC-FA-CLI-013`](../../spec/lastenheft.md#dc-fa-cli-013--handbuch-und-spezifikation-aus-dem-werkzeug-lesen)
bleibt unverändert. Vor der Beanspruchung sind die Änderungen unter *Plan* einzutragen.

## Messungen

2026-11-30, Image aus `make build` am Stand `721e4011` (`sha256:cd60fd39…`), je Lauf ein eigener Container mit
`--network none`. Fixtures: ein Repo mit kaputtem Link, eines mit ungültiger `.d-check.yml`, ein leeres Verzeichnis.

| Nr | Aufruf | Ergebnis heute |
|---|---|---|
| M1 | `--version` (auch `-version`, auch das publizierte `v0.93.0`) | Exit 2, `flag provided but not defined` |
| M2 | `--help`, `--print-config`, `--print-mk`, `--manual planning` an allen drei Fixtures | Exit 0; kaputte Config und leeres Verzeichnis ändern nichts. `--help` schreibt auf stderr, die anderen auf stdout |
| M3 | `--print-config`/`--print-mk`/`--manual` mit nicht vorhandenem Pfad, ohne das `/repo` des Entrypoints | Exit 0, der Pfad wird nicht gelesen |
| M4 | dieselben mit zweitem Pfad-Argument (Container: `/repo` plus eigener Pfad) | Exit 2, `höchstens ein Pfad-Argument` |
| M5 | `--print-mk` mit `--json`, `--trace`, `--suggest-config`, `--commit-msg`, `--enable gibtsnicht`, `--config nein.yml` | Exit 0, die übrigen Angaben bleiben wirkungslos |
| M6 | `--print-mk` oder `--print-config` mit `--json --yaml`, `--doctor --repair`, `--require-complete`, `--range` plus `--staged`, leerem `--config`, unbekannter Option | Exit 2, keine Ausgabe auf stdout |
| M7 | `--print-config` und `--print-mk` zusammen, beide Reihenfolgen | `--print-config` gewinnt |
| M8 | `--manual planning` mit `--print-mk` | Exit 2 (eigener Modus); mit `--enable`/`--config`: Exit 0 |
| M9 | `--help` mit `--print-mk`, `--manual`, `--json --yaml`, zwei Pfaden, unbekannter Option **danach** | Hilfe, Exit 0; steht die unbekannte Option **davor**: Exit 2 |
| M10 | `DCHECK_IMAGE` im Fragment: publiziertes Image / lokaler Bau | `:v0.93.0` / `:v0.0.0-dev` — der eingebettete Wert kommt heute an |

## Frage 1 — Eigene Anforderung oder Kriterium? — **E**

**Kriterium an `DC-FA-CLI-001` (Aufruf und Scan-Wurzel).** Dort steht schon die andere Auskunft über das Werkzeug
selbst, `--help`; die Spezifikation führt ihr Gegenstück in `DC-FA-CLI-001.a`. Ein Satz und zwei Kriterien genügen.
Eine eigene Anforderung (`DC-FA-CLI-014`) brächte Kennung, Überschrift und Abdeckungs-Zeile für eine Ausgabe-Zeile.
Auch so steht die Zusage im Lastenheft
([`AGENTS.md`](../../AGENTS.md) §5 Regel 3 und Zeile 2 des freigegebenen Schnitts).

**Akzeptiertes Negativ:** Die RTM zeigt nicht, ob gerade dieses Kriterium getestet ist, weil `DC-FA-CLI-001` schon
andere Tests hat. Das hält die Verifikation je Kriterium mit Rot-Beleg (Risiko 1 des Plans).

Vorschlag für den Wortlaut (der Slice schreibt ihn; Bump auf `0.116.0` samt Historie-Zeile):

```text
Beschreibung, angehängt:
  Mit `--version` gibt `d-check` eine Zeile `d-check <version>` auf stdout aus und endet mit Exit-Code 0, ohne das
  geprüfte Repository zu lesen. <version> ist die beim Bau eingebettete Version: bei einem Release die Nummer des
  Tags ohne führendes `v`, ohne gesetzte Version `0.0.0-dev`.

- Version: Given der Container-Aufruf mit Pfad-Argument und eine Scan-Wurzel, die fehlt oder eine ungültige
  `.d-check.yml` trägt, when `--version` läuft, then steht genau die Zeile `d-check <version>` auf stdout, Exit 0.
- Version (Kombination): Given `--version` zusammen mit einem anderen Modus (etwa `--print-config` oder `--manual`),
  when aufgerufen, then nur die Versions-Zeile; ein Nutzungsfehler bleibt Exit 2.

Out-of-Scope, ergänzt: weitere Angaben, andere Formate oder eine Kurzform von `--version`.
```

## Frage 2 — Was gilt in Kombination? — **E**

`--version` verhält sich wie `--print-mk` (M3 bis M6), steht in der Reihenfolge aber vor allen anderen Modi:

1. `-h`/`--help` gewinnt wie heute (der Parser bricht dort ab, M9). Dafür ist nichts zu bauen.
2. **Nutzungsfehler bleiben Exit 2** ohne Versions-Zeile: unbekannte Option, Option ohne Wert, zweites
   Pfad-Argument, leeres `--config`, jede heute schon unzulässige Kombination.
3. Sonst gewinnt `--version`: vor `--manual`, `--print-config`, `--print-mk`, `--suggest-config`, `--trace`,
   `--commit-msg` und dem Prüflauf. Keine Scan-Wurzel, keine Config, kein git, kein Netz; stderr bleibt leer.

| Zusammen mit | Ergebnis |
|---|---|
| Pfad-Argument (auch nicht vorhanden), `/repo` im Container, kein Mount | Versions-Zeile, Exit 0 |
| ungültiger `.d-check.yml`, `--config <fehlt>`, `--enable <unbekannt>` | Versions-Zeile, Exit 0 |
| `--json` oder `--yaml` allein | dieselbe Textzeile, Exit 0 |
| `--json --yaml`, `--require-complete` ohne `--trace`, zweitem Pfad | Exit 2 |
| `--manual <begriff>` | Versions-Zeile, Exit 0; `--manual ""` bleibt Exit 2 |

Im Code ist das ein erster Fall in `earlyGenerators`. `comboError` und `manualComboError` bleiben unverändert.

**`DC-FA-CLI-013` zieht nicht mit.** Ihre Liste zählt **Modus**-Optionen. `--version` ist eine Auskunft über das
Werkzeug wie `--help`, und `--help` gewinnt schon heute gegen `--manual`, ohne in der Liste zu stehen (M9).
`--version` in die Liste zu nehmen hieße: zweite Anforderung ändern, Code in `manualComboError`, mehr Randfälle.
Damit löst auch die Rückführung `in-progress` → `next` (mehr als eine bestehende Anforderung) nicht aus.

**Ein Satz der Spezifikation zieht mit (V1).** `DC-FA-CLI-005.a` sagt: „Trifft `--print-config` mit weiteren Optionen
oder einem Pfad-Argument zusammen, gewinnt der Kurzschluss“. Mit `--version` stimmt das nicht mehr; schon heute gilt
es nicht für `--help` und nicht für Nutzungsfehler (M4, M6, M9). Der Slice nimmt diese drei im selben Satz aus und
verweist auf `DC-FA-CLI-001.a`. Das Lastenheft zu `--print-config` sagt nichts über Kombinationen.

## Frage 3 — Braucht es eine ADR? — **E**

**Nein.** Kein Gate wird gelockert ([`AGENTS.md`](../../AGENTS.md) §3.6), kein Modul, keine neue Schicht, keine neue
Abhängigkeit. Der Wert `cli.version` und sein Weg über den Bau bestehen
([ADR-0002](../plan/adr/0002-distribution-ghcr-image.md), M10). Die Zusage trägt das Lastenheft, die Reihenfolge die
Spezifikation. Keine angenommene ADR wird berührt.

Lastenheft §5 (globale Ausschlüsse) ist gelesen: Kein Punkt trifft eine Versions-Ausgabe.

## Frage 4 — Spiegel ([`MR-025`](../../harness/conventions.md#mr-025))

| Ort | Zieht mit? |
|---|---|
| `--help` | ja, von selbst: `flags.PrintDefaults` führt jede Option |
| Kommentare in `cli.go` (Liste der repo-freien Modi, zwei Stellen), `print_mk.go` und `Dockerfile` („Quelle des Image-Refs“) | ja — der Wert hat danach zwei Leser |
| Spezifikation `DC-FA-CLI-001.a`, `DC-FA-CLI-005.a`, Historie | ja |
| `docs/user/operations.md`, Optionen-Tabelle | ja, eine Zeile; die Releasing-Anleitung verlangt sie, kein Gate prüft sie |
| `docs/user/benutzerhandbuch.md`, §2 *Versionen und Tags* | ja, ein bis zwei Sätze |
| `docs/user/abdeckung-tests.md`, `docs/user/abdeckung-e2e.md` | ja, `make abdeckung` |
| `tools/image-test.sh`, `harness/sensors/image-test.md` | ja, siehe unten |
| `DC-FA-CLI-013`, `DC-FA-CLI-013.a`, `manual.go`, Handbuch §4.24, Zeile `--manual` in `operations.md` | nein (Frage 2) |
| `d-check.mk` (`--print-mk`), `DC-FA-CLI-010` | nein, kein neues Target |
| `--print-config`, `--suggest-config` | nein, kein Config-Schlüssel |
| READMEs, `CHANGELOG.md`, Handbuch-Kopf und §11, `packaging/dockerhub/overview.md` | nein, Release-Prep |

Kein Test hält die Optionen als Liste. `registry_mirror_test.go` liest aus der Optionen-Tabelle nur die Modulnamen.

**Handbuch ohne Image-Tag und ohne Nummer.** Ein Beispiel `…:v0.93.0 --version` wäre falsch (M1), und ein höherer
Tag scheitert am Modul `versions`. Eine feste Nummer in einer Beispiel-Ausgabe veraltete ohne Gate. Also die Option
und die Form `d-check <version>` nennen, mehr nicht. **Akzeptiertes Negativ:** Bis zum Release beschreibt das
Handbuch auf `main` eine Option, die das empfohlene Image noch nicht hat; der Plan sagt das in §1.

**Ein Test am Image.** Die Unit-Tests laufen mit dem Vorgabewert. Dass beim Bau gesetzte Versionen ankommen, prüft
heute kein Test. Ohne ihn hätte der Satz „bei einem Release die Nummer des Tags“ keinen Beleg, und Risiko 1 des
Plans träte ein. Ein kleiner Block in `tools/image-test.sh`: `--version` des Images ist gleich `d-check ` plus Label
`org.opencontainers.image.version`, mit `# abdeckung: DC-FA-CLI-001`. Er läuft in `make ci` und damit vor jedem
Release-Push. Rot-Beleg: Bau mit `VERSION=9.9.9` und verfälschtem Pfad in `-X`. **Akzeptiertes Negativ:** Beim
lokalen Bau ohne `VERSION` sind beide Seiten `0.0.0-dev`; ein falscher Pfad fällt erst mit gesetzter Version auf.
Das ist kein neues Gate und kein neuer Prüfbereich, also kein ADR-Anlass.

## Plan

Vor der Beanspruchung einzutragen (alles **V1**):

1. **Bezug:** „Die neue Anforderung bekommt ihre Kennung erst beim Schreiben“ entfällt; Kriterium an
   `DC-FA-CLI-001`. `DC-FA-CLI-005` kommt dazu, `DC-FA-CLI-013` bleibt als unveränderter Bezug.
2. **Berührte Spec-Stellen**
   ([Regel 9](../../harness/rules/dokumentations-regeln/09-slice-beruehrte-spec-stellen.md)): `DC-FA-CLI-001`,
   `DC-FA-CLI-001.a`, `DC-FA-CLI-005.a`.
3. **DoD 1:** Lastenheft — Satz, zwei Kriterien, Out-of-Scope, Version und Historie an `DC-FA-CLI-001`.
   Spezifikation — Reihenfolge aus Frage 2 in `DC-FA-CLI-001.a`, Ausnahme in `DC-FA-CLI-005.a`, Historie.
4. **DoD 2:** Tests mit der Kennung `DC-FA-CLI-001` im Doc-Kommentar, je mit Rot-Beleg:
   - Zeile exakt, stderr leer, Exit 0, mit Pfad vor der Option, Wurzel fehlt oder trägt ungültige Config;
   - Vorrang gegen `--manual` und gegen `--print-config` (rot, wenn der Fall hinter ihnen steht);
   - Nutzungsfehler bleibt Exit 2 (zweiter Pfad oder `--json --yaml`);
   - `--help` führt `-version`;
   - der Block in `tools/image-test.sh`.
5. **DoD 3:** Handbuch §2 ohne Image-Tag und ohne feste Nummer.
6. **Plan-Tabelle:** dazu `tools/image-test.sh` (Block, Kopfkommentar, Schlusszeile),
   `harness/sensors/image-test.md`, `docs/user/abdeckung-e2e.md`, Kommentare in `print_mk.go` und `Dockerfile`.
7. **§6, Risiko zum globalen Ausschluss:** §5 ist hier gelesen, kein Treffer; den Ausgang setzt die Closure.
8. **§8:** berührt sind auch `tools/` und `harness/` (weiter nur Default `*`); Nachtlauf-Stand beim Beanspruchen neu
   lesen.

**In der Welle** nachzuziehen: §4, Zeile `slice-300` („neue Anforderung“ wird Kriterium an `DC-FA-CLI-001`); §5,
die Architect-Frage zu 300 ist beantwortet; §3, „die neuen Anforderungen sind keine Waisen“ meint damit nur noch
die aus `slice-304`.

## Nur benannt, nicht Teil des Slice

- Eine durchgehende Kombinations-Regel für alle Auskunfts- und Erzeuger-Modi in einem Abschnitt. Heute steht sie je
  Modus; das trägt.
- `--help` bleibt weiter als `--version` (es übergeht auch spätere Nutzungsfehler, M9). Nicht angleichen:
  Das änderte bestehendes Verhalten ohne Anlass.
