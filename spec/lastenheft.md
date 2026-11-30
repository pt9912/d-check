# Lastenheft — d-check

**Version:** 0.116.2

**Status:** Draft

> **Bewusst strenger als verlangt.** Vor `Accepted` wäre dieses Dokument frei
> änderbar — ohne Change Request, ohne Versions-Bump, ohne Historie-Zeile.
> Dieses Repo führt Bump und Historie trotzdem seit der ersten Fassung: die
> Historie ist der einzige Ort, an dem eine Anforderungs-Änderung ihren Beleg
> hinterlässt, und sie erst ab `Accepted` zu führen hieße, den Bestand bis
> dahin spurlos wachsen zu lassen. Die Spalte **Verweis** bleibt deshalb
> durchgehend `—`: solange die CR-Pflicht nicht begonnen hat, gibt es keinen
> externen Vorgang, den sie nennen könnte. Als Adaption in der
> Konventionsablage geführt — dort steht auch ihr Auflösungs-Trigger.

**Autor:** pt9912, **Datum:** 2026-06-10.

---

## 1. Zweck und Geltungsbereich

`d-check` ist ein Kommandozeilen-Tool, das Markdown-Dokumentation eines
Repositories auf kaputte Referenzen prüft: lokale Links und
Bildreferenzen, Heading-Anker, Linkpflicht für Anforderungs- und
Entscheidungs-Kennungen sowie Referenzrichtungs-Regeln zwischen
Dokumentklassen (Referenzmatrix). **Und ob ein Dokument selbst richtig
gebaut ist:** ob es die Abschnitte trägt, die seine Klasse verlangt, und ob
diese Abschnitte die zugesagten Bausteine enthalten. Beide Fragen sind
Gegenstand des Tools. Die zweite ist nicht neu — `spans` und `hostpaths`
prüfen längst den Text selbst, nicht seine Verweise —, aber sie war nie
ausgesprochen: die Module wuchsen entlang der Referenz-Frage, und was
daneben entstand, sah wie Einzelfall aus. Mit dem Modul `structure` wird sie
als eigene Frage benannt, statt weiter mitzulaufen. Es konsolidiert dreizehn funktional
überlappende Einzeltools (`check_refs.py`, `docs-check.js`,
`verify-doc-refs.sh`), die heute als Kopien in den
Schwester-Repositories des Entwicklungs-Workspace gepflegt werden.

Das Tool wird als Docker-Image über GHCR verteilt und in CI-Pipelines
sowie lokal als einzelner Prüfschritt aufgerufen. Die Funktionalität
ist in Regelmodule gegliedert, die pro Repository über
Kommandozeilen-Optionen und eine Konfigurationsdatei aktiviert werden —
ein Image, ein Update-Pfad, repo-spezifisches Verhalten per Config
statt per Code-Kopie.

## 2. Stakeholder

| Stakeholder | Rolle | Erwartung |
|---|---|---|
| Repo-Maintainer (pt9912) | Auftraggeber | Ein gepflegtes Tool statt dreizehn driftender Kopien; Fixes wirken überall |
| CI-Pipelines der Repos | Konsument | Ein Docker-Step mit deterministischen Exit-Codes und stabiler Ausgabe |
| AI-Agenten (Harness-Sensorik) | Konsument | Verlässlicher, maschinenlesbarer Doku-Sensor (z. B. als `make`-Gate eingebunden) |
| Harness-Projekte nach Kurs-Methodik | Nutznießer | Referenzmatrix- und ID-Regeln der Spec-Stratifizierung maschinell prüfbar |

## 3. Funktionale Anforderungen

> **Schema-Konvention.** Funktionale Anforderungen verwenden von Beginn
> an Bereichskürzel: `DC-FA-<BEREICH>-<NNN>`. Bereiche: `CLI`
> (Aufruf/Ausgabe), `SCAN` (Datei-Auswahl), `LINK` (Link-Modul), `ANCH`
> (Anker-Modul), `ID` (ID-Linkpflicht-Modul), `MTX`
> (Referenzmatrix-Modul), `EXT` (externe Links), `CODE`
> (Inline-Code-Pfade), `SPAN` (Markdown-Span-Artefakte), `HOST`
> (Host-Pfad-Hygiene), `DIAG` (Diagramm-Kennungen), `VER`
> (Versions-Pin-Konsistenz), `PIN` (Content-Pin/Drift), `IMM`
> (Immutabilitäts-/Core-Pin), `VCS` (git-historienbasierte
> Core-Immutabilität), `COMMITS` (Traceability-Kennung in
> Commit-Messages), `PLAN` (Planning-Lifecycle-Konsistenz), `TRK`
> (Getrackt-Status von Referenz-Zielen), `TGT` (Deklarations-Konsistenz
> Doku ↔ Build-Targets), `COV` (kuratierte Coverage-Quellen der RTM),
> `MOD` (Modalitäts-Klassifikation der Anforderungen), `REQ`
> (Anforderungsquellen der RTM), `XREF` (Kreuzverweis-Konsistenz zweier
> Traceability-Sichten), `REF` (geteiltes Referenz-Ventil `ignore-refs`,
> Ziel-Achse zu `SCAN`), `CITE` (Verbatim-Zitat-Verifikation, Modul
> `citations`), `SRC` (Upstream-Content-Drift externer Quellen, Modul
> `sources`), `STRUCT` (Struktur-Invarianten
> innerhalb eines Dokuments, Modul `structure`), `WF`
> (Workflow-Deklarations-Konsistenz, Modul `workflows`), `RVW`
> (Review-Report-Deckung, Modul `reviews`), `MENT`
> (Erwähnungs-Deckung einer Artefakt-Menge, Modul `mentions`), `FILE`
> (Zeilen-/Byte-Obergrenzen einer ganzen Datei, Modul `file`), `MET`
> (Kennzahl eines Planungsdokuments gegen Messung aus git, Modul `metrics`), `PSYNC`
> (Gleichheit eines Wertes an mehreren Stellen, Modul `pinsync`), `LLEN`
> (Zeilenlänge in Markdown-Dateien, Modul `linelength`), `CONF`
> (Konfiguration), `DIST` (Distribution).

### DC-FA-CLI-001 — Aufruf und Scan-Wurzel

**Beschreibung:** Das Tool wird als `d-check [pfad]` aufgerufen. Ohne
Argument ist die Scan-Wurzel das aktuelle Arbeitsverzeichnis; mit
Argument das angegebene Verzeichnis. Die Scan-Wurzel gilt als
Repository-Wurzel für alle Pfadauflösungen. Die Hilfe (`-h`/`--help`)
nennt eine Synopsis (`d-check [optionen] [pfad]`), beschreibt das
Pfad-Argument als Scan-Wurzel (Default: aktuelles Verzeichnis) und
verweist für das Konfigurations-Format auf
[`DC-FA-CLI-005`](#dc-fa-cli-005--konfigurations-gerüst-ausgeben)
(`--print-config`) — sie dupliziert das Format nicht.
Mit `--version` gibt `d-check` eine Zeile `d-check <version>` auf stdout aus und
endet mit Exit-Code 0, ohne das geprüfte Repository zu lesen. `<version>` ist die
beim Bau eingebettete Version: bei einem Release die Nummer des Tags ohne
führendes `v`, ohne gesetzte Version `0.0.0-dev`.

**Akzeptanzkriterien:**

- **Happy Path:** Given ein Repo ohne kaputte Referenzen, when `d-check` in der Repo-Wurzel aufgerufen wird, then Exit-Code 0 und eine Zusammenfassung „N Datei(en) geprüft, 0 Befunde".
- **Boundary:** Given ein Verzeichnis ohne Markdown-Dateien, when `d-check` aufgerufen wird, then Exit-Code 0, Zusammenfassung „0 Datei(en) geprüft", kein Fehler.
- **Negative:** Given ein nicht existierendes Verzeichnis als Argument, when `d-check /gibt/es/nicht` aufgerufen wird, then Exit-Code 2 und eine Fehlermeldung auf stderr.
- **Hilfe:** Given `d-check --help`, when aufgerufen, then Exit-Code 0 und die Nutzung auf stderr enthält die Synopsis mit `[pfad]`, die Pfad-Argument-Beschreibung, einen Verweis auf `--print-config` **und beide URLs des Benutzerhandbuchs** auf dem **Hauptzweig** (ohne Versionsangabe) — die gerenderte GitHub-Seite und die rohe `raw.githubusercontent.com`-Form.
- **Version:** Given der Container-Aufruf mit Pfad-Argument und eine Scan-Wurzel, die fehlt oder eine ungültige `.d-check.yml` trägt, when `--version` läuft, then steht genau die Zeile `d-check <version>` auf stdout, Exit-Code 0.
- **Version (Kombination):** Given `--version` zusammen mit einem anderen Modus (etwa `--print-config` oder `--manual`), when aufgerufen, then nur die Versions-Zeile; allein `-h`/`--help` geht vor. Exit-Code 2 bleiben allein die Fehler, die schon das Lesen der Optionen erkennt: unbekannte oder falsch geschriebene Option, Option ohne Wert, ungültiger Wert eines Schalters, zweites Pfad-Argument, leeres `--config`, leerer `--manual`-Begriff, unzulässige Options-Kombination. Was erst danach auffiele (etwa unbekannter Modulname oder fehlende `--config`-Datei), übergeht `--version`.

**Out-of-Scope:** Prüfung mehrerer Repos in einem Aufruf; weitere Angaben,
andere Formate oder eine Kurzform von `--version`.

---

### DC-FA-CLI-002 — Regelmodul-Auswahl

**Beschreibung:** Die Prüf-Funktionalität ist in benannte Regelmodule
gegliedert: `links`, `anchors`, `ids`, `matrix`, `external`,
`codepaths`, `spans`, `hostpaths`, `diagrams`, `versions`, `pins`,
`immutable`, `vcs`, `commits`, `planning`, `tracked`, `targets`, `citations`, `sources`, `structure`, `workflows`, `reviews`, `mentions`, `file`, `metrics`, `pinsync`, `linelength`. Ohne Konfiguration sind `links` und `anchors` aktiv. Module werden über
Kommandozeilen-Optionen (`--enable <modul>`, `--disable <modul>`)
und über die Konfigurationsdatei ([`DC-FA-CONF-001`](#dc-fa-conf-001--konfigurationsdatei))
aktiviert; Kommandozeilen-Optionen haben Vorrang vor der Konfiguration.

**Akzeptanzkriterien:**

- **Happy Path:** Given ein Repo mit einem kaputten Anker, aber korrekten Links, when `d-check --disable anchors` aufgerufen wird, then Exit-Code 0 (das Anker-Modul läuft nicht).
- **Boundary:** Given eine Konfigurationsdatei, die `ids` aktiviert, when `d-check --disable ids` aufgerufen wird, then läuft `ids` nicht (Kommandozeile schlägt Konfiguration).
- **Negative:** Given ein unbekannter Modulname, when `d-check --enable foo` aufgerufen wird, then Exit-Code 2 und eine Meldung mit der Liste gültiger Modulnamen.

**Out-of-Scope:** Dynamisches Nachladen externer Module (Plugins).

---

### DC-FA-CLI-003 — Exit-Codes

**Beschreibung:** Das Tool liefert deterministische Exit-Codes:
`0` = Prüfung gelaufen, keine Befunde; `1` = Prüfung gelaufen,
mindestens ein Befund; `2` = Nutzungs- oder Umgebungsfehler (ungültige
Option, ungültige Konfiguration, Scan-Wurzel nicht lesbar) — die
Prüfung hat dann keine verlässliche Aussage geliefert. Die Ausgabe-Modi
[`DC-FA-CLI-007`](#dc-fa-cli-007--diagnose-modus) (`--doctor`) und
[`DC-FA-CLI-008`](#dc-fa-cli-008--reparatur-patch) (`--repair`) folgen
denselben Codes; ihre Diagnose- bzw. Patch-Ausgabe erscheint auf stdout
unabhängig vom Code.

**Akzeptanzkriterien:**

- **Happy Path:** Given ein Repo ohne kaputte Referenzen, when `d-check` läuft, then Exit-Code 0.
- **Boundary:** Given genau ein Befund, when `d-check` läuft, then Exit-Code 1 (nicht 2), und der Befund wird ausgegeben.
- **Negative:** Given eine ungültige Option, when `d-check --foo` aufgerufen wird, then Exit-Code 2 und keine Prüf-Ausgabe.

**Out-of-Scope:** Differenzierte Exit-Codes pro Befund-Kategorie.

---

### DC-FA-CLI-004 — Ausgabeformate

**Beschreibung:** Befunde werden zeilenweise im Format
`<pfad>:<zeile>\t<ziel>\t<grund>` auf stdout ausgegeben (ein Befund pro
Zeile, Pfade relativ zur Scan-Wurzel); trägt der Befund eine **Erläuterung**
(das Befund-Feld `message`), folgt sie als
**vierte** tab-getrennte Spalte — ein Befund bleibt damit **eine** Zeile, und
ein Befund ohne Erläuterung ist unverändert. **Der Text der Erläuterung ist
nicht stabilitätsgarantiert** — seine Anwesenheit als viertes Feld ist es, sein
Wortlaut nicht. Zusammenfassung und Diagnose
gehen auf stderr. Mit `--json` **oder** `--yaml` erfolgt die gesamte
Ausgabe auf stdout als ein maschinenlesbares Dokument (JSON bzw. YAML) mit
mindestens den Feldern `findings` (Liste mit `file`, `line`, `target`,
`rule`, `reason` sowie `message`, wo der Befund eine Erläuterung trägt),
`summary` (`filesChecked`, `findingCount`) und
`exitCode` — **gleiche Struktur, nur Serialisierung verschieden**; stdout
enthält dann keine unstrukturierten Textzeilen. `--json` und `--yaml`
schließen sich gegenseitig aus (Nutzungsfehler, Exit-Code 2). Die
Ausgabe-Modi [`DC-FA-CLI-007`](#dc-fa-cli-007--diagnose-modus)
(`--doctor`) und [`DC-FA-CLI-008`](#dc-fa-cli-008--reparatur-patch)
(`--repair`) ersetzen das Default-stdout-Format durch eine Diagnose bzw.
einen unified diff; `--doctor` ist mit `--json` **oder** `--yaml`
**kombinierbar** — dann gibt es die Diagnose maschinenlesbar (JSON bzw.
YAML statt Prosa, siehe
[`DC-FA-CLI-007`](#dc-fa-cli-007--diagnose-modus)). `--repair` mit
`--json`/`--yaml` und `--doctor` mit `--repair` bleiben **nicht
kombinierbar** (Nutzungsfehler, Exit-Code 2 nach
[`DC-FA-CLI-003`](#dc-fa-cli-003--exit-codes)); eine JSON-/YAML-Variante
des Patches ist out of scope.

**Akzeptanzkriterien:**

- **Happy Path:** Given ein Repo mit zwei kaputten Links, when `d-check` läuft, then genau zwei Befund-Zeilen auf stdout, je mit Datei, Zeilennummer, Ziel und Grund.
- **Boundary:** Given dieselben Befunde, when `d-check --json` läuft, then ist stdout als JSON parsbar, `summary.findingCount` ist 2 und stdout enthält keine Nicht-JSON-Zeilen.
- **Negative:** Given die unbekannte Option `--format` (kein Teil des CLI), when `d-check --json --format xml` aufgerufen wird, then Exit-Code 2 (ungültige Nutzung, vgl. [`DC-FA-CLI-003`](#dc-fa-cli-003--exit-codes)).
- **YAML:** Given dieselben zwei Befunde, when `d-check --yaml` läuft, then ist stdout als YAML parsbar mit derselben Struktur wie `--json` (`summary.findingCount` ist 2, keine unstrukturierten Zeilen); `d-check --doctor --yaml` ergänzt je `findings`-Eintrag `reasonText` und `fixCandidate` (analog `--doctor --json`).
- **Vierte Spalte:** Given ein Befund mit Erläuterung (etwa `target-missing` des Moduls `links`), when `d-check` läuft, then trägt seine Zeile **vier** tab-getrennte Felder, ist **eine** Zeile, und die Felder 1–3 sind unverändert; ein Befund ohne Erläuterung bleibt dreispaltig.
- **YAML Negative:** Given die Kombination `d-check --json --yaml`, when aufgerufen, then Exit-Code 2 (sich ausschließende Formate); ebenso `d-check --repair --yaml`.

**Out-of-Scope:** Weitere Formate (SARIF, JUnit-XML) in dieser Version (YAML ist mit 0.19.0 ergänzt).

---

### DC-FA-CLI-005 — Konfigurations-Gerüst ausgeben

**Beschreibung:** Mit der Option `--print-config` gibt `d-check` ein
kommentiertes `.d-check.yml`-Startgerüst auf **stdout** aus und endet
mit Exit-Code 0 — **ohne das geprüfte Repository zu lesen oder zu
beschreiben** (kein Scan). Der Aufrufer leitet selbst um
(`d-check --print-config > .d-check.yml`); das Werkzeug schreibt
niemals selbst (read-only-Kernvertrag
[`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
Das Gerüst ist **statisch** (nicht aus Repo-Inhalt abgeleitet),
deterministisch ([`DC-QA-02`](#dc-qa-02--determinismus)) und ist
gültiges, vom eigenen Konfigurations-Parser vollständig validierendes
YAML ([`DC-FA-CONF-001`](#dc-fa-conf-001--konfigurationsdatei)); es
dokumentiert die verfügbaren Module und Optionen als Kommentare, damit
sie sichtbar sind.

**Akzeptanzkriterien:**

- **Happy Path:** Given ein beliebiger Aufruf-Kontext, when `d-check --print-config` läuft, then liegt auf stdout ein kommentiertes YAML, Exit-Code 0, und der eigene Konfigurations-Parser akzeptiert es ohne Fehler.
- **Boundary:** Given ein Repo, das bereits eine `.d-check.yml` enthält, when `d-check --print-config` läuft, then wird diese weder gelesen noch verändert und es findet kein Scan statt (gleiche Ausgabe wie ohne vorhandene Datei).
- **Negative:** Given ein read-only gemountetes Repository, when `d-check --print-config` läuft, then entsteht kein Schreibzugriff und Exit-Code 0 (Seiteneffektfreiheit wie [`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).

**Out-of-Scope:** Schreiben der Datei durch das Werkzeug selbst (immer stdout); Ableiten der Konfiguration aus dem Repo-Inhalt (eigener, späterer Modus — die Muster-Ableitung bleibt für die *Prüfung* Out-of-Scope, [`DC-FA-ID-001`](#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids)).

---

### DC-FA-CLI-006 — Konfigurations-Vorschlag aus Autoritäts-Dokumenten

**Beschreibung:** Mit `--suggest-config <quelle>[,<quelle>…]` macht
`d-check` einen **Lese**-Durchgang über das Repository und gibt ein
*vorgeschlagenes* `.d-check.yml`-Gerüst auf **stdout** aus — wie
[`DC-FA-CLI-005`](#dc-fa-cli-005--konfigurations-gerüst-ausgeben)
schreibt es niemals selbst (read-only-Kernvertrag
[`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)
bleibt; der Aufrufer leitet um). Jede `<quelle>` ist eine Datei oder ein
Verzeichnis, in dem Kennungen **definiert** sind (z. B. das Lastenheft,
die Konventionen, `adr/`). Aus den dort definierten Kennungen
(führendes Token von ATX-Headings, das der allgemeinen Kennungs-Gestalt
entspricht) wird je Quelle ein `ids`-Muster abgeleitet: ein `regex`,
der **mindestens alle** dort gefundenen Kennungen matcht
(Round-Trip-Garantie), mit `target` = der Quelle, und die Quell-Kennungen
als Kommentar (Nachvollziehbarkeit). Zusätzlich werden die
opt-in-Module vorgeschlagen, die in einem Probelauf echtes Signal
liefern, sowie ein Scan-Scope. Der Vorschlag ist **advisory** — der
Mensch prüft und verengt. Die Ableitung ist deterministisch
([`DC-QA-02`](#dc-qa-02--determinismus)) und das Gerüst dekodiert über
den eigenen Parser ([`DC-FA-CONF-001`](#dc-fa-conf-001--konfigurationsdatei)).

**Reservierte Quellen `ai-harness` / `ai-harness-init`:** Statt eines
Pfads schlagen sie ein an die adoptierte **ai-harness-course-Konvention**
angelehntes Gerüst vor — die strukturellen Konventionen, die eine reine
Quellen-Ableitung nicht erzeugen kann: die kanonischen `ids`-Muster (für
`ADR-`-, `DC-`-, `MR-`-, `slice`- und Carveout-Kennungen mit ihren
Definitions-`target`s), die `matrix`-Klassen
(Vertrag/Spezifikation/ADR/Planning) samt **Referenzrichtung** (kein
Spec-Stratum verweist abwärts auf ADRs oder Planning-Artefakte), das
**Standard-Modulset** (`links`, `anchors`, `ids`, `matrix`, `codepaths`,
`spans`, `hostpaths`) samt einem **repo-bewussten `planning`-Block** sowie einen
Scan-Scope (`spec`, `docs`, `harness`; modul-lokaler `ids`-Scope auf
`spec`+`docs/user`, `exempt-paths` für Review-Reports).

**Aufnahme ins Modulset (geschlossene Menge).** Ein Modul gehört in die Vorlage
genau dann, wenn es (K1) die adoptierte Konvention tatsächlich nutzt, (K2)
ableitungsfrei oder mit konventions-festen Werten läuft, (K3) über den Baum-Scan
statt über eine Laufzeit-Range arbeitet und (K4) hermetisch/netzlos ist. Das
trifft auf `links`/`anchors`/`ids`/`matrix`/`codepaths`/`spans`/`hostpaths` (fixe
Aktiv-Menge) und `planning` (repo-bewusster Block, aktiv bei vorhandener Roadmap)
zu. **Alle übrigen** Module bleiben inaktiv: `external` (Netz, K4), `diagrams`
(nicht ableitbare `patterns`/`defined-in`, K2), `versions`/`targets`
(repo-spezifische `pin-pattern`/`authority`, K2 — bewusst vertagt),
`pins`/`immutable` (pro-Marker, nichts zu deklarieren), `tracked` (fail-closed
ohne `.git`), `citations` (pro-Marker wie `pins`), `structure` (die Regel-Liste
ist repo-spezifisch und nicht ableitbar, K2 — jede Regel benennt ihre
Dokumentklasse selbst), `sources` (Netz, K4); `vcs`/`commits` brauchen eine Commit-Range (K3) und werden als
Makefile-Target über [`--print-mk`](#dc-fa-cli-010--makefile-fragment-ausgeben)
verteilt statt ins statische `modules` aufgenommen. Die Vorlage nennt die nicht
aktivierten Module in einem Kommentar mit Verweis auf
[`--print-config`](#dc-fa-cli-005--konfigurations-gerüst-ausgeben) (Auffindbarkeit
ohne stilles Aktivieren eines inerten Moduls).

**Zwei Modi** (Henne-Ei — der passende Modus ist nicht aus der
Repo-Existenz ableitbar, daher explizit gewählt):

- **`ai-harness-init` (Voll-Kanon):** **alle** Blöcke aktiv, ohne
  Existenzprüfung und ohne Auskommentieren — das vollständige Regelwerk
  als Zielbild für ein **leeres/frisches** Repo. Es läuft erst, wenn die
  Struktur existiert (eine deklarierte Scan-Wurzel bzw. ein `ids`-`target`,
  das fehlt, ist beim Lauf ein Nutzungsfehler —
  [`DC-FA-SCAN-001`](#dc-fa-scan-001--datei-auswahl-und-ignorier-regeln) /
  [`DC-FA-ID-001`](#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids)):
  man legt die Struktur an und wächst hinein. (Carveout ohne festes
  Target bleibt auch hier auskommentiert.)
- **`ai-harness` (repo-bewusst):** nur Blöcke, deren Pfad/Target im
  gescannten Baum existiert, sind aktiv; fehlende erscheinen
  **auskommentiert mit Hinweis** (statt stillem Weglassen). Läuft sofort
  gegen das **bestehende/teil-konforme** Repo; die Kommentare sind die
  TODO-Liste Richtung Konformität.

**Anforderungs-Präfix (`--id-prefix`).** Das Anforderungs-`ids`-Muster ist
projektspezifisch: nur sein **Präfix** (für d-check `DC`) wechselt pro Repo;
die `ADR-`/`MR-`/`slice`/Carveout-Muster sind konventions-fest. Das Präfix
ist **parametrisierbar** statt fix `DC`: `--id-prefix <PREFIX>` (z. B. `AC`)
setzt es explizit; im Modus `ai-harness` wird es ohne Angabe aus dem
Lastenheft **abgeleitet** — das eindeutige Projekt-Präfix der FA-/QA-/
RB-Kennungen (mehrere verschiedene ⇒ Nutzungsfehler, der Mensch gibt
`--id-prefix` an; die dritte Reihe `RB` — Randbedingungen — nimmt derselbe
Ableitungs-Durchlauf ins erzeugte Anforderungs-Muster auf, **nur wenn** er
mindestens eine `-RB-`-Überschrift sah — ohne sie byte-gleiche Ausgabe; die
Bedingung greift **nicht** bei explizitem `--id-prefix` oder
`ai-harness-init`, die das Lastenheft dafür nicht lesen). Ist
kein Präfix angegeben **und** keins ableitbar (insbesondere `ai-harness-init`
fürs leere Repo), wird ein **markierter Platzhalter `<PREFIX>` mit
TODO-Hinweis** emittiert — **kein** stiller `DC-`-Default (der wäre in einem
Fremd-Repo schlicht falsch).

Beide sind **read-only und advisory** (der Mensch verengt), deterministisch
([`DC-QA-02`](#dc-qa-02--determinismus)), mit echten Quellen kombinierbar
(`…,<quelle>`); der aktive Teil dekodiert über den eigenen Parser
([`DC-FA-CONF-001`](#dc-fa-conf-001--konfigurationsdatei)). Ein
Kommentar-Header nennt die zugrunde gelegte Baseline-Version.

**Akzeptanzkriterien:**

- **Happy Path:** Given eine Autoritäts-Quelle mit definierten Kennungen (Headings `ADR-0042`, `ADR-0099`), when `d-check --suggest-config docs/plan/adr/` läuft, then enthält die stdout-Ausgabe ein `ids`-Muster, dessen `regex` `ADR-0042` und `ADR-0099` matcht, mit `target: docs/plan/adr/`, Exit 0. <!-- d-check:ignore (fiktive Beispiel-IDs) -->
- **Boundary:** Given eine benannte Quelle ohne Kennungs-Headings, when `--suggest-config` läuft, then entsteht für sie kein `ids`-Muster (sondern ein Hinweis-Kommentar), kein Absturz, und das Repository wird nicht geschrieben.
- **Negative:** Given eine nicht existierende Quelle, when `d-check --suggest-config gibt/es/nicht` läuft, then Exit-Code 2 (Nutzungsfehler); ein read-only gemountetes Repository genügt (kein Schreibzugriff).
- **`ai-harness` Happy:** Given ein Repo mit `docs/plan/adr/` und `spec/lastenheft.md`, when `d-check --suggest-config ai-harness` läuft, then enthält die stdout-Ausgabe ein vom eigenen Parser akzeptiertes `.d-check.yml` mit den kanonischen `ids`-Mustern (u. a. ein `regex`, der `ADR-`-Kennungen matcht, `target: docs/plan/adr/`), den `matrix`-Klassen samt Referenzrichtungs-Regel und dem Standard-Modulset, Exit 0.
- **`ai-harness` Boundary:** Given ein Repo **ohne** `docs/plan/adr/`, when `d-check --suggest-config ai-harness` läuft, then erscheint der ADR-bezogene Block (zugehöriges `ids`-Muster und die `matrix`-Klasse für ADRs) **auskommentiert mit Hinweis** statt aktiv, `scan.roots` enthält nur existierende Pfade, und das Repository wird nicht geschrieben.
- **`ai-harness` Abgrenzung:** Given es existiert keine Datei und kein Verzeichnis namens `ai-harness`, when `d-check --suggest-config ai-harness` läuft, then wird `ai-harness` als **reservierter Modus** erkannt (nicht als fehlende Quelle → **kein** Exit-Code 2 nach der Negative-Regel oben), Exit 0; ein read-only gemountetes Repository genügt.
- **`ai-harness-init` Voll-Kanon:** Given ein Repo **ohne** `docs/plan/adr/`, when `d-check --suggest-config ai-harness-init` läuft, then sind das ADR-`ids`-Muster und die `matrix`-Klasse `adr` **aktiv** (nicht auskommentiert — im Gegensatz zu `ai-harness`), der aktive Teil dekodiert über den eigenen Parser (das Decoding prüft keine Target-Existenz), Exit 0.
- **`--id-prefix` Happy:** Given `d-check --suggest-config ai-harness-init --id-prefix AC`, when der Lauf endet, then matcht das Anforderungs-`ids`-Muster `AC-FA-…`/`AC-QA-…` und **nicht** `DC-…`, Exit 0.
- **`--id-prefix` Ableitung:** Given ein Repo, dessen `spec/lastenheft.md`-FA-/QA-Kennungen das Präfix `AC` tragen, when `d-check --suggest-config ai-harness` ohne `--id-prefix` läuft, then ist das Anforderungs-Muster auf `AC` abgeleitet, Exit 0.
- **`--id-prefix` Boundary (Platzhalter):** Given `d-check --suggest-config ai-harness-init` ohne `--id-prefix` und ohne ableitbares Präfix, when der Lauf endet, then enthält die Ausgabe den Platzhalter `<PREFIX>` mit TODO-Hinweis (kein `DC-`) und dekodiert über den eigenen Parser, Exit 0.
- **`--id-prefix` Negative (Konflikt):** Given ein `spec/lastenheft.md` mit **mehreren** verschiedenen FA-/QA-Präfixen, when `d-check --suggest-config ai-harness` ohne `--id-prefix` läuft, then Exit-Code 2 (Nutzungsfehler), kein Gerüst.
- **Randbedingungs-Reihe (`RB`) Happy:** Given ein `spec/lastenheft.md` mit einer Überschrift `### <PREFIX>-RB-01 — …` und einem Fließtext-Verweis auf `<PREFIX>-RB-07` (nicht definiert), when `d-check --suggest-config ai-harness` läuft, then enthält das erzeugte `ids`-Anforderungs-Muster `RB` (matcht `<PREFIX>-RB-01`), und der anschließende Lauf gegen das vorgeschlagene Gerüst meldet die fehlende `<PREFIX>-RB-07` als `id-unlinked`/Ziel-Fehler wie jede andere unauflösbare Anforderungs-Kennung.
- **Randbedingungs-Reihe (`RB`) Abwesend:** Given ein `spec/lastenheft.md`, das ausschließlich `-FA-`-/`-QA-`-Kennungen führt (keine `-RB-`-Überschrift), when `d-check --suggest-config ai-harness` läuft, then ist die erzeugte Ausgabe **byte-gleich** zum Stand vor dieser Erweiterung.
- **Randbedingungs-Reihe (`RB`) Mehrdeutigkeit:** Given ein `spec/lastenheft.md`, dessen `-FA-`/`-QA-`-Kennungen ein Präfix tragen und dessen einzige `-RB-`-Überschrift ein **zweites**, abweichendes Präfix trägt, when `d-check --suggest-config ai-harness` ohne `--id-prefix` läuft, then Exit-Code 2 (Nutzungsfehler, mehrere verschiedene Präfixe) — wie bei der `--id-prefix`-Negative-Regel oben, auch wenn das zweite Präfix nur über `-RB-` ins Spiel kommt.
- **`ai-harness` Auffindbarkeit:** Given `d-check --suggest-config ai-harness` (oder `ai-harness-init`), when der Lauf endet, then nennt die Ausgabe die nicht aktivierten situativen opt-in-Module (`external`, `diagrams`, `versions`, `pins`, `immutable`, `tracked`, `targets`, `structure`) in einem Kommentar mit Verweis auf `--print-config` und verweist für die Range-Module `vcs`/`commits` auf `--print-mk` (Auffindbarkeit ohne Aktivierung), Exit 0; das Repository wird nicht geschrieben.
- **`ai-harness` Modulset (`spans`/`hostpaths`):** Given ein Repo mit den Harness-Artefakten, when `d-check --suggest-config ai-harness` läuft, then enthält die `modules`-Zeile `spans` und `hostpaths` (Teil der fixen Aktiv-Menge), das Gerüst dekodiert über den eigenen Parser, Exit 0.
- **`ai-harness` `planning` repo-bewusst:** Given ein Repo **mit** `docs/plan/planning/in-progress/roadmap.md`, when `d-check --suggest-config ai-harness` läuft, then ist `planning` in `modules` **und** ein `planning`-Block mit `roadmap:` aktiv; **fehlt** die Roadmap, sind Modul und Block **auskommentiert** (repo-bewusst); im Modus `ai-harness-init` ist `planning` **aktiv** (Voll-Kanon). Exit 0.

**Out-of-Scope:** Schreiben der Datei (immer stdout); Muster-Ableitung aus beliebigem Fließtext (nur aus definierten Headings benannter Autoritäts-Quellen); Garantie eines minimalen/perfekten `regex` (Best-Guess-Generalisierung + Quell-Kennungs-Kommentar — der Mensch verengt); automatisches Ableiten von `link-policy`, `matrix`-Regeln oder `exempt-paths`. Die reservierten Quellen `ai-harness`/`ai-harness-init` sind hiervon ausgenommen — sie liefern `matrix`-Regeln, `link-policy` und `exempt-paths` aus der **bekannten Konvention** (nicht aus dem Repo abgeleitet); sie sind an **eine** adoptierte Baseline-Version gebunden (im Kommentar-Header genannt) — automatische Erkennung oder Hebung der Baseline-Version, das Anlegen der Verzeichnisstruktur (read-only) und das automatische Aktivieren der nicht qualifizierten opt-in-Module (`external`, `diagrams`, `versions`, `pins`, `immutable`, `vcs`, `commits`, `tracked`, `targets`) sind Out-of-Scope — die nicht aktivierten situativen Module nennt die Ausgabe stattdessen im Kommentar mit Verweis auf [`--print-config`](#dc-fa-cli-005--konfigurations-gerüst-ausgeben) bzw. für die Range-Module `vcs`/`commits` auf [`--print-mk`](#dc-fa-cli-010--makefile-fragment-ausgeben) (Auffindbarkeit ohne stilles Aktivieren eines inerten Moduls). Aufgenommen sind dagegen `spans`/`hostpaths` (fixe Aktiv-Menge) und der repo-bewusste `planning`-Block (Eignungs-Kriterium K1–K4, s. o.). Die Randbedingungs-Reihe (`RB`, s. u.) erweitert nur das Anforderungs-`ids`-Muster für die **Prüfung** — sie zieht **keine** Änderung an der Requirements Traceability Matrix ([`DC-FA-CLI-009`](#dc-fa-cli-009--requirements-traceability-matrix)) nach sich: ob eine Randbedingung als von der RTM erfasste Anforderung zählt, ist eine Fachfrage des Konsumenten und bleibt über dessen eigene `id-pattern`-Konfiguration lösbar.

---

### DC-FA-CLI-007 — Diagnose-Modus

**Beschreibung:** Mit der Option `--doctor` macht `d-check` einen
**Lese**-Durchgang wie eine normale Prüfung, gibt aber statt der knappen
Befund-Zeilen ([`DC-FA-CLI-004`](#dc-fa-cli-004--ausgabeformate)) eine
**erklärende, nach Datei und Regel gruppierte Diagnose** auf stdout aus:
je Befund den Grund-Code in Klartext, die **Erläuterung** des Befunds
(das Befund-Feld `message`) als eigene
`Hinweis:`-Zeile, wo sie gesetzt ist, und — wo aus dem Befund **eindeutig
ableitbar** — einen **Fix-Kandidaten** (die vorgeschlagene Änderung,
**nicht angewendet**). **Hinweis und Fix-Kandidat sind verschiedene Größen:**
jener ist **verfasst** und wird nie angewendet, dieser ist **abgeleitet** und
wird von [`DC-FA-CLI-008`](#dc-fa-cli-008--reparatur-patch) zum anwendbaren
Patch gerendert. Das Werkzeug schreibt niemals selbst
(read-only-Kernvertrag
[`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
Die Fix-Kandidaten entstehen aus derselben Mechanik, die
[`DC-FA-CLI-008`](#dc-fa-cli-008--reparatur-patch) zum anwendbaren Patch
rendert — eine Quelle, mehrere Ausgaben (Prosa, Patch, JSON). Die Diagnose ist deterministisch
([`DC-QA-02`](#dc-qa-02--determinismus)); die Exit-Codes folgen
[`DC-FA-CLI-003`](#dc-fa-cli-003--exit-codes) (die Diagnose erscheint auf
stdout unabhängig vom Code). Mit zusätzlichem `--json` wird die Diagnose
**maschinenlesbar** ausgegeben: ein JSON-Dokument wie
[`DC-FA-CLI-004`](#dc-fa-cli-004--ausgabeformate), dessen `findings` je
Eintrag zusätzlich `reasonText` (Grund-Klartext) und `fixCandidate`
(Objekt mit `original`/`replacement`/`note`, sonst `null`) tragen; die
Gruppierung nach Datei trägt das `file`-Feld (keine Prosa-Einrückung). Es
ist dieselbe Ableitung, ein drittes Rendering neben Prosa und Patch.

**Akzeptanzkriterien:**

- **Happy Path:** Given ein Repo mit aktivem Modul `ids` und einem `id-unlinked`-Befund (eine nackte Kennung, deren Definition bekannt ist), when `d-check --doctor` läuft, then enthält stdout eine Diagnose-Gruppe für die betroffene Datei mit dem Grund in Klartext und einem Fix-Kandidaten (Kennung → Link auf ihre Definition), Exit-Code 1.
- **Boundary:** Given ein Repo ohne Befunde, when `d-check --doctor` läuft, then Exit-Code 0 und eine Diagnose, die „0 Befunde" ausweist, ohne Fix-Kandidaten.
- **JSON-Variante:** Given derselbe `id-unlinked`-Befund, when `d-check --doctor --json` läuft, then ist stdout als JSON parsbar (keine Nicht-JSON-Zeilen), der betroffene `findings`-Eintrag trägt `reasonText` und ein `fixCandidate` mit `replacement`, und `exitCode` ist 1.
- **Negative:** Given die Kombination `d-check --doctor --repair`, when aufgerufen, then Exit-Code 2 (Nutzungsfehler, vgl. [`DC-FA-CLI-003`](#dc-fa-cli-003--exit-codes)) und keine Ausgabe auf stdout.

**Out-of-Scope:** Anwenden der Fix-Kandidaten (das leistet als Patch [`DC-FA-CLI-008`](#dc-fa-cli-008--reparatur-patch)); Fix-Kandidaten für Befunde ohne eindeutige Ableitung (sie werden erklärt, aber ohne Vorschlag); eine JSON-Variante des **Patches** (`--repair --json` bleibt Nutzungsfehler).

---

### DC-FA-CLI-008 — Reparatur-Patch

**Beschreibung:** Mit der Option `--repair` gibt `d-check` einen
**unified diff auf stdout** aus, der ableitbare Befunde behebt —
`git apply`-kompatibel; das Werkzeug schreibt selbst **nichts**
(read-only-Kernvertrag
[`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit);
der Aufrufer wendet an: `d-check --repair > fix.patch`, dann
`git apply fix.patch`). Es gibt **zwei Stufen**, per Schalter wählbar:
die **konservative** Stufe (Default) emittiert nur Hunks für Befunde mit
**eindeutig** ableitbarem Fix (in dieser Version insbesondere
`id-unlinked` → Link auf die bekannte Definition); die **breite** Stufe
(opt-in) schließt **Best-Guess**-Reparaturen ein (z. B. `target-missing`
→ nächstliegende Überschrift bzw. Datei), die als **review-pflichtig**
gekennzeichnet werden — die Kennzeichnung erscheint auf **stderr** (wie
Diagnose/Zusammenfassung, [`DC-FA-CLI-004`](#dc-fa-cli-004--ausgabeformate)),
damit der Patch auf stdout `git apply`-rein bleibt. Befunde ohne Fix in der
gewählten Stufe bleiben unangetastet und erscheinen unter
[`DC-FA-CLI-007`](#dc-fa-cli-007--diagnose-modus). Der Patch ist
deterministisch ([`DC-QA-02`](#dc-qa-02--determinismus)): gleicher Input
und gleiche Stufe → byte-identischer Patch; er ist gegen den
unveränderten Arbeitsbaum sauber anwendbar.

**Akzeptanzkriterien:**

- **Happy Path:** Given ein Repo mit einer nackten Kennung (`id-unlinked`, Definition bekannt), when `d-check --repair` in der konservativen Stufe läuft, then liegt auf stdout ein unified diff, der genau diese Zeile in die verlinkte Form ändert (Exit-Code 1, da der Befund im gescannten, ungepatchten Baum besteht), `git apply` nimmt ihn sauber an, und ein erneuter `d-check`-Lauf auf dem gepatchten Baum meldet den Befund nicht mehr.
- **Boundary:** Given ein Repo, dessen einzige Befunde nur best-guess-fähig sind (z. B. `target-missing` — kein eindeutiger Fix), when `d-check --repair` konservativ läuft, then ist der Patch leer (keine Hunks) und das Repository bleibt ungeschrieben; in der breiten Stufe erscheint derselbe Befund als Best-Guess-Hunk (nächstliegende Überschrift bzw. Datei), dessen review-pflichtig-Kennzeichnung auf stderr erscheint.
- **Negative:** Given einen unbekannten Wert für die Stufen-Wahl (bzw. die Kombination `d-check --repair --json`), when aufgerufen, then Exit-Code 2 (Nutzungsfehler, vgl. [`DC-FA-CLI-003`](#dc-fa-cli-003--exit-codes)) und kein Patch; ein read-only gemountetes Repository genügt (kein Schreibzugriff, [`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).

**Out-of-Scope:** In-place-Schreiben der Dateien durch das Werkzeug selbst (immer stdout-Patch; ein In-place-Modus wäre ein Bruch von [`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit) und bräuchte eigene Anforderung samt ADR); eine JSON-Variante des Patches; die Garantie, dass die breite (Best-Guess-)Stufe semantisch korrekte Ziele trifft (deshalb review-pflichtig). **Reparierbar sind nur eindeutig ableitbare Befunde:** in dieser Version `id-unlinked` (konservativ) und `target-missing` als eindeutiger Datei-Move (breit) — alle übrigen Befundarten (`anchor-missing`, `repo-escape`, `symlink`, `codepath-missing`, `matrix-inactive`, `matrix-forbidden`, `external-status`, `external-timeout`, `external-redirects`, `span-unclosed`, `span-nested-link`, `hostpath-forbidden`) liefern keinen Edit und bleiben Befund unter [`DC-FA-CLI-007`](#dc-fa-cli-007--diagnose-modus). **Move-/Rename-Erkennung über Datei-Historie:** der `target-missing`-Best-Guess matcht ausschließlich über einen im Scan-Bestand eindeutigen, gleichen Basisnamen einer Markdown-Datei — er erkennt also nur Verschiebungen, keine Umbenennungen und keine Nicht-Markdown-Ziele; eine VCS-/git-historienbasierte Erkennung ist ausgeschlossen, weil sie die Eingabe über den gescannten, read-only gemounteten Baum hinaus erweitern würde ([`DC-QA-02`](#dc-qa-02--determinismus): gleiche Eingabe ⇒ gleiche Ausgabe) und ein eigenes opt-in-Modul (analog `external`) als eigene Anforderung bräuchte.

---

### DC-FA-CLI-009 — Requirements Traceability Matrix

**Beschreibung:** Mit `--trace` macht `d-check` einen **Lese**-Durchgang
über die kanonischen Quellen und gibt eine **Requirements Traceability
Matrix** (RTM) auf **stdout** aus — read-only
([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)),
deterministisch ([`DC-QA-02`](#dc-qa-02--determinismus)), **kein Dokument
erzeugt**, immer frisch abgeleitet. Je Anforderung (Anforderungs-Kennung im
Lastenheft; Default-Gestalt `<PREFIX>-FA-*`/`-QA-*`, per
`trace.requirements.id-pattern` konfigurierbar; Definitionsformat gemäß
[`DC-FA-REQ-001`](#dc-fa-req-001--anforderungsquellen-als-headings-oder-tabellen))
zeigt die Matrix Titel, die
referenzierenden **ADRs** und **Slices** sowie eine **Lücken-Markierung**
(Anforderung ohne referenzierenden Slice **und** ohne Coverage = Waise). Ist
**mindestens eine** kuratierte Coverage-Quelle konfiguriert (opt-in
`trace.coverage`, [`DC-FA-COV-001`](#dc-fa-cov-001--kuratierte-coverage-quellen-der-rtm-tracecoverage-opt-in)),
trägt die Matrix zusätzlich eine **Coverage**-Spalte (die Quell-Labels);
**ohne** `trace.coverage` erscheint **keine** Coverage-Spalte und die RTM ist
byte-identisch zur Fassung vor dieser Erweiterung
([`DC-QA-02`](#dc-qa-02--determinismus)). Analog trägt sie bei aktivem opt-in
`trace.requirements.modality` eine **Modality**-Spalte (RFC-2119-Stufe je
Anforderung, [`DC-FA-MOD-001`](#dc-fa-mod-001--modalitäts-klassifikation-der-anforderungen-tracerequirementsmodality-opt-in));
ohne sie **keine** Modality-Spalte, byte-identisch. Default-Format ist eine
**Markdown-Tabelle**; mit `--json`/`--yaml` wird dieselbe Matrix
strukturgleich maschinenlesbar (je Anforderung ein `coverage`-Feld, das ohne
Coverage-Referenz entfällt — byte-identisch ohne aktive Quelle; format-neutraler
Reporter, [`DC-FA-CLI-004`](#dc-fa-cli-004--ausgabeformate)). **Doku-Domäne:**
Anforderungen aus `spec/lastenheft.md`, Referenzen aus `docs/plan/adr/`
und `docs/plan/planning/` (Default-Pfade; kein Code/keine Go-Toolchain).

**Konfigurierbare Quellen (opt-in `trace`-Block):** Die Konventions-
Annahmen der RTM — die Quell-Datei der Anforderungen samt ihrer
Kennungs-Gestalt und ihres Definitionsformats sowie je Referenzklasse
(ADR, Slice) das Verzeichnis, die
Dateinamen-Gestalt und das Owner-Präfix — sind über einen `trace`-Block in
`.d-check.yml` überschreibbar (`requirements.source`/`.id-pattern`;
`adrs.dir`/`.file-pattern`/`.id-prefix`;
`slices.dir`/`.file-pattern`/`.id-prefix`). **Jedes Feld ist optional; jeder
abwesende Wert fällt auf d-checks eigene Konvention zurück** — eine Config
ohne `trace`-Block (oder mit leerem Block) liefert eine **byte-identische**
RTM ([`DC-QA-02`](#dc-qa-02--determinismus)). So bildet die RTM auch
Konsumenten-Repos mit abweichender Kennungs-/Datei-Konvention **vollständig**
ab, statt nur die Familie zu treffen, die d-checks Schema zufällig teilt.
Reiht sich in die
Advisory-Modi (`--print-config`/`--suggest-config`/`--doctor`) ein; nicht
mit `--doctor`/`--repair` kombinierbar (Nutzungsfehler, Exit 2).

**Akzeptanzkriterien:**

- **Happy Path:** Given ein Repo mit einer Lastenheft-Anforderung, einer sie referenzierenden ADR und einem sie referenzierenden Slice, when `d-check --trace` läuft, then enthält die Markdown-RTM eine Zeile für die Anforderung mit der ADR- und der Slice-Kennung und Status „ok", Exit 0; ein read-only gemountetes Repository genügt.
- **Boundary:** Given ein Repo ohne `spec/lastenheft.md` (oder ohne Anforderungs-Kennungen) und **ohne explizit konfigurierte** `trace.requirements.source` bzw. Tabellenformat, when `--trace` läuft, then eine leere Matrix (0 Anforderungen), kein Absturz, Exit 0, kein Schreibzugriff.
- **Negative:** Given `d-check --trace --repair`, when aufgerufen, then Exit-Code 2 (Nutzungsfehler, [`DC-FA-CLI-003`](#dc-fa-cli-003--exit-codes)), keine RTM.
- **Konfiguriert (Fremd-Konvention):** Given ein Repo, dessen Anforderungs-Kennungen und Slice-Dateinamen einer von d-checks Default abweichenden Konvention folgen (z. B. `GG-QA-001` und `063-titel.md`), und eine `.d-check.yml` mit `trace.requirements.id-pattern` und `trace.slices.file-pattern` für diese Konvention, when `d-check --trace` läuft, then listet die RTM **alle** so definierten Anforderungen (nicht nur die zufällig zur Default-Gestalt passenden) mit ihren referenzierenden ADRs/Slices, Exit 0; ein read-only gemountetes Repository genügt.
- **Default byte-identisch:** Given **kein** `trace`-Block (oder ein leerer) in der Konfiguration und ein Repo, dessen Slice-Dateien der Ziffern-Form `slice-NNN-titel.md` folgen, when `d-check --trace` läuft, then ist die RTM byte-identisch zur Fassung vor dieser Erweiterung ([`DC-QA-02`](#dc-qa-02--determinismus)) und es wird nichts geschrieben ([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)). Ein Repo mit Slice-Dateien in Namens-Form (nächstes Kriterium) bekommt dagegen eine andere RTM: Slices, die bisher übersehen wurden, decken ihre Anforderungen.
- **Namens-Slice:** Given **kein** `trace.slices.file-pattern` und ein Slice `slice-<name>.md` (Kleinbuchstaben, Ziffern und `-`), der eine Anforderung nennt, when `d-check --trace` läuft, then gilt der Slice mit der Kennung `slice-<name>` als Beleg der Anforderung, und `--trace --require-complete` endet für sie mit Exit 0. Namens-Dateien unter einem Pfadsegment `observations` unterhalb von `trace.slices.dir` (die Belege des Beobachtungs-Registers) sind im Default keine Slices, der Ziffern-Fall gilt dort wie bisher; ein gesetztes `trace.slices.file-pattern` gilt unverändert und ohne diesen Ausschluss.
- **Negative (Config):** Given ein `trace`-Block mit einem ungültigen Regex (`id-pattern`/`file-pattern`) **oder** einer `file-pattern` ohne Capture-Gruppe, when `d-check --trace` läuft, then Exit-Code 2 (Konfigurationsfehler, [`DC-FA-CLI-003`](#dc-fa-cli-003--exit-codes)) mit erklärender Meldung, keine RTM (fail-closed).

**Out-of-Scope:** Erzeugen/Schreiben eines RTM-Dokuments (immer stdout); Code-/Test-Abdeckung (Scan von Go-Testdateien o. Ä. — verlässt die Markdown-Domäne und bräuchte eine Go-Toolchain, unvereinbar mit dem I/O-armen distroless-Design); Status-/Aktualitäts-Bewertung der referenzierenden ADRs (z. B. superseded); **Ableiten** der `trace`-Config aus dem Repo (der Block wird explizit gesetzt, nicht wie `--suggest-config` erraten); ein leerer **ADR**-Owner-Präfix (leerer Wert = Default `ADR-`; der Slice-Owner-Präfix ist per Default leer und bleibt setzbar); mehr als je eine ADR- und eine Slice-Referenzklasse; VCS-/git-historienbasierte Referenz-Erkennung (bliebe außerhalb des read-only Markdown-Baums, [`DC-QA-02`](#dc-qa-02--determinismus)).

---

### DC-FA-CLI-010 — Makefile-Fragment ausgeben

**Beschreibung:** Mit `--print-mk` gibt `d-check` ein **include-bares
Makefile-Fragment** (`d-check.mk`) auf **stdout** aus — kein Repo-Zugriff,
kein Schreiben (read-only-Kernvertrag
[`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit); wie
[`DC-FA-CLI-005`](#dc-fa-cli-005--konfigurations-gerüst-ausgeben)). Das
Fragment trägt eine überschreibbare Image-Variable
`DCHECK_IMAGE ?= ghcr.io/pt9912/d-check:v<version>` — die **eingebettete
Release-Version** des laufenden Binaries (das Binary kennt seine Version,
nicht seinen eigenen Digest; für strikte Reproduzierbarkeit überschreibt der
Konsument `DCHECK_IMAGE` mit einem `@sha256:`-Digest aus den Release-Notes,
konsistent mit der Konsum-Pin-Politik aus
[`DC-FA-DIST-001`](#dc-fa-dist-001--docker-image)) — sowie vierzehn
`##`-annotierte Targets: `doc-check` (Doku-Gate), `doc-trace` (advisory RTM,
[`DC-FA-CLI-009`](#dc-fa-cli-009--requirements-traceability-matrix)), `doc-complete`
(Vollständigkeits-Gate,
[`DC-FA-CLI-011`](#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code)),
`doc-doctor` ([`DC-FA-CLI-007`](#dc-fa-cli-007--diagnose-modus)-Diagnose),
`doc-repair` ([`DC-FA-CLI-008`](#dc-fa-cli-008--reparatur-patch)-Patch — Recipe-Echo
unterdrückt, damit stdout `git apply`-rein bleibt), `doc-immutable`
(git-Diff-Immutabilität via Modul `vcs`,
[`DC-FA-VCS-001`](#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in)
— `--enable vcs` mit auf `vcs` fokussierter `--disable`-Liste, `RANGE=base..head`
bzw. `STAGED=1`; die **verteilte** Form der git-Garantie für Konsumenten, ohne
Skript-Kopie), `doc-commits` (Commit-Message-Traceability via Modul `commits`,
[`DC-FA-COMMITS-001`](#dc-fa-commits-001--traceability-kennung-in-commit-messages-über-eine-commit-range-modul-commits-opt-in)
— `--enable commits` mit auf `commits` fokussierter `--disable`-Liste, `--range $(RANGE)`;
die **verteilte** Commit-Traceability für Konsumenten ohne Skript-Kopie, parallel zu
`doc-immutable`), `doc-planning` (Planning-Lifecycle-Konsistenz via Modul `planning`,
[`DC-FA-PLAN-001`](#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in)
— `--enable planning` mit auf `planning` fokussierter `--disable`-Liste, **hermetisch**
ohne `RANGE`/`STAGED`), `doc-tracked` (Getrackt-Status auflösbarer Referenz-Ziele
via Modul `tracked`,
[`DC-FA-TRK-001`](#dc-fa-trk-001--getrackt-status-auflösbarer-referenz-ziele-modul-tracked-opt-in)
— `--enable tracked` mit auf `tracked` fokussierter `--disable`-Liste, ohne
`RANGE`/`STAGED`; liest das `.git` im read-only-Mount), `doc-targets`
(Deklarations-Konsistenz Doku ↔ Build-Targets via Modul `targets`,
[`DC-FA-TGT-001`](#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in)
— `--enable targets` mit auf `targets` fokussierter `--disable`-Liste,
**hermetisch** ohne `RANGE`/`STAGED`), `doc-structure` (Struktur-Invarianten
**innerhalb** eines Dokuments via Modul `structure`,
[`DC-FA-STRUCT-001`](#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in)
— `--enable structure` mit auf `structure` fokussierter `--disable`-Liste,
**hermetisch** ohne `RANGE`/`STAGED`), `doc-usage` (Aufruf und Optionen von
`d-check` selbst — der Hilfe-Modus aus
[`DC-FA-CLI-001`](#dc-fa-cli-001--aufruf-und-scan-wurzel) als Target, damit der
Konsument die Oberfläche des gepinnten Image erreicht, ohne sich den
`docker run`-Aufruf selbst zusammenzusetzen; Recipe-Echo unterdrückt, und die
Hilfe erscheint — wie beim direkten Aufruf — auf **stderr**, nicht auf stdout),
`doc-manual` (Handbuch und Spezifikation des gepinnten Image lesen — die Option
`--manual` aus
[`DC-FA-CLI-013`](#dc-fa-cli-013--handbuch-und-spezifikation-aus-dem-werkzeug-lesen)
als Target; der Begriff kommt aus der Variablen `MANUAL`, ein leerer Begriff ist
wie beim direkten Aufruf Exit 2; Recipe-Echo unterdrückt, die Abschnitte stehen
auf **stdout**)
und `doc-help` (listet die
`doc-*`-Targets), jeweils `docker run --network none -v "$PWD:/repo:ro"`. Dazu die
Variablen `TRACE_FLAGS` (Flags der RTM-Targets) und `DCHECK_DIGEST` (ein
`@sha256:`-Digest, der den Tag von `DCHECK_IMAGE` sticht — strikte
Reproduzierbarkeit, ohne den vollen Ref zu überschreiben).
Konsumenten `include d-check.mk` und legen ihre eigene `.d-check.yml`
daneben — **keine Recipe-/Skript-Kopie**, der Image-Pin lebt in d-check.
Deterministisch ([`DC-QA-02`](#dc-qa-02--determinismus)): hängt nur an der
eingebetteten Version. Reiht sich in die read-only-Generatoren
(`--print-config`/`--suggest-config`) ein.

**Akzeptanzkriterien:**

- **Happy Path:** Given ein installiertes `d-check`, when `d-check --print-mk` läuft, then liegt auf stdout ein Makefile-Fragment mit `DCHECK_IMAGE ?= ghcr.io/pt9912/d-check:v…`, den Variablen `DCHECK_DIGEST` und `TRACE_FLAGS` und den `##`-annotierten Targets `doc-check`, `doc-trace`, `doc-complete`, `doc-doctor`, `doc-repair`, `doc-immutable` (mit `--enable vcs` und einer auf `vcs` fokussierten `--disable`-Liste), `doc-commits` (mit `--enable commits` und einer auf `commits` fokussierten `--disable`-Liste), `doc-planning` (mit `--enable planning` und einer auf `planning` fokussierten `--disable`-Liste, ohne Range), `doc-tracked` (mit `--enable tracked` und einer auf `tracked` fokussierten `--disable`-Liste, ohne Range), `doc-targets` (mit `--enable targets` und einer auf `targets` fokussierten `--disable`-Liste, ohne Range) und `doc-structure` (mit `--enable structure` und einer auf `structure` fokussierten `--disable`-Liste), `doc-usage` (`--help`, Recipe-Echo unterdrückt — die Hilfe erscheint auf **stderr**, Exit 0), `doc-manual` (`--manual "$(MANUAL)"`, Recipe-Echo unterdrückt, ohne `--enable`/`--disable`) und `doc-help` (jeweils `docker run … --network none … :/repo:ro`), Exit 0; kein Repo-Zugriff nötig. **Der Kopfkommentar nennt beide URLs des Benutzerhandbuchs** — das Fragment reist in ein **fremdes** Repo, und sein Kopf ist der einzige Ort, an dem die Zeiger dorthin dauerhaft mitfahren; auch sie zeigen auf den **Hauptzweig**, ohne Versionsangabe.
- **Boundary:** Given das Fragment wird per `d-check --print-mk > d-check.mk` umgeleitet und in ein Makefile `include`-t, when `make doc-check` (bzw. `doc-trace`/`doc-complete`/`doc-doctor`/`doc-repair`/`doc-immutable`/`doc-commits`/`doc-planning`/`doc-tracked`/`doc-targets`/`doc-structure`/`doc-usage`/`doc-manual`) läuft, then ruft das Target das gepinnte Image (bzw. den per `DCHECK_IMAGE`/`DCHECK_DIGEST` gesetzten Override) im passenden Modus (`doc-trace` → `--trace`, `doc-complete` → `--trace --require-complete`, `doc-doctor` → `--doctor`, `doc-repair` → `--repair` mit unterdrücktem Recipe-Echo, `doc-immutable` → `--enable vcs` + Fokus-`--disable` mit `--range $(RANGE)` bzw. `--staged`, `doc-commits` → `--enable commits` + Fokus-`--disable` mit `--range $(RANGE)`, `doc-planning` → `--enable planning` + Fokus-`--disable`, **hermetisch ohne Range**, `doc-tracked` → `--enable tracked` + Fokus-`--disable`, ohne Range, `doc-targets` → `--enable targets` + Fokus-`--disable`, **hermetisch ohne Range**, `doc-structure` → `--enable structure` + Fokus-`--disable`, **hermetisch ohne Range**, `doc-usage` → `--help` mit unterdrücktem Recipe-Echo, Ausgabe auf **stderr**, `doc-manual` → `--manual "$(MANUAL)"` mit unterdrücktem Recipe-Echo, Abschnitte auf **stdout**, ein leeres `MANUAL` endet mit Exit 2 des Werkzeugs); d-check selbst schreibt dabei nichts.
- **Negative:** Given `d-check --print-mk` mit einem unbekannten Flag, when aufgerufen, then Exit-Code 2 (Nutzungsfehler, [`DC-FA-CLI-003`](#dc-fa-cli-003--exit-codes)).

**Out-of-Scope:** Schreiben der `d-check.mk` (immer stdout); Einbetten des eigenen Image-**Digests** ins Binary (Henne-Ei — der Digest hasht das Binary selbst; der Konsument pinnt per `DCHECK_IMAGE`-Override); weitere Targets jenseits der gelisteten vierzehn (`doc-check`/`doc-trace`/`doc-complete`/`doc-doctor`/`doc-repair`/`doc-immutable`/`doc-commits`/`doc-planning`/`doc-tracked`/`doc-targets`/`doc-structure`/`doc-usage`/`doc-manual`/`doc-help` — Konsumenten komponieren weitere `gates` selbst); ein `help`-Target (Namens-Kollision mit dem Konsumenten — daher namespaced `doc-help`); Nicht-`@sha256:`-Digest-Formen in `DCHECK_DIGEST`; die Exit-Code-Semantik der RTM-Targets selbst (in [`DC-FA-CLI-011`](#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code) bzw. [`DC-FA-CLI-009`](#dc-fa-cli-009--requirements-traceability-matrix) festgelegt); Begriffe mit `"`, `$` oder Backtick in `MANUAL` (das Recipe setzt den Begriff in Anführungszeichen; solche Zeichen gehören dem Shell-Quoting von make — dafür ruft der Konsument `--manual` direkt auf); Nicht-Make-Build-Systeme.

---

### DC-FA-CLI-011 — Vollständigkeits-Prüfung als opt-in Exit-Code

**Beschreibung:** Mit `--trace --require-complete` macht `d-check` denselben
read-only RTM-Lauf wie
[`DC-FA-CLI-009`](#dc-fa-cli-009--requirements-traceability-matrix)
(Anforderung → ADRs/Slices, Waisen-Markierung; read-only
[`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit),
deterministisch [`DC-QA-02`](#dc-qa-02--determinismus), kein Dokument erzeugt),
**bindet das Ergebnis aber an den Exit-Code**: ≥1 Requirements-Waise
(Anforderung ohne referenzierenden Slice **und** — falls `trace.coverage`
konfiguriert ist — ohne Coverage-Referenz, [`DC-FA-COV-001`](#dc-fa-cov-001--kuratierte-coverage-quellen-der-rtm-tracecoverage-opt-in))
⇒ **Exit 1** (Befund-Code,
[`DC-FA-CLI-003`](#dc-fa-cli-003--exit-codes)); 0 Waisen ⇒ Exit 0. Ist zusätzlich
`trace.requirements.modality` aktiv ([`DC-FA-MOD-001`](#dc-fa-mod-001--modalitäts-klassifikation-der-anforderungen-tracerequirementsmodality-opt-in)),
gatet eine Waise **nur**, wenn ihre Modalitäts-Stufe in `require-levels` liegt
(Default `[must]`) — SOLLTE/KANN/`unknown`-Waisen bleiben advisory. Ohne
`modality` gaten wie bisher **alle** Waisen. Die RTM
erscheint unverändert auf stdout (Default Markdown, mit `--json`/`--yaml`
maschinenlesbar) — `--require-complete` ändert nur den Exit-Code, nicht die
Ausgabe. Es ist ein **Modifikator von `--trace`**: ohne `--trace` ein
Nutzungsfehler (Exit 2,
[`DC-FA-CLI-003`](#dc-fa-cli-003--exit-codes)). Der Default-`--trace` bleibt
**advisory** (Exit 0 bei Waisen,
[`DC-FA-CLI-009`](#dc-fa-cli-009--requirements-traceability-matrix)
unangetastet); die Durchsetzung ist opt-in. So binden Konsumenten die
Vollständigkeits-Invariante als Makefile-Gate (vgl. das `doc-complete`-Target
aus [`DC-FA-CLI-010`](#dc-fa-cli-010--makefile-fragment-ausgeben)), ohne die
RTM-Parsing-Logik zu kopieren.

**Akzeptanzkriterien:**

- **Happy Path:** Given ein Repo, dessen Lastenheft-Anforderungen alle von ≥1 Slice referenziert sind, when `d-check --trace --require-complete` läuft, then erscheint die RTM auf stdout und der Exit-Code ist 0; ein read-only gemountetes Repository genügt.
- **Boundary:** Given ein Repo mit genau einer Requirements-Waise (Anforderung ohne referenzierenden Slice und ohne Coverage-Referenz), when `d-check --trace --require-complete` (auch mit `--json`/`--yaml`) läuft, then ist der Exit-Code 1, die vollständige RTM erscheint auf stdout (Waise markiert), und es wird nichts geschrieben ([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
- **Coverage deckt ab:** Given ein Repo mit einer Anforderung **ohne** Slice, aber **mit** einer `trace.coverage`-Referenz, when `d-check --trace --require-complete` läuft, then ist diese Anforderung **keine** Waise; sind alle Anforderungen so abgedeckt, Exit 0.
- **Negative:** Given `d-check --require-complete` ohne `--trace`, when aufgerufen, then Exit-Code 2 (Nutzungsfehler, [`DC-FA-CLI-003`](#dc-fa-cli-003--exit-codes)), keine RTM.

**Out-of-Scope:** Ändern des Default-`--trace`-Exit-Codes (bleibt advisory Exit 0, [`DC-FA-CLI-009`](#dc-fa-cli-009--requirements-traceability-matrix)); Bewertung des Slice-**Status** (done vs. in-progress — eine von ≥1 Slice beanspruchte Anforderung zählt als abgedeckt, unabhängig vom Fortschritt); Erzwingung anderer RTM-Eigenschaften als Waisenfreiheit (Slice **oder** Coverage genügt; eine bloße ADR-Referenz ohne Slice/Coverage deckt weiterhin **nicht** ab); Schreiben eines Reports.

---

### DC-FA-CLI-012 — Konfigurations-Pfad überschreiben

**Beschreibung:** Die Option `--config <datei>` ersetzt für **diesen** Lauf die
konventionelle Konfigurations-Quelle — die `.d-check.yml` in der Scan-Wurzel
([`DC-FA-CONF-001`](#dc-fa-conf-001--konfigurationsdatei)) — durch die angegebene
Datei. Der Pfad wird relativ zur Scan-Wurzel aufgelöst und muss **innerhalb** der
Scan-Wurzel liegen; damit bleibt die Datei im read-only-Mount lesbar und der Lauf
hermetisch (dieselbe Wurzel-Constraint wie `scan.roots` und `planning.roadmap`).
Die Datei durchläuft **exakt** dieselbe strikte Validierung wie eine
konventionelle `.d-check.yml` (Syntax **und** Inhalt, jeder Fehler Exit 2). Fehlt
sie, ist das ein **Nutzungsfehler** (Exit 2,
[`DC-FA-CLI-003`](#dc-fa-cli-003--exit-codes)) — es gibt **keinen** stillen
Rückfall auf Defaults und **keinen** auf die konventionelle Datei; ein getipptes
Profil darf nicht unbemerkt zu einem anderen Prüfumfang führen. Die angegebene
Datei **ersetzt**, sie ergänzt nicht.

Der Zweck ist die saubere Trennung von **Prüf-Profilen** an unterschiedlichen
Bindepunkten desselben Repos: ein Profil für den inneren Loop und ein zweites,
enger gefasstes für einen Abschluss-Bindepunkt (Wellen-/Release-Closure) — ohne
die Modul- und Parameterwahl über die Kommandozeile nachzubauen und ohne beide
Profile in einer Datei zu vermischen. Ohne `--config` ist das Verhalten
unverändert und byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)).

**Akzeptanzkriterien:**

- **Happy Path:** Given eine gültige alternative Konfigurationsdatei innerhalb der Scan-Wurzel, when `d-check --config <datei>` läuft, then gilt ausschließlich deren Inhalt, eine vorhandene `.d-check.yml` der Scan-Wurzel wird **nicht** gelesen, und der Exit-Code folgt der Befundlage.
- **Boundary (ohne Flag):** Given **kein** `--config`, when `d-check` läuft, then unverändertes Verhalten (`.d-check.yml` aus der Scan-Wurzel) und byte-identischer Befundsatz ([`DC-QA-02`](#dc-qa-02--determinismus)).
- **Negative (fehlt):** Given einen `--config`-Pfad, der nicht existiert, when `d-check` läuft, then Exit-Code 2 mit Hinweis auf stderr — **kein** Rückfall auf Defaults oder auf die konventionelle Datei.
- **Negative (leerer Wert):** Given `--config` **mit leerem Wert** (typischer Auslöser: eine nicht expandierte Make-/CI-Variable), when `d-check` läuft, then Exit-Code 2 — ein gesetztes Flag ohne Pfad ist ein Nutzungsfehler und **kein** stiller Rückfall auf die konventionelle Datei.
- **Negative (außerhalb der Wurzel):** Given einen `--config`-Pfad außerhalb der Scan-Wurzel, when `d-check` läuft, then Exit-Code 2 — auch dann, wenn die Datei dort existiert und gültig ist.
- **Negative (Symlink-Ausbruch):** Given einen `--config`-Pfad, der über einen **Verzeichnis-Symlink** aus der Scan-Wurzel herausführt, when `d-check` läuft, then Exit-Code 2 mit Nennung des Symlinks — die Wurzel-Grenze ist nicht nur lexikalisch.
- **Negative (kein Datei-Ziel):** Given einen `--config`-Pfad, der auf ein Verzeichnis zeigt, when `d-check` läuft, then Exit-Code 2.
- **Boundary (absolut innerhalb):** Given einen **absoluten** `--config`-Pfad, der innerhalb der Scan-Wurzel liegt, when `d-check` läuft, then wird er auf die Wurzel bezogen aufgelöst und gilt.
- **Provenance:** Given eine `--config`-Datei mit einem Konfigurationsfehler, dessen Meldung die Datei benennt, when `d-check` läuft, then nennt die Meldung die **tatsächlich geladene** Datei, nicht die konventionelle.
- **Negative (ungültig):** Given eine `--config`-Datei mit ungültigem Schema, when `d-check` läuft, then Exit-Code 2 mit Zeilenangabe, wie bei einer ungültigen `.d-check.yml` ([`DC-FA-CONF-001`](#dc-fa-conf-001--konfigurationsdatei)).

**Out-of-Scope:** Zusammenführen oder Vererben mehrerer Konfigurationsdateien (die
angegebene Datei ersetzt vollständig); mehrere `--config`-Angaben in einem Lauf;
Konfigurationen außerhalb der Scan-Wurzel (der read-only-Mount ist die Grenze);
Profil-Namen oder eine Profil-Registry innerhalb einer Datei.

---

### DC-FA-CLI-013 — Handbuch und Spezifikation aus dem Werkzeug lesen

**Beschreibung:** Mit der Option `--manual <begriff>` gibt `d-check` die
Abschnitte des Benutzerhandbuchs und der Spezifikation auf **stdout** aus,
deren Überschrift den Begriff nennt, jeweils samt Unterabschnitten, und endet
mit Exit-Code 0 — **ohne Netz** und **ohne das geprüfte Repository zu lesen**.
Beide Dokumente trägt das Werkzeug selbst, byte-gleich zu den Fassungen seines
Build-Stands; eine zweite Beschreibung neben ihnen gibt es nicht. Wer nur das
Image hat und kein Netz, kann damit nachlesen, was ein Modul prüft und welche
Schlüssel es nimmt. Die Ausgabe ist deterministisch
([`DC-QA-02`](#dc-qa-02--determinismus)) und read-only
([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).

**Akzeptanzkriterien:**

- **Happy Path:** Given ein beliebiger Aufruf-Kontext ohne Netz, when `d-check --manual planning` läuft, then liegen auf stdout die Abschnitte beider Dokumente, deren Überschrift „planning" nennt (Groß-/Kleinschreibung egal), jeder mit einer Kopfzeile, die Dokument und Zeile nennt, und Exit-Code 0.
- **Boundary (ganzes Dokument):** Given den Titel eines der beiden Dokumente als Begriff, when `d-check --manual <titel>` läuft, then steht das ganze Dokument auf stdout.
- **Boundary (verschachtelt):** Given einen Begriff, den eine Überschrift und eine ihrer Unterüberschriften nennen, when der Lauf endet, then steht der Abschnitt **einmal** auf stdout.
- **Boundary (Code-Block):** Given eine Zeile, die wie eine Überschrift aussieht, in einem Fenced-Code-Block, when der Lauf endet, then ist sie weder Treffer noch Abschnittsgrenze.
- **Negative (kein Treffer):** Given einen Begriff, den keine Überschrift nennt, when `d-check --manual <begriff>` läuft, then Exit-Code 2 und ein Hinweis auf stderr, der die Titel beider Dokumente nennt.
- **Negative (leerer Begriff):** Given `--manual` mit leerem oder nur aus Weißraum bestehendem Begriff, when `d-check` startet, then Exit-Code 2.
- **Negative (Kombination):** Given `--manual` zusammen mit einer anderen Modus-Option (`--json`, `--yaml`, `--doctor`, `--repair`, `--repair-broad`, `--trace`, `--require-complete`, `--print-config`, `--print-mk`, `--suggest-config`, `--commit-msg`, `--range`, `--staged`), when `d-check` startet, then Exit-Code 2.
- **Drift:** Given einen Build, when ein ausgegebener Abschnitt ohne seine Kopfzeile mit derselben Zeilenspanne der Quelldatei desselben Stands verglichen wird, then sind beide byte-gleich, bis auf die Leerzeilen am Abschnittsende.

**Out-of-Scope:** Eine eigene, gekürzte Modul-Hilfe neben den Dokumenten (sie
wäre eine zweite Beschreibung); Volltextsuche im Abschnittstext; andere
Dokumente als Handbuch und Spezifikation; eine Ausgabe in anderen Sprachen.

---

### DC-FA-COV-001 — Kuratierte Coverage-Quellen der RTM (`trace.coverage`, opt-in)

**Beschreibung:** Die RTM
([`DC-FA-CLI-009`](#dc-fa-cli-009--requirements-traceability-matrix)) leitet
Abdeckung aus **Referenz-Scans** von ADR-/Slice-Dateien ab. Anforderungen, deren
Abdeckung in einer **kuratierten Matrix** (eine ausgelagerte
Traceability-Datei, außerhalb `adrs`/`slices`) nachgewiesen ist,
erscheinen daher als **falsche Waisen** — die Matrix ist weder
ein ADR noch ein Slice, und sie nutzt oft **Bereichs-Notation**
(`<FAM>-001..006`), die der Scanner nur als erste ID erkennt. `trace.coverage`
ist eine **dritte, opt-in Referenzklasse**: eine **Liste** benannter kuratierter
Quellen, die **range-aware** als Coverage eingelesen werden, **ohne**
`adrs`/`slices` zu berühren.

Je Quelle: **`files`** (explizite Pfad-Liste — **keine** `dir`+`file-pattern`-Ableitung,
damit ADR-/Slice-Dateien nicht als Coverage kontaminieren), **`label`** (feste
Owner-Kennung in der eigenen **Coverage**-Spalte der RTM, z. B. `Trace`), optional
**`ranges`** (bool, Default **true**), optional **`sections`** (Whitelist: nur die
genannten H2/H3-Abschnitte zählen) und **`exclude-sections`** (Blacklist: die
genannten Abschnitte zählen nicht — z. B. eine „…ohne Design-Artefakt"-Liste, die
sonst **nicht** gedeckte IDs fälschlich krediten würde). Beide Abschnitts-Mengen
nutzen dieselbe Heading-Span-Semantik wie `matrix.exclude-sections` (Abschnitt bis
zur nächsten gleich-/höherrangigen Überschrift).

Eine Anforderung gilt als von der Quelle **abgedeckt**, wenn ihre Kennung im
(abschnitts-gefilterten) Text vorkommt — **exakt** (`requirements.id-pattern`)
**oder**, bei `ranges: true`, **range-expandiert**: `<FAM>-AAA..BBB` deckt alle
IDs `AAA…BBB` **inklusive** ab, die Aufzählung `<FAM>-AAA/BBB/CCC` die genannten;
jede expandierte ID muss zum `requirements.id-pattern` passen, sonst wird sie
verworfen. Abgedeckte Anforderungen tragen das `label` der Quelle in der
Coverage-Spalte; eine Anforderung ist **Waise** nur, wenn sie **weder** Slice-
**noch** Coverage-Referenz trägt ([`DC-FA-CLI-011`](#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code)).
Read-only ([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)),
deterministisch ([`DC-QA-02`](#dc-qa-02--determinismus)). **Fail-closed** (Exit 2):
leere `files`-Liste, ein `files`-Pfad außerhalb der Repo-Wurzel (führendes `/`
oder `..`), eine **fehlende** `files`-Datei (`files` sind **explizit** benannt —
Fehlen ist Fehler, nicht Skip wie bei `adrs.dir`/`slices.dir`), leeres `label`,
ein **Sektionsname ohne Heading-Treffer** (Tippfehler-/Kurzform-Guard), oder eine
Range mit `AAA>BBB` bzw. abweichender Ziffern-Breite; eine **Komma-Kurzform**
(`<FAM>-AAA, BBB` — eine Kennung unmittelbar gefolgt von Komma und Ziffern) ist
**keine** zugesagte Notation und daher ebenfalls Exit 2: d-check kann eine
gemeinte Kurzform nicht von einer Zahl im Fließtext unterscheiden, und beides zu
raten wäre schlimmer als beides abzulehnen. Ein Komma vor einer **vollständigen**
Kennung (`<FAM>-AAA, <FAM>-BBB`) ist unberührt — das ist keine Kurzform. Ein Sektionsname ist der
**volle Heading-Klartext** (exakt wie `matrix.exclude-sections`, z. B.
`"27.1.1 Anforderungen ohne Design-Artefakt"`, nicht die Kurzform). `trace.coverage`
führt **kein** eigenes Regex (nutzt `requirements.id-pattern`). **Strikt opt-in:** ohne
`trace.coverage` ist die RTM byte-identisch (keine Coverage-Spalte, kein
`coverage`-Feld), und `adrs`/`slices`-Semantik bleibt unberührt.

**Akzeptanzkriterien:**

- **Happy Path:** Given `trace.coverage: [{files: [docs/plan/traceability.md], label: Trace}]` und eine Anforderung **ohne** Slice, deren Kennung **exakt** in `traceability.md` steht, when `d-check --trace` läuft, then trägt ihre RTM-Zeile das Label `Trace` in der Coverage-Spalte und ist **keine** Waise, Exit 0; ein read-only gemountetes Repository genügt.
- **Range:** Given `ranges: true` und die Zeile `GG-QA-001..006` in der Quelle (bei `requirements.id-pattern` `GG-…-\d{3}`), when `d-check --trace` läuft, then sind **alle sechs** `GG-QA-001`…`GG-QA-006` als von `Trace` abgedeckt markiert (nicht nur `001`).
- **Sektionen (Blacklist):** Given eine Quelle mit `exclude-sections: ["27.1.1 Anforderungen ohne Design-Artefakt"]`, deren §27.1.1 sonst nicht gedeckte IDs listet, when `d-check --trace` läuft, then werden die **nur** in §27.1.1 genannten IDs **nicht** als Coverage gewertet.
- **Keine ADR-Kontamination:** Given `trace.coverage` mit `files`, when `d-check --trace` läuft, then werden ADR-/Slice-Dateien **nicht** als Coverage gezählt (nur die gelisteten `files`), und die Coverage-Labels stehen in ihrer **eigenen** Spalte (keine Kollision mit Slice-Namen).
- **Negative (Config/Range):** Given eine fehlende `files`-Datei **oder** eine ungültige Range `GG-RT-009..003` (`AAA>BBB`), when `d-check --trace` läuft, then Exit-Code 2 (Konfigurationsfehler, [`DC-FA-CLI-003`](#dc-fa-cli-003--exit-codes)) mit erklärender Meldung.
- **Negative (Komma-Kurzform):** Given eine Zelle `GG-SCN-001, 007`, when
  `d-check --trace` mit `ranges: true` läuft, then Exit 2 mit erklärender Meldung
  (Verweis auf die zugesagten Notationen `/` und `..`) — **nicht** ein stiller
  Drop von `007` und **nicht** eine geratene Expansion.
- **Boundary (Komma vor voller Kennung):** Given eine Zelle
  `GG-AR-COMP-CORE, GG-AR-COMP-DOMAIN`, when der Lauf läuft, then werden **beide**
  Kennungen gelesen, kein Fehler — die Kurzform-Regel greift nur bei Komma **plus
  Ziffern**.
- **Modul-aus:** Given **kein** `trace.coverage`, when `d-check --trace` läuft, then ist die RTM byte-identisch zur Fassung vor dieser Anforderung ([`DC-QA-02`](#dc-qa-02--determinismus)) — keine Coverage-Spalte, kein `coverage`-Feld — und es wird nichts geschrieben ([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).

**Out-of-Scope:** Parsen **semantischer Design-Mappings** (z. B. `GG-AR-*`-Architektur-Kennungen) — Coverage ist reine **ID-Präsenz** in der Quelle; ein **Erfüllungs-/Status-Urteil** (Coverage ≠ „erfüllt", nur „in kuratierter Quelle referenziert"; kein `✓`); **Auto-Generierung** oder Schreiben der Coverage-Datei; `dir`+`file-pattern`-Ableitung für Coverage-Quellen (bewusst nur explizite `files`, gegen ADR-Kontamination); range-/enum-Erkennung außerhalb `trace.coverage` (eine spätere `commits`/`ids`-Range wäre eigener CR); fam-qualifizierte Range-Enden (`<FAM>-AAA..<FAM>-BBB` — nur die Kurzform `..BBB`).

---

### DC-FA-MOD-001 — Modalitäts-Klassifikation der Anforderungen (`trace.requirements.modality`, opt-in)

**Beschreibung:** Anforderungen tragen eine **Modalität** (RFC-2119-Stufe:
MUSS/SOLLTE/KANN bzw. MUST/SHOULD/MAY) im Anforderungs-**Text**. Die RTM
([`DC-FA-CLI-009`](#dc-fa-cli-009--requirements-traceability-matrix)) liest heute
nur die Heading-Kennung und behandelt jede Anforderung gleich — eine reine
**KANN**-Anforderung ohne Slice/Coverage erscheint wie eine unabgedeckte
**MUSS**-Pflicht. Bei explizit aktiviertem opt-in `trace.requirements.modality`
klassifiziert d-check jede Anforderung anhand von **Modal-Verb-Schlüsselwörtern**
im Body und macht die Stufe in einer eigenen **Modality**-Spalte sichtbar; die
Vollständigkeits-Prüfung ([`DC-FA-CLI-011`](#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code))
kann so **nur auf verpflichtende Stufen** brechen.

Die Schlüsselwörter sind **konfigurierbar mit Built-in-Defaults**:
`modality.levels` bildet Stufen-Namen → Schlüsselwort-Liste ab (Default eine
DE+EN-RFC-2119-Menge — `must`/`should`/`may`); `modality.require-levels` nennt die
Stufen, die `--require-complete` gaten (Default `[must]`). Klassifiziert wird über
den Schlüsselwort-Treffer an der **frühesten Position** im Body-Abschnitt der
Anforderung (Überschrift bis zur nächsten gleich-/höherrangigen); mehrere Phrasen
an **derselben** Position: **längster** Treffer zuerst (damit `DARF NICHT` vor
`DARF`, und `MUSS NICHT` [may] nicht als `MUSS` [must] verschluckt wird),
Schlüsselwörter case-insensitiv und wortgrenzen-genau (`MUSS` matcht nicht
`musste`). Der Body wird vor dem Matching **normalisiert** (Markdown-Emphasis
entfernt, Whitespace-/Umbruch-Folgen zu einem Leerzeichen) — sonst matchte eine
umbrochene/emphasierte Phrase `**MUSS** NICHT`/`MUSS\nNICHT` nicht und fiele still
auf `MUSS` zurück. Eine Anforderung **ohne** Treffer erhält die Stufe
**`unknown`** (in der Spalte sichtbar); ob `unknown` gatet, entscheidet
`require-levels` (Default: nicht — `unknown` ∉ `[must]`).

**Waise-Interaktion:** `--require-complete` bricht (Exit 1) nur bei Waisen
(¬slice ∧ ¬coverage), **deren Stufe in `require-levels` liegt** (die stderr-Zeile
nennt die gatende von der Gesamt-Waisenzahl). Ist `trace.requirements.modality`
**nicht** gesetzt, gaten wie bisher **alle** Waisen (byte-identisch); **aktiv** ist
`modality` schon bei bloßer **Schlüssel-Präsenz** (`modality: {}` ⇒ Defaults + Spalte).
Read-only ([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)),
deterministisch ([`DC-QA-02`](#dc-qa-02--determinismus)). **Fail-closed** (Exit 2):
leerer Stufen-Name/leeres Schlüsselwort; der **reservierte** Stufen-Name
`unknown` in `levels`; **dasselbe Keyword in mehr als einer Stufe** (sonst
nondeterministisch); ein `require-levels`-Eintrag, der weder deklarierter
Stufen-Name noch `unknown` ist. **Strikt opt-in:** ohne `modality` keine
Modality-Spalte, kein `modality`-Feld, `--require-complete`-Semantik unverändert
— byte-identisch.

**Akzeptanzkriterien:**

- **Happy Path:** Given `trace.requirements.modality: {}` (Defaults) und eine Anforderung, deren Body `… MUSS …` enthält, when `d-check --trace` läuft, then trägt ihre RTM-Zeile die Modality `must`, Exit 0; ein read-only gemountetes Repository genügt.
- **Gate nach Stufe:** Given eine **KANN**-Anforderung ohne Slice/Coverage und `require-levels: [must]` (Default), when `d-check --trace --require-complete` läuft, then ist sie **keine** gatende Waise (Exit 0, sofern keine MUSS-Waise); dieselbe Anforderung mit `require-levels: [must, may]` ⇒ Exit 1.
- **Längster Treffer / Negation:** Given ein Body mit `… MUSS NICHT …` (Default-`may` enthält `MUSS NICHT`) und ein zweiter mit `… DARF NICHT …` (Default-`must`), when `d-check --trace` läuft, then wird der erste als `may` (nicht `must`) und der zweite als `must` klassifiziert — auch wenn die Phrase **zeilenumbrochen** (`MUSS\nNICHT`) oder **emphasiert** (`**MUSS** NICHT`) ist (Body-Normalisierung).
- **Unknown:** Given eine Anforderung ohne Modal-Verb (z. B. ein deklaratives Nicht-Ziel), when `d-check --trace` läuft, then Modality `unknown`; sie gatet nur, wenn `require-levels` `unknown` enthält.
- **Negative (Config):** Given eine ungültige `modality`-Config — ein `require-levels`-Eintrag, der weder deklarierte Stufe noch `unknown` ist; **oder** ein leerer Stufen-Name/leeres Keyword; **oder** der reservierte Stufen-Name `unknown` in `levels`; **oder** dasselbe Keyword in zwei Stufen — when `d-check --trace` läuft, then Exit-Code 2 (Konfigurationsfehler, [`DC-FA-CLI-003`](#dc-fa-cli-003--exit-codes)).
- **Modul-aus:** Given **kein** `trace.requirements.modality`, when `d-check --trace [--require-complete]` läuft, then keine Modality-Spalte, kein Feld, alle Waisen gaten wie bisher — byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)), nichts geschrieben ([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).

**Out-of-Scope:** Semantische Sprach-Analyse jenseits der Schlüsselwort-Präsenz (keine NLP; „der Satz **verweist** auf eine MUSS-Regel" wird nicht erkannt); Modalität aus dem Heading-Titel statt dem Body; mehrere Modalitäten je Anforderung (genau **eine** Stufe = erster Treffer); automatische Sprach-Erkennung der Defaults (die Default-Menge ist DE+EN-fix, sonst konfiguriert der Mensch); Ableitung von `require-levels` (explizit gesetzt); Bewertung, **ob** die Modalität semantisch korrekt vergeben ist (nur Klassifikation, kein Urteil).

---

### DC-FA-REQ-001 — Anforderungsquellen als Headings oder Tabellen

**Beschreibung:** Die Requirements Traceability Matrix
([`DC-FA-CLI-009`](#dc-fa-cli-009--requirements-traceability-matrix)) liest
Anforderungsdefinitionen standardmäßig aus ATX-Überschriften: Die Kennung muss
als erstes vollständiges Heading-Token auf
`trace.requirements.id-pattern` passen; der nachfolgende Abschnitt liefert
Titel und Body. Zusätzlich kann `trace.requirements.format: table` ein
tabellenbasiertes Lastenheft nativ einlesen. Der zugehörige `table`-Block
benennt die Spalten über ihre Header statt über instabile Positionen:
`id-column` (Kennung), genau eine von `text-column` (ein Text-Header) oder
`text-columns` (explizite alternative Text-Header, von denen jeder mindestens
einmal in der Quelle vorkommen muss) sowie
optional `modality-column` (Modalitätsquelle). d-check scannt Markdown-
Pipe-Tabellen der konfigurierten Quelldatei; eine Datenzeile definiert genau
dann eine Anforderung, wenn ihre ID-Zelle als Ganzes auf `id-pattern` passt.

Ist `trace.requirements.modality` aktiv
([`DC-FA-MOD-001`](#dc-fa-mod-001--modalitäts-klassifikation-der-anforderungen-tracerequirementsmodality-opt-in)),
klassifiziert d-check im Tabellenformat bei gesetzter `modality-column`
**ausschließlich deren Zelleninhalt** mit denselben konfigurierten Keywords;
ohne `modality-column` dient der Inhalt der jeweils gebundenen Textspalte als Body. Damit ist
etwa `Kennung | Prioritaet | Anforderung` durch `id-column: Kennung`,
`modality-column: Prioritaet` und `text-column: Anforderung` abbildbar. Die
Heading- und Tabellenform liefern danach dasselbe RTM-Modell; Referenzscan,
Coverage, Waisenstatus und Ausgabeformate bleiben identisch.

Die Quellenwahl ist **fail-closed**: Ist `trace.requirements.source`
mit einem **nichtleeren** Wert explizit konfiguriert oder `format: table`
aktiviert und werden **null**
Anforderungen erkannt, endet `--trace` ebenso wie
`--trace --require-complete` mit Exit 2 und einer erklärenden Meldung statt
einer irreführend grünen leeren RTM. Ebenso sind ein unbekanntes `format`, ein
fehlender `table`-Block, leere Spaltennamen, ein in keiner Tabelle vorhandener
oder dort doppelt vorkommender konfigurierter Header sowie standardmäßig eine
doppelte erkannte Anforderungs-ID im Tabellenmodus oder bei nichtleer expliziter
Quelle Konfigurations-/Quelldatenfehler (Exit 2). Für historische
Mehrfachdefinitionen wählt `table.duplicate-ids` explizit `first` oder `last`;
Default `error` bleibt fail-closed. `source: ""` gilt wie bisher als
abwesend und fällt auf den Default zurück. Ohne `trace`-Block bleibt
`format: headings` der Default; eine fehlende Default-Quelle bzw. null
Heading-Treffer liefert aus Kompatibilitätsgründen weiterhin die leere RTM
mit Exit 0 ([`DC-QA-02`](#dc-qa-02--determinismus)). Beide Formate sind
read-only ([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).

**Mehrere Anforderungsquellen.** `trace.requirements` darf statt eines Objekts
eine **nichtleere Liste** solcher Objekte sein. Jeder Eintrag trägt dieselben
Felder (`source`, `id-pattern`, `format`, bei `table` die `table.*`-Felder,
`modality`) mit unveränderter Bedeutung und denselben Fehlerbildern; dieselbe
`source` darf in mehreren Einträgen stehen, so dass eine Datei Anforderungen in
Überschriften **und** in einer Tabelle führen kann. Die RTM führt die
**Vereinigung** aller Einträge: in der Reihenfolge der Liste, innerhalb eines
Eintrags in der bisherigen; die Summenzeile zählt über alle Einträge.
`modality` gilt **je Eintrag** und wird nicht vererbt; `--require-complete`
wertet die Vereinigung aus, jede Anforderung nach der Modalität ihres Eintrags.

Die Fail-closed-Regeln gelten **je Eintrag**, und die Meldung nennt dessen
Index (null erkannte Anforderungen bei nichtleer expliziter `source` oder
`format: table`, fehlende Quelle, Schema- und Header-Fehler). Erkennen zwei
Einträge **dieselbe Kennung**, ist das ein Konfigurationsfehler (Exit 2) mit
Kennung und beiden Einträgen in der Meldung; eine Politik `first`/`last` über
Einträge hinweg gibt es nicht — `table.duplicate-ids` wirkt weiter nur
innerhalb einer Tabelle. Eine leere Liste ist ein Konfigurationsfehler
(Exit 2). Die Objekt-Form und ein fehlender `trace`-Block bleiben gültig und
liefern byte-identische Ausgabe ([`DC-QA-02`](#dc-qa-02--determinismus)).

**Akzeptanzkriterien:**

- **Happy Path:** Given eine explizit konfigurierte Tabellenquelle mit `Kennung | Prioritaet | Anforderung` sowie `Kennung | Prioritaet | Akzeptanzkriterium`, `format: table`, `text-columns: [Anforderung, Akzeptanzkriterium]`, 372 passende Datenzeilen und 371 eindeutige IDs (eine historische Hochstufung doppelt), when `duplicate-ids: last` gesetzt ist und `d-check --trace` läuft, then enthält die RTM genau 371 Anforderungen; die spätere Definition gewinnt, Referenzen/Waisen werden wie bei Heading-Definitionen berechnet, Exit 0.
- **Boundary (Modalität):** Given eine Tabellenzeile `F-1 | Muss | Das Repository muss …`, eine konfigurierte `modality-column: Prioritaet` und aktive Default-`modality`, when `d-check --trace` läuft, then ist die Anforderung als `must` klassifiziert; der Text der Anforderung beeinflusst diese Klassifikation nicht. Ohne `modality-column` wird stattdessen `text-column` klassifiziert.
- **Negative (Nullmenge):** Given eine mit einem **nichtleeren** Wert explizit konfigurierte `trace.requirements.source`, deren Format oder Inhalte keine einzige Definition gemäß der gewählten Grammatik und `id-pattern` ergeben, when `d-check --trace [--require-complete]` läuft, then Exit 2 mit Quelle, Format und Hinweis auf null erkannte Anforderungen; keine grüne leere RTM. `source: ""` gilt wie Abwesenheit und behält die Default-Semantik.
- **Negative (Schema):** Given `format: table` ohne genau eine der Alternativen `text-column`/`text-columns`, mit einem fehlenden/leer benannten oder in der Quelle nicht vorhandenen Rollen-Header beziehungsweise mit unbekanntem `duplicate-ids`, when `d-check --trace` läuft, then Exit 2 mit dem betroffenen Feld oder Spaltennamen.
- **Default byte-identisch:** Given kein `trace`-Block oder `trace.requirements.source: ""`, when `d-check --trace [--require-complete]` auf demselben Repo läuft, then bleiben Heading-Erkennung, Deduplizierung, Ausgabe und Exit-Code byte-identisch zur Fassung vor dieser Anforderung; insbesondere bleibt die unkonfigurierte Nullmenge Exit 0 ([`DC-QA-02`](#dc-qa-02--determinismus)).
- **Happy Path (Liste):** Given eine Quelldatei mit 21 Überschriften-Anforderungen und 6 Tabellenzeilen und eine Liste aus zwei Einträgen (`format: headings`, `format: table`) mit je eigenem `id-pattern`, when `d-check --trace` läuft, then Exit 0; die 21 Überschriften-Anforderungen stehen vor den 6 Tabellen-Anforderungen, die Summenzeile zählt 27.
- **Negative (doppelte Kennung):** Given dieselbe Liste, beide Einträge mit einem `id-pattern`, das auch die Kennung des anderen trifft, und eine Kennung, die als Überschrift und als Tabellenzeile steht, when `d-check --trace` läuft, then Exit 2 mit Kennung und beiden Einträgen.
- **Negative (Eintrag):** Given dieselbe Liste, ein Eintrag mit einem Header, der in der Quelle nicht vorkommt, bzw. ein Eintrag ohne Treffer, when `d-check --trace` läuft, then Exit 2 mit dem Index des Eintrags, nicht stillschweigend die Vereinigung der übrigen.
- **Negative (leere Liste):** Given `trace.requirements: []`, when `d-check --trace` läuft, then Exit 2.
- **Boundary (Vollständigkeit):** Given dieselbe Liste und `--trace --require-complete`, when eine der Anforderungen ohne Slice- und ohne Coverage-Referenz ist, then Exit 1; sind alle belegt, Exit 0.
- **Objekt-Form byte-identisch:** Given die Objekt-Form von `trace.requirements`, when `d-check --trace [--require-complete]` läuft, then ist die Ausgabe byte-identisch zur Fassung vor der Listen-Form.

**Out-of-Scope:** HTML-Tabellen; Tabellen ohne Markdown-Header-/Trennzeile;
zusammengeführte Zellen, mehrzeilige Tabellenzeilen oder Block-Markdown in
einer Zelle; automatische Spalten-Ableitung über Synonyme oder Positionen;
eine Auflösungs-Politik für doppelte Kennungen **über Einträge hinweg**
(`first`/`last` — Exit 2; innerhalb einer Tabelle bleibt `table.duplicate-ids`);
Vererbung von `modality` zwischen Einträgen; semantische Bewertung
des Anforderungstextes jenseits der bestehenden Keyword-Klassifikation.

---

### DC-FA-XREF-001 — Kreuzverweis-Konsistenz zweier Traceability-Sichten (`trace.cross-consistency`, opt-in)

**Beschreibung:** Anforderung→Design wird in zwei Sichten geführt: **Rückwärts-
Kanten**, die — dort authort, wo das Design lebt — je Design-Artefakt aufwärts die
umgesetzten Anforderungen nennen (**Quelle der Wahrheit**, driftarm), und einer
**Vorwärts-Sicht** (die RTM-Tabelle nennt je Anforderung die Design-Artefaktmenge),
die als kuratierter Spiegel driftet. Mit einem opt-in `trace.cross-consistency`-
Block macht [`DC-FA-CLI-009`](#dc-fa-cli-009--requirements-traceability-matrix)
zusätzlich zum RTM-Lauf einen **Mengenabgleich**: Für jede Anforderungs-ID `R` sei
`F(R)` die Design-Artefaktmenge aus der Vorwärts-Sicht und `B(R)` die Menge der
Artefakte, deren Rück-Kante `R` nennt. Gemeldet werden je `R` die Differenzen
`F(R) \ B(R)` („in der RTM, ohne Rück-Kante") und `B(R) \ F(R)` („Rück-Kante ohne
RTM-Eintrag"), je mit Richtungslabel. `1:N` ist Normalfall; Modus `equal` (`F = B`,
beide Differenzen gaten) oder `superset` (`F ⊇ B`, nur `B \ F` gatet).

Beide Sichten sind **kuratierte Markdown-Tabellen**, gelesen über den vorhandenen
header-gebundenen Tabellen-Reader
([`DC-FA-REQ-001`](#dc-fa-req-001--anforderungsquellen-als-headings-oder-tabellen))
plus die Abschnitts-/Span- und **range-aware** ID-Semantik von
[`DC-FA-COV-001`](#dc-fa-cov-001--kuratierte-coverage-quellen-der-rtm-tracecoverage-opt-in)
(Range-/Enum-Notation `<FAM>-AAA..BBB` und `/`-Aufzählung). Die einzige neue Logik
ist: eine Sicht invertieren und die Mengen diffen — **kein neuer Parser**.

- **Vorwärts:** header-gebundene Anforderungs- und Design-Spalte; Design-Artefakte
  per `design-pattern` (RE2) aus der Design-Zelle, Anforderungen range-aware per
  `forward.req-pattern` (RE2) aus der ID-Spalte — **symmetrisch** zum
  `backward.req-pattern` der Rück-Sicht.
- **Rückwärts:** je Tabelle mit einer `Bezug`-Spalte (header-gebunden) ist die
  **Artefakt-ID die erste Spalte** (positionell, da deren Header je Tabelle variiert
  — `Kennung`/`Port-ID`/`Tabu-ID`/`Komponente` —, per `design-pattern` extrahiert);
  die `Bezug`-Zelle liefert die Anforderungs-IDs (`req-pattern`, range-aware).
- **Namensraum-Vorbedingung:** Vorwärts- und Rückwärts-Artefakt-IDs werden mit
  **demselben** `design-pattern` erkannt und liegen damit im selben Namensraum;
  andernfalls wäre der Mengen-Diff inhärent leer/voll und bedeutungslos.
- **Die Vergleichs-Schlüsselmenge ist nicht die RTM-Anforderungsmenge.** Welche
  Anforderungen verglichen werden, entscheiden allein `forward.req-pattern` und
  `backward.req-pattern` — **nicht**, ob eine Anforderung in der RTM steht. Beide
  fallen per Default auf `requirements.id-pattern` zurück; wer die RTM bewusst auf
  eine Teilmenge scopt (etwa Architektur-Meta ausschließt), setzt sie **explizit**
  weiter. Die Kopplung ist damit eine sichtbare Konfigurationsentscheidung: still
  erzeugte sie eine leere Vorwärts-Sicht, deren Rück-Kanten wie echter Drift
  aussehen.

Bei mehrschichtigen Spec-Modellen (Vertrag → Spezifikation → Architektur) zeigen
Rück-Kanten teils auf **Mittelschicht-IDs** ohne eigene RTM-Vorwärts-Zeile. Diese
**Ableitungssprünge** nimmt `exclude-req` (RE2) aus dem Abgleich. Das Ventil ist
selbst eine kuratierte Kante, die mit der Schicht-Struktur synchron bleiben muss
und driften kann (wie `matrix.exclude-sections`) — bewusst benannter Trade-off.

Ein **vakuumer Abgleich** ist kein bestandener Abgleich: bleibt nach allen Stufen
keine Kante übrig, behauptete ein `0 Differenz(en)` eine nie geprüfte Konsistenz.
Maßgeblich ist die **Wirkung**, nicht die Ursache — geprüft wird, ob der Abgleich
konstruktionsbedingt überhaupt einen Befund liefern könnte. Vakuum heißt: **beide**
Sichten kantenleer — oder, unter `mode: superset`, die **Rück**-Sicht kantenleer
(dann kann `B \ F` nie einen Befund liefern). Beides ⇒ Exit 2. Gemessen wird
**nach** dem `exclude-req`-Ausschluss: ein Ventil, das alle Anforderungen
verschluckt, schaltet das Gate ebenso still ab wie ein Muster, das am Inhalt
vorbeigreift — es ist selbst eine kuratierte, drift-fähige Kante.
Eine **einseitig** leere Sicht ist dagegen ein wohldefiniertes Ergebnis, kein
Fehler: der Diff läuft über `keys(F) ∪ keys(B)`, und eine noch unrestrukturierte
Vorwärts-Sicht bei gepflegten Rück-Kanten ist der erwartete Bootstrap-Zustand —
sie meldet `B \ F` laut, statt den Lauf abzubrechen.

Der Abgleich ist **fail-closed** (ungültiges Regex, fehlende Spalte, ID-Header
nicht genau einmal, unbekannter `mode`, vakuumer Abgleich ⇒ Exit 2,
[`DC-FA-CLI-003`](#dc-fa-cli-003--exit-codes)) und **advisory**: ohne Block ist die
RTM byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)), nichts wird geschrieben
([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)); der Exit-
Code ändert sich nur unter dem globalen
[`--require-complete`](#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code)
(**kein** block-lokaler Schalter). Befund-Ausgabe ist deterministisch sortiert.

**Akzeptanzkriterien:**

- **Happy Path (konsistentes 1:N):** Given eine Anforderung, die vorwärts fünf
  Design-Artefakte nennt, und Rück-Kanten derselben fünf Artefakte auf sie, when
  `d-check --trace` mit `trace.cross-consistency` (`mode: equal`) läuft, then keine
  Differenz, Exit 0; ein read-only gemountetes Repository genügt.
- **Boundary (Richtungs-Differenz):** Given `F(R) = {A, B}`, `B(R) = {B, C}`, when
  der Abgleich läuft, then zwei Befunde — `A` „in RTM, ohne Rück-Kante", `C`
  „Rück-Kante, ohne RTM-Eintrag" — je mit `Datei:Zeile`, Anforderungs-ID, Richtung.
- **Range-aware:** Given eine Rück-Kante `<FAM>-001..009` und eine Vorwärts-Zeile
  `<FAM>-001..004`, when der Abgleich läuft, then werden beide Bereiche expandiert
  und je Einzel-ID verglichen.
- **Superset-Modus:** Given `mode: superset` und `F(R) ⊋ B(R)`, then ist
  `F(R) \ B(R)` kein Befund, nur `B(R) \ F(R)` würde einen erzeugen.
- **Ableitungssprung ausgeschlossen:** Given eine Rück-Kante auf eine
  `exclude-req`-ID (Mittelschicht-Familie), then fällt sie aus dem Vergleich —
  weder Differenz noch Waise.
- **Negative (Config, fail-closed):** Given ungültiges Regex, unbekannter `mode`,
  fehlende header-gebundene Spalte oder ID-Header nicht genau einmal, when
  `d-check --trace` läuft, then Exit 2, kein Abgleich.
- **Negative (Vakuum, fail-closed):** Given ein `design-pattern`, das kompiliert,
  aber am Artefakt-Namensraum vorbeigreift (beide Sichten kantenleer) — oder eine
  kantenleere Rück-Sicht unter `mode: superset` —, when `d-check --trace` läuft,
  then Exit 2 statt `0 Differenz(en)`/Exit 0.
- **Negative (übergriffiges Ventil, fail-closed):** Given fehlerfreie Muster, aber
  ein `exclude-req`, das **jede** Anforderung beider Sichten verschluckt, when
  `d-check --trace` gegen einen realen Drift läuft, then Exit 2 — der Abgleich
  könnte nie einen Befund liefern; die Meldung benennt das **Ventil**, nicht die
  korrekten Muster.
- **Boundary (RTM-Scope ≠ Vergleichs-Scope):** Given ein `requirements.id-pattern`,
  das eine Familie bewusst ausschließt (Architektur-Meta), und ein
  `forward.req-pattern`, das sie einschließt, when der Abgleich läuft, then wird
  diese Familie **verglichen** — beide Richtungsdifferenzen erscheinen, obwohl die
  RTM sie nicht führt.
- **Boundary (einseitig leere Sicht):** Given eine kantenleere **Vorwärts**-Sicht
  und `B(R) ≠ ∅`, when der Abgleich läuft, then ist das **kein** Fehler: jede
  Rück-Kante wird als `B \ F` gemeldet (der Bootstrap-Zustand vor der
  Restrukturierung der Vorwärts-Sicht).
- **Default byte-identisch:** Given **kein** `trace.cross-consistency`-Block, when
  `d-check --trace [--require-complete]` läuft, then RTM und Exit byte-identisch zur
  Fassung vor dieser Anforderung ([`DC-QA-02`](#dc-qa-02--determinismus)), nichts
  geschrieben.

**Out-of-Scope:** (1) Der **Generator** (Vorwärts-RTM aus den Rück-Kanten erzeugen
statt hand-pflegen) — Schreib-Pfad, näher an
[`DC-FA-CLI-008`](#dc-fa-cli-008--reparatur-patch); Ziel-Zustand, aber eigene
spätere Anforderung/ADR (dieses Gate ist sein Korrektheits-Harness). (2) **Prosa**-
`Bezug:`-Zeilen ohne Tabelle (v1 liest nur `Bezug`-**Spalten**; Konsument
tabellarisiert oder akzeptiert Nicht-Gatung). (3) **Transitive Mehr-Hop-Auflösung**
über mehr als eine Zwischenschicht. (4) Kuratierte, bewusst designlose Anforderungen
(Abschnitts-Blacklist, nicht invertierbar).

---

### DC-FA-SCAN-001 — Datei-Auswahl und Ignorier-Regeln

**Beschreibung:** Geprüft werden Markdown-Dateien (`*.md`) unterhalb
konfigurierter Scan-Wurzeln. Default ohne Konfiguration: `docs/`,
`spec/` (jeweils rekursiv, sofern vorhanden) sowie alle `*.md` direkt
in der Repository-Wurzel. Build- und Fremdverzeichnisse (`.git/`,
`node_modules/`, `build/`, `target/`, `.venv/`, `__pycache__/` u. ä.)
werden immer übersprungen. Zusätzliche Ignorier-Muster sind
konfigurierbar. Alle explizit in der Konfiguration deklarierten
Scan-Wurzeln müssen existieren; nur die Default-Wurzeln sind optional.

**Akzeptanzkriterien:**

- **Happy Path:** Given ein kaputter Link in `docs/a.md`, when `d-check` ohne Konfiguration läuft, then wird der Befund gemeldet. <!-- d-check:ignore (AK-Beispiel) -->
- **Boundary:** Given ein kaputter Link in `node_modules/x/README.md`, when `d-check` läuft, then wird kein Befund gemeldet.
- **Negative:** Given eine Konfiguration, die explizit die Scan-Wurzel `handbuch/` deklariert, die nicht existiert, when `d-check` läuft, then Exit-Code 2 mit Hinweis auf die fehlende Wurzel (Default-Wurzeln dagegen sind optional).

**Out-of-Scope:** Prüfung anderer Markup-Formate (reStructuredText, AsciiDoc, HTML).

---

### DC-FA-REF-001 — Geteiltes Referenz-Ventil (`ignore-refs` mit Quell-Skopus)

**Beschreibung:** Ein optionales, geteiltes Ventil nimmt **bestimmte
Referenz-Ziele** von der Existenz- und Anker-Prüfung der Module `links`
([`DC-FA-LINK-001`](#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links)),
`anchors`
([`DC-FA-ANCH-001`](#dc-fa-anch-001--heading-anker-validierung-modul-anchors)) und
`codepaths`
([`DC-FA-CODE-001`](#dc-fa-code-001--explizite-pfade-in-inline-code-modul-codepaths-opt-in))
aus — **referenz-weit**, unabhängig davon, in welcher Datei/Zeile die Referenz
steht. Es ist das **Ziel-Achsen-Pendant** zu `scan.ignore`
([`DC-FA-SCAN-001`](#dc-fa-scan-001--datei-auswahl-und-ignorier-regeln),
Quell-Achse): jenes entfernt ganze Dateien vom Scan, dieses einzelne Ziele von der
Prüfung. Die Deklaration steht als Top-Level-Liste `ignore-refs`; jeder Eintrag
trägt drei Felder:

- **`refs`** (Glob-Liste, Pflicht): Muster auf den **aufgelösten Ziel-Pfad**, so
  wie das jeweilige Modul heute auflöst (der Befund-`target` ist der aufgelöste
  Pfad, gleiche Ventil-Parität wie bei den `exempt-*`-Ventilen). Ein leeres oder
  fehlendes `refs` macht den Eintrag inert (nichts wird ignoriert).
- **`keep`** (Glob-Liste, optional): Ausnahmen. **Ein Ziel wird genau dann
  ignoriert, wenn `refs` matcht UND `keep` nicht** (`refs ∧ ¬keep`). `keep` gewinnt
  **unbedingt und reihenfolge-unabhängig** — bewusst **nicht** gitignore-Last-Match.
- **`in`** (Glob, optional): **Quell-Skopus** — Muster auf den Pfad der
  **Quelldatei** (der Datei, in der die Referenz vorkommt). Gesetzt, gilt der
  Eintrag **nur** für Referenzen in passenden Dateien; ohne `in` gilt er repo-weit.

Das Ventil ist ein **Register bewusst behandelter Referenzen** — etwa
Template-Platzhalter, die auf Ziel-Repo-Positionen zeigen (im Quell-Repo nicht
auflösbar), oder historische/immutable Doku, die einen entfernten Pfad zitiert.
Bewusster Akt **mit Gate**: ohne passenden Eintrag meldet ein fehlendes Ziel weiter
(nichts dangelt still); das Ventil unterdrückt **nur** die Auflösungs-Klasse
des genannten Ziels — Existenz-, Anker- und Ortsfestigkeits-Prüfung
(`target-missing`/`anchor-missing`/`codepath-missing` und
`link-position-dependent`) —, keine anderen Befunde (Symlink-Ablehnung,
Repo-Escape u. Ä. bleiben). Zwei Felder statt `!`-Negations-Syntax: gemessen braucht kein realer Fall
die Re-Ignore-Alternierung, die eine Ordnungssemantik böte — der Verzicht kauft
Reihenfolge-Unabhängigkeit in einer YAML-Liste.

**Alias (kein Config-Bruch):** die bestehende modul-lokale Liste
`codepaths.ignore-refs`
([`DC-FA-CODE-001`](#dc-fa-code-001--explizite-pfade-in-inline-code-modul-codepaths-opt-in))
bleibt als **Alias** gültig — sie wirkt wie ein `ignore-refs`-Eintrag ohne
`in`/`keep`, skopiert auf `codepaths`-Ziele; bestehende Konfigurationen laufen
unverändert.

**Achsen-Abgrenzung:** `ignore-refs` (Ziel) ist orthogonal zu `scan.ignore`
(Quelldatei, ganze Datei) und zum Zeilen-Marker `d-check:ignore` (Zeile;
honoriert von `codepaths`, [`ids`](#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids),
[`versions`](#dc-fa-ver-001--versions-pin-konsistenz-modul-versions-opt-in) und
[`diagrams`](#dc-fa-diag-001--kennungs-konsistenz-in-diagramm-fences-modul-diagrams-opt-in)
— eine benannte Liste, kein ableitbares Kriterium; `matrix`, `structure` und
[`citations`](#dc-fa-cite-001--verbatim-zitat-verifikation-modul-citations-opt-in)
melden ebenfalls auf Zeilen und tragen ihn nicht). Keine Achse überschreibt eine andere; ein Ziel, das `scan.ignore`
bereits vom Scan entfernt, erreicht `ignore-refs` gar nicht.

**Wo der Zeilen-Marker gilt — und wo er nur erwähnt ist.** *„Ist diese Zeile
eine Direktive"* ist eine **Prosa-Frage** und wird geteilt beantwortet: der
Marker wirkt nur **außerhalb** von Fenced-Blöcken **und außerhalb von
Inline-Code**. In Backticks ist er eine **Erwähnung** — sonst nähme eine Zeile,
die das Ventil beschreibt, sich selbst aus der Prüfung. Das gilt für die zwei
Konsumenten mit Prosa-Eingabe, `codepaths` und
[`ids`](#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids). Bei
[`versions`](#dc-fa-ver-001--versions-pin-konsistenz-modul-versions-opt-in) und
[`diagrams`](#dc-fa-diag-001--kennungs-konsistenz-in-diagramm-fences-modul-diagrams-opt-in)
wird er weiterhin **roh** erkannt, und das ist eine **benannte Skopierung**:
jene lesen alle Zeilen einschließlich Fences bzw. die Zeilen **innerhalb** eines
Fence samt Öffnungszeile, wo ein Backtick literaler Inhalt ist. Bei `diagrams`
ist das strukturell; bei `versions` ist es eine **benannte Grenze** — seine
Eingabe **enthält** Prosa-Zeilen, und auf einer solchen antwortet das Produkt
damit zweifach.

**Auch die FORM folgt der Eingabe.** Sie ist je Konsument verschieden, weil die
Kommentar-Lexik es ist: bei `codepaths` und
[`ids`](#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids) — Eingabe ist
Markdown-Prosa — muss der Marker in einem **HTML-Kommentar** stehen; eine blanke
Erwähnung wirkt nicht. Bei
[`diagrams`](#dc-fa-diag-001--kennungs-konsistenz-in-diagramm-fences-modul-diagrams-opt-in)
ist er ein **Token**, weil in einem Fence die Diagramm-Sprache den Kommentar
bildet und eine Lexik je Fence-Sprache ein Grammatik-Parser wäre; bei
[`versions`](#dc-fa-ver-001--versions-pin-konsistenz-modul-versions-opt-in)
ebenso, weil es alle Zeilen sprachgemischt liest — bei `diagrams` ist das strukturell, bei `versions` dieselbe **benannte Grenze** wie auf der Lage-Achse. **Preis, ausgewiesen:** wer
den Marker setzt, muss wissen, für welches Modul.

**Akzeptanzkriterien:**

- **Happy Path:** Given eine Referenz auf ein nicht existierendes Ziel in einer Datei, die ein `in`-Glob matcht, und das aufgelöste Ziel matcht `refs`, aber nicht `keep`, when ein Ventil-tragendes Modul (`links`/`anchors`/`codepaths`) läuft, then kein Befund.
- **Boundary (`keep` gewinnt):** Given denselben `refs`-Match, aber das aufgelöste Ziel matcht zusätzlich ein `keep`-Glob (ein real auflösender Verweis im selben Baum), when das Modul läuft, then wird die Referenz **geprüft** — `keep` hebt die Ausnahme reihenfolge-unabhängig auf (ist das Ziel real, kein Befund; ist es verfälscht, ein Befund).
- **Negative (Tippfehler):** Given ein verfälschter Pfad in einer `in`-passenden Datei, dessen aufgelöstes Ziel **nicht** `refs` matcht (oder von `keep` zurückgeholt wird), when das Modul läuft, then ein Befund mit Datei, Zeile, Ziel und Grund, Exit-Code 1 — eine „ignoriere, was nicht auflöst"-Heuristik bestünde diesen Test nicht, deshalb Muster statt Heuristik.
- **Ventil (Skopus-Isolation):** Given ein `ignore-refs`-Eintrag mit `in`-Glob, when eine Referenz auf **dasselbe** Ziel-Muster in einer Datei **außerhalb** des `in`-Globs vorkommt, then bleibt sie voll geprüft.
- **Ventil (Alias):** Given eine bestehende `codepaths.ignore-refs`-Liste ohne Top-Level-`ignore-refs`, when `codepaths` läuft, then verhält es sich byte-identisch zur Fassung vor dieser Anforderung ([`DC-QA-02`](#dc-qa-02--determinismus)).
- **Regression (default-aus):** Given weder Top-Level-`ignore-refs` noch `codepaths.ignore-refs`, when die Module laufen, then ist der Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)).

**Out-of-Scope:** Negations-Syntax (`!`-Globs) als zweiter Glob-Dialekt;
gitignore-Last-Match-Ordnung (`keep` ist reihenfolge-unabhängig);
Re-Ignore-Alternierung (`ignore`→`keep`→`ignore` — zwei Felder können das bewusst
nicht, gemessen kein Bedarf); Zeilen-Granularität (dafür der `d-check:ignore`-Marker
in `codepaths`); semantische Prüfung, ob das ignorierte Ziel inhaltlich passt.

---

### DC-FA-LINK-001 — Lokale Link- und Bildreferenzen (Modul `links`)

**Beschreibung:** Markdown-Links `[text](ziel)` und Bildreferenzen
`![alt](ziel)` mit relativem Ziel werden geprüft: das Ziel muss nach
Pfadauflösung existieren und innerhalb der Repository-Wurzel liegen.
Die Pfadauflösung dekodiert Prozent-Escapes vollständig (RFC 3986,
z. B. `%20`); die Dekodierung erfolgt **vor** der Repo-Escape-Prüfung.
Ziele mit externem Schema (`http:`, `https:`, `mailto:`, `ftp:`)
werden von diesem Modul ignoriert; reine Anker-Ziele (`#...`) behandelt
das Modul `anchors`. Fragment-Teile gemischter Ziele (`ziel.md#anker`)
ignoriert dieses Modul ebenfalls — Anker-Validierung ist ausschließlich
Aufgabe des Moduls `anchors` (ist `anchors` deaktiviert, bleiben
fehlerhafte Anker unbemängelt). Vorkommen in Fenced-Code-Blöcken
(``` / ~~~) und in Inline-Code werden **von diesem Modul** nicht
geprüft (explizite Pfade in Inline-Code prüft das opt-in-Modul
`codepaths`,
[`DC-FA-CODE-001`](#dc-fa-code-001--explizite-pfade-in-inline-code-modul-codepaths-opt-in));
HTML-Kommentare werden nicht gesondert behandelt (Links darin gelten
als Fließtext). Das geteilte Referenz-Ventil `ignore-refs`
([`DC-FA-REF-001`](#dc-fa-ref-001--geteiltes-referenz-ventil-ignore-refs-mit-quell-skopus))
nimmt bestimmte Ziel-Pfade referenz-weit von der Existenz-Prüfung aus.

**Ortsfeste Verweise (opt-in, `links.resolve-from`).** Wo Dateien per `git mv`
zwischen Geschwister-Verzeichnissen **wandern** (der Planning-Lifecycle ist der
Anlassfall), muss ein relativer Verweis von **jedem** Ort der Gruppe auflösen —
nicht nur vom Ist-Ort: der Lifecycle-Wechsel ist eine Bewegung ohne
Inhaltsänderung, und ein präfixloser Nachbar-Verweis bricht mit ihr. Eine
Gruppe benennt ihre **wandernden** Verzeichnisse (`dirs`, deren unmittelbare
Dateien Quellen sind — Unterverzeichnisse wandern nicht als Einheit mit) und
optional **ortsfeste** (`fixed-dirs`, etwa den Ruheort: hypothetische Ziele der
Wanderung, deren eigene Dateien am Endzustand sind — sonst wären am gemessenen
Bestand 108 Befunde Falsch-Positive). **Positionsabhängig** ist ein Verweis,
der von mindestens einem Ort der Gruppe **nicht** auflöst **oder** von
verschiedenen Orten auf **verschiedene** Ziele; beide Fälle melden den eigenen
Grund-Code `link-position-dependent` (nicht `target-missing`: am Ist-Ort ist
nichts kaputt, die Reparatur ist das Präfixieren des Pfads). **Vorbedingung ist
der saubere Ist-Ort** — löst das Ziel schon dort nicht auf, melden die
bestehenden Prüfungen, und diese schweigt (kein Doppelbefund). **Zwei Grenzen
sind benannt:** die **Ziel**-Wanderung (Quelle ortsfest, Ziel wandert — etwa
der Review-Report auf einen `in-progress/`-Slice) prüft diese Fähigkeit nicht,
sie prüft hypothetische Quell-Orte; und ein **einzelner** fehlender Gruppen-Ort
ist von einem legitim geleerten Verzeichnis nicht unterscheidbar (git überträgt
leere Verzeichnisse nicht) — fail-closed meldet erst, wenn **kein** `dirs`-Ort
der Gruppe existiert oder ein Ort als **Datei** existiert. Und die Gruppen-Orte
müssen im wirksamen **Scan-Bereich** liegen: eine nie gescannte Datei ist still
keine Quelle. Anker bleiben außen
vor; Ziel-Menge, Vorverarbeitung, Dekodierung und Ventile sind die der
bestehenden Prüfung. Ohne den Block ist der Befundsatz byte-identisch
([`DC-QA-02`](#dc-qa-02--determinismus)). Begründung in begleitender ADR.

**Ziel hinter dem Zeilenumbruch.** Trägt die Zieladresse unmittelbar hinter
`](` einen **einzigen** Zeilenumbruch (optionaler Whitespace davor/danach),
wird sie von der gemeinsamen Extraktion erkannt: **nur** die Adress-Klammer
darf um die unmittelbare Folgezeile im selben Absatz verlängert werden, die
Linktext-Klammer bleibt **strikt zeilenlokal** — ein unbalanciertes `[` in
gewöhnlicher Prosa verschmilzt dadurch nicht mit einer späteren, unabhängigen
`](…)`-Sequenz zu einem erfundenen Link. Der Fund wird der **öffnenden**
Zeile des Links (`[`/`![`) zugeschrieben. Diese Erweiterung gilt für die
sechs Module, die die gemeinsame `[]Line`-Extraktion nutzen (`links`,
`links.resolve-from`, `anchors`, `matrix`, `external`, `tracked`; Bilder
teilen denselben Parser und werden mitgezogen). **Zwei Grenzen bleiben
bestehen:** ein Zeilenumbruch im Linktext oder zwischen Adresse und Titel
wird nicht erkannt — durch die zeilenlokale Linktext-Klammer strukturell
ausgeschlossen; und die string-basierte Extraktion (Module `ids`, `pins`,
`--repair`, die Zitat-Prüfung des Moduls `planning`) bleibt zeilenbasiert —
sie erhält strukturell nie mehr als eine Zeile. `--repair` erzeugt für die
neue Form deshalb keinen Fix-Kandidaten. Begründung in begleitender ADR.

**Referenz-Definitionen (`[label]: ziel "titel"`).** Eine
Link-Referenz-Definition — Label in eckigen Klammern, Doppelpunkt,
Zieladresse und optionaler, korrekt delimitierter Titel (`"…"`, `'…'` oder
`(…)`) auf **derselben** Zeile, mit bis zu drei führenden Leerzeichen — wird
von der gemeinsamen Extraktion erkannt und
**unabhängig davon**, ob sie an anderer Stelle im Dokument verwendet wird
(`[text][label]`, `[label][]`, `[label]`), wie ein Inline-Link behandelt: ein
totes Dateiziel meldet `target-missing`, mit derselben Auflösung,
Escape-/Symlink-Prüfung und demselben `ignore-refs`-Ventil wie ein
Inline-Link. Der Fund wird der Definitions-Zeile zugeschrieben. Diese
Erweiterung gilt für dieselben sechs Module wie die gemeinsame
`[]Line`-Extraktion (`links`, `links.resolve-from`, `anchors`, `matrix`,
`external`, `tracked`) — mit einer Ausnahme: das Modul `anchors` behandelt
eine Definition nicht, ein Fragment-Anteil des Ziels bleibt ungeprüft (die
Anker-Anforderung gilt Links, nicht Definitionen). **Drei Grenzen bleiben
bestehen:** eine Definition beginnt **außerhalb** von Blockquote und Liste
(kein `>`- oder Listen-Präfix vor der öffnenden Klammer); ihr Label kennt
**keine** Backslash-Escapes — ein `\]` **vor** dem eigentlichen Label-Ende
lässt die **ganze** Zeile unerkannt (still, ohne Fehlbefund), statt nur die
Label-Grenze zu verschieben; und Ziel oder Titel **hinter einem
Zeilenumbruch** werden nicht erkannt — dieselbe zeilenlokale Grenze wie
beim Linktext eines Inline-Links. Begründung in begleitender ADR.

**Akzeptanzkriterien:**

- **Happy Path:** Given ein Link auf eine existierende Datei im Repo, when das Modul `links` läuft, then kein Befund.
- **Boundary:** Given ein Link auf eine nicht existierende Datei innerhalb eines Fenced-Code-Blocks, when das Modul läuft, then kein Befund.
- **Negative:** Given ein Link `../../etc/passwd`, dessen Ziel die Repository-Wurzel verlässt, when das Modul läuft, then ein Befund mit Grund „verlässt Repository" — auch wenn der Zielpfad existiert. <!-- d-check:ignore (AK-Beispiel: Angriffs-Pfad) -->
- **Negative:** Given ein Link auf eine nicht existierende Datei, when das Modul läuft, then ein Befund mit Datei, Zeile, Ziel und Grund, Exit-Code 1.

- **Happy Path (resolve-from):** Given eine Gruppe aus drei wandernden Verzeichnissen, eine Quell-Datei in einem davon und einen Verweis der Form von einem Geschwister-Präfix (`../<ort>/<datei>`) auf ein existierendes Ziel, when das Modul läuft, then kein Befund — der Verweis löst von jedem Ort der Gruppe auf dasselbe Ziel auf.
- **Negative (resolve-from, Auflösbarkeit):** Given denselben Aufbau, aber einen **präfixlosen** Nachbar-Verweis (`<datei>` im selben Verzeichnis), when das Modul läuft, then ein Befund `link-position-dependent`, dessen Meldung einen nicht auflösenden Ort nennt — am Ist-Ort existiert das Ziel.
- **Negative (resolve-from, Ziel-Identität):** Given einen Verweis, der von jedem Ort der Gruppe auflöst, aber auf **verschiedene** existierende Dateien, when das Modul läuft, then ein Befund `link-position-dependent`, dessen Meldung die divergierenden Ziele nennt.
- **Boundary (ortsfeste Datei):** Given eine Datei in einem `fixed-dirs`-Verzeichnis mit einem Verweis, der nur vom Ist-Ort auflöst, when das Modul läuft, then **kein** Befund — ortsfeste Dateien sind keine Quellen.
- **Modul-aus (resolve-from):** Given **kein** `links.resolve-from`-Block, when `d-check` läuft, then ist der Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)).

- **Happy Path (Zeilenumbruch):** Given einen Link `[text](` am Zeilenende, gefolgt von `ziel.md)` auf der nächsten Zeile, wobei `ziel.md` existiert, when das Modul läuft, then kein Befund.
- **Negative (Zeilenumbruch):** Given denselben Aufbau mit einem nicht existierenden `ziel.md`, when das Modul läuft, then ein Befund `target-missing`, gemeldet auf der **öffnenden** Zeile des Links (der Zeile mit `[text](`).

- **Happy Path (Referenz-Definition):** Given eine Definition `[label]: ziel.md`, wobei `ziel.md` existiert und die Definition an keiner Stelle im Dokument verwendet wird, when das Modul läuft, then kein Befund.
- **Negative (Referenz-Definition):** Given eine Definition `[label]: fehlt.md` mit totem Ziel, when das Modul läuft, then ein Befund `target-missing`, gemeldet auf der Definitions-Zeile.

**Out-of-Scope:** Auflösung der **Verwendung** eines Reference-Style-Links (`[text][label]`, `[label][]`, `[label]`) auf seine Definition — geprüft wird die Definition selbst, unabhängig von ihrer Verwendung (siehe oben); semantische Prüfung, ob das verlinkte Dokument inhaltlich passt.

---

### DC-FA-LINK-002 — Symlink-Ablehnung

**Beschreibung:** Linkziele, die ein symbolischer Link sind oder deren
Pfad eine Symlink-Komponente enthält, erzeugen einen Befund —
unabhängig davon, wohin der Symlink zeigt (Defense-in-depth gegen
Verweise, die effektiv aus dem Repo herausführen). Die Symlink-Prüfung
hat Vorrang vor der Repo-Escape-Prüfung aus
[`DC-FA-LINK-001`](#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links);
pro Linkziel entsteht genau ein Befund.

**Akzeptanzkriterien:**

- **Happy Path:** Given ein Linkziel, das eine reguläre Datei ist, when das Modul `links` läuft, then kein Befund.
- **Boundary:** Given ein Symlink, der auf eine Datei *innerhalb* des Repos zeigt, when das Modul läuft, then trotzdem ein Befund mit Grund „Symlink".
- **Negative:** Given ein Symlink, der auf einen Pfad außerhalb des Repos zeigt, when das Modul läuft, then ein Befund; der Inhalt des Ziels wird nicht gelesen.

**Out-of-Scope:** Eine Konfigurations-Option, die Symlinks erlaubt.

---

### DC-FA-ANCH-001 — Heading-Anker-Validierung (Modul `anchors`)

**Beschreibung:** Links mit Fragment (`ziel.md#anker` sowie `#anker`
innerhalb derselben Datei) werden gegen die **gültige Anker-Menge** der
Zieldatei geprüft. Zu ihr zählen (1) die Heading-Slugs nach dem
GitHub-Slug-Verfahren (Kleinschreibung, Sonderzeichen-Entfernung,
Leerzeichen → `-`, Duplikat-Suffixe `-1`, `-2`, …; Headings aller Ebenen
`#`–`######`, das erste gleichlautende Vorkommen in Dokumentreihenfolge
trägt den Basis-Slug, weitere die Suffixe) und (2) die **Inline-HTML-Anker**
der Datei: der Wert eines `id`-Attributs an einem beliebigen HTML-Element
sowie der Wert eines `name`-Attributs an einem `<a>`-Element
(GitHub-Render-Verhalten). HTML-Anker werden **wörtlich** verglichen (kein
Slug, keine Kleinschreibung). Ein Fragment gilt als aufgelöst, wenn es
einen Heading-Slug **oder** einen Inline-HTML-Anker der Zieldatei trifft.
Existiert die Zieldatei nicht, wird die Anker-Prüfung für diesen Link
übersprungen — der Befund kommt vom Modul `links`
([`DC-FA-LINK-001`](#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links)).
Das geteilte Referenz-Ventil `ignore-refs`
([`DC-FA-REF-001`](#dc-fa-ref-001--geteiltes-referenz-ventil-ignore-refs-mit-quell-skopus))
nimmt bestimmte Ziele referenz-weit von der Anker-Prüfung aus.

**Akzeptanzkriterien:**

- **Happy Path:** Given ein Link `a.md#zweck-und-geltungsbereich` und ein Heading „Zweck und Geltungsbereich" in `a.md`, when das Modul läuft, then kein Befund.
- **Boundary:** Given zwei gleichlautende Headings „Beispiel" in der Zieldatei, when ein Link auf `#beispiel-1` zeigt, then kein Befund (Duplikat-Suffix korrekt aufgelöst).
- **Boundary:** Given ein Link `fehlt.md#x` auf eine nicht existierende Datei, when die Module `links` und `anchors` aktiv sind, then genau ein Befund — aus `links`; das Modul `anchors` schweigt.
- **Negative:** Given ein Link auf `a.md#gibt-es-nicht`, when das Modul läuft, then ein Befund mit Grund „Anker nicht gefunden".
- **Happy Path (HTML-Anker):** Given ein Link `a.md#abschnitt-2` und in `a.md` der Inline-HTML-Anker `<a name="abschnitt-2"></a>` (ohne gleichnamigen Heading), when das Modul läuft, then kein Befund.
- **Boundary (HTML-Anker):** Given in der Zieldatei `<div id="Übersicht">` und ein Link auf `#Übersicht`, when das Modul läuft, then kein Befund (HTML-Anker wörtlich/case-sensitiv, nicht geslugged).
- **Negative (HTML-Anker):** Given `id="x"` ausschließlich innerhalb einer Code-Auszeichnung (Fenced-Code-Block oder Inline-Code-Span, nicht gerendert) und ein Link auf `#x` ohne passenden Heading-Slug oder HTML-Anker außerhalb von Code-Auszeichnung, when das Modul läuft, then ein Befund mit Grund „Anker nicht gefunden".

**Out-of-Scope:**

- HTML-Anker in über mehrere Zeilen verteilten Tags (Erkennung ist konservativ und zeilenbasiert).
- `name`-Attribut an anderen Elementen als `<a>` (GitHub honoriert `name` nur dort).
- Prüfung von HTML als eigenständigem Dateiformat — bleibt global Out-of-Scope (§5); erkannt werden ausschließlich Inline-HTML-Anker **innerhalb von Markdown-Dateien**.
- Ein Fragment-Anteil des Ziels einer Link-Referenz-Definition
  (`[label]: ziel.md#anker`) — Definitionen speist die gemeinsame Extraktion
  nur für die Existenz-Prüfung des Moduls `links`
  ([`DC-FA-LINK-001`](#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links)),
  nicht für die Anker-Prüfung dieses Moduls.

---

### DC-FA-ID-001 — Linkpflicht für Kennungen (Modul `ids`)

**Beschreibung:** Die Konfiguration deklariert Kennungs-Muster (Regex,
z. B. `ADR-\d{4}`, `LH(-[A-Z0-9]+)+-\d{3}[A-Z]?`) und je Muster das
Ziel-Dokument bzw. Ziel-Verzeichnis, in dem die Kennung definiert ist.
Nackte Vorkommen einer Kennung im Fließtext — außerhalb von Inline-Code
und Fenced-Code-Blöcken — müssen als Markdown-Link auf ihre Definition
ausgeführt sein. Überlappen mehrere Muster für dasselbe Vorkommen,
gilt die Deklarationsreihenfolge in der Konfiguration: das erste
passende Muster gewinnt.

**Link-Politik (`link-policy`, je Muster konfigurierbar).** Pro Muster
ist wählbar, wie streng die Linkpflicht greift:

- `prose` (**Default**): wie oben — nur nackte Vorkommen im Fließtext
  sind linkpflichtig; Inline-Code-Vorkommen sind frei.
- `always`: auch Vorkommen **innerhalb von Inline-Code** müssen im
  Linktext eines Markdown-Links stehen (`` [`ADR-0042`](ziel) `` ist
  erfüllt, `` `ADR-0042` `` allein nicht). Fenced-Code-Blöcke, <!-- d-check:ignore (Beispiel-ID, fiktiv) -->
  Heading-Zeilen, das `target` des Musters sowie die beiden unten
  genannten Ventile (`exempt-paths`, `d-check:ignore`) bleiben frei.

Der Default ist `prose`, damit bestehende Konfigurationen
byte-identisch bleiben und kein Repo ungefragt rote Läufe bekommt
(opt-in fürs Gating). Die Entdeckung ungenügender Verlinkung ist davon
unabhängig eine Bringschuld des Werkzeug-Betreibers (fleet-weiter
`always`-Lauf, [`DC-QA-04`](#dc-qa-04--migrationsabdeckung-der-alt-tools)-Muster);
„opt-in" heißt nicht „unsichtbar". Zwei Ventile nehmen eine Datei bzw.
eine Zeile von der Linkpflicht eines Musters aus. Beide gelten für
**alle** Vorkommen des Musters — nackt im Fließtext **wie** in
Inline-Code — und unabhängig von der `link-policy`; sie sind ein
Ganzdatei- bzw. Ganzzeilen-Carve-out, kein bloßes Dämpfen der
`always`-Strenge:

- `exempt-paths` (Glob-Liste je Muster): Dateien, in denen das Muster
  **keine** Linkpflicht erzeugt (literal-schwere Artefakte wie
  Changelogs oder Review-Reports) — gleich, ob die Kennung dort nackt
  oder in Backticks steht.
- Der Zeilen-Marker `d-check:ignore` (HTML-Kommentar, Begründung in
  Klammern empfohlen) nimmt die **ganze Zeile** von der `ids`-Prüfung
  aus — für bewusst illustrative Beispiel-IDs (gleiche Begründung wie
  bei [`DC-FA-CODE-001`](#dc-fa-code-001--explizite-pfade-in-inline-code-modul-codepaths-opt-in);
  der Marker wirkt ab dieser Anforderung auf `codepaths` **und** `ids`),
  ebenfalls für nacktes wie für Inline-Code-Vorkommen.

**Akzeptanzkriterien:**

- **Happy Path:** Given das Muster `ADR-\d{4}` und ein Vorkommen `[ADR-0042](docs/plan/adr/0042-beispiel.md)`, when das Modul `ids` läuft, then kein Befund.
- **Boundary:** Given ein Vorkommen `` `ADR-0042` `` in Inline-Code und `link-policy: prose` (Default), when das Modul läuft, then kein Befund (Code-Vorkommen sind linkpflichtfrei). <!-- d-check:ignore (Beispiel-ID, fiktiv) -->
- **Negative:** Given ein nacktes `ADR-0042` im Fließtext (außerhalb `exempt-paths`, ohne `d-check:ignore`), when das Modul läuft, then ein Befund mit Grund „Kennung ohne Link". <!-- d-check:ignore (Beispiel-ID, fiktiv) -->
- **`always` Happy Path:** Given `link-policy: always` und ein Vorkommen `` [`ADR-0042`](docs/plan/adr/0042-beispiel.md) ``, when das Modul läuft, then kein Befund (Code-Span im Linktext zählt als verlinkt).
- **`always` Negative:** Given `link-policy: always` und ein Vorkommen `` `ADR-0042` `` ohne Link (außerhalb `exempt-paths` und ohne `d-check:ignore`), when das Modul läuft, then ein Befund `id-unlinked`. <!-- d-check:ignore (die Kennungen dieser Zeile sind Beispiele des Kriteriums, keine Verweise) -->
- **`always` Boundary (Ventile):** Given `link-policy: always`, ein `` `ADR-0042` `` in einer `exempt-paths`-Datei und ein zweites `` `ADR-0099` `` auf einer Zeile mit `d-check:ignore`, when das Modul läuft, then kein Befund für beide. <!-- d-check:ignore (dito) -->
- **Boundary (Marker in Inline-Code ist Erwähnung):** Given eine Zeile, die den Zeilen-Marker in **Backticks** nennt und daneben einen nicht auflösbaren Pfad bzw. eine unverlinkte Kennung trägt, when `codepaths` bzw. `ids` läuft, then **ein Befund** — dieselbe Zeile mit **freiem** Marker meldet keinen (Gegenprobe). Given dieselbe Konstellation bei `versions` oder `diagrams`, then **kein** Befund: dort wird der Marker weiterhin roh erkannt, weil ihre Eingabe kein Inline-Code kennt.
- **Boundary (Form folgt der Eingabe):** Given eine Zeile mit **blankem** Marker (ohne Kommentar-Klammer) und einem nicht auflösbaren Pfad bzw. einer unverlinkten Kennung, when `codepaths` bzw. `ids` läuft, then **ein Befund** — dieselbe Zeile mit `<!-- d-check:ignore -->` meldet keinen (Gegenprobe). Given dieselbe Zeile bei `versions`, then **kein** Befund: dort ist der Marker ein **Token**. Given eine **Diagramm-Fence-Zeile** (oder die Öffnungszeile) mit blankem Token und einer undefinierten Kennung, when `diagrams` läuft, then **kein** Befund — eine Prosa-Zeile ist dort nie Eingabe, das Kriterium braucht deshalb seine eigene Konstellation. **Konservativ:** ein `>` im Kommentar vor dem Marker lässt ihn nicht gelten.
- **Ventile für nackte Vorkommen:** Given ein **nacktes** `ADR-0042` im Fließtext einer `exempt-paths`-Datei und ein zweites nacktes `ADR-0099` auf einer Zeile mit `d-check:ignore`, when das Modul läuft, then kein Befund für beide — die Ventile gelten für alle Vorkommen des Musters (nackt wie Inline-Code), unabhängig von der `link-policy`. <!-- d-check:ignore (Beispiel-IDs, fiktiv) -->

**Out-of-Scope:** Automatisches Ermitteln der Muster aus dem Repo-Inhalt **für die Prüfung** (die Prüfung läuft stets gegen explizit konfigurierte Muster — deterministisch, Vertrag); ein *advisory* Scaffold-Modus darf Muster aus **benannten Autoritäts-Quellen** ableiten (Ausgabe-only, vom Menschen bestätigt — [`DC-FA-CLI-006`](#dc-fa-cli-006--konfigurations-vorschlag-aus-autoritäts-dokumenten)). Prüfung, ob die verlinkte Definition inhaltlich zur Kennung passt; ein `link-policy`-Default abweichend von `prose` (bewusst opt-in).

---

### DC-FA-MTX-001 — Referenzmatrix zwischen Dokumentklassen (Modul `matrix`)

**Beschreibung:** Die Konfiguration deklariert Dokumentklassen über
Pfad-Muster (z. B. Contract-Spec `spec/lastenheft.md`, View-Spec
`spec/architecture.md`, ADR `docs/plan/adr/*.md`, Slice
`docs/plan/planning/**/slice-*.md`) und je Klassen-Paar, ob Referenzen
erlaubt sind. Zusätzlich sind Status-Bedingungen deklarierbar:
Referenzen auf Dokumente, deren Status-Feld (`## Status`-Heading oder
`**Status:**`-Zeile) einen verbotenen Wert hat (z. B. `superseded`,
`deprecated`), erzeugen einen Befund; fehlt das Status-Feld, gilt das
Dokument als aktiv. Damit sind die
Referenzrichtungs-Regeln der Spec-Stratifizierung (Lastenheft darf
nicht abwärts auf ADR/Slice verweisen; Slices nur auf aktive ADRs)
maschinell prüfbar.

**Supersede-Lineage-Ausnahme (opt-in).** Ein ablösendes Dokument
verweist per Definition auf das Dokument, das es ablöst (z. B.
ADR→ADR-Lineage); dieser Verweis zielt notwendig auf ein inaktives
Dokument und ist dennoch legitim. Ist `allow-supersede-lineage`
aktiviert, wird genau die Kante X → Y von der Status-Prüfung
ausgenommen, wenn die Quelle X über ein Feld aus `supersede-fields`
(z. B. `Supersedes`, `Aenderungstyp`) deklariert, dass sie Y ablöst —
der Feldwert nennt Y über den Linktext oder den Zielpfad der Referenz.
Alle anderen Referenzen auf Y bleiben `matrix-inactive`, und die
Klassen-Regelprüfung (`matrix-forbidden`) ist davon unberührt. Default:
aus — ohne gesetztes Flag ist der Befundsatz byte-identisch
([`DC-QA-02`](#dc-qa-02--determinismus)). Wie alle Module außer
`codepaths`/`ids` trägt `matrix` **keinen** Zeilen-Opt-out-Marker
(`d-check:ignore`): deterministische Befunde werden behoben oder
strukturell ausgenommen (`exclude-sections`, `allow-supersede-lineage`),
nicht zeilenweise stummgeschaltet.

**Akzeptanzkriterien:**

- **Happy Path:** Given ein Slice mit Link auf ein ADR mit Status `Accepted`, when das Modul `matrix` läuft, then kein Befund.
- **Boundary:** Given ein ADR mit Status `Superseded by ADR-0099`, when ein Slice darauf verlinkt, then ein Befund mit Grund „Referenz auf inaktives ADR". <!-- d-check:ignore (Beispiel-ID, fiktiv) -->
- **Negative:** Given ein Link aus `spec/lastenheft.md` auf eine ADR-Datei, when das Modul läuft, then ein Befund mit Grund „verbotene Abwärtsreferenz" und Angabe beider Dokumentklassen.
- **Lineage Happy:** Given `allow-supersede-lineage: true`, `supersede-fields: [Aenderungstyp]` und ein ADR X, das ein Feld `Aenderungstyp: Supersedes ADR-0099` sowie einen Link `[ADR-0099](0099-x.md)` auf das mit `superseded` markierte ADR Y trägt, when das Modul läuft, then **kein** `matrix-inactive`-Befund für diese Kante. <!-- d-check:ignore (Beispiel-IDs, fiktiv) -->
- **Lineage Boundary:** Given dieselbe Konfiguration und eine **andere** Datei ohne Supersede-Deklaration auf Y, die auf Y verlinkt, when das Modul läuft, then bleibt für diese Datei der `matrix-inactive`-Befund — der Carve-out gilt nur für die deklarierte Lineage-Kante.
- **Token-Ziel Happy:** Given eine Klasse ohne `paths` mit einem `token`-Muster und eine Regel, die eine Dokumentklasse als Quelle und diese Klasse als Ziel nennt, when im Körper eines Quell-Dokuments ein Treffer des Musters steht, then ein `matrix-forbidden`-Befund in der Token-Form.
- **Token-Ziel Boundary:** Given dieselbe Klasse als **Quelle** einer Regel, when das Modul läuft, then kein Befund aus dieser Regel — die Klasse hat keine Mitglieder, also nie ein Quell-Dokument.
- **Lineage Negative (Default):** Given keine `allow-supersede-lineage`-Angabe (Default aus), when das Modul über dieselben Dateien läuft, then erzeugt auch die Lineage-Kante `matrix-inactive` — der Befundsatz ist bit-genau wie ohne das Feature.

**Out-of-Scope:** Semantische Unterscheidung von Verweis-Zwecken (z. B. Verifikations-Zeiger vs. Entscheidungsgrundlage) — das bleibt Review-Aufgabe; Provenance-/Historie-Sektionen können per Konfiguration von der Prüfung ausgenommen werden, eine automatische Erkennung solcher Sektionen ist nicht gefordert; die Supersede-Lineage-Ausnahme erkennt Ablösungen ausschließlich über deklarierte `supersede-fields` (keine semantische Schlussfolgerung) und gilt nur für die Status-Prüfung (`matrix-inactive`), nicht für die Klassen-Regeln; ein zeilenweiser Opt-out-Marker für `matrix` ist nicht vorgesehen.

---

### DC-FA-MTX-002 — Verweisrichtung innerhalb einer geordneten Dokumentklasse (Modul `matrix`)

**Beschreibung:** Eine Dokumentklasse
([`DC-FA-MTX-001`](#dc-fa-mtx-001--referenzmatrix-zwischen-dokumentklassen-modul-matrix))
kann zusätzlich eine **geordnete Rangfolge** und eine **Richtungspolitik**
tragen: `order` ist eine Liste von Pfad-Globs (autoritativste Schicht zuerst),
`direction` die Politik. Bei `direction: no-downward` ist jede
**klasseninterne** Referenz von einer höherrangigen (früher gelisteten,
autoritativeren) Datei auf eine niederrangige verboten; der Rang einer Datei
ist der Index des **ersten** `order`-Globs, den sie matcht (First-Match wie die
Klassenzuordnung). Damit wird die Source-Precedence-Schichtung **innerhalb**
eines Stratums maschinell prüfbar — kein Dokument verweist abwärts auf eine
weniger autoritative Schicht —, additiv zu den Klassen-Paar-Regeln aus
[`DC-FA-MTX-001`](#dc-fa-mtx-001--referenzmatrix-zwischen-dokumentklassen-modul-matrix).
`order` listet **Globs**, nicht zwingend Einzeldateien: eine Schicht kann viele
Dateien fassen (eine Spec-Familie aus vielen Dateien braucht kein vollständiges
Auflisten). Klassen-Mitglieder ohne `order`-Treffer sind **rangfrei** und nehmen
an der Richtungsprüfung nicht teil. Fehlkonfiguration ist **fail-closed**:
unbekannter `direction`-Wert, `direction` ohne `order` und `order` ohne
`direction` sind Konfigurationsfehler — eine Richtungs-Deklaration darf nicht
still wirkungslos sein. Default (beide Felder leer): das Modul verhält sich
byte-identisch zu [`DC-FA-MTX-001`](#dc-fa-mtx-001--referenzmatrix-zwischen-dokumentklassen-modul-matrix)
([`DC-QA-02`](#dc-qa-02--determinismus)).

**Akzeptanzkriterien:**

- **Happy Path:** Given eine Klasse mit `order: [a.md, b.md]` und `direction: no-downward` und ein Link in `b.md` auf `a.md` (aufwärts), when das Modul `matrix` läuft, then kein Befund.
- **Boundary:** Given dieselbe Klasse und ein Link in `a.md` auf `b.md` (abwärts — auch über mehr als eine Rang-Stufe), when das Modul läuft, then ein Befund mit Grund `matrix-downward` und Nennung beider Ränge.
- **Negative:** Given `order` ohne `direction` (oder `direction` ohne `order`, oder ein unbekannter `direction`-Wert), when die Konfiguration geladen wird, then ein Konfigurationsfehler (Exit 2) statt eines stillen No-op.

**Out-of-Scope:** Richtungsregeln **zwischen** verschiedenen Klassen (das sind die `rules`-Paare aus [`DC-FA-MTX-001`](#dc-fa-mtx-001--referenzmatrix-zwischen-dokumentklassen-modul-matrix)); automatische Herleitung der Rangfolge aus Dateiinhalt oder Source-Precedence-Tabelle (die Ordnung wird explizit deklariert); andere Politiken als `no-downward` (z. B. `no-upward`, `strict-adjacent`) bleiben einer späteren CR; rangfreie Mitglieder lösen keinen Befund aus.

---

### DC-FA-MTX-003 — Token-basierte Referenz-Richtung mit Provenance-Marker (Modul `matrix`)

**Beschreibung:** `matrix` erkennt verbotene Referenzen
([`DC-FA-MTX-001`](#dc-fa-mtx-001--referenzmatrix-zwischen-dokumentklassen-modul-matrix))
bisher nur als **Links**; eine Referenz kann aber auch als **bare ID-Token** im
Fließtext stehen (etwa eine Slice-Kennung in einem ADR-Körper), die der
link-basierte Scan nicht sieht. Eine Klasse kann daher zusätzlich ein
**`token`-Muster** (Regex) tragen, das Referenzen auf diese Klasse als Token
erkennt. Sie kann ein `token`-Muster auch **ausschließlich** tragen, ohne
Pfad-Muster — ein **Token-Ziel**: die Klasse hat dann keine Mitglieder, ihr
Gegenstand ist eine Zeichenkette statt eines Dokuments (etwa ein Commit-Hash
oder ein Code-Modul-Pfad), und eine Regel, die sie als **Quelle** nennt, kann
nie feuern. Ohne Pfad-Muster **und** ohne `token`-Muster ist eine Klasse
inert. Tritt im Körper eines Dokuments der Klasse A ein `token` der Klasse B
auf — außerhalb Fenced-Code, außerhalb `exclude-sections` und außerhalb von
Markdown-Links (die deckt der Link-Scan ab) —, gilt das als Referenz A → B;
eine verbotene Kante erzeugt `matrix-forbidden` in der **Token-Form**.

**Provenance-Marker.** Eine verbotene Token-Referenz wird **ausgenommen**, wenn
auf derselben Zeile der Marker `<!-- d-check:status-provenance -->` steht — die
explizite Autor-Deklaration „dies ist Provenance/Verifikations-Zeiger, keine
Entscheidungsgrundlage". Das ist `matrix`' **erster** Zeilen-Marker und kehrt die
bisherige „nur strukturelle Ausnahmen"-Haltung von
[`DC-FA-MTX-001`](#dc-fa-mtx-001--referenzmatrix-zwischen-dokumentklassen-modul-matrix)
bewusst um — als **benannte, semantische** Ausnahme (näher an
`allow-supersede-lineage` als an einem generischen Stummschalt-Marker); der
begleitende Architektur-Entscheid hält die Begründung fest. Die Deklaration ist
Selbst-Auskunft → ihre **Ehrlichkeit** (echte Provenance vs. getarnte
Entscheidungsgrundlage) bleibt Reviewer-Sache. **Links** bleiben markerlos:
legitime Provenance ist ein stabiler Token, kein Datei-Link, und Provenance
unter `## Geschichte`/Historie deckt bereits `exclude-sections` ab.

**Grandfathering.** Eine Datei, die ein `matrix.exempt-paths`-Glob matcht, wird
von `matrix` ganz übersprungen. Zweck: bereits `Accepted`-ADRs sind immutabel
und können nicht nachträglich markiert werden; sie werden grandfathered, neue
Dokumente ab Einführung tragen die Deklaration. Ohne `token`/`exempt-paths` ist
der Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)).

**Instanz-Identitäts-Ausnahme (opt-in).** Eine verbotene Klassen-Regel trifft
heute jede Token-Referenz gleich, ob die Quelldatei die **eigene** Instanz des
Ziels zitiert (etwa ein Slice, der seinen eigenen Review-Report nennt — beide
wandern gemeinsam ins selbe Archiv, harmlos) oder eine **fremde** (ein Zitat auf
eine andere, ggf. bereits archivierte Instanz — real ein Risiko für
Archivierungs-Werkzeuge). Der Unterschied ist **instanzbasiert**, nicht
klassenbasiert — dieselbe Figur wie die Supersede-Lineage-Ausnahme
([`DC-FA-MTX-001`](#dc-fa-mtx-001--referenzmatrix-zwischen-dokumentklassen-modul-matrix)),
hier auf die Klassen-Regelprüfung (`matrix-forbidden`, Token-Form) statt auf die
Status-Prüfung angewandt. Ist `allow-if-same-id` auf einer Regel gesetzt, wird
das **bereits vorhandene** `token`-Muster der beteiligten Klassen doppelt
genutzt: gegen den **Fließtext** (wie bisher, zur Fund-Erkennung) und gegen den
**repo-wurzel-relativen Pfad der Quelldatei** (neu, zur Instanz-Ermittlung der
Quelle). Trägt das `token`-Muster **genau eine** Capture-Gruppe, ist ihr Wert die
Instanz-ID; matcht der Quell-Pfad das eigene `token`-Muster der Quell-Klasse
**und** stimmt die gewonnene Quell-ID — nach Trim, case-sensitiv — mit der
Capture-Gruppen-ID des gefundenen Ziel-Tokens überein, wird der Fund
ausgenommen. Matcht der Quell-Pfad das eigene Muster nicht (keine Instanz-ID
ermittelbar) oder weichen die IDs ab, bleibt es beim `matrix-forbidden`-Befund —
**ohne eindeutige Korrelation keine Freigabe**. Die Ausnahme wirkt ausschließlich
auf die Token-Form von `matrix-forbidden`; Link-Referenzen und `matrix-inactive`
sind unberührt. **Fehlkonfiguration ist fail-closed am Config-Rand:** `allow-if-
same-id: true` auf einer Regel, deren `from`- oder `to`-Klasse kein `token`
trägt oder dessen Regex nicht **genau eine** Capture-Gruppe hat, ist ein
Konfigurationsfehler (Exit 2, Regel und fehlende Klasse benannt) — eine
Instanz-Ausnahme, die nie greifen kann, wird nicht still geladen. Ohne das Feld
ist der Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)).

**Akzeptanzkriterien:**

- **Happy Path:** Given eine Klasse `slice` mit `token: 'slice-\d{3}'`, eine verbotene Regel `{from: adr, to: slice}` und ein ADR-Körper, der eine Slice-Kennung **mit** `<!-- d-check:status-provenance -->` auf derselben Zeile nennt, when das Modul `matrix` läuft, then kein Befund.
- **Boundary:** Given dieselbe Konfiguration und derselbe ADR-Körper **ohne** Marker, when das Modul läuft, then ein `matrix-forbidden`-Befund (Token-Form) mit Nennung beider Klassen.
- **Negative:** Given eine Datei, die ein `matrix.exempt-paths`-Glob matcht und einen unmarkierten verbotenen Token trägt, when das Modul läuft, then kein Befund (grandfathered).
- **Instanz-Identität Happy:** Given zwei Klassen `slice`/`review` mit je `token: 'slice-(\d{3})'` bzw. `token: 'review-slice-(\d{3})'`, eine Regel `{from: slice, to: review, allow: false, allow-if-same-id: true}` und eine Quelldatei `slice-<NNN>-x.md`, die im Körper `review-slice-<NNN>-y.md` (dieselbe Kennung) als Token nennt, when das Modul läuft, then kein Befund — Quell- und Ziel-ID stimmen überein.
- **Instanz-Identität Boundary:** Given dieselbe Konfiguration und dieselbe Quelldatei, die stattdessen `review-slice-<MMM>-y.md` (eine **andere** Kennung) nennt, when das Modul läuft, then ein `matrix-forbidden`-Befund (Token-Form) — die IDs weichen ab.
- **Instanz-Identität Negative (keine Korrelation):** Given dieselbe Regel und eine Quelldatei, deren **eigener** Pfad das `token`-Muster der Quell-Klasse nicht matcht (z. B. außerhalb des erwarteten Namensschemas, aber innerhalb `classes[].paths`), die denselben Token wie im Happy-Fall nennt, when das Modul läuft, then bleibt der `matrix-forbidden`-Befund — ohne ermittelbare Quell-ID keine Freigabe.
- **Instanz-Identität Fehlkonfiguration:** Given eine Regel mit `allow-if-same-id: true`, deren `to`-Klasse kein `token` trägt (oder dessen Regex keine oder mehr als eine Capture-Gruppe hat), when die Konfiguration geladen wird, then ein Konfigurationsfehler (Exit 2) statt eines stillen No-op.
- **Instanz-Identität Default:** Given keine `allow-if-same-id`-Angabe (Default aus), when das Modul über dieselben Dateien läuft, then ist der Befundsatz bit-genau wie ohne das Feature.

**Out-of-Scope:** Marker für **Link**-Referenzen (Links bleiben strukturell, `matrix-forbidden` ohne Ausnahme); die semantische Beurteilung „Provenance vs. Entscheidungsgrundlage" (sie steht hinter dem Marker und bleibt Reviewer-Sache, kein Linter-Urteil); Token-Erkennung für ohnehin link-pflichtige Kennungen (`ADR-`/`MR-`/`DC-` sind über `ids` Links — die Token-Erkennung zielt auf bare Kennungen ohne Linkpflicht); die Instanz-Identitäts-Ausnahme gilt ausschließlich der **Token-Form** von `matrix-forbidden` — eine **Link**-Referenz (z. B. ein Slice, der seinen eigenen Review per Markdown-Link nennt) bleibt strukturell geprüft, ohne Instanz-Ausnahme; sie erkennt Ablösungen/Zugehörigkeit ausschließlich über den **Pfad** der Quelldatei (keine deklarierten Felder wie bei `allow-supersede-lineage` — ein Slice trägt keine „**MeinReview:**"-Zeile, die Korrelation liegt in der Namenskonvention).

---

### DC-FA-EXT-001 — Externe Links (Modul `external`, opt-in)

**Beschreibung:** Nur bei explizit aktiviertem Modul werden `http:`-
und `https:`-Links per HTTP-Request (HEAD, Fallback GET) auf
Erreichbarkeit geprüft, mit konfigurierbarem Timeout (Default 10 s,
einstellbar über die Konfigurationsdatei) und begrenzter Parallelität.
Redirects (HTTP 301/302/303/307/308) werden bis zu fünf Stationen
gefolgt; längere Ketten erzeugen einen Befund. Das Modul ist nie Teil
der Default-Module —
Netzwerkzugriffe erfolgen ausschließlich opt-in.

**Akzeptanzkriterien:**

- **Happy Path:** Given ein Link auf eine erreichbare URL (HTTP-Status < 400), when das Modul `external` aktiviert ist, then kein Befund.
- **Boundary:** Given das Modul ist *nicht* aktiviert, when `d-check` in einer Umgebung ohne Netzwerk läuft, then erfolgt kein einziger Netzwerkzugriff und externe Links erzeugen keine Befunde.
- **Negative:** Given ein Link, der HTTP 404 liefert oder ins Timeout läuft, when das Modul aktiviert ist, then ein Befund mit Grund (Statuscode bzw. „Timeout").

**Out-of-Scope:** Link-Rotting-Archivierung, Redirect-Ketten-Bewertung, Authentifizierung gegen geschützte URLs.

---

### DC-FA-CODE-001 — Explizite Pfade in Inline-Code (Modul `codepaths`, opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `codepaths` werden
Inline-Code-Spans geprüft, deren Inhalt ein expliziter relativer Pfad
ist: beginnend mit `./` oder `../` (immer) oder mit einem der
konfigurierten Wurzel-Präfixe (z. B. `docs/`, `tools/` — relativ zur
Repository-Wurzel). Vor der Prüfung wird der Wert normalisiert:
umschließende Anführungszeichen und schließende Satzzeichen entfallen
(`` `../foo.md,` `` prüft `../foo.md`). Das Ziel muss nach <!-- d-check:ignore (Beispiel im Anforderungstext) -->
Pfadauflösung existieren und innerhalb der Repository-Wurzel liegen;
Fragment-Teile (`#…`) werden abgetrennt, und bei Markdown-Zielen wird
der Anker zusätzlich gegen die gültige Anker-Menge der Zieldatei geprüft
(Heading-Slugs und Inline-HTML-Anker) — gleiches Verfahren wie
[`DC-FA-ANCH-001`](#dc-fa-anch-001--heading-anker-validierung-modul-anchors).
Werte mit Whitespace,
Platzhalter-/Glob-Zeichen oder Ellipsen gelten nicht als Pfad
(konservative Erkennung); Vorkommen in Fenced-Code-Blöcken werden
nicht geprüft. Der Marker `d-check:ignore` auf derselben Zeile nimmt sie von
**genau dieser** Prüfung aus. Er gilt nur **in einem HTML-Kommentar** und nur
**außerhalb** von Fences und Inline-Code — blank oder in Backticks ist er eine
**Erwähnung** (§Achsen-Abgrenzung); die Begründung in der Klammer ist empfohlen.
Bewusst nicht existierende Beispiel-Pfade
(etwa Angriffs-Beispiele in Lehrtexten) sind kein Fehler, sondern
eine zu dokumentierende Absicht. Für alle anderen Module existiert
kein Opt-out-Marker: deterministische Befunde werden behoben, nicht
unterdrückt. Zusätzlich nimmt eine optionale `exempt-paths`-Glob-Liste
(Syntax wie `scan.ignore`, relativ zur Repository-Wurzel) **ganze Dateien**
von der `codepaths`-Prüfung aus — datei-weit, unabhängig von den
Wurzel-Präfixen; dasselbe Datei-Ventil wie bei
[`DC-FA-ID-001`](#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids),
komplementär zum zeilenweisen `d-check:ignore`-Marker (typischer Fall:
Review-Reports, die naturgemäß `Datei:Zeile`/Pfade zitieren). Schließlich gilt für
`codepaths` das **geteilte Referenz-Ventil** `ignore-refs`
([`DC-FA-REF-001`](#dc-fa-ref-001--geteiltes-referenz-ventil-ignore-refs-mit-quell-skopus)),
das **bestimmte Ziel-Pfade** referenz-weit von der Existenz-/Anker-Prüfung ausnimmt
(Register bewusst entfernter/historischer Artefakte); die frühere modul-lokale Liste
`codepaths.ignore-refs` bleibt als **Alias** gültig (kein Config-Bruch). Die drei
Ventil-Achsen dieses Moduls: Zeile (`d-check:ignore`), Datei (`exempt-paths`), Ziel
(`ignore-refs`).

Optional verifiziert `codepaths` bei aktivem `check-lines` (Default aus,
byte-identisch) zusätzlich die **Zeilen-Referenz** eines Pfads: trägt der Wert ein
`:<von>`- oder `:<von>-<bis>`-Suffix (`datei:zeile`-Konvention), muss die Zieldatei
existieren und mindestens `<bis>` Zeilen haben — sonst `citation-out-of-range` — und
`<von> ≤ <bis>` erfüllen — sonst `citation-inverted-range`. Das fängt **Zitat-Fäule**
nach einem Tag-Bump (die Zeile zeigt hinter das Datei-Ende) und invertierte/vertippte
Bereiche. Ohne `check-lines` bleibt das Verhalten unverändert: wie bisher wird nur ein
einzelnes `:<zahl>` abgetrennt (ein Bereich `:<von>-<bis>` bleibt dabei unberührt) —
byte-identisch. Der Zeilen-Check setzt die bestehende Existenz-Prüfung voraus (fehlende
Datei bleibt `codepath-missing`).

**Akzeptanzkriterien:**

- **Boundary (Marker in Inline-Code ist Erwähnung):** Given eine Zeile, die den Zeilen-Marker in **Backticks** nennt und daneben einen nicht auflösbaren Pfad in Inline-Code trägt, when das Modul läuft, then **ein Befund** `codepath-missing` — dieselbe Zeile mit **freiem** Marker meldet keinen (Gegenprobe). **Benannte Grenze:** eine Code-Spanne desselben Absatzes verschluckt auch einen freien Marker (Falsch-Rot), und ein unpaariger Backtick weiter oben im Absatz kippt die Parität, sodass eine Erwähnung doch wirkt (stilles Grün).
- **Boundary (Form folgt der Eingabe):** Given eine Zeile mit **blankem** Marker (ohne Kommentar-Klammer) und einem nicht auflösbaren Pfad bzw. einer unverlinkten Kennung, when `codepaths` bzw. `ids` läuft, then **ein Befund** — dieselbe Zeile mit `<!-- d-check:ignore -->` meldet keinen (Gegenprobe). Given dieselbe Zeile bei `versions`, then **kein** Befund: dort ist der Marker ein **Token**. Given eine **Diagramm-Fence-Zeile** (oder die Öffnungszeile) mit blankem Token und einer undefinierten Kennung, when `diagrams` läuft, then **kein** Befund — eine Prosa-Zeile ist dort nie Eingabe, das Kriterium braucht deshalb seine eigene Konstellation. **Konservativ:** ein `>` im Kommentar vor dem Marker lässt ihn nicht gelten.
- **Happy Path:** Given ein Inline-Code-Span `` `docs/plan/adr/` `` auf ein existierendes Verzeichnis und das konfigurierte Präfix `docs/`, when das Modul `codepaths` läuft, then kein Befund.
- **Boundary:** Given ein Inline-Code-Span mit nicht existierendem Pfad und ein Kommentar `d-check:ignore` auf derselben Zeile, when das Modul läuft, then kein Befund — und der Marker hat keinerlei Wirkung auf Befunde anderer Module derselben Zeile.
- **Negative:** Given ein Inline-Code-Span `` `../fehlt.md` ``, dessen Ziel nicht existiert (oder die Repository-Wurzel verlässt), when das Modul läuft, then ein Befund mit Datei, Zeile, Ziel und Grund, Exit-Code 1.
- **Ventil (exempt-paths):** Given ein Inline-Code-Span mit nicht existierendem Pfad in einer Datei, die ein `codepaths.exempt-paths`-Glob matcht, when das Modul läuft, then kein Befund — und ohne gesetztes `exempt-paths` ist der Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)).
- **Ventil (ignore-refs):** Given ein Inline-Code-Span auf einen nicht existierenden Pfad, der ein `codepaths.ignore-refs`-Glob matcht, when das Modul läuft, then **kein** Befund — referenz-weit, auch in einer sonst geprüften Datei; ein nicht von `ignore-refs` gedeckter fehlender Pfad bleibt `codepath-missing`, und ohne gesetztes `ignore-refs` ist der Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)).
- **Zeilen-Check (out-of-range):** Given `check-lines: true` und ein Inline-Code-Span `` `docs/a.md:999` `` auf eine existierende Datei mit weniger als 999 Zeilen, when das Modul läuft, then ein Befund `citation-out-of-range`; ohne `check-lines` (Default) ist der Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)).
- **Zeilen-Check (inverted):** Given `check-lines: true` und ein Span `` `docs/a.md:20-10` `` (`von > bis`), when das Modul läuft, then ein Befund `citation-inverted-range`.

**Out-of-Scope:** Pfad-Erkennung im Fließtext ohne Inline-Code; Pfade in Fenced-Code-Blöcken; Opt-out-Marker für andere Module; semantische Prüfung, ob der referenzierte **Inhalt** an der Zeile passt (das prüft das Modul `citations`, [`DC-FA-CITE-001`](#dc-fa-cite-001--verbatim-zitat-verifikation-modul-citations-opt-in)); Zeilen-Granularität von `exempt-paths` (datei-weit wie `ids`; für Zeilen der `d-check:ignore`-Marker).

---

### DC-FA-CITE-001 — Verbatim-Zitat-Verifikation (Modul `citations`, opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `citations` wird ein per Direktive
`d-check:cite` ausgezeichnetes **Zitat** gegen die von ihm zitierte Quell-Spanne
geprüft — die Zusage „wortgleich" wird von einer Behauptung zu einem **gemessenen
Property**. Die Direktive ist ein HTML-Kommentar
`<!-- d-check:cite <pfad>:<von>-<bis> -->` unmittelbar vor dem Zitat: einem
`>`-Blockquote **oder** dem folgenden inline-Zitat-Span (`„…"` / `"…"`) — die realen
Zitate stehen **inline** und beim Verfassen umgebrochen, nicht als `>`-Blöcke.
**Was „unmittelbar" heißt, ist genau bestimmt:** Leerzeilen trennen **nicht** —
die Direktive paart mit dem nächsten nicht-leeren Kandidaten, auch über mehrere
Leerzeilen hinweg. Ein **Fenced-Block** dagegen trennt: liegt einer zwischen
Direktive und Kandidat, folgt der Direktive kein Zitat, und das ist der
fail-closed-Fall, keine Paarung über den Block hinweg. Das
Modul liest die Zeilen `<von>`–`<bis>` der Zieldatei und vergleicht sie mit dem
Zitattext **whitespace-normalisiert** (Läufe aus Leerzeichen/Umbruch → ein
Leerzeichen): der normalisierte Zitattext muss ein **zusammenhängender Teilstring**
der normalisierten Quell-Spanne sein. So bleibt der Vergleich zeichengenau auf dem
**Inhalt** (Markdown-Auszeichnung, Satzzeichen, Groß-/Kleinschreibung zählen),
tolerant nur gegenüber Umbruch — ein mitten in der Zeile beginnendes/endendes,
re-wrapptes Zitat besteht, jede echte Wort-Abweichung bricht (`citation-mismatch`).
Das Modul hat eine **eigene** Erkennung (es parst die Direktive) und teilt die
Pfad-/Zeilen-Auflösung von `codepaths`/`links`
([`DC-FA-CODE-001`](#dc-fa-code-001--explizite-pfade-in-inline-code-modul-codepaths-opt-in));
strikt opt-in, hermetisch (nur Datei-Lesen, kein git/Netz —
[`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)) und
default-aus **byte-identisch** ([`DC-QA-02`](#dc-qa-02--determinismus)).
**Was als Direktive gilt, ist eine Prosa-Frage und wird geteilt beantwortet:**
die Direktive wirkt nur **außerhalb** von Fenced-Blöcken **und außerhalb von
Inline-Code** — die Syntax in Backticks ist eine **Erwähnung**, keine Direktive,
und trägt eine Zeile beides, gilt die freie. So bleibt die Dokumentation der
Direktive dokumentierbar, ohne den Lauf abzubrechen. Der **Zitattext** dagegen
wird **roh** verglichen: dort sind die Bytes der Gegenstand, nicht ihre
Prosa-Rolle. **Preis, benannt, und er reicht weiter als „steht in Backticks":**
eine **echte** Direktive wird still übersprungen, sobald eine Code-Spanne
**desselben Absatzes** sie umschließt — die Spanne darf eine Zeile vorher öffnen
und eine Zeile später schließen, die Direktive selbst unverklammert dazwischen
stehen. Es ist derselbe Preis, den jedes prosa-lesende Modul zahlt. **Zwei
weitere Grenzen, die derselben Wahl folgen:** ein Pfad in Backticks wird durch
das Strippen zum **fehlenden** Pfad und damit fail-closed statt zu einem Befund
mit leerem Ziel; und eine Code-Spanne zwischen Kommentar-Öffner und Marker
verschwindet ebenso — sie kann eine Direktive damit **erzeugen**. **Die
Ziel-Seite trägt keine dieser Zusagen:** die zitierte Quell-Spanne wird **roh
und typunabhängig** gelesen, ohne Fence-Bewusstsein und ohne Strippen, und die
Zieldatei muss weder Markdown sein noch in der Scan-Menge liegen — `scan.ignore`
gilt der **prüfenden** Datei, nicht dem Ziel.
**Zitat-Fäule** (Zieldatei fehlt bzw. Spanne über das Datei-Ende ⇒
`citation-out-of-range`; `von > bis` ⇒ `citation-inverted-range`) ist ein **Befund**
(kohärent zum `codepaths`-Zeilen-Check), Exit 1. **Fail-closed** (Exit 2) nur bei
strukturell **unbrauchbarer** Direktive (malformter Span, kein folgendes Zitat); ein
Repo-Escape des Ziels ist wie bei `codepaths`/`links` ein Befund. `d-check` kennt
damit **zwei** Direktiven. Ihre Platzierung ist **nicht** dieselbe, und das ist
eine benannte Grenze: die Zitat-Direktive wirkt nur außerhalb von Fences und
außerhalb von Inline-Code (oben), die Ventil-Direktive des Moduls
[`DC-FA-CODE-001`](#dc-fa-code-001--explizite-pfade-in-inline-code-modul-codepaths-opt-in)
wird weiterhin auf der **rohen** Zeile erkannt und wirkt damit auch aus einer
Backtick-Spanne heraus. Dieselbe Frage — *ist das eine Direktive* — hat im
Produkt derzeit zwei Antworten; welche bleibt, ist offen.

**Akzeptanzkriterien:**

- **Happy Path:** Given eine Direktive `<!-- d-check:cite a.md:3-4 -->` vor einem Zitat, dessen whitespace-normalisierter Text ein Teilstring der normalisierten Zeilen 3–4 von `a.md` ist — auch wenn das Zitat mitten in Zeile 3 beginnt, in Zeile 4 endet oder anders umbricht, when das Modul `citations` läuft, then kein Befund.
- **Negative:** Given denselben Aufbau, aber der Zitattext weicht in mindestens einem Wort/Zeichen ab (nicht nur Whitespace), when das Modul läuft, then ein Befund `citation-mismatch` (Datei, Zeile, Ziel), Exit-Code 1.
- **Boundary (Fenced-Block trennt):** Given eine `d-check:cite`-Direktive, zwischen der und dem Zitat ein **Fenced-Block** liegt, when das Modul läuft, then **kein** Zitat gilt als gefunden und der Lauf bricht **fail-closed** ab (Exit 2) — dieselbe Datei **ohne** den Block paart normal. Leerzeilen dazwischen trennen dagegen **nicht**.
- **Boundary (Zitat-Fäule = Befund, nicht fail-closed):** Given eine `d-check:cite`-Direktive, deren Spanne die Zieldatei überschreitet (Zitat-Fäule nach einem Tag-Bump), when das Modul läuft, then ein Befund `citation-out-of-range`, Exit-Code 1 — **kohärent** zum `codepaths`-Zeilen-Check, **nicht** Exit 2; ein ungültiger Bereich (`von > bis`) ⇒ `citation-inverted-range`. Fail-closed (Exit 2) bleibt der malformten Direktive bzw. dem fehlenden folgenden Zitat vorbehalten; ohne `citations`-Modul ist jeder Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)).
- **Boundary (Inline-Code ist Erwähnung, nicht Direktive):** Given eine Datei, die die Direktiv-Syntax in **Inline-Code** schreibt — auch wohlgeformt und auch über eine absatzweite Backtick-Spanne umgebrochen —, when das Modul läuft, then **kein** Befund und **kein** fail-closed; dieselbe Direktive **ohne** Backticks wird geprüft (Gegenprobe), und trägt eine Zeile beides, gilt die **freie** Direktive — nicht die zuerst stehende Erwähnung.
- **Boundary (der Preis reicht bis zur Absatzgrenze):** Given eine **freie**, unverklammerte Direktive, die von einer Code-Spanne **desselben Absatzes** umschlossen wird (Spanne öffnet eine Zeile vorher, schließt eine Zeile später), when das Modul läuft, then **kein** Befund — dieselbe Datei **ohne** die zwei Backticks meldet ihn (Gegenprobe). Given eine Direktive, deren **Pfad** in Backticks steht, then **fail-closed** (fehlender Pfad), nicht ein Befund mit leerem Ziel.

**Out-of-Scope:** Zitate ohne `d-check:cite`-Direktive (das Modul prüft nur ausgezeichnete Zitate — kein Prosa-Scanning); sehr kurze Zitate (< 16 Zeichen normalisiert) — zu schwache Teilstring-Diskriminierung, ungeprüft; Normalisierung über Whitespace/Umbruch hinaus (Markdown-Auszeichnung, Satzzeichen, Groß-/Kleinschreibung zählen); freie Zahlen und Prosa-Quantoren mit externer Grundwahrheit („42 Dateien im ZIP", „fast alle") — bleiben Review-Territorium.

---

### DC-FA-SPAN-001 — Markdown-Span-Artefakte (Modul `spans`, opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `spans` werden **drei**
deterministische Artefakt-Klassen gemeldet, bei denen Markdown auf
GitHub nachweislich anders rendert, als der Quelltext nahelegt:

1. **Ungeschlossene Code-Spans** (`span-unclosed`): eine öffnende
   Backtick-Folge, die unmittelbar von Nicht-Whitespace gefolgt wird
   und im Absatz keine gleich lange schließende Folge findet
   (Absatzgrenzen: Leerzeile und Fence — dieselbe Absatz-Semantik wie
   die Vorverarbeitung der übrigen Module). Solche Opener kippen die
   Backtick-Parität des restlichen Absatzes; nachfolgende Links und
   Kennungen rendern zerrissen. Alleinstehende Backtick-Folgen
   (beidseitig Whitespace oder Zeilenrand) gelten als beabsichtigt
   literal und sind kein Befund (konservative Erkennung).
2. **Verschachtelte Link-Artefakte** (`span-nested-link`): Link-Syntax
   im Linktext eines weiteren Links (schließende Ziel-Klammer
   unmittelbar gefolgt von einer weiteren Linktext-Schließung mit
   Ziel-Öffnung) außerhalb von Fences und Code-Spans — für Leser
   sieht das wie ein Link aus, wird aber nur teilweise als Link
   geparst. Eine **Bildreferenz als Linktext** (Badge-Muster) ist
   legales Markdown und kein Treffer.
3. **Unbalancierter Fenced-Code-Block** (`fence-unclosed`): eine
   Fence-Öffnung, die bis zum **Dateiende** keinen Schluss findet.
   Alles dahinter gilt der Vorverarbeitung als Code und wird
   übersprungen — der Autor schaltet damit unbemerkt die Prüfung des
   Restdokuments ab. Es ist dieselbe Aussage wie Klasse 1, eine Ebene
   höher: eine Öffnung ohne Schluss, die alles Folgende umdeutet.
   **Reichweite ist die Datei, nicht der Absatz** (ein Fence kennt
   keine Absatzgrenze — er *ist* eine).

   Was ein *Schluss* ist, liest d-check an zwei Stellen verschieden:
   der naive Toggle zählt jede Fence-Zeile, der CommonMark-Schluss
   verlangt gleiches Zeichen und mindestens gleiche Länge; welche die
   richtige ist, bleibt bewusst offen. Der Befund wertet
   **beide** aus und meldet, sobald **eine** von beiden am Dateiende
   offen steht — denn genau dann überspringt mindestens ein Modul den
   Rest. Nur eine auszuwerten hieße, die andere unbewacht zu lassen.

   Der Befund steht an der Öffnungszeile der strengen Lesart, wenn diese
   offen ist, sonst an der zuletzt öffnend gewerteten Zeile. In beiden Fällen
   ist das eine **Fundstelle**, nicht zwingend die Reparaturstelle: welche von
   mehreren Öffnungen fehlt, ist grundsätzlich nicht entscheidbar. Bei reiner
   Paritätskippung sind gleich lange Öffner ununterscheidbar; aber auch die
   strenge Lesart zeigt daneben, sobald eine längere Fence-Zeile eine kürzere
   Öffnung geschlossen hat und erst eine spätere Öffnung offen bleibt.

   **Grenze:** die Prüfung greift nur auf Dateien im Scan-Scope. Zwei Klassen
   von Dateien liegen systematisch daneben — Module, die ihre Eingabe selbst
   benennen (Post-Pässe über deklarierte Verzeichnisse), und **Zieldateien**
   außerhalb der Scan-Wurzeln, aus denen Module lesen: `matrix` den Status,
   `anchors` und `codepaths` die Slugs, `diagrams` und `versions` ihre
   deklarierten Quellen, `pins` die gehashte Heading-Section. Bei `pins` ist die
   Folge **still**: verdeckt ein offener Fence die Überschrift, ist der Anker
   unauflösbar, und die Drift-Prüfung entfällt kommentarlos statt zu melden.

   **Ebenfalls außerhalb:** der eingerückte Code-Block (vier Leerzeichen). Er
   ist in keiner Lesart modelliert — Fence-Zeilen darin zählen wie überall, und
   eine gerade Anzahl davon verschluckt den Text dazwischen, ohne dass eine
   Lesart unbalanciert endet.

Der Befund nennt Datei, Zeile (Opener- bzw. Muster-Zeile), den Grund
und als Ziel je nach Klasse die betroffene Backtick-Folge (Klasse 1),
das Muster (Klasse 2) oder die getrimmte Fence-Zeile samt Infozeile
(Klasse 3). Es gilt die
allgemeine Opt-out-Regel unverändert: deterministische Befunde werden
behoben, nicht unterdrückt — der Zeilen-Marker `d-check:ignore`
bleibt auf das Modul `codepaths` beschränkt
([`DC-FA-CODE-001`](#dc-fa-code-001--explizite-pfade-in-inline-code-modul-codepaths-opt-in)).

**Akzeptanzkriterien:**

- **Happy Path:** Given ein Absatz mit ausschließlich balancierten Code-Spans — auch solchen, die einen Zeilenumbruch enthalten —, when das Modul `spans` läuft, then kein Befund.
- **Boundary:** Given eine alleinstehende literale Backtick-Folge (beidseitig Whitespace), when das Modul läuft, then kein Befund.
- **Negative:** Given ein Listenpunkt, dessen öffnende Backtick-Folge unmittelbar vor Nicht-Whitespace steht und im Absatz ungeschlossen bleibt, when das Modul läuft, then ein Befund `span-unclosed` mit Datei, Zeile und Grund, Exit-Code 1.
- **Negative (unbalancierter Fence):** Given eine Datei, deren Fence-Öffnung bis zum **Dateiende** keinen Schluss findet, when das Modul läuft, then ein Befund `fence-unclosed` an der **Öffnungszeile**, Exit-Code 1 — unabhängig davon, ob dahinter noch Inhalt steht.
- **Negative (nur eine Lesart offen):** Given eine Datei, in der eine Backtick-Fence von einer Tilden-Zeile „geschlossen“ wird — für den naiven Toggle balanciert, für den CommonMark-Schluss offen —, when das Modul läuft, then ein Befund `fence-unclosed`, Exit-Code 1.
- **Boundary (balanciert):** Given eine Datei mit beliebig vielen, jeweils **unter beiden Lesarten** geschlossenen Fences — einschließlich einer legalen Verschachtelung, in der ein längerer Fence einen kürzeren zeigt —, when das Modul läuft, then **kein** `fence-unclosed`.
- **Boundary (Einrückung):** Given eine Fence-Zeile, die mit Unicode-Whitespace statt Space/Tab eingerückt ist, when das Modul läuft, then zählt sie **nicht** als Fence — dieselbe Trimmung wie die Vorverarbeitung, sonst bewachte der Befund einen anderen Automaten als den bewachten.

**Out-of-Scope:** Emphasis-/Bold-Artefakte (`*`, `_`); Syntaxfehler in Fenced-Code-Blöcken; Reference-Style-Definitionen; automatische Korrektur; ein Opt-out-Marker für dieses Modul.

---

### DC-FA-HOST-001 — Host-lokale absolute Pfade (Modul `hostpaths`, opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `hostpaths` werden
Pfade gemeldet, die ein Maschinen-Layout statt einer Repo-Struktur
beschreiben — sie funktionieren nur auf einem konkreten Host und leaken
dessen Verzeichnis-Aufbau. Erkannt werden:

1. **Unix-Host-Präfixe** als erstes Segment eines absoluten Pfads
   (Default-Liste, als Wurzel-Verzeichnisnamen deklariert:
   Development, home, Users, Volumes, mnt, media; per
   `hostpaths.prefixes` ersetzbar — tmp gehört bewusst nicht dazu: ein
   POSIX-Standard-Laufzeitort, dessen Erwähnung legitime Betriebs-Doku
   ist; ein Präfix-Name mit Schrägstrich oder Tilde ist ein
   Konfigurationsfehler),
2. **Home-relative Pfade** — Tilde, Schrägstrich und ein erstes
   Segment, das **nicht** mit einem Punkt beginnt. Das Verzeichnis-Layout
   unterhalb des Home-Verzeichnisses wählt jede Person selbst; Segmente
   mit führendem Punkt sind dagegen Werkzeug-Konventionen (etwa
   `~/.config`), die auf jedem Host gleich lauten, und bleiben still. Ein
   Home-relativer Pfad wird in voller Form und genau einmal gemeldet,
   auch wenn sein erstes Segment zugleich ein Unix-Präfix-Name ist,
3. **Variablen-Home-Pfade** — nur mit gesetztem `hostpaths.variables`: `$NAME/…`, `${NAME}/…` und `"$NAME"/…` für einen dort genannten Namen, mit demselben ersten Segment wie bei der Tilde (ein Punkt-Segment bleibt still); die nackte Variable, ein längerer Name, eine Ausdrucks-Form wie `${HOME:-/tmp}/…` und andere Schreibweisen (Windows-`%NAME%`) treffen nicht,
4. **Windows-Laufwerkspfade** (Laufwerksbuchstabe, Doppelpunkt,
   Backslash) und **UNC-Pfade** (doppelter Backslash plus
   Servername) — beide immer, nicht konfigurierbar.

Geprüft werden Prosa-Zeilen **einschließlich Inline-Code** (dort
leben solche Pfade typischerweise); Fenced-Code-Blöcke sind
ausgenommen — Beispiel- und Lehrinhalte mit bewussten Host-Pfaden
gehören in Fences. Vorbedingung ist eine Wortgrenze (kein
unmittelbar vorangehendes URL-, Pfad- oder Wortzeichen, vor einem
Home-relativen Pfad auch keine Tilde, vor einem Variablen-Pfad weder `$` noch Backslash); schließende Satzzeichen werden vom gemeldeten Pfad
abgetrennt. Grund-Code `hostpath-forbidden` mit Datei, Zeile und
gefundenem Pfad. Es gibt **keinen Zeilen-Marker** (der Zeilen-Marker
`d-check:ignore` bleibt auf andere Module beschränkt,
[`DC-FA-CODE-001`](#dc-fa-code-001--explizite-pfade-in-inline-code-modul-codepaths-opt-in)) —
die Auswege sind Fences für beabsichtigte Beispiele, die Präfixliste
und ein **Ziel-Ventil** für repo-spezifische Sonderfälle:
`hostpaths.exempt-targets` ist eine Glob-Liste über den gemeldeten
(normalisierten) Pfad; ein Unix-, Home-relativer oder Variablen-Fund, den ein
Glob trifft, entfällt. Für Windows- und UNC-Funde gilt das Ventil
nicht — beide Muster bleiben fest. Ohne den Schlüssel ist der
Befundsatz byte-identisch
([`DC-QA-02`](#dc-qa-02--determinismus)); ein leeres, ungültiges oder
weder mit Schrägstrich noch mit Tilde noch mit einer in `hostpaths.variables` genannten Variablen beginnendes Glob ist ein
Konfigurationsfehler.

**Akzeptanzkriterien:**

- **Happy Path:** Given Dokumentation, deren Pfad-Angaben relativ oder Repo-Wurzel-absolut sind, when das Modul `hostpaths` läuft, then kein Befund.
- **Boundary:** Given ein host-lokaler absoluter Pfad innerhalb eines Fenced-Code-Blocks, when das Modul läuft, then kein Befund.
- **Negative:** Given eine Prosa-Zeile oder ein Inline-Code-Span mit einem Pfad unterhalb eines deklarierten Host-Präfixes, when das Modul läuft, then ein Befund `hostpath-forbidden` mit Datei, Zeile, Pfad und Grund, Exit-Code 1.
- **Home-relativ (Negative):** Given eine Prosa-Zeile mit Tilde, Schrägstrich und einem Segment ohne führenden Punkt, when das Modul läuft, then genau ein Befund `hostpath-forbidden` mit dem vollständigen Pfad samt Tilde.
- **Home-relativ (Boundary):** Given eine Tilde vor einem Punkt-Segment, eine nackte Tilde mit Schrägstrich, eine Tilde mit Benutzername, eine Tilde als „ungefähr" oder eine Tilde in einem URL-Pfad, when das Modul läuft, then kein Befund.
- **Home-relativ (kein Verlust):** Given ein absoluter Host-Pfad, dem eine Tilde unmittelbar vorausgeht, ohne selbst Teil eines Home-relativen Pfads zu sein (durchgestrichen, an einem Wort klebend), when das Modul läuft, then wird er gemeldet wie ohne die Erweiterung.
- **Ziel-Ventil:** Given `hostpaths.exempt-targets` mit einem Glob, das einen gefundenen Unix-, Home-relativen oder Variablen-Pfad trifft, when das Modul läuft, then entfällt genau dieser Befund; ein Windows- oder UNC-Fund bleibt bestehen.
- **Variablen-Home (Negative):** Given `hostpaths.variables: [HOME]` und eine Prosa-Zeile oder ein Inline-Code-Span mit `$HOME/…`, `${HOME}/…` oder `"$HOME"/…` und einem Segment ohne führenden Punkt, when das Modul läuft, then genau ein Befund `hostpath-forbidden` mit dem vollständigen Pfad samt Variablen-Schreibweise (ohne das schließende Anführungszeichen).
- **Variablen-Home (genau einmal, Ziel):** Given `hostpaths.variables: [HOME]` und ein Variablen-Pfad, in dem ein Unix- oder Home-relativer Pfad beginnt (etwa `${HOME}/<Präfix>/…` oder ein Komma-getrennter Doppelpfad), when das Modul läuft, then genau ein Befund in voller Form unter dem früher beginnenden Treffer; ein `exempt-targets`-Glob auf den Unix-Teil trifft dann nicht mehr, das Glob muss mit der Variablen beginnen.
- **Variablen-Home (Boundary):** Given dieselben Zeilen **ohne** `hostpaths.variables`, oder mit dem Schlüssel eine nackte Variable, ein Punkt-Segment, einen längeren Namen, eine Ausdrucks-Form, eine nicht genannte Variable oder einen Fenced-Block, when das Modul läuft, then kein Befund durch die Variable; der Befundsatz ohne den Schlüssel ist byte-identisch zum Stand davor — meldet ein Unix-Präfix-Name hinter der Variablen (etwa `${HOME}/<Präfix>/…` mit einem konfigurierten Präfix), bleibt der Unix-Rest ein Fund wie bisher.
- **Config-Rand:** Given ein `hostpaths.prefixes`-Eintrag mit Tilde, ein leeres bzw. ungültiges `hostpaths.exempt-targets`-Glob, ein `$`-Glob ohne passende Variable in `hostpaths.variables` oder ein `hostpaths.variables`-Eintrag, der kein Shell-Variablen-Name ist, when d-check die Konfiguration lädt, then Exit 2.

**Out-of-Scope:** Erkennung relativer Pfade (Aufgabe von `links`/`codepaths`); URL-Pfade hinter Schemata; Pfade in Fenced-Code-Blöcken; ein Zeilen-Marker für dieses Modul; die Tilde mit Benutzername (in Prosa nicht verlässlich von anderer Tilde-Verwendung zu trennen — benannte Grenze); Variablen-Formen des Home-Verzeichnisses außerhalb von `hostpaths.variables` (die Windows-Schreibweise `%NAME%` und Variablen mit Default-Syntax bleiben ausgeschlossen); ein Ventil für Windows- und UNC-Funde; automatische Umschreibung.

---

### DC-FA-DIAG-001 — Kennungs-Konsistenz in Diagramm-Fences (Modul `diagrams`, opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `diagrams` öffnet d-check
**gezielt benannte Diagramm-Fences** (Default `mermaid`; per `diagrams.fences`
gesetzt) und extrahiert daraus **Kennungen per Regex** (Muster wie beim Modul
[`ids`](#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids), je Muster eine
Definitionsquelle `defined-in`). Geprüft wird **Existenz, nicht Linkpflicht**:
jede im Diagramm gefundene Kennung muss in ihrer `defined-in`-Quelle **definiert**
sein. **Definiert** heißt: die Kennung kommt in der `defined-in`-Datei als
eigenständiges Kennungs-Token **außerhalb von Fences** vor — als Heading **oder**
in Fließtext/Tabelle; bewusst **nicht** heading-zentriert (anders als das Modul
`ids`), damit auch **tabellen-definierte** Komponenten-Kennungen (z. B.
Architektur-IDs) erfasst werden. Eine Kennung ohne solche Definition ist der
Befund `diagram-id-undefined` (Datei, Zeile im Fence, Kennung). **Link-Policy gilt hier nicht** (Mermaid kennt keine
Markdown-Links; eine Diagramm-Kennung *kann* nicht verlinkt werden), daher das
von [`DC-FA-ID-001`](#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids)
abweichende Existenz-Kriterium.

Das Modul **öffnet als bislang einziges** gezielt benannte Diagramm-Fences; alle
übrigen Module behandeln Fence-Inhalt als opak (vgl. die Vorverarbeitung des
Moduls [`links`](#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links)).
**Nur** die in `diagrams.fences` gelisteten Sprachen werden geöffnet, **kein** Mermaid-/
Grammatik-Parsing (reine Token-Extraktion über Rohtext) — deterministisch
([`DC-QA-02`](#dc-qa-02--determinismus)), read-only und netzlos
([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)), ohne
zusätzliche Toolchain. Strikt opt-in (Default aus): ohne `diagrams`-Block ist der
Befundsatz **byte-identisch** zum Lauf ohne das Modul. Reiht sich in die
opt-in-Module ([`DC-FA-CLI-002`](#dc-fa-cli-002--regelmodul-auswahl)) ein.

**Ventile — Parität zu den Modulen mit konfigurierbaren Mustern.** `diagrams`
war das einzige Modul, das **eigene Muster** konfiguriert und **kein** Ventil
trug: weder eine Datei-Ausnahme noch den Zeilen-Marker. Wer es aktiviert,
konnte ein Beispiel-Diagramm mit erfundener Kennung nur loswerden, indem er
ganze Dateibäume aus dem Scan-Bereich nahm — eine Vermeidung, keine Ausnahme.
Es trägt deshalb dieselben zwei Ventile wie
[`DC-FA-ID-001`](#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids),
[`DC-FA-CODE-001`](#dc-fa-code-001--explizite-pfade-in-inline-code-modul-codepaths-opt-in)
und [`DC-FA-VER-001`](#dc-fa-ver-001--versions-pin-konsistenz-modul-versions-opt-in):
die Glob-Liste `diagrams.exempt-paths` (datei-weit) und den Zeilen-Marker
`d-check:ignore`. **Nicht** gedeckt sind damit die Module ohne konfigurierbare
Muster, die ebenfalls kein Ventil tragen
([`DC-FA-HOST-001`](#dc-fa-host-001--host-lokale-absolute-pfade-modul-hostpaths-opt-in),
[`DC-FA-PIN-001`](#dc-fa-pin-001--content-pin-gegen-inhaltlichen-drift-modul-pins-opt-in),
[`DC-FA-SPAN-001`](#dc-fa-span-001--markdown-span-artefakte-modul-spans-opt-in)) — eine
offene Fläche, keine Zusage dieser Version.

**Die Ventile wirken scan-seitig, nicht auf der Definitionsmenge.** Weder
`exempt-paths` noch der Marker beeinflussen, was in der `defined-in`-Quelle als
**definiert** gilt: eine dort als illustrativ markierte Kennung definiert
weiter. Das ist eine Festlegung, keine Auslassung — die Ventile unterdrücken
**Befunde**, sie ändern nicht die Wahrheit über die Definitionsmenge. Wer eine
Beispiel-Kennung aus der Quelle heraushalten will, schreibt sie nicht als
Token hinein.

**Der Marker ist ein Token, kein HTML-Kommentar.** Das ist keine Feinheit,
sondern der Unterschied zwischen Prosa und Fence: in Prosa steht der Marker
üblicherweise in `<!-- … -->`, in einem `mermaid`-Fence ist das kein Kommentar,
sondern Diagramm-Text. Das Modul sucht das **Token** auf der Zeile; wie es der
Autor vor dem Renderer versteckt, ist Sache der Diagramm-Sprache (in Mermaid
`%% d-check:ignore`). Und er wirkt an **zwei** Orten: auf einer Diagramm-Zeile
nimmt er **diese Zeile** aus, auf der **Öffnungszeile** des Fence den
**ganzen** Block. Ohne die zweite Stelle wäre die intuitive Platzierung — der
Marker am Diagramm-Anfang — wirkungslos, und ein Beispiel-Diagramm bräuchte
den Marker auf jeder Kennungs-Zeile.

**Akzeptanzkriterien:**

- **Happy Path:** Given `diagrams` aktiv (`fences: [mermaid]`) und ein `mermaid`-Block, dessen Kennungen alle in ihrer `defined-in`-Quelle vorkommen, when `d-check` läuft, then kein Befund, Exit 0; ein read-only gemountetes Repository genügt.
- **Boundary:** Given ein `mermaid`-Block mit genau einer Kennung ohne Definition in `defined-in`, when das Modul läuft, then genau ein `diagram-id-undefined` (Datei, Zeile im Fence, Kennung), Exit 1; dieselbe Kennung in einem **nicht** gelisteten Fence (z. B. `bash`) oder außerhalb jedes Fence bleibt für dieses Modul unberührt.
- **Negative:** Given **kein** `diagrams`-Block in der Konfiguration, when `d-check` läuft, then ist der Befundsatz byte-identisch zum Lauf ohne das Modul ([`DC-QA-02`](#dc-qa-02--determinismus)) und es wird nichts geschrieben ([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
- **fail-closed (`defined-in`):** Given ein **Verzeichnis** statt einer Datei als `defined-in`, when `d-check` startet, then Exit 2 ohne Prüfung — das Modul liest die Quelle, ein Verzeichnis lieferte eine leere Definitionsmenge und damit einen Befund-Sturm ohne erkennbare Ursache (Abgrenzung zu [`DC-FA-ID-001`](#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids), wo ein Verzeichnis als Ziel zulässig ist).
- **Ventil (Datei):** Given eine Datei, deren Pfad einem `diagrams.exempt-paths`-Glob entspricht und die ein Diagramm mit undefinierter Kennung trägt, when `d-check` läuft, then kein Befund für diese Datei — datei-weit, unabhängig vom Scan-Bereich.
- **Ventil (Zeile):** Given eine Diagramm-Zeile mit undefinierter Kennung und dem Token `d-check:ignore` (in Mermaid als `%%`-Kommentar), when `d-check` läuft, then kein Befund für **diese** Zeile; eine Kennung auf einer **anderen** Zeile desselben Blocks wird weiter gemeldet.
- **Ventil (ganzer Block):** Given den Marker auf der **Öffnungszeile** eines Diagramm-Fence, when `d-check` läuft, then bleibt der **ganze** Block ungeprüft — auch mehrere Kennungs-Zeilen.
- **Ventil (Nicht-Wirkung):** Given weder `exempt-paths` noch die Zeichenfolge `d-check:ignore` in einer gelisteten Fence, when `d-check` läuft, then ist der Befundsatz byte-identisch zur Fassung ohne die Ventile ([`DC-QA-02`](#dc-qa-02--determinismus)); ein ungültiges oder leeres `exempt-paths`-Glob ⇒ Exit 2 vor dem Lauf. **Der Marker ist nicht schlüssel-gebunden:** wie bei `ids`/`codepaths`/`versions` wirkt er allein über den Zeilen-**Inhalt** — eine Diagramm-Zeile, die die Zeichenfolge ohnehin trägt, wird ohne jede Konfigurations-Änderung stumm. Die Byte-Identität gilt deshalb für Bäume **ohne** diese Zeichenfolge in einer gelisteten Fence.

**Out-of-Scope:** Mermaid-**Syntax**-/Rendering-Validierung (gehört in einen Diagramm-Linter, braucht den Original-Parser); Grammatik-Parsing der Diagramm-Sprache; Link-Policy innerhalb von Fences (technisch unmöglich); Vollständigkeit „jede definierte Kennung erscheint im Diagramm" (separater Folge-Check); Referenzrichtungs-Prüfung von Diagramm-Kennungen (Sache einer späteren `matrix`-Erweiterung); Nicht-Mermaid-Diagrammsprachen in der ersten Fassung.

---

### DC-FA-VER-001 — Versions-Pin-Konsistenz (Modul `versions`, opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `versions` prüft `d-check`,
dass alle **Versions-Pins** im Repo mit der **deklarierten aktuellen Version**
übereinstimmen. Ein Versions-Pin ist ein Vorkommen des konfigurierten Musters
`versions.pin-pattern` (z. B. `ghcr.io/…/d-check:v\d+\.\d+\.\d+`); die aktuelle
Version stammt aus `versions.current-from` (Default `version.md#aktuell` — der
Versionsstring im so adressierten Span). Weicht ein Pin von der aktuellen
Version ab → Befund `version-stale` (Datei:Zeile, gefundene vs. erwartete
Version).

Anders als die übrigen Module liest `versions` die Pins **auch innerhalb von
Fenced-Code-Blöcken** — Versions-Pins leben fast ausschließlich in
Kommando-Beispielen. Das ist eine bewusste, auf das `pin-pattern` gescopte
Ausnahme von der Fence-Opazität der Vorverarbeitung (kein Sprach-Parser, reiner
Muster-Scan). **Grenze der Anker-Menge:** die geteilte Anker-Erkennung ist
**permissiv** — sie liest HTML-Tags auf allen Prosa-Zeilen, also auch in einer
HTML-**Kommentar**-Zeile und in einem **eingerückten** Code-Block (den die
Vorverarbeitung nicht kennt). Für [`DC-FA-ANCH-001`](#dc-fa-anch-001--heading-anker-validierung-modul-anchors)
ist eine zu große Anker-Menge folgenlos (das Modul schweigt), für `versions`
**nicht**: der adressierte Span beginnt beim **ersten** Vorkommen, und die
„aktuelle Version“ kann dadurch aus einem auskommentierten Beispiel stammen —
ein Falsch-Rot. Die Verengung ist eine eigene Entscheidung mit eigener Messung
und hier ausdrücklich **nicht** getroffen. **Die Fence-Ausnahme gilt dem Pin,
nicht dem Anker:** welcher Span
`versions.current-from` adressiert, entscheidet dieselbe Anker-Erkennung wie in
[`DC-FA-ANCH-001`](#dc-fa-anch-001--heading-anker-validierung-modul-anchors) —
ein Heading-Slug oder ein Inline-HTML-Anker, beide **außerhalb** von Fenced-Code
und Inline-Code. Sonst gäbe derselbe Lauf zwei Antworten auf dieselbe Frage.
Der adressierte Span selbst wird danach **roh** gelesen, einschließlich seiner
Fences. Zwei Ventile wie bei
[`DC-FA-ID-001`](#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids): die
Glob-Liste `exempt-paths` (historische Pins in Planning-`done/`-Slices,
`CHANGELOG.md` und der Lastenheft-Historie bleiben unberührt) und der
Zeilen-Marker `d-check:ignore`.

**Mehrere Muster-Quellen-Paare.** `pin-pattern`, `current-from` und
`exempt-paths` beschreiben **ein** Paar aus Pin-Muster, Versions-Quelle und
Ausnahmen. Ein Repo führt aber oft mehrere unabhängige Versions-Reihen — das
eigene Image gegen das Release-Register, ein fremder Baseline-Tag gegen den Pin
im Konventionsspeicher. Dafür trägt `versions.patterns` eine **Liste** solcher
Paare. Jedes Paar wird für sich ausgewertet: eigenes Muster, eigene Quelle (mit
demselben Default), eigene `exempt-paths` — und **seine** Quell-Datei ist nur
von **seiner** Prüfung ausgenommen, nicht von der der anderen. Die Kurzform
(die drei Schlüssel direkt unter `versions`) bleibt gültig und **ist** die
einelementige Liste; es gibt genau einen Auswertungspfad, nicht zwei. **Beide
Schreibweisen zugleich sind ein Nutzungsfehler** (Exit 2): welche
`exempt-paths` dann für welches Muster gälten, wäre nicht ablesbar, und eine
Voreinstellung, die man raten muss, ist keine. Ob eine Schreibweise gesetzt
ist, entscheidet die **Anwesenheit** des Schlüssels, nicht sein Wert:
`pin-pattern: ""` neben `patterns` ist eine Mischform. Ein Schlüssel **ohne
Wert** ist im YAML von einem fehlenden nicht unterscheidbar und zählt als
fehlend — eine benannte Grenze.

**Eine Befund-Adresse, alle Erwartungen.** Je Zeile entsteht höchstens **ein**
Befund pro gefundenem Pin-Wert: die Befund-Adresse (Datei, Zeile, Regel,
`target`, Grund-Code) kann zwei Befunde an derselben Stelle nicht
unterscheiden, und die geteilte Nachrunde verwürfe den zweiten samt seiner
Erwartung. Treffen mehrere Paare denselben Wert, nennt die **Nachricht**
deshalb alle Erwartungen — in Deklarationsreihenfolge der Paare, jede mit
ihrer Quelle. Die **Ausgabe**-Reihenfolge ist die geteilte Sortierung, nicht
die Deklarationsreihenfolge. Bei genau einem Paar bleibt der Wortlaut der
Nachricht unverändert; ab zwei Paaren benennt er die Fundstelle
(`versions.patterns[i].current-from`), auch im fail-closed-Fall.

Strikt opt-in (Default aus): ohne `versions`-Block ist der Befundsatz
byte-identisch zum Lauf ohne das Modul
([`DC-QA-02`](#dc-qa-02--determinismus)) und es wird nichts geschrieben
([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
**Fail-closed:** ist `versions.current-from` nicht auflösbar oder trägt der
adressierte Span keine erkennbare Version, bricht der Lauf mit einem
Nutzungsfehler (Exit 2, vgl.
[`DC-FA-CLI-003`](#dc-fa-cli-003--exit-codes)) statt einer stillen
Grün-Meldung. `version-stale` ist in dieser Version **diagnose-only** — es
liefert keinen `--repair`-Hunk; der konservative Auto-Bump (Pin → aktuelle
Version, deterministisch ableitbar) folgt als eigener Change Request an
[`DC-FA-CLI-008`](#dc-fa-cli-008--reparatur-patch).

**Akzeptanzkriterien:**

- **Happy Path:** Given `versions` aktiv (`pin-pattern` gesetzt, `current-from`
  nennt `v0.27.0`) und alle Pins zeigen `v0.27.0`, when `d-check` läuft, then
  kein Befund, Exit 0; ein read-only gemountetes Repository genügt.
- **Negative:** Given ein Pin `…:v0.26.0` (auch innerhalb eines
  Fenced-Code-Blocks), während `current-from` `v0.27.0` nennt, außerhalb
  `exempt-paths` und ohne `d-check:ignore`, when `d-check` läuft, then ein
  Befund `version-stale` (Datei:Zeile, gefunden `v0.26.0`, erwartet `v0.27.0`),
  Exit 1.
- **Boundary (eine Anker-Antwort):** Given eine `current-from`-Adresse, deren Anker ein **Duplikat-Slug** (`#alt-1`), ein **prozent-kodiertes** Fragment (`#a%20b`) oder ein Inline-HTML-Anker ist, when `versions` und `anchors` im **selben** Lauf aktiv sind, then lösen beide denselben Anker gleich auf — was `anchors` für gültig hält, löst `current-from` auf, und was `anchors` nicht kennt (Anker in Fenced-/Inline-Code, `data-id`, `name` an einem Nicht-`a`-Element, anker-förmige Prosa ohne Tag), führt hier zum fail-closed-Abbruch statt zu einer stillen Auflösung.
- **Boundary (Ventile):** Given ein Pin `…:v0.1.0` in einer `exempt-paths`-Datei
  (z. B. ein Planning-`done/`-Slice) und ein zweiter Pin auf einer Zeile mit
  `d-check:ignore`, when `d-check` läuft, then kein Befund für beide.
- **Happy Path (zwei Paare):** Given `versions.patterns` mit zwei Paaren —
  verschiedene Muster, verschiedene `current-from`-Quellen — und alle Pins
  beider Reihen tragen die je eigene aktuelle Version, when `d-check` läuft,
  then kein Befund, Exit 0.
- **Negative (je Paar):** Given einen veralteten Pin der **zweiten** Reihe,
  während die erste Reihe aktuell ist, when `d-check` läuft, then genau ein
  Befund `version-stale`, dessen erwartete Version aus der Quelle **des
  zweiten** Paares stammt.
- **Boundary (Kurzform ist die Ein-Paar-Liste):** Given dieselbe Konfiguration
  einmal als Kurzform und einmal als einelementige `versions.patterns`-Liste,
  when `d-check` je einmal läuft, then sind beide Befundsätze byte-identisch.
- **Boundary (Mischform):** Given Kurzform **und** `versions.patterns`
  zugleich — auch mit leerem Wert (`pin-pattern: ""`, `exempt-paths: []`,
  `patterns: []`) —, when `d-check` läuft, then Nutzungsfehler (Exit 2,
  [`DC-FA-CLI-003`](#dc-fa-cli-003--exit-codes)) ohne Prüfung — keine der
  beiden Schreibweisen gewinnt still.
- **Boundary (Ventile gelten je Paar):** Given eine Datei in den
  `exempt-paths` des **ersten** Paares, die einen veralteten Pin des
  **zweiten** trägt, und zusätzlich die `current-from`-Datei des ersten
  Paares mit einem veralteten Pin des zweiten, when `d-check` läuft, then
  meldet das zweite Paar beide — Ausnahmen und Selbst-Ausnahme sind
  paar-lokal, nicht modulweit.
- **Boundary (dieselbe Zeile, derselbe Wert):** Given zwei Paare, die auf
  derselben Zeile denselben Pin-Wert treffen, when `d-check` läuft, then
  **genau ein** Befund — und seine Nachricht nennt **beide** Erwartungen mit
  ihrer je eigenen Quelle, in Deklarationsreihenfolge, auch wenn die
  Erwartungen verschieden sind. Trifft **dasselbe** Paar den Wert mehrfach auf
  der Zeile, steht seine Erwartung trotzdem einmal darin.
- **Boundary (Wortlaut bei genau einem Paar):** Given eine Ein-Paar-Konfiguration
  (Kurzform oder einelementige Liste), when ein Pin veraltet ist, then nennt
  die Nachricht `versions.current-from` wie bisher — der Befundsatz
  bestehender Konfigurationen bleibt byte-identisch
  ([`DC-QA-02`](#dc-qa-02--determinismus)).
- **Boundary (fail-closed je Paar):** Given eine leere `versions.patterns`-
  Liste, ein Paar ohne `pin-pattern` oder ein Paar, dessen `current-from`
  nicht auflöst, when `d-check` läuft, then Exit 2 ohne Prüfung — ein
  unvollständiges Paar schaltet nicht still die übrigen scharf.
- **Modul-aus:** Given **kein** `versions`-Block in der Konfiguration, when
  `d-check` läuft, then ist der Befundsatz byte-identisch zum Lauf ohne das
  Modul ([`DC-QA-02`](#dc-qa-02--determinismus)) und es wird nichts geschrieben
  ([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).

**Out-of-Scope:** `--repair`/Auto-Bump von `version-stale` in dieser Version
(deterministisch ableitbar, aber Folge-CR an
[`DC-FA-CLI-008`](#dc-fa-cli-008--reparatur-patch)); Ableiten der aktuellen
Version aus Git-Tags (außerhalb des read-only gemounteten Baums, bräche
[`DC-QA-02`](#dc-qa-02--determinismus)); **mehrere Quellen je Paar** (ein
Muster gegen zwei `current-from`-Quellen — die Gleichheits-Prüfung hätte dann
keine eindeutige Erwartung); semantische Versions-Ordnung (nur Gleichheit, keine „neuer als"-Prüfung);
Schreiben oder Anlegen des Registers durch das Werkzeug selbst (read-only).

---

### DC-FA-PIN-001 — Content-Pin gegen inhaltlichen Drift (Modul `pins`, opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `pins` prüft d-check
Markdown-Links (Bild-Links ausgenommen), die einen **Content-Pin** tragen — einen Inline-HTML-Kommentar
`<!-- dpin: sha256:<hex> -->`, der **unmittelbar** (nur Whitespace dazwischen)
auf der **gleichen Zeile** dem schließenden `)` des Links folgt. Der Pin bindet
an genau diesen Link; ein Marker, der keinem Link unmittelbar folgt (allein, auf
der Folgezeile oder durch Text getrennt), ist **inert** (kein Befund). Bei
mehreren Links je Zeile bindet jeder Marker an den ihm direkt vorausgehenden Link.

d-check löst das Linkziel auf, bestimmt den **Ziel-Span** — die ganze Ziel-Datei
(Link ohne Anker) oder die **Heading-Section** des Ankers (Überschrift bis zur
nächsten gleich-/höherrangigen) — **welcher Anker das ist**, entscheidet dieselbe
Erkennung wie in
[`DC-FA-ANCH-001`](#dc-fa-anch-001--heading-anker-validierung-modul-anchors)
(Heading-Slug oder Inline-HTML-Anker, beide außerhalb von Fenced- und
Inline-Code) —, normalisiert ihn **whitespace-/reflow-invariant**
(Whitespace-Folgen → ein Leerzeichen, Zeilenenden vereinheitlicht,
führende/abschließende Leerzeilen entfernt), bildet den SHA-256 und vergleicht mit
dem Pin. Abweichung → Befund `link-stale`. Der Span wird **roh** gehasht — inkl.
Fenced-Code-Inhalt (Drift in Code-Beispielen soll gefangen werden; eng begrenzte
Ausnahme von der Fence-Opazität).

**Nur auflösbare Links:** Lässt sich das Ziel des gepinnten Links nicht auflösen
(Datei fehlt, Anker ohne passende Section), erzeugt `pins` **keinen** Befund — der
strukturelle Befund ist Sache von
[`DC-FA-LINK-001`](#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links)/[`DC-FA-ANCH-001`](#dc-fa-anch-001--heading-anker-validierung-modul-anchors)
(`target-missing`/`anchor-missing`), auch im `pins`-only-Lauf (kein eigener, kein
doppelter Befund).

**Opt-in pro Link:** nur Links mit Pin werden geprüft. Strikt opt-in Modul
(Default aus): ohne aktives `pins` byte-identisch
([`DC-QA-02`](#dc-qa-02--determinismus)), nichts geschrieben
([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)); der
Modul-Scope ([`DC-FA-CONF-002`](#dc-fa-conf-002--modul-lokaler-scan-scope)) gilt
wie für jedes Modul. **Diagnose-only:** `link-stale` liefert keinen
`--repair`-Hunk — Re-Pinnen ist menschliche Annahme der Drift, kein eindeutig
ableitbarer Fix; ein `--bless` wäre eine spätere, eigene Anforderung (berührt
[`DC-FA-CLI-008`](#dc-fa-cli-008--reparatur-patch)).

**Akzeptanzkriterien:**

- **Happy Path:** Given `pins` aktiv und `[…](ziel.md#abschnitt) <!-- dpin: sha256:<H> -->`, dessen normalisierter Ziel-Span `<H>` ergibt, when `d-check` läuft, then kein Befund, Exit 0; ein read-only gemountetes Repository genügt.
- **Boundary (Reflow):** Given korrekter Pin und eine **nur**-Whitespace/Umbruch-Änderung am Ziel-Span (Wort-Inhalt identisch), when `d-check` läuft, then **kein** Befund (die Normalisierung absorbiert Reflow).
- **Negative:** Given Pin und eine **inhaltliche** Änderung am Ziel-Span, when `d-check` läuft, then ein Befund `link-stale` (Datei:Zeile des Links, erwarteter vs. errechneter Hash gekürzt), Exit 1.
- **Boundary (Marker-Bindung):** Given `[a](a.md) <!-- dpin: sha256:<Ha> --> [b](b.md) <!-- dpin: sha256:<Hb> -->` (zwei Links, je ein unmittelbar — nur Whitespace — folgender Marker in Normsyntax) und zusätzlich einen Marker allein auf der Folgezeile, when `d-check` läuft, then prüft `pins` **beide** Links (der Pin nach `a` bindet an `a`, der nach `b` an `b`); der Folgezeilen-Marker folgt keinem Link unmittelbar und ist inert (kein Befund daraus).
- **Boundary (eine Anker-Antwort):** Given ein `dpin`-Link, dessen Fragment ein **Duplikat-Slug**, ein **prozent-kodiertes** Fragment oder ein Inline-HTML-Anker ist, when `pins` und `anchors` im selben Lauf aktiv sind, then bestimmen beide denselben Anker gleich; ein Anker, den `anchors` nicht kennt, macht das Ziel **unauflösbar** — `pins` schweigt dann (kein Ersatz-Befund), und der Drift-Schutz entfällt sichtbar über `anchor-missing` statt still.
- **Boundary (Ziel weg):** Given ein gepinnter Link mit fehlender Ziel-Datei oder fehlendem Anker, when `d-check --enable pins` (auch ohne `links`/`anchors`) läuft, then **kein** `link-stale`; mit aktivem `links`/`anchors` erscheint `target-missing`/`anchor-missing` **einmal** (kein Doppelbefund durch `pins`).
- **Modul-aus:** Given **kein** aktives `pins`, when `d-check` läuft, then ist der Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)) und es wird nichts geschrieben ([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).

**Out-of-Scope:** semantische Prüfung, ob das Zitat *sinngemäß* passt
(unentscheidbar); Pinnen/Re-Pinnen durch das Werkzeug selbst (read-only; ein
`--bless`-Emissionsmodus wäre eine eigene Anforderung, berührt
[`DC-FA-CLI-008`](#dc-fa-cli-008--reparatur-patch)); **Absatz-Ebene** als Span
(in Markdown nicht stabil adressierbar); Pins auf Ziele **außerhalb der
Repo-Wurzel** (repo-escape, nicht hashbar — der `pins`-Scope begrenzt nur die
gescannten Quell-Dateien, nicht das Hashen repo-interner Ziele;
[`DC-QA-02`](#dc-qa-02--determinismus));
Default-on oder eine Pflicht zu pinnen; mehrere Hash-Algorithmen (nur `sha256`).

---

### DC-FA-IMM-001 — Immutabilitäts-Pin gegen Core-Drift (Modul `immutable`, opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `immutable` prüft d-check, ob
der **unveränderliche Core** einer Datei seit dem Setzen eines Pins inhaltlich
unverändert ist. Eine Datei trägt dazu einen Inline-HTML-Kommentar
`<!-- immutable: sha256:<hex> -->` (den **Pin**). Ist er vorhanden (der **erste**
Marker je Datei zählt; weitere sind inert), bildet d-check den **Core-Hash** der
Datei und vergleicht ihn mit dem Pin. Abweichung → Befund `core-drift`.

Der **Core** ist der Datei-Inhalt **ohne** (a) die Pin-Marker-Zeile selbst (sonst
Selbstbezug — der Marker trägt den Hash des Core) und (b) die per
`immutable.exclude-sections` benannten Abschnitte (Überschrift bis zur nächsten
gleich-/höherrangigen; exakter Heading-Vergleich wie `matrix`). Der verbleibende
Core wird **whitespace-/reflow-invariant** normalisiert (Whitespace-Folgen → ein
Leerzeichen, führende/abschließende Leerzeichen entfernt) und per SHA-256 gehasht
— dieselbe Normalisierung wie
[`DC-FA-PIN-001`](#dc-fa-pin-001--content-pin-gegen-inhaltlichen-drift-modul-pins-opt-in).

**Zweck:** Eine *immutabel* erklärte Datei — etwa eine `Accepted`-ADR, deren
Körper laut Prozess nicht mehr inhaltlich überschrieben werden darf (nur Anhänge
unter einem ausgenommenen Abschnitt und der Status-Übergang) — erzeugt bei jeder
versehentlichen oder unausgewiesenen Körper-Änderung einen Befund. Anders als eine
git-historienbasierte Diff-Prüfung (läge außerhalb des read-only gemounteten
Baums, bräche [`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit))
arbeitet `immutable` rein auf dem gescannten Arbeitsbaum: der Pin **ist** die im
Dokument hinterlegte Wahrheit; ein bewusstes Neu-Pinnen ist die menschliche
Annahme einer legitimen Änderung (dieselbe Disziplin wie `pins`/`versions`).

**Opt-in pro Datei:** nur Dateien **mit** Pin werden geprüft (der Pin ist die
bewusste „diese Datei ist eingefroren"-Markierung). Strikt opt-in Modul (Default
aus): ohne aktives `immutable` byte-identisch
([`DC-QA-02`](#dc-qa-02--determinismus)), nichts geschrieben
([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)); der
Modul-Scope ([`DC-FA-CONF-002`](#dc-fa-conf-002--modul-lokaler-scan-scope)) gilt
wie für jedes Modul. **Diagnose-only:** `core-drift` liefert keinen
`--repair`-Hunk — Neu-Pinnen ist menschliche Annahme der Änderung, kein eindeutig
ableitbarer Fix (wie `link-stale`/`version-stale`); ein `--bless` wäre eine
spätere, eigene Anforderung (berührt
[`DC-FA-CLI-008`](#dc-fa-cli-008--reparatur-patch)).

**Akzeptanzkriterien:**

- **Happy Path:** Given `immutable` aktiv und eine Datei mit `<!-- immutable: sha256:<H> -->`, deren normalisierter Core `<H>` ergibt, when `d-check` läuft, then kein Befund, Exit 0; ein read-only gemountetes Repository genügt.
- **Boundary (Reflow):** Given korrekter Pin und eine **nur**-Whitespace/Umbruch-Änderung am Core (Wort-Inhalt identisch), when `d-check` läuft, then **kein** Befund (die Normalisierung absorbiert Reflow).
- **Boundary (ausgenommener Abschnitt):** Given korrekter Pin und ein Anhang **innerhalb** eines `exclude-sections`-Abschnitts (z. B. eine neue Zeile unter `## Geschichte`), when `d-check` läuft, then **kein** Befund (der ausgenommene Abschnitt zählt nicht zum Core).
- **Negative:** Given Pin und eine **inhaltliche** Änderung am Core **außerhalb** der ausgenommenen Abschnitte, when `d-check` läuft, then ein Befund `core-drift` (Datei:Zeile des Markers, erwarteter vs. errechneter Hash gekürzt), Exit 1.
- **Boundary (kein Marker):** Given eine Datei **ohne** Pin-Marker, when `d-check --enable immutable` läuft, then **kein** Befund (nur gepinnte Dateien werden geprüft).
- **Modul-aus:** Given **kein** aktives `immutable`, when `d-check` läuft, then ist der Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)) und es wird nichts geschrieben ([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).

**Out-of-Scope:** eine **VCS-/git-historienbasierte** Immutabilitäts-Prüfung
(`core(BASE)` vs. `core(HEAD)` über eine Commit-Range) — sie erweiterte die
Eingabe über den gescannten read-only-Baum hinaus
([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)) und
bräuchte einen eigenen nicht-hermetischen Port (analog `external`); eine spätere
opt-in-Stufe als eigene Anforderung/ADR (die hier gewählte Pin-Form ist die
hermetische, im Arbeitsbaum entscheidbare Hälfte, festgehalten in eigener ADR);
Pinnen/Neu-Pinnen durch das Werkzeug selbst (read-only; ein `--bless`-Emissionsmodus
wäre eine eigene Anforderung, berührt
[`DC-FA-CLI-008`](#dc-fa-cli-008--reparatur-patch)); das Erzwingen, **welche**
Status-Übergänge an einer gepinnten Datei zulässig sind (die Pin-Form sieht nur
„Core unverändert / nicht" — ein den Core berührender Status-Wechsel verlangt ein
bewusstes Neu-Pinnen); Default-on oder eine Pflicht zu pinnen; mehrere
Hash-Algorithmen (nur `sha256`).

---

### DC-FA-VCS-001 — Git-Diff-Immutabilität des Core über eine Commit-Range (Modul `vcs`, opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `vcs` prüft d-check über eine
git-**Commit-Range**, ob der **unveränderliche Core** einer als immutabel
erklärten Datei zwischen zwei Ständen inhaltlich gleich geblieben ist:
`core(BASE)` ≟ `core(HEAD)`. Das ist die **volle** git-Garantie, die
[`DC-FA-IMM-001`](#dc-fa-imm-001--immutabilitäts-pin-gegen-core-drift-modul-immutable-opt-in)
(hermetischer Pin im Arbeitsbaum) bewusst offenließ — sie fängt auch eine
Körper-Änderung, die *mit* einem gefälschten Neu-Pin getarnt würde, weil sie den
Stand zweier Commits vergleicht statt einer im Dokument hinterlegten Zahl.

Dafür liest `vcs` die git-Historie über einen eigenen **VCS-Port**: es öffnet das
im read-only-Mount vorhandene `.git` über eine **reine-Go**-git-Implementierung —
**ohne git-Binary** (das distroless-Laufzeit-Image bleibt unangetastet) und
**ohne Netz**. Die Eingabe ist damit gegenüber den hermetischen Modulen
**erweitert** (das `.git` und eine Range, nicht nur der gescannte Markdown-Baum),
bleibt aber **lokal, lesend und deterministisch**: dieselbe git-Historie + dieselbe
Range ⇒ derselbe Befundsatz ([`DC-QA-02`](#dc-qa-02--determinismus)), kein
Netzzugriff und kein Schreiben ins Repository
([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)). Die Range
wird geliefert über `--range <base>..<head>` (PR-/Push-CI) oder `--staged`
(lokaler pre-commit-Hook: BASE = `HEAD`, HEAD = der staged Index).

Geprüft wird jede in der Range **geänderte** Datei, die der konfigurierten Klasse
(`vcs.paths`, Glob) entspricht und deren **BASE**-Version die
Immutabilitäts-Bedingung erfüllt (`vcs.immutable-when`, Zeilen-Regex — z. B.
`**Status:** Accepted`):

- `core(BASE)` ≠ `core(HEAD)` → Befund `core-drift-vcs` (Körper geändert).
- HEAD-Status-Zeile außerhalb des erlaubten Musters (`vcs.head-allow`) → Befund
  `core-drift-vcs` (unzulässiger Status-Übergang einer immutablen Datei).
- **gelöschte** oder **umbenannte** immutable Datei → Befund `core-drift-vcs`
  (der Pfad einer immutablen Datei ist stabil).

Der **Core** ist — wie bei
[`DC-FA-IMM-001`](#dc-fa-imm-001--immutabilitäts-pin-gegen-core-drift-modul-immutable-opt-in)
— der normalisierte Inhalt ohne die per `vcs.exclude-sections` benannten
Abschnitte; zusätzlich wird **nur die Kopf-Status-Zeile** (`vcs.status-line`,
erstes Vorkommen **vor** der ersten H2) aus dem Core entfernt, eine gleichlautende
Zeile im Körper bleibt Teil des Core (sonst rutschte ein Edit an ihr durch). Die
verbleibende Eingabe wird **whitespace-/reflow-invariant** normalisiert und per
SHA-256 gehasht — dieselbe Normalisierung wie
[`DC-FA-IMM-001`](#dc-fa-imm-001--immutabilitäts-pin-gegen-core-drift-modul-immutable-opt-in)
/ [`DC-FA-PIN-001`](#dc-fa-pin-001--content-pin-gegen-inhaltlichen-drift-modul-pins-opt-in).

**Pfad-Nachzug (opt-in).** Mit `vcs.ignore-link-targets` wird vor dem Vergleich
jedes Link-Ziel, das in BASE oder HEAD auf eine Datei oder ein Verzeichnis
auflöst, auf Dateiname und Anker normiert — das eines Inline-Links, eines Bilds
und einer Referenz-Definition. Zieht ein Verweis nur einer umgezogenen Datei
nach, ist das damit keine Drift: ein Referenz-/Pfad-Nachzug ist keine
inhaltliche Überschreibung (die Baseline nimmt ihn von der Immutabilität einer
angenommenen Entscheidung aus). Ein Ziel, das nicht auflöst, bleibt roh; ein
Nachzug auf eine Datei mit anderem Namen bleibt Drift, außer `vcs.follow-renames`
führt ihn als Umbenennung (unten); eine Anker-Änderung und jede Änderung
am Linktext, an der übrigen Zeile, am Titel eines Links oder an der Zahl der
Links bleiben Drift. Was ein Link ist, beantwortet dieselbe Erkennung wie das
Modul `links`
([`DC-FA-LINK-001`](#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links));
eine Fußnote, Code, eingerückte Zeilen, Zitate, HTML-Blöcke, Klammertext ohne
gültiges Ziel und ein Link mit escapter Klammer bleiben unverändert Teil des
Vergleichs, und trifft die Erkennung einen Link nicht, bleibt sein Nachzug
Drift. Ohne `vcs.follow-renames` prüft das Werkzeug, dass das neue Ziel in BASE
oder HEAD existiert und denselben Namen trägt; ob es dieselbe Datei ist, bleibt
ein Urteil. Mit dem Schlüssel beantwortet die git-Historie die Frage für eine
Umbenennung der Range — als Inhalts-Gleichheit, nicht als „derselbe Gegenstand“.

**Umbenennung folgen (opt-in).** Mit `vcs.follow-renames` liest `vcs` die
Umbenennungen der Range aus der git-Historie und setzt ein Link-Ziel über sie
gleich: ein Nachzug auf den **neuen Namen** einer in der Range umbenannten Datei
ist dann keine Drift. Der Schlüssel ist unabhängig von `vcs.ignore-link-targets`;
ohne ihn ist der Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)).

- **Woran eine Umbenennung erkannt wird.** Ein Pfad A, der vor einem Schritt
  existiert und danach nicht, und ein Pfad B, der danach existiert und vorher
  nicht, sind eine Umbenennung A → B genau dann, wenn beide denselben Inhalt
  tragen — dasselbe Blob und dieselbe Art (Datei oder Symlink; das
  Ausführbar-Bit zählt nicht). Das ist Inhalts-**Gleichheit**, keine
  Ähnlichkeits-Schwelle. Ein Schritt ist ein Commit mit genau einem
  Eltern-Commit, der von HEAD aus erreichbar ist und von BASE aus nicht, gegen
  diesen Eltern-Commit; ein Merge-Commit ist kein Schritt, ein Commit ohne
  Eltern-Commit trägt keine Umbenennung bei. Mit `--staged` ist der einzige
  Schritt HEAD → Index.
- **Kette entlang der Abstammung.** Umbenennungen verketten sich: A → B und in
  einem Nachfahren-Commit B → C ergeben A → C. Y → Z setzt X → Y nur fort, wenn
  der Commit von X → Y ein Vorfahr des Commits von Y → Z ist. Ein Merge-Commit
  trägt selbst keine Umbenennung bei und setzt die seiner Seiten fort. Eine
  Linie, auf der der Pfad nicht liegt oder in jedem Schritt bestehen bleibt
  (auch mit geändertem Inhalt), ist unberührt und trägt nichts bei. Löschen und
  Neuanlegen im selben Schritt ist kein Verschwinden, sondern eine
  Inhaltsänderung an Ort und Stelle. Das Ergebnis hängt nicht von der
  Reihenfolge ab, in der Commits aufgezählt werden. Quelle einer Umbenennung ist
  nur ein Pfad, der in BASE existiert; ein Pfad, den eine Kette nur durchläuft,
  ist weder Quelle noch Ende. Verschwindet der Pfad, auf dem eine Kette steht, in
  einem Schritt, ohne umbenannt zu werden, endet sie ohne Ende: die Quelle hat
  keine Umbenennung, auch wenn ein späterer Schritt den Pfad neu anlegt, und auch
  auf der Seite eines Merges, die ihn nicht umbenennt.
- **Mehrdeutigkeit bleibt Drift.** Tragen in einem Schritt mehrere
  verschwundene oder mehrere neue Pfade denselben Inhalt, führen die Linien der
  Range von A zu zwei verschiedenen Enden, führt eine Linie zu einer Löschung
  ohne Ende und eine andere zu einem Ende, oder fehlt das Ende in HEAD, gilt für
  A keine Umbenennung.
- **Was gleichgesetzt wird.** Nur das aufgelöste Ziel eines Links auf eine
  **Datei**, auf der BASE- und der HEAD-Fassung gleich. Eine Umbenennung
  Quelle → Ende nimmt nur teil, wenn ihr Ende in HEAD existiert, in BASE nicht
  existiert und Ende keiner zweiten Quelle ist; dann nehmen Quelle und Ende teil
  und gelten beide als das Ende. Jeder andere Pfad nimmt nicht teil. Nicht teil
  nehmen damit eine Umbenennung, deren Ende in BASE lag (Tausch zweier Namen; ein
  Name, den die Range freimacht und neu belegt), und eine, deren Ende auch Ende
  einer zweiten Quelle ist (zwei Quellen auf ein Ende): keiner ihrer Pfade nimmt
  **über sie** teil. Ist ein Pfad aus BASE Ende einer solchen Umbenennung und
  zugleich Quelle einer teilnehmenden, nimmt er als deren Quelle teil (Rotation:
  A → X, danach C → A — A gilt als X, C nimmt nicht teil). Ein
  Ziel, das auf die Quelle oder das Ende einer teilnehmenden Umbenennung
  auflöst, gilt als Ziel auf das Ende; gleicher Rohtext ergibt damit gleichen
  Core, auch für einen unveränderten Link auf eine umbenannte Datei. Anker,
  Linktext, Titel, übrige Zeile und Zahl der Links bleiben roh; ein Ziel, das
  nicht teilnimmt, behandelt das Modul wie ohne den Schlüssel. Ein Link auf ein
  Verzeichnis folgt nicht; ein Link auf eine Datei darin folgt deren eigener
  Umbenennung. Mit beiden Schlüsseln wird ein teilnehmendes Ziel wie mit
  `vcs.follow-renames` allein gleichgesetzt und jedes andere wie mit
  `vcs.ignore-link-targets` allein auf Dateiname und Anker normiert; die beiden
  Formen gleichen sich nie.
- **Was gelesen wird.** Dafür liest `vcs` jeden Commit der Range, die Bäume der
  Schritte und ihrer Eltern-Commits — auch eines Eltern-Commits vor BASE, wo eine
  Merge-Seite vor BASE abzweigt — und die Teilbäume, die sich darin
  unterscheiden, über die Scan-Menge und `vcs.paths` hinaus; eine Umbenennung
  irgendwo im Repository zählt. Von einer Datei liest die Erkennung nur die
  Kennung ihres Inhalts, nicht den Inhalt. Ein unlesbares Objekt, das die
  Erkennung braucht, ist ein Fehler (Exit 2), auch wenn BASE und HEAD lesbar
  sind. Ohne den Schlüssel wird nichts davon gelesen. Kein neuer Grund-Code: es
  bleibt `core-drift-vcs`.

**Grenzen von `vcs.follow-renames` (benannt):**

- Die Umbenennung der **immutablen Datei selbst** bleibt Drift — ihr Pfad ist
  stabil; der Schlüssel wirkt nur auf Link-Ziele.
- Umbenennen und im selben Commit ändern bleibt Drift, ebenso eine Umbenennung,
  bei der ein Werkzeug den Inhalt im selben Akt ersetzt. Ein reiner Move-Commit
  und eine spätere Inhaltsänderung der umbenannten Datei gehen dagegen durch —
  auch durch Löschen und Neuanlegen im selben Commit: die Zusage ist
  Pfad-Identität entlang der Historie, nicht Inhalts-Identität des Ziels. Wer
  eine Umbenennung vortäuscht, um einen Link auf ein anderes Dokument
  umzubiegen, wird nicht erkannt.
- Ein Tausch zweier Namen bleibt Drift, ebenso ein Nachzug auf einen Namen, den
  die Range freimacht und neu belegt; Dateien gleichen Inhalts (etwa leere
  Dateien) in einem umbenannten Verzeichnis sind mehrdeutig, ihre Links folgen
  nicht.
- Drei Fälle lassen etwas durch, das man als Drift erwarten könnte; jedes
  dieser Ergebnisse liefert `vcs.ignore-link-targets` allein ebenso, oder eine
  teilnehmende Umbenennung mit demselben Ende trägt es:
  - **Freigemachter Name** (A in einem Commit gelöscht, in einem späteren C → A):
    weder C noch A nimmt teil. Mit beiden Schlüsseln werden beide wie mit
    `vcs.ignore-link-targets` allein normiert; ein Umbiegen von C auf eine
    andere Datei mit dem Dateinamen von C ist kein Befund.
  - **Zwei Quellen auf ein Ende** (A → E und B → E auf zwei Seiten eines
    Merges): keine der Quellen nimmt teil. Mit beiden Schlüsseln ist ein
    Umbiegen von A auf eine andere Datei mit dem Dateinamen von A kein Befund.
  - **Rotation** (A → X, danach C → A): A nimmt als Quelle von A → X teil; ein
    Nachzug von A auf X ist kein Befund, auch mit `vcs.follow-renames` allein.
- Mit beiden Schlüsseln entfällt ein Befund, den `vcs.ignore-link-targets` allein
  meldet, nur dort, wo beide Ziele an einer Umbenennung teilnehmen und dasselbe
  Ende haben. Ein Nachzug, bei dem nur eines der beiden Ziele teilnimmt oder
  beide verschiedene Enden haben, ist Drift — auch bei gleichem Dateinamen, auch
  wenn die Umbenennung nur das Verzeichnis wechselt. Die Grenze „gleicher Name,
  andere Datei“ bleibt nur zwischen zwei Zielen, von denen keines teilnimmt.
- Wird ein Pfad einer Kette in einem Commit gelöscht und in einem späteren neu
  belegt, folgt ein Link ihm nicht: die Quelle hat keine Umbenennung. Ein solches
  Ziel nimmt nicht teil; mit beiden Schlüsseln wird es wie mit
  `vcs.ignore-link-targets` allein normiert und gleicht keinem teilnehmenden
  Ziel.
- `--staged` sieht nur den Schritt HEAD → Index: liegt der Move in einem
  früheren Commit und ist nur der Nachzug gestagt, bleibt er Drift; ohne HEAD
  (erster Commit) gibt es keine Umbenennung. Eine Range über beide Commits sieht
  den Move.
- Ist BASE kein Vorfahr von HEAD, trägt die Range keine Umbenennung: das Modul
  urteilt wie ohne den Schlüssel, ohne Exit 2.
- Trägt die Range einen Merge und überschreibt eine Seite einen Pfad, den die
  andere umbenennt, an Ort und Stelle, ohne ihn zu löschen — auch durch Löschen
  und Neuanlegen im selben Commit —, ist das eine Inhaltsänderung: der Link folgt
  der Umbenennung. Löscht die Seite den Pfad in einem Commit und legt ihn in
  einem späteren neu an, ist das Mehrdeutigkeit, und der Nachzug bleibt Drift.
- Mit dem Schlüssel liest das Modul jeden Commit der Range; die Laufzeit wächst
  mit ihrer Länge.

**Strikt opt-in, fail-closed, diagnose-only:** `vcs` ist nie Default-Modul (wie
`external`); ohne aktives `vcs` ist der Befundsatz byte-identisch
([`DC-QA-02`](#dc-qa-02--determinismus)) und nichts wird gelesen, was über den
Markdown-Baum hinausgeht ([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
Der Modul-Scope ([`DC-FA-CONF-002`](#dc-fa-conf-002--modul-lokaler-scan-scope))
gilt wie für jedes Modul. **fail-closed:** ein fehlendes oder unlesbares `.git`,
eine fehlende oder nicht auflösbare Range (z. B. unbekannte Basis) → Fehler
(Exit 2) mit Hinweis auf stderr, keine stille Grün-Meldung. `core-drift-vcs` ist
**diagnose-only** — es liefert keinen `--repair`-Hunk (die Korrektur ist eine
menschliche Entscheidung, kein eindeutig ableitbarer Fix; vgl.
[`DC-FA-CLI-008`](#dc-fa-cli-008--reparatur-patch)).

**Akzeptanzkriterien:**

- **Happy Path:** Given `vcs` aktiv mit `vcs.paths` auf eine Datei-Klasse und einer Range, in der eine immutable (`vcs.immutable-when`) Datei **nur** einen Anhang innerhalb eines `vcs.exclude-sections`-Abschnitts erhält, when `d-check --enable vcs --range <base>..<head>` läuft, then kein Befund, Exit 0.
- **Boundary (Modul-aus / git-frei):** Given **kein** aktives `vcs`, when `d-check` ohne Range in einer netzlosen, read-only Umgebung läuft, then ist der Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)), es erfolgt kein git-Zugriff über den Scan hinaus und nichts wird geschrieben ([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
- **Negative:** Given `vcs` aktiv und eine Range, in der der Körper einer immutablen Datei **außerhalb** der ausgenommenen Abschnitte geändert (oder die Datei gelöscht/umbenannt) wird, when `d-check --enable vcs --range <base>..<head>` läuft, then ein Befund `core-drift-vcs` (Datei, Grund), Exit 1.
- **fail-closed (git-Eingabe fehlt):** Given `vcs` aktiv, aber **kein** lesbares `.git` oder eine **fehlende/unauflösbare** Range (leere Basis, fehlender `..`-Separator), when `d-check --enable vcs` läuft, then **Exit 2** mit Hinweis auf stderr — kein stilles Grün (kein Exit 0) und kein Befund-Exit (kein Exit 1).
- **Boundary (Pfad-Nachzug, ohne `vcs.follow-renames`):** Given `vcs.ignore-link-targets: true` ohne `vcs.follow-renames` und eine Range, in der eine Datei umzieht und eine immutable Datei nur das Ziel eines Links (Inline-Link, Bild, Referenz-Definition) vom alten auf den neuen Pfad derselben Datei nachzieht, when `d-check --enable vcs --range <base>..<head>` läuft, then kein `core-drift-vcs`; zeigt das neue Ziel auf eine Datei mit anderem Namen oder auf keine in BASE oder HEAD existierende, oder ändert dieselbe Range auch den Linktext oder die übrige Zeile, then `core-drift-vcs`. **Ohne** `vcs.ignore-link-targets` meldet schon der reine Nachzug.
- **Happy Path (Umbenennung folgen):** Given `vcs.follow-renames: true` und eine Range, in der eine Datei A unverändert nach B umbenannt wird (`git mv`) und eine immutable Datei nur das Ziel eines Links von A auf B nachzieht — im selben oder in einem anderen Commit —, when `d-check --enable vcs --range <base>..<head>` läuft, then kein `core-drift-vcs`, Exit 0.
- **Negative (gelöscht und neu angelegt):** Given `vcs.follow-renames: true` ohne `vcs.ignore-link-targets` und eine Range, in der A gelöscht und B mit anderem Inhalt angelegt wird, samt Nachzug von A auf B, when das Modul läuft, then `core-drift-vcs`.
- **Negative (Umbiegen):** Given `vcs.follow-renames: true` ohne `vcs.ignore-link-targets` und ein Link, der von A auf eine bestehende Datei C umgebogen wird, die in der Range nicht aus A hervorgeht, when das Modul läuft, then `core-drift-vcs`.
- **Negative (Anker, Linktext):** Given `vcs.follow-renames: true` und ein Nachzug von A auf das umbenannte B, der zugleich den Anker oder den Linktext ändert, when das Modul läuft, then `core-drift-vcs`.
- **Negative (umbenennen und ändern):** Given `vcs.follow-renames: true` ohne `vcs.ignore-link-targets` und eine Range, in der A im **selben** Commit nach B umbenannt und inhaltlich geändert wird, samt Nachzug, when das Modul läuft, then `core-drift-vcs`; folgt die Inhaltsänderung in einem **späteren** Commit auf einen reinen Move-Commit, then kein `core-drift-vcs`.
- **Boundary (Kette):** Given `vcs.follow-renames: true` ohne `vcs.ignore-link-targets` und eine Range, in der A → B und in einem Nachfahren-Commit B → C umbenannt wird, samt Nachzug von A auf C, when das Modul läuft, then kein `core-drift-vcs`. Liegen X → Y und Y → Z auf zwei Seiten eines Merges, von denen keine ein Vorfahr der anderen ist, then setzt sich die Kette nicht fort und der Nachzug von X auf Z ist `core-drift-vcs`. Ist HEAD ein Merge, dessen eine Seite A nach B umbenennt und auf dessen anderer A in jedem Schritt bestehen bleibt (auch mit geändertem Inhalt), then ist der Nachzug von A auf B kein `core-drift-vcs`. Derselbe Lauf zehnmal ergibt byte-gleiche Ausgabe ([`DC-QA-02`](#dc-qa-02--determinismus)).
- **Negative (Mehrdeutigkeit):** Given `vcs.follow-renames: true` ohne `vcs.ignore-link-targets` und ein Nachzug von A auf B, when in einem Schritt ein zweiter verschwundener oder neuer Pfad denselben Inhalt trägt wie A und B, oder die Range A zu zwei verschiedenen Enden führt, oder eine Linie zu einer Löschung ohne Ende und eine andere zu einem Ende führt, oder das Ende in HEAD gelöscht ist, then `core-drift-vcs`. Ein Tausch zweier Namen samt Nachzug ist `core-drift-vcs`.
- **Negative (Merge-Seite löscht, legt später neu an):** Given `vcs.follow-renames: true` ohne `vcs.ignore-link-targets` und HEAD ist ein Merge, dessen eine Seite A nach B umbenennt und dessen andere A in einem Commit löscht und in einem späteren neu anlegt, samt Nachzug von A auf B, when das Modul läuft, then `core-drift-vcs`.
- **Negative (Ende gelöscht und neu angelegt):** Given `vcs.follow-renames: true` ohne `vcs.ignore-link-targets` und eine Range, in der A nach B umbenannt, B in einem späteren Commit gelöscht und in einem noch späteren als **andere** Datei neu angelegt wird, samt Nachzug von A auf B, when das Modul läuft, then `core-drift-vcs`.
- **Negative (Zwischenpfad neu belegt):** Given `vcs.follow-renames: true` ohne `vcs.ignore-link-targets` und eine Range, in der A → B → D umbenannt und danach ein **neues** B angelegt wird, samt Nachzug von A auf B, when das Modul läuft, then `core-drift-vcs`.
- **Boundary (seiten-gleich):** Given `vcs.follow-renames: true`, ohne `vcs.ignore-link-targets`, und eine Range, in der A nach B umbenannt wird, während eine immutable Datei mit einem **unveränderten** Link auf A nur einen Anhang in einem `vcs.exclude-sections`-Abschnitt erhält, when das Modul läuft, then kein `core-drift-vcs`. Allgemein, **ohne** `vcs.ignore-link-targets`: der Schlüssel ergibt keinen Befund, den es ohne ihn nicht gibt; mit ihm rot ohne Befund wird ein Lauf nur, wenn ein Objekt nicht lesbar ist, das allein der Schlüssel liest: ein Commit der Range, der Baum eines Schritts oder seines Eltern-Commits — auch eines Eltern-Commits vor BASE, wo eine Merge-Seite vor BASE abzweigt — oder ein geänderter Teilbaum (Exit 2, Kriterium „fail-closed (Zwischen-Commit)“).
- **Boundary (beide Schlüssel):** Given `vcs.follow-renames: true` und `vcs.ignore-link-targets: true` und eine Range, in der A nach B mit anderem Dateinamen umbenannt wird und ein Link von A auf eine **andere** Datei mit dem Dateinamen von A umgebogen wird, when das Modul läuft, then `core-drift-vcs` (mit `vcs.ignore-link-targets` allein: kein Befund).
- **Boundary (Negativ-Kriterien mit beiden Schlüsseln):** Given `vcs.follow-renames: true` und `vcs.ignore-link-targets: true`, when ein Fall eines der Kriterien oben läuft, die `core-drift-vcs` unter „ohne `vcs.ignore-link-targets`“ zusagen, then gilt die Zusage, mit einer Ausnahme: tragen beide Ziele denselben Dateinamen, gilt die Grenze „gleicher Name, andere Datei“ wie mit `vcs.ignore-link-targets` allein — kein Befund, sofern keines der beiden Ziele teilnimmt. Nimmt eines teil, ist der Fall Drift (ein teilnehmendes Ziel gleicht nur einem teilnehmenden mit demselben Ende).
- **Negative (beide Schlüssel, Umbiegen auf den alten Namen):** Given `vcs.follow-renames: true` und `vcs.ignore-link-targets: true` und eine Range, in der `d2/c.md` nach `d3/a.md` umbenannt wird, und ein Link, der von `d1/a.md` auf `d2/c.md` umgebogen wird, when das Modul läuft, then `core-drift-vcs` (mit `vcs.ignore-link-targets` allein ebenso).
- **Negative (beide Schlüssel, Umbenennung ohne Namenswechsel):** Given `vcs.follow-renames: true` und `vcs.ignore-link-targets: true` und eine Range, in der `d1/x.md` nach `d2/x.md` umbenannt wird, und ein Link, der von `d1/x.md` auf eine andere Datei `d3/x.md` umgebogen wird, when das Modul läuft, then `core-drift-vcs` (mit `vcs.ignore-link-targets` allein: kein Befund).
- **Negative (Name freigemacht und neu belegt):** Given `vcs.follow-renames: true` ohne `vcs.ignore-link-targets` und eine Range, in der A (aus BASE) in einem Commit gelöscht und in einem späteren C (aus BASE) nach A umbenannt wird, samt Nachzug von C auf A, when das Modul läuft, then `core-drift-vcs`.
- **Negative (zwei Quellen auf ein Ende):** Given `vcs.follow-renames: true`, mit oder ohne `vcs.ignore-link-targets`, und HEAD ist ein Merge, dessen eine Seite A nach E und dessen andere B nach E umbenennt (A und B mit verschiedenen Dateinamen), und ein Link, der von A auf B umgebogen wird, when das Modul läuft, then `core-drift-vcs` — keine der beiden Quellen nimmt teil.
- **Boundary (Rotation):** Given `vcs.follow-renames: true` und eine Range, in der A nach X umbenannt wird und in einem späteren Commit C nach A, when eine immutable Datei einen Link von A auf X nachzieht, then kein `core-drift-vcs` (A nimmt als Quelle von A → X teil); when sie einen Link von C auf A nachzieht, then `core-drift-vcs` (C nimmt nicht teil, A gilt als X).
- **Boundary (Löschen und Neuanlegen im selben Commit):** Given `vcs.follow-renames: true` und eine Range, in der A nach B umbenannt wird und ein späterer Commit B löscht und im **selben** Commit neu anlegt, samt Nachzug von A auf B, when das Modul läuft, then folgt der Nachzug der Umbenennung (kein `core-drift-vcs`) — das ist eine Inhaltsänderung an Ort und Stelle.
- **Boundary (Art des Eintrags, Verzeichnis):** Given `vcs.follow-renames: true` ohne `vcs.ignore-link-targets`, when eine Umbenennung nur das Ausführbar-Bit ändert, then folgt ein Nachzug ihr (kein `core-drift-vcs`); when eine Datei verschwindet und ein Symlink mit demselben Blob erscheint, oder ein Link auf ein umbenanntes **Verzeichnis** auf dessen neuen Namen nachgezogen wird, then `core-drift-vcs`.
- **Negative (immutable Datei umbenannt):** Given `vcs.follow-renames: true` und eine Range, in der eine immutable Datei selbst umbenannt wird, when das Modul läuft, then `core-drift-vcs` wie ohne den Schlüssel.
- **Boundary (Basis kein Vorfahr):** Given `vcs.follow-renames: true` und eine Range, deren BASE kein Vorfahr von HEAD ist, when das Modul läuft, then trägt die Range keine Umbenennung und der Befundsatz ist derselbe wie ohne den Schlüssel — kein Exit 2 aus diesem Grund.
- **Boundary (`--staged`):** Given `vcs.follow-renames: true` ohne `vcs.ignore-link-targets`, when `git mv` und Nachzug zusammen gestagt sind und `d-check --enable vcs --staged` läuft, then kein `core-drift-vcs`; liegt der Move in einem früheren Commit und ist nur der Nachzug gestagt, then `core-drift-vcs`.
- **fail-closed (Zwischen-Commit):** Given `vcs.follow-renames: true` und eine Range, in der ein Objekt nicht lesbar ist, das allein der Schlüssel liest — ein Commit der Range, der Baum eines Schritts oder seines Eltern-Commits (auch vor BASE) oder ein geänderter Teilbaum —, BASE und HEAD aber lesbar sind, when das Modul läuft, then Exit 2 mit Hinweis auf stderr; **ohne** den Schlüssel liest das Modul dieses Objekt nicht.
- **Boundary (ohne `vcs.follow-renames` byte-identisch):** Given `vcs` aktiv ohne `vcs.follow-renames`, when `d-check --enable vcs --range <base>..<head>` läuft, then ist der Befundsatz byte-identisch zur Fassung vor dieser Erweiterung ([`DC-QA-02`](#dc-qa-02--determinismus)), und kein Commit zwischen BASE und HEAD wird gelesen.

**Grenze (benannt, nicht mechanisiert):** Die Abschnitts-Maske von
`vcs.exclude-sections` wird auf **git-Blobs** gerechnet — auf einer Eingabe, die
kein scannendes Modul je sieht. Die Maske selbst folgt der geteilten
Überschriften-Lexik; ein **unbalancierter Fence in einer Revision** verschiebt
sie dort trotzdem, und kein Wächter meldet das, weil die Wächter den
**Arbeitsbaum** scannen. Für jeden bereits existierenden Commit ist diese Sicht
rückwirkend blind. **Die gefährliche Ausprägung ist nicht das Falsch-Rot,
sondern das stille Grün:** liegt die Öffnung **innerhalb** des ausgenommenen
Abschnitts, findet die Maske keine folgende Überschrift mehr, die Ausnahme läuft
bis zum **Dateiende**, und eine reale Core-Änderung passiert das Gate mit
**Exit 0 und ohne Ausgabe**. Beobachtbar ist das **nicht** an `vcs` selbst,
sondern nur an der Arbeitsbaum-Fassung: meldet das Modul `spans` ein
`fence-unclosed` in einer Datei, die `vcs.paths` trifft, ist der stille Pfad
erreichbar geworden — das ist der Trigger, an dem diese Grenze neu zu bewerten
ist. Gemessen wurde die Klasse über den eigenen Bestand — **null**
von 152 immutablen Revisions-Blobs —, und der Vertrag benennt sie hier, statt
einen zweiten Wächter auf einer dritten Eingabe-Achse zu fordern (Begründung in
begleitender ADR).

**Out-of-Scope:** die hermetische Pin-Form — das ist
[`DC-FA-IMM-001`](#dc-fa-imm-001--immutabilitäts-pin-gegen-core-drift-modul-immutable-opt-in),
die im Arbeitsbaum entscheidbare Schwester-Hälfte (`vcs` ist die
git-historienbasierte Hälfte, beide koexistieren als Defense-in-Depth); ein
git-**Binary** im Laufzeit-Image (der Port liest `.git` rein in Go; das
distroless-Image bleibt unangetastet, in begleitender ADR festgehalten);
Forge-/Netz-API-Aufrufe (nur lokale git-Objekte); Umbenennungs-Erkennung für
die immutable Datei selbst (sie behält ihren Pfad, ihre Umbenennung bleibt
Drift, auch mit `vcs.follow-renames`); Umbenennungs-Erkennung über
Inhalts-**Ähnlichkeit** — für Link-Ziele zählt nur Inhalts-**Gleichheit**, nie
eine Ähnlichkeits-Schwelle; Schreiben/Neu-Pinnen durch das Werkzeug (read-only);
mehrere Hash-Algorithmen
(nur `sha256`).

---

### DC-FA-VCS-002 — Leere Commit-Range im Modul `vcs` ist laut zu melden (opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `vcs` bricht der Lauf ab
(Exit ≠ 0, benannte Meldung), wenn die angeforderte Commit-Range **aufgelöst,
aber leer** ist — wenn die Spitze von der Basis aus erreichbar ist, inklusive
Basis = Spitze (`rev-list --count base..head` = 0). Der Zustand „nichts wurde
geprüft" ist von „geprüft, nichts gefunden" zu unterscheiden: ein Grün über
leerem Prüfbereich behauptet eine Prüfung ohne Gegenstand — dieselbe
fail-closed-Linie wie die unauflösbare Range, die ebenfalls Exit ≠ 0 meldet.
Der Prüffall ist der shallow-Klon (CI-Checkout ohne `fetch-depth: 0`), in
dem `HEAD..HEAD` auflöst, aber null Commits zählt.

**Out-of-Scope:** das Modul `commits` — dessen Range-Vertrag bleibt
unverändert; der Vorlauf-Wächter (history-range-guard) fängt den Leerfall
eine Stufe vor beiden Modulen und wird von dieser Anforderung nicht
berührt; ein Range-Scoping über Module hinweg (exclude-Formen, Klassen) ist
keine Eigenschaft dieser Anforderung. **Grenze:** die Erreichbarkeits-
Prüfung braucht die volle Historie — ein shallow-Klon bricht fail-closed
(auch bei nicht-leerer Range); Abhilfe ist `fetch-depth: 0`.

---

### DC-FA-COMMITS-001 — Traceability-Kennung in Commit-Messages über eine Commit-Range (Modul `commits`, opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `commits` prüft d-check, dass
jede geprüfte **Commit-Message** mindestens eine **Traceability-Kennung** nach
deklariertem Muster (`commits.id-patterns` — z. B. `ADR-`-, `MR-`-, `DC-`- oder
`slice-`-Kennungen) auf einer Inhalts-Zeile trägt. Das ist die maschinelle
Durchsetzung der Regel „PRs/Commits **müssen** mindestens eine `DC-*`-, `ADR-*`-,
`MR-*`- oder `slice-*`-ID nennen"
(die Traceability-Regeln im Harness-Einstieg),
als Regelmodul verkörpert — die verteilbare Form derselben Prüfung, die zuvor ein
kopiertes Shell-Skript leistete.

Dafür liest `commits` die Commit-Historie über **denselben VCS-Port** wie
[`DC-FA-VCS-001`](#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in)
(reine-Go-git, **ohne git-Binary** → das distroless-Laufzeit-Image bleibt
unangetastet, **ohne Netz**), erweitert um das Lesen der Commit-**Messages** einer
Range. Zwei Eingabe-Quellen speisen **dieselbe** Prüfung:

- `--range <base>..<head>` (PR-/Push-CI, lokales Gate): jede **Nicht-Merge**-Commit-Message der Range.
- `--commit-msg <datei>` (lokaler commit-msg-Hook; `-` = stdin): die **einzelne** Pending-Message, noch bevor der Commit existiert.

Die Eingabe ist damit gegenüber den hermetischen Modulen **erweitert** (git-Historie
+ Range bzw. eine Message), bleibt aber **lokal, lesend und deterministisch**:
dieselbe Historie + dieselbe Range ⇒ derselbe Befundsatz
([`DC-QA-02`](#dc-qa-02--determinismus)), kein Netzzugriff und kein Schreiben ins
Repository ([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).

Vor der Prüfung wird jede Message **uniform bereinigt** (git-`strip`-Cleanup: alles
ab der scissors-Zeile `# … >8 …` sowie `#`-Kommentarzeilen entfällt) — damit die
Range- und die Message-Quelle **dieselbe** (kommentar-bereinigte) Message bewerten
und nicht je nach git-Cleanup-Modus divergieren; eine Kennung muss auf einer
**Inhalts**-Zeile stehen, nicht in einem Kommentar. **Ausgenommen** (kennungs-frei
erlaubt): eine Message, deren **Betreff** (erste Zeile) `commits.exempt-pattern`
matcht — die Selbstkonfiguration setzt `^(Merge |Revert )` (Merge-/Revert-Commits,
wie schon der Skript-Vorläufer).

- Message ohne Kennung und **nicht** ausgenommen → Befund `commit-untraceable`
  (`target` = Commit-Kurz-SHA bzw. `pending` für die Message-Quelle, `message` =
  der Betreff).

**Strikt opt-in, fail-closed, diagnose-only:** `commits` ist nie Default-Modul (wie
`external`/`vcs`); ohne aktives `commits` ist der Befundsatz byte-identisch
([`DC-QA-02`](#dc-qa-02--determinismus)) und nichts wird gelesen, was über den
Markdown-Baum hinausgeht ([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
Der Modul-Scope ([`DC-FA-CONF-002`](#dc-fa-conf-002--modul-lokaler-scan-scope))
gilt wie für jedes Modul. **fail-closed:** eine fehlende oder nicht auflösbare
Range (leere/unauflösbare Basis, fehlender `..`-Separator), ein fehlendes oder
unlesbares `.git` im Range-Modus, oder eine nicht lesbare Message-Datei → Fehler
(Exit 2) mit Hinweis auf stderr, keine stille Grün-Meldung. `commit-untraceable`
ist **diagnose-only** — es liefert keinen `--repair`-Hunk (die Korrektur ist ein
neuer Commit bzw. ein menschliches `--amend`; vgl.
[`DC-FA-CLI-008`](#dc-fa-cli-008--reparatur-patch)).

**Akzeptanzkriterien:**

- **Happy Path:** Given `commits` aktiv mit gesetzten `commits.id-patterns` und einer Range, in der jede Nicht-Merge-Commit-Message eine Kennung auf einer Inhalts-Zeile trägt, when `d-check --enable commits --range <base>..<head>` läuft, then kein Befund, Exit 0.
- **Boundary (Modul-aus / git-frei):** Given **kein** aktives `commits`, when `d-check` ohne Range in einer netzlosen, read-only Umgebung läuft, then ist der Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)), es erfolgt kein git-Zugriff über den Scan hinaus und nichts wird geschrieben ([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
- **Negative:** Given `commits` aktiv und eine Range mit einer Nicht-Merge-Commit-Message **ohne** Kennung (und ohne Betreff-Ausnahme), when `d-check --enable commits --range <base>..<head>` läuft, then ein Befund `commit-untraceable` (Commit, Grund), Exit 1; eine `commits.exempt-pattern`-Message (Merge/Revert) in derselben Range erzeugt keinen Befund.
- **fail-closed (git-/Range-Eingabe fehlt):** Given `commits` aktiv, aber eine **fehlende/unauflösbare** Range (leere Basis, fehlender `..`-Separator) bzw. ein **unlesbares** `.git`, when `d-check --enable commits` läuft, then **Exit 2** mit Hinweis auf stderr — kein stilles Grün (kein Exit 0) und kein Befund-Exit (kein Exit 1).

**Out-of-Scope:** die semantische Prüfung, ob die genannte Kennung *fachlich passt*
(nur Existenz eines Musters, keine Auflösung gegen Lastenheft/ADR-Index — das
leisten [`DC-FA-ID-001`](#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids)/[`DC-FA-MTX-001`](#dc-fa-mtx-001--referenzmatrix-zwischen-dokumentklassen-modul-matrix)
und die RTM [`DC-FA-CLI-009`](#dc-fa-cli-009--requirements-traceability-matrix));
das Prüfen des Arbeitsbaum-/Index-**Inhalts** (das ist
[`DC-FA-VCS-001`](#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in));
Forge-/Netz-API-Aufrufe (nur lokale git-Objekte); das *Vergeben* von Kennungen
(Agenten referenzieren, erfinden nicht); das Prüfen von **Merge**-Commits (per
Range nicht aufgezählt, `--no-merges`-Parität); Schreiben durch das Werkzeug
(read-only); ein git-**Binary** im Laufzeit-Image (der Port liest `.git` rein in
Go; in begleitender ADR festgehalten).

---

### DC-FA-PLAN-001 — Planning-Lifecycle-Konsistenz (Modul `planning`, opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `planning` prüft d-check eine
**Planning-Lifecycle-Invariante**: die Roadmap darf in ihrem Aktiv-Status-Abschnitt
(`planning.heading`, per Konvention `## Aktuelle Welle`) genau dann den Ruhe-Marker
(`planning.marker`, per Konvention „Keine aktive Welle") tragen, wenn **kein**
`slice-*` (`planning.slice-glob`) im Slice-Verzeichnis liegt — und umgekehrt.
Formal: `hasActive == hasSlices`, sonst Befund `planning-drift`. Es ist die
maschinelle Durchsetzung der Lifecycle-/Roadmap-Kopplung aus dem
Agenten-Briefing §3.3 — als
Regelmodul verkörpert, die verteilbare Form derselben Prüfung, die zuvor ein
kopiertes Shell-Skript leistete.

Die Prüfung ist **hermetisch**: sie liest nur den read-only-Arbeitsbaum — die
Datei `planning.roadmap` und das Verzeichnis-Listing ihres Verzeichnisses; **kein**
git, **kein** Netz, **kein** Schreiben. `planning` relativiert damit **weder**
[`DC-QA-02`](#dc-qa-02--determinismus) **noch**
[`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit); es ist ein
normales hermetisches Modul (wie `codepaths`), **kein** eingabe-scope-erweiterndes
wie `vcs`/`commits`.

- `hasSlices`: ≥1 Datei im Verzeichnis der `planning.roadmap` matcht `planning.slice-glob` (per `path.Match`).
- `hasActive`: der `planning.heading`-Abschnitt (kanonische H2 bis zur nächsten H2) enthält den `planning.marker` **nicht**.
- `hasActive ≠ hasSlices` → Befund `planning-drift` — beide Drift-Richtungen: Slice vorhanden + Ruhe-Marker; oder kein Slice + benannte aktive Welle.

**fail-closed (Heading-Guard):** fehlt die kanonische `planning.heading`-Überschrift
**exakt** (Tippfehler, Zusatztext, Umbenennung), **kommt sie mehrfach vor**
(mehrdeutiger Aktiv-Status) oder fehlt die `planning.roadmap`-Datei, ist der
Aktiv-Status nicht bestimmbar → Befund `planning-drift` (kein stilles Grün —
sonst gälte still „aktiv", auch wenn ein Slice vorliegt). Ein explizit gesetztes
`planning.slice-glob` muss ein gültiges `path.Match`-Muster sein (sonst Exit 2).
**Strikt opt-in,
diagnose-only:** `planning` ist nie Default-Modul; ohne aktives `planning` ist der
Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)). Leere
`planning.roadmap` ⇒ Modul inert. `planning-drift` liefert keinen `--repair`-Hunk
(die Korrektur ist eine Roadmap-/Lifecycle-Entscheidung; vgl.
[`DC-FA-CLI-008`](#dc-fa-cli-008--reparatur-patch)).

**Closure-Note-Struktur (zweite Fähigkeit, `planning.closure`).** Dieselbe
Lifecycle-Invariante hat eine zweite Seite: ein Slice, der den Lifecycle
**verlässt**, trägt eine Closure-Notiz. `planning` prüft deren **Struktur** —
aber **nur**, wenn `planning.closure.dir` gesetzt ist (opt-in **innerhalb** des
opt-in Moduls; ohne den Schlüssel ist die Fähigkeit inert und der Befundsatz
byte-identisch, [`DC-QA-02`](#dc-qa-02--determinismus)). Geprüft wird jede Datei
in `planning.closure.dir`, deren Basisname `planning.closure.glob` matcht (ein
**eigener** Kandidaten-Filter, dessen Default `planning.slice-glob` ist). Mit
`planning.closure.recursive` zählen auch die Dateien in den Unterverzeichnissen
von `planning.closure.dir`; eine Datei, deren Inhalt
`planning.closure.skip-pattern` trifft (etwa ein archivierter Stub), zählt
nicht. Verlangt wird in jeder geprüften Datei **genau ein** Abschnitt, dessen Überschrift auf `planning.closure.heading-pattern`
passt (RE2, Default `^#{2,3} .*Closure-Notiz`), reichend bis zur nächsten
Überschrift gleicher oder höherer Ebene — mehrere Treffer sind mehrdeutig und
werden nicht gemessen (siehe unten). Drei Struktur-Bedingungen:

- **Abschnitt vorhanden** — keine passende Überschrift ⇒ `closure-note-missing`.
- **Substanz** — im Abschnitt stehen weniger als
  `planning.closure.min-sentences` Satzende-Zeichen (`.`, `!`, `?`; Default 4)
  ⇒ `closure-note-thin`. Gezählt wird im **einmal bereinigten** Abschnitt
  (Fenced-Code entfernt, Inline-Code geleert), und ein Satzende zählt nur vor
  **Whitespace oder Zeilenende**. Beides zusammen trennt Sätze von dem, was nur
  wie eines aussieht: die Punkte in `0.55.0` und die in einem Link-Pfad sind
  keine.
  Ein **kurzer** Platzhalter fällt damit auf; ein vollständiger Vorlagen-Rumpf
  nicht — er erreicht die Schwelle, dafür gibt es die vierte Bedingung.
- **Floskel** — der **gleiche** bereinigte Abschnitts-Text enthält
  (case-insensitiv) eine der Phrasen aus `planning.closure.boilerplate` **als
  eigenständigen Wortlaut** ⇒ `closure-note-boilerplate`. Vor und hinter dem
  Treffer darf kein Wortzeichen stehen; Satzzeichen, Anführungszeichen,
  Bindestrich und Zeilenrand sind Grenzen. Als Wortzeichen gilt die
  **ASCII**-Menge (`0-9A-Za-z_`); ein Umlaut zählt damit **nicht** als
  Wortzeichen. Für die gelebten Formen ist das richtig (`„Ok“`, `Ok.`,
  `Ok—`), es heißt aber auch: eine Phrase, an die unmittelbar ein Umlaut grenzt,
  gilt als grenzständig und **trifft**. Am eigenen Bestand gemessen kommt der
  Fall nicht vor.

  **Warum nicht als Teilstring:** kurze Phrasen wären sonst unbrauchbar — und
  kurze Phrasen sind genau die, für die die Bedingung gedacht ist. Eine Notiz,
  die nur „Ok.“ sagt, ist der Kern-Fall; als Teilstring trifft `ok`
  aber auch *dokumentiert*, *Dokument* und *Protokoll*. Am eigenen Bestand
  gemessen (97 Notizen): 68 Teilstring-Treffer für `ok`, davon **einer** echt.
  Bei mehrwortigen Phrasen ändert sich nichts. Dass es
  **derselbe** Text ist, hat eine Folge: eine Floskel **in Backticks** trifft
  nicht mehr. Eine *zitierte* Floskel ist keine benutzte — eine Notiz, die
  *über* Floskeln schreibt, soll nicht daran scheitern. Die Liste ist **per Default leer**: der Vertrag
  bringt keine sprach-spezifischen Phrasen mit, das Repo deklariert seine eigenen.

**Warum ein eigener Filter.** Die beiden Fähigkeiten stellen **verschiedene**
Fragen und haben deshalb verschiedene Grundmengen: die Lifecycle-Invariante fragt
„liegt hier noch Arbeit?" und meint Slice-Dateien im Roadmap-Verzeichnis; die
Closure-Struktur fragt „ist jedes abgeschlossene Paket dokumentiert?" und kann
auch Wellen- oder Etappen-Dokumente meinen. Sie teilten sich einen Schlüssel,
solange beide zufällig dasselbe trafen; wer die eine Menge weitet, verbiegt die
andere — im Grenzfall so, dass die Roadmap-Datei selbst als Slice zählt und der
Ruhe-Marker dauerhaft falsch-rot meldet. Der Default als **Verweis** (nicht als
wiederholtes Literal) hält beide Mengen zusammen, solange niemand sie trennt:
ohne den Schlüssel ist der Befundsatz byte-identisch, und es gibt kein zweites
Muster, das gepflegt werden müsste.

**Vierte Bedingung, opt-in: unausgefüllte Platzhalter** (`closure-note-placeholder`,
Schalter `planning.closure.placeholder`, bool, Default `false`). Ein
Template-Rumpf ist syntaktisch vollständig und passiert die drei Bedingungen
oben: `Ergebnis: <ergebnis>. Belege: <belege>. Offen: <offen>.` hat einen
Abschnitt, genug Satzende-Zeichen und keine deklarierte Floskel — und bleibt
grün. Erkannt wird deshalb die **Auszeichnungs-Form** des Platzhalters: eine
öffnende Winkelklammer, der kein Wortzeichen und kein Schrägstrich vorausgeht,
deren erstes Inneres kein Whitespace, `!` oder `/` ist, bis zur nächsten
schließenden Klammer **derselben Zeile**.

**Winkelklammern sind in technischer Prosa häufig**, und ein Falsch-Positiv ist
hier teurer als ein übersehener Platzhalter — es macht das Gate unglaubwürdig.
Drei Einschränkungen halten die Erkennung eng:

1. **Inline-Code zählt nicht.** Backtick-Spans werden vor der Suche geleert.
   Meta-Syntax wird in Inline-Code **gezeigt** (`<PREFIX>`, `<a id>`,
   `<datei>`) — dort steht sie absichtlich; Platzhalter stehen in der Prosa.
   Gemessen am eigenen Bestand (96 Closure-Notizen): **12** Treffer, **alle
   zwölf** in Inline-Code, **null** außerhalb. Ohne diese Einschränkung wären
   alle zwölf Falsch-Positive.
2. **Autolinks und Adressen fallen raus** — enthält das Innere `://` oder `@`,
   ist es kein Platzhalter.
3. **HTML-Tags fallen raus** — ist das erste Token des Inneren ein bekannter
   Tag-Name, ist es Markup.

Zusätzlich muss das Innere **frei von Whitespace** sein — ein Platzhalter ist ein
Feldname, kein Satz. Das trägt die Messwert-Prosa: `p95 < 1 s` scheidet über das
erste Zeichen aus, die enge Form `<1 s und der Recall >0,9` über das Whitespace
im Inneren. Generics (`vector<float>`) scheiden aus, weil ihnen ein Wortzeichen
vorausgeht; ein Winkelklammer-**Linkziel** (`](<ziel>)`) an der öffnenden
Klammer als Vorzeichen.

**Zwei Grenzen sind benannt, nicht geschlossen.** Ein **eingerückter**
Code-Block (vier Leerzeichen) ist in d-check **nirgends** modelliert — weder
hier noch in `links`, `ids` oder `codepaths`; ein Platzhalter darin meldet.
Und eine ungerade Backtick-Zahl im Absatz verschiebt die Inline-Code-Paarung,
wie überall sonst auch. Beides sind Eigenschaften der geteilten Lexik; sie hier
allein zu reparieren hieße, eine sechste Sicht auf denselben Text zu bauen.

Gemeldet wird **der erste** Treffer je Kandidat, wie bei der Floskel — mehrere
Platzhalter derselben Notiz sind dieselbe Reparatur. Diese Bedingung liest
denselben **einmal bereinigten** Abschnitt wie die drei anderen; eine eigene,
engere Sicht führt sie nicht mehr.

Geprüft wird **ausschließlich** `planning.closure.dir` (per Konvention das
Verzeichnis der abgeschlossenen Slices), mit `recursive` samt seinen
Unterverzeichnissen — ein Slice in Arbeit trägt noch keine Closure-Pflicht. Als Abschnitts-Überschrift zählt nur eine **echte
ATX-Überschrift außerhalb von Fenced-Code**; eine Fließtext-Zeile, die bloß mit
`#` beginnt, eröffnet und beendet keinen Abschnitt. Kommt die Überschrift
**mehrfach** vor, ist der Abschnitt mehrdeutig ⇒ `closure-note-ambiguous`, und
es wird **nicht** gemessen: ohne eindeutigen Abschnitt sagt eine Satzzahl
nichts, und ein zweiter, stehengebliebener Abschnitt ist der typische Rest einer
Vorlage. Dieselbe Härte gilt in dieser Anforderung längst für den
Aktiv-Status-Abschnitt; die Asymmetrie war ein Versäumnis.

**Diese Fähigkeit ist ein Preset der allgemeinen Struktur-Semantik**
([`DC-FA-STRUCT-001`](#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in)):
gleiche Abschnitts-Bestimmung, gleiche Fence-Behandlung, gleiche Zählung. Sie
behält ihre eigenen Grund-Codes — die sind stabil zugesagt — und bleibt damit
für bestehende Konsumenten unverändert; verändert werden darf nur beides
zugleich.

**fail-closed** in zwei Stufen. Zur **Laufzeit** (`closure-note-missing`, Exit 1):
ein gesetztes, aber fehlendes oder unlesbares `planning.closure.dir` (unter
`recursive` auch ein unlesbares Unterverzeichnis) — **und
ebenso eine Kandidatenmenge ohne einen einzigen Eintrag, auch wenn erst
`skip-pattern` sie geleert hat.** Gezählt wird die Gesamtmenge; ein einzelnes
Unterverzeichnis ohne Kandidaten ist kein Befund. Den Schlüssel zu setzen
**ist** die Behauptung, dass dort Closure-Notizen liegen; findet der Lauf keine,
liefe das Gate fortan leer und grün. Am **Config-Rand** (Exit 2): ein `dir`
außerhalb der Repo-Wurzel (absolut oder mit `..`), ein nicht kompilierendes
`heading-pattern`, ein **explizit** gesetztes `min-sentences` < 1, ein
**explizit** gesetzter leerer oder ungültiger `closure.glob` und ein leerer
`boilerplate`-Eintrag sowie ein nicht kompilierendes `skip-pattern` und ein
`skip-allows-empty` ohne `skip-pattern` (halbe Aktivierung). `placeholder`
und `recursive` kennen keinen ungültigen Wert — ein Bool ist
gesetzt oder nicht. Ein explizit leerer Glob bricht ab, statt still auf den
Default zurückzufallen: den Schlüssel zu setzen ist eine Aussage, und eine
Aussage, die nichts trifft, ist ein Konfigurationsfehler — dieselbe Begründung
wie bei `min-sentences`.
Die Fähigkeit bleibt **hermetisch** (Arbeitsbaum, kein git, kein Netz) und
**diagnose-only** — kein `--repair`-Hunk, denn eine Closure-Notiz schreibt der
Autor, nicht das Werkzeug.

Zugesagt ist **Struktur, nicht Bedeutung**: ob eine formal ausreichende Notiz
inhaltlich Substanz trägt oder eine Floskel ist, ist semantisch und bleibt einem
inferentiellen Nachlauf überlassen. d-check verspricht hier keine
Bedeutungs-Erkennung — und meldet umgekehrt nichts doppelt, was die Struktur
bereits abdeckt.

**Wellen-Invariante (dritte Fähigkeit, `planning.waves`).** Dieselbe
Lifecycle-Invariante **eine Ebene höher**: nicht der Slice, sondern die **Welle**
trägt ihren Zustand im Ort. Ein laufendes Wellendokument liegt **flach** im
Wellen-Verzeichnis, ein geschlossenes im Ruheort; eine **geplante** Welle hat
noch **keine** Datei und steht nur in der Vorschau. Damit sind vier Aussagen
maschinell entscheidbar, und die Fähigkeit prüft sie gegen die Roadmap:

| # | Aussage | Grund-Code | Reparatur |
|---|---|---|---|
| 1/2 | **`mode: one`** (Default): der Aktiv-Status-Abschnitt nennt eine Welle ⟺ unter den flachen Wellendokumenten liegt **genau eine** Wellen-Kennung (Ruhe-Marker ⟺ **keine**) · **`mode: many`**: die im Aktiv-Status-Abschnitt genannte **Kennungs-Menge** ist gleich der **Kennungs-Menge der flachen Wellendokumente** — beide Richtungen, jede Kardinalität, der Ruhe-Marker geht **nicht** ein. Vergleichsgröße sind in beiden Modi **Kennungen**, nicht Dateien: zwei flache Dokumente derselben Kennung sind **ein** Element | `wave-drift` | Roadmap nachziehen **oder** Datei verschieben |
| 3 | eine Zeile der **Vorschau** nennt eine Welle **ohne** Datei — flach wie im Ruheort | `wave-preview-exists` | Vorschau-Zeile entfernen (die Welle läuft oder ist geschlossen) |
| 4 | eine Zeile des **Abschluss-Registers** nennt eine Welle **mit Ergebnisnotiz** im Ruheort | `wave-results-missing` | Ergebnisnotiz nachtragen |
| 4′ | jede **Ergebnisnotiz** im Ruheort hat ihre Zeile im Abschluss-Register | `wave-unregistered` | Register-Zeile nachtragen |

**Das verpflichtende Artefakt einer geschlossenen Welle ist die Ergebnisnotiz,
nicht das Plan-Dokument** — und das ist gemessen, nicht gesetzt: gegen das
Plan-Dokument geprüft meldet Aussage 4 über zwei reale Planungs-Bäume **19-mal**,
weil ältere Wellen geschlossen wurden, bevor es das flache Wellendokument als
Konvention gab. Die Notiz dagegen verlangt die Closure-Prozedur und liegt über
den ganzen Bestand vor. Plan-Dokument (`planning.waves.glob`) und Ergebnisnotiz
(`planning.waves.results-glob`) sind deshalb **zwei Rollen**; die zweite Menge
wird von der ersten abgezogen.

**Die Vorschau-Aussage greift nur auf der Welle-Spalte und nur bei Kennungen.**
Eine geplante Welle trägt in der gelebten Praxis noch keine Kennung — sie bekommt
sie bei der Eröffnung —, und die **Trigger**-Spalte einer Vorschau-Zeile darf
andere Wellen nennen. Geprüft wird darum die **erste Spalte** der Tabellenzeile,
und nur, wenn dort eine Kennung steht. Verglichen wird über das Zahlen-Präfix
`welle-<n>`: die Zeile trägt die volle Kennung, die Notiz den kurzen Namen.

**Vier Reparaturen, vier Grund-Codes.** Die Trennung ist erzwungen: zwei dieser
Verletzungen können **dieselbe** Roadmap-Zeile treffen, und die
Befund-Deduplikation über (Datei, Zeile, Regel, Ziel, Grund) ließe sie sonst
zusammenfallen. Der Aktiv-Status wird **nicht** ein zweites Mal bestimmt — die
Fähigkeit liest denselben `planning.heading`-Block wie die Slice-Invariante; sind
beide verletzt, entstehen zwei Befunde mit verschiedenen Codes, keine
Widersprüche. **Opt-in innerhalb** des opt-in Moduls: ohne `planning.waves.dir`
wird kein Wellendokument geöffnet und der Befundsatz ist byte-identisch.

**Zwei Kardinalitäts-Modelle, ein Prädikat (`planning.waves.mode`).** Die erste
Aussage kennt zwei Adopter-Wirklichkeiten. Im **Ein-Wellen-Betrieb** (`one`,
Default) ist der Aktiv-Status ein Bool: entweder läuft eine Welle, oder der
Ruhe-Marker steht — verglichen wird gegen **genau eine** Wellen-Kennung unter
den flachen Dokumenten. Im
**Offene-Wellen-Modell** (`many`) ist der Aktiv-Abschnitt eine **Liste**: Er nennt
je eine Kennung pro offener Welle, mehrere sind legitim, und der Ruhe-Marker sagt
etwas **anderes** — nämlich dass gerade nichts beansprucht ist. Beides in einem
Prädikat zu führen hieße, zwei unabhängige Aussagen aneinander zu binden; der
baseline-legitime Zustand „Welle eröffnet, noch nichts beansprucht" trägt dann
Marker **und** Zeiger und wäre unter `one` unvermeidlich rot.

Unter `many` vergleicht die Fähigkeit deshalb **Mengen**, nicht Marker gegen Anzahl:
Kennungen aus dem `planning.heading`-Block gegen die Kennungen der flachen
Dokumente, in beiden Richtungen. Die **Marker-Aussage bleibt vollständig bei der
Slice-Invariante** (`planning-drift`) — dieselbe Trennung, die der Adopter in seinem
Regelwerk führt: die Liste folgt den **Dateien**, der Marker folgt dem **Anspruch**.
Der Aktiv-Status wird weiterhin **nicht** ein zweites Mal bestimmt; beide
Fähigkeiten lesen denselben Block.

**Register-Deckung (vierte Fähigkeit, `planning.observations`, opt-in innerhalb
des opt-in Moduls):** Ist `planning.observations.register` gesetzt, prüft
d-check die eine Richtung der Register-Paarung, die **ohne Urteil** entscheidbar
ist: **eine zitierte Beobachtungs-Kennung hat eine Zeile im Register**. Fehlt
sie, ist das ein Befund `observation-unregistered`. Ohne den Schlüssel wird
keine Datei geöffnet und der Befundsatz ist byte-identisch
([`DC-QA-02`](#dc-qa-02--determinismus)); die Prüfung ist **hermetisch** wie die
drei Fähigkeiten davor.

**Nur diese Richtung, und der Grund gehört dazu.** Die Umkehrung — *jede Zeile
ist irgendwo zitiert* — ist **ausgeschlossen**: die meisten Zeilen eines
Beobachtungs-Registers stehen unter der Verkörperungs-Schwelle und sind nirgends
zitiert; ein Sensor, der sie einforderte, liefe auf jedem gewachsenen Register
rot. Ebenso ausgeschlossen bleibt das **Urteil**, ob zwei Beobachtungen dieselbe
sind — das fällt beim Schreiben, durch einen Menschen.

**Eine Zeile FÜHRT eine Kennung nur in ihrer ersten Zelle.** Deklarierend ist
die erste Zelle einer Tabellenzeile, die **ganz** aus der Kennung besteht; eine
Erwähnung im Fließtext einer anderen Zelle deklariert nichts. Andernfalls
deklarierte sich jede Quer-Referenz des Registers selbst, und der Wächter fände
nie etwas.

**Gezählt werden Prosa und Linktext; ein reines Inline-Code-Span nicht.** Das
ist die Trennlinie zwischen **Zitat** und **Beispiel**, und sie ist nicht
beliebig: die verbreitete Zitier-Form führt die Kennung gerade **in** Backticks
(`[`BEO-NNN`](…)`), während eine erfundene Kennung in einem Text über die Regel
als reines Code-Span steht. Eine Regel *„Inline-Code zählt nicht"* — wie sie die
Platzhalter-Bedingung oben trifft — übersähe deshalb genau die Zitate, um die es
geht. Die Ausnahme ist dieselbe, die
[`DC-FA-ID-001`](#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids) für ihre
Linkpflicht trifft: ein Vorkommen im **Linktext** ist eine Behauptung.

**Scan-Menge und Kennungs-Gestalt sind konfigurierbar, die Richtung nicht.**
`observations.dirs` nennt die Verzeichnisse, deren Markdown-Dateien zitieren
(rekursiv; leer ⇒ das Verzeichnis des Registers), `observations.pattern` die
Kennungs-Gestalt (Default `BEO-\d{3}`). **Das Modul verspricht nur über seine
Scan-Menge** (Agenten-Briefing §3.8):
eine Kennung in einem nicht gelisteten Verzeichnis wird nicht geprüft.

**fail-closed an drei Rändern:** ein unlesbares Register, ein `dirs`-Eintrag,
der kein lesbares Verzeichnis ist, und ein ungültiges `pattern` sind je ein
Befund bzw. Exit 2 — nicht ein stilles Grün. Der zweite Rand ist ausdrücklich
benannt, weil ein vertipptes Verzeichnis bei manchen Adaptern eine **leere
Liste** statt eines Fehlers liefert und die Fähigkeit damit still inert ginge.

**Register-Deckung, Verzeichnis-Modus (fünfte Fähigkeit,
`planning.observations.dir`, additiv zur vierten):** Ist
`planning.observations.dir` gesetzt (statt `.register`), prüft d-check
dieselbe Richtung der Register-Paarung gegen eine **Verzeichnis-Ablage**
statt einer Tabellen-Datei: eine zitierte Beobachtungs-Kennung `<pfad>` gilt
als nachgewiesen, wenn `<observations.dir>/<pfad>/observation.md`
existiert. `.register` und `.dir` schließen sich aus (Exit 2 beim
Konfigurations-Laden, nicht als Befund). Die übrige Mechanik — Scan-Menge
über `observations.dirs`, Zitat-vs.-Beispiel-Unterscheidung, fail-closed bei
unlesbarem Verzeichnis — ist identisch zur vierten Fähigkeit; nur die
Kennungs-Gestalt wechselt auf den Default `BEO-[A-Z][A-Z0-9]*/[a-z][a-z0-9-]*`
(Kürzel/Slug statt `BEO-\d{3}`), ebenfalls über `observations.pattern`
überschreibbar. Eine dritte Prüfung entfällt strukturell: ein gespeicherter
Zähler existiert im Verzeichnis-Modus nicht, er wird aus der Zahl der
`evidence/`-Dateien abgeleitet und kann seiner eigenen Ableitung nicht
widersprechen.

**Akzeptanzkriterien:**

- **Happy Path (Register-Deckung):** Given `planning` aktiv mit gesetztem `planning.observations.register` und einem Zitier-Verzeichnis, in dem jede zitierte Kennung eine Registerzeile hat, when `d-check` läuft, then entsteht **kein** `observation-unregistered`-Befund; ohne den Schlüssel ist der Befundsatz byte-identisch zum Lauf ohne die Fähigkeit ([`DC-QA-02`](#dc-qa-02--determinismus)).
- **Boundary (Zitat gegen Beispiel):** Given dieselbe Kennung steht einmal als Linktext (`[`BEO-999`](…)`) und einmal als reines Inline-Code-Span (`` `BEO-999` ``), und sie hat **keine** Registerzeile, when `d-check` läuft, then meldet **nur** das Linktext-Vorkommen — das Code-Span ist ein Beispiel, keine Behauptung. Ein Vorkommen in Fließtext meldet ebenfalls.
- **Boundary (nur die erste Zelle deklariert):** Given eine Kennung steht im Fließtext einer Registerzelle, aber in keiner ersten Zelle, when sie zitiert wird, then ist sie **nicht** gedeckt und meldet.
- **Negative (fail-closed):** Given `planning.observations.register` zeigt auf eine fehlende Datei, **oder** ein `dirs`-Eintrag ist kein lesbares Verzeichnis, when `d-check` läuft, then entsteht ein Befund statt eines stillen Grün; ein ungültiges `pattern` ist ein Konfigurationsfehler (Exit 2).
- **Happy Path (Verzeichnis-Modus):** Given `planning.observations.dir` gesetzt und ein Zitier-Verzeichnis, in dem jede zitierte Kennung `<pfad>` ein `<dir>/<pfad>/observation.md` hat, when `d-check` läuft, then **kein** `observation-unregistered`-Befund.
- **Negative (Verzeichnis-Modus, Umkehr-Probe):** Given `planning.observations.dir` gesetzt und eine zitierte Kennung ohne zugehöriges `observation.md`, when `d-check` läuft, then ein Befund `observation-unregistered`.
- **fail-closed (Kollision):** Given `planning.observations.register` **und** `planning.observations.dir` zugleich gesetzt, when `d-check` startet, then Abbruch mit Exit-Code 2, bevor eine Datei geöffnet wird.
- **fail-closed (Verzeichnis-Modus, fehlendes Dir):** Given `planning.observations.dir` zeigt auf ein fehlendes oder unlesbares Verzeichnis, when `d-check` läuft, then entsteht ein Befund statt eines stillen Grün.
- **Modul-aus (fünfte Fähigkeit):** Given weder `planning.observations.register` noch `.dir` gesetzt, when `d-check --enable planning` läuft, then wird keine Beobachtungs-Kennung geprüft und der Befundsatz ist byte-identisch zum Lauf ohne beide Fähigkeiten ([`DC-QA-02`](#dc-qa-02--determinismus)).
- **Wellen-Happy-Path:** Given `planning.waves.dir` gesetzt, eine Roadmap, deren Aktiv-Status-Abschnitt eine Welle nennt, **genau ein** flaches Wellendokument, eine Vorschau ohne Kennungen und ein Abschluss-Register, dessen Zeilen und Ergebnisnotizen sich **beidseitig** decken, when `d-check --enable planning` läuft, then **kein** Befund.
- **Wellen-Negative (vier Richtungen):** Given je eine Verletzung — Roadmap nennt eine Welle ohne flaches Dokument · eine Vorschau-Zeile nennt eine Welle, die bereits eine Datei hat · eine Abschluss-Zeile ohne Ergebnisnotiz · eine Ergebnisnotiz ohne Abschluss-Zeile —, when das Modul läuft, then je **ein** Befund mit dem zugehörigen Grund-Code (`wave-drift` · `wave-preview-exists` · `wave-results-missing` · `wave-unregistered`), Exit-Code 1.
- **Wellen-Boundary (Rollen-Trennung):** Given ein Ruheort, in dem Plan-Dokumente **und** Ergebnisnotizen demselben `waves.glob` genügen, when das Modul läuft, then zählt eine Ergebnisnotiz **nicht** als Plan-Dokument (`results-glob` wird abgezogen) — und eine Abschluss-Zeile, deren Welle nur ein Plan-Dokument, aber keine Notiz hat, meldet `wave-results-missing`.
- **Wellen-Boundary (Namens-Vorschau):** Given eine Vorschau-Zeile, deren erste Spalte einen **Namen** statt einer Kennung trägt, während ihre Trigger-Spalte eine laufende Welle nennt, when das Modul läuft, then **kein** Befund — geprüft wird die erste Spalte, nicht die Zeile.
- **Modul-aus (dritte Fähigkeit):** Given **kein** `planning.waves.dir`, when `d-check --enable planning` läuft, then wird kein Wellendokument geöffnet und der Befundsatz ist byte-identisch zum Lauf ohne die Fähigkeit ([`DC-QA-02`](#dc-qa-02--determinismus)).
- **Wellen-Happy-Path (`mode: many`):** Given `planning.waves.mode: many`, ein Aktiv-Status-Abschnitt, der **zwei** Wellen-Kennungen nennt, und **genau diese zwei** flachen Wellendokumente, when `d-check --enable planning` läuft, then **kein** Befund — unabhängig davon, ob der Ruhe-Marker im Abschnitt steht.
- **Wellen-Negative (`mode: many`, beide Richtungen):** Given `mode: many` und je eine Verletzung — der Abschnitt nennt eine Kennung ohne flaches Dokument · ein flaches Dokument ohne Kennung im Abschnitt —, when das Modul läuft, then je **ein** Befund `wave-drift`, dessen **Ziel** die betroffene Kennung nennt, Exit-Code 1.
- **Wellen-Boundary (gleiche Kennung, beide Modi):** Given **zwei** flache Wellendokumente **derselben** Kennung, when das Modul läuft, then zählen sie als **ein** Element — unter `mode: one` mit genanntem Aktiv-Status **kein** `wave-drift`, unter `mode: many` mit **einem** Zeiger dieser Kennung **kein** `wave-drift`; die Kennung, nicht die Datei, ist die Vergleichsgröße (ob ein solches Doppel-Dokument selbst meldepflichtig sein sollte, ist nicht Teil dieser Anforderung).
- **Wellen-Boundary (Marker orthogonal):** Given `mode: many`, **eine** offene Welle als Zeiger im Abschnitt, **kein** Slice im Lifecycle-Verzeichnis und den Ruhe-Marker **zusätzlich** im selben Abschnitt, when das Modul läuft, then **kein** Befund — weder `wave-drift` noch `planning-drift`. Unter `mode: one` meldet derselbe Zustand `wave-drift` (das ist die Abgrenzung der beiden Modelle, kein Fehler).
- **Wellen-Boundary (Modus-Default):** Given **kein** `planning.waves.mode`, when das Modul läuft, then ist der Befundsatz byte-identisch zu einem Lauf vor dieser Erweiterung ([`DC-QA-02`](#dc-qa-02--determinismus)).
- **fail-closed (unbekannter Modus):** Given `planning.waves.mode` auf einen anderen Wert als `one`/`many` gesetzt — einschließlich des **explizit leeren** Strings —, when `d-check` startet, then Abbruch mit Exit-Code 2 und einer Meldung, die den Schlüssel nennt (Zeiger-Disziplin wie bei `closure.glob` und den übrigen `waves`-Schlüsseln, 0.59.1).
- **Happy Path:** Given `planning` aktiv mit gesetzter `planning.roadmap`, einer Roadmap mit dem kanonischen `## Aktuelle Welle`-Abschnitt **ohne** den Ruhe-Marker und ≥1 `slice-*` im Verzeichnis, when `d-check --enable planning` läuft, then kein Befund, Exit 0 (ebenso konsistent: Ruhe-Marker vorhanden **und** kein Slice).
- **Boundary (Modul-aus):** Given **kein** aktives `planning`, when `d-check` in einer netzlosen, read-only Umgebung läuft, then ist der Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)) und nichts wird geschrieben ([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
- **Negative:** Given `planning` aktiv und eine Drift (Slice im Verzeichnis, aber die Roadmap trägt den Ruhe-Marker; oder kein Slice, aber die Roadmap benennt eine aktive Welle), when `d-check --enable planning` läuft, then ein Befund `planning-drift`, Exit 1.
- **fail-closed (Heading/Datei fehlt):** Given `planning` aktiv und eine Roadmap **ohne** die kanonische `planning.heading`-Überschrift (bzw. eine fehlende `planning.roadmap`-Datei), when `d-check --enable planning` läuft, then `planning-drift`, Exit 1 — kein stilles Grün.
- **Happy Path (Closure-Struktur):** Given `planning` aktiv mit gesetztem `planning.closure.dir` und Slices, deren Closure-Notiz-Abschnitt mindestens `min-sentences` Satzende-Zeichen außerhalb von Fenced-Code-Blöcken trägt, when `d-check --enable planning` läuft, then kein Befund, Exit 0.
- **Boundary (Closure-Fähigkeit aus):** Given `planning` aktiv **ohne** `planning.closure.dir`, when `d-check --enable planning` läuft, then ist der Befundsatz byte-identisch zur Aktiv-Status-Prüfung allein ([`DC-QA-02`](#dc-qa-02--determinismus)) — die Closure-Fähigkeit ist inert und liest keine Slice-Datei.
- **Negative (Platzhalter/dünn):** Given ein Slice im Closure-Verzeichnis, dessen Closure-Notiz-Abschnitt weniger als `min-sentences` Satzende-Zeichen außerhalb von Code-Blöcken trägt, when `d-check --enable planning` läuft, then ein Befund `closure-note-thin` (Datei, Zeile der Abschnitts-Überschrift), Exit 1.
- **Negative (Abschnitt fehlt):** Given ein Slice im Closure-Verzeichnis **ohne** eine auf `heading-pattern` passende Überschrift, when `d-check --enable planning` läuft, then ein Befund `closure-note-missing`, Exit 1.
- **Negative (Floskel):** Given einen konfigurierten `planning.closure.boilerplate`-Eintrag, dessen Phrase case-insensitiv und **an Wortgrenzen** im bereinigten Abschnitts-Text vorkommt, when `d-check --enable planning` läuft, then ein Befund `closure-note-boilerplate`, Exit-Code 1.
- **Boundary (Code-Block zählt nicht):** Given eine Closure-Notiz, deren Satzende-Zeichen überwiegend in einem Fenced-Code-Block stehen, when `d-check --enable planning` läuft, then zählen nur die Zeichen außerhalb des Blocks — bleibt die Zahl unter der Schwelle, dann `closure-note-thin`.
- **Boundary (eigener Kandidaten-Filter, Default):** Given `planning.closure.dir` gesetzt und **kein** `planning.closure.glob`, when `d-check --enable planning` läuft, then ist der Befundsatz byte-identisch zu einem Lauf, der `planning.slice-glob` als Kandidaten-Filter verwendet.
- **Happy Path (Filter entkoppelt):** Given `planning.closure.glob: "*.md"` bei unverändertem `planning.slice-glob`, when `d-check --enable planning` läuft, then werden **alle** Markdown-Dateien im Closure-Verzeichnis auf ihre Notiz geprüft, **ohne** dass sich die Aussage der Lifecycle-Invariante ändert.
- **Happy Path (Unterverzeichnisse):** Given `planning.closure.recursive: true` und ein Slice mit zu dünner Closure-Notiz unter einem Unterverzeichnis von `planning.closure.dir`, when `d-check --enable planning` läuft, then `closure-note-thin` auf dieser Datei; **ohne** den Schlüssel bleibt das Unterverzeichnis ungelesen und der Befundsatz byte-identisch.
- **Boundary (Stub ausgenommen):** Given `planning.closure.skip-pattern`, das den Marker eines archivierten Stubs trifft, when `d-check --enable planning` läuft, then meldet der Stub nichts, der Volltext daneben wird geprüft, und eine unlesbare Datei bleibt Kandidatin. Nimmt das Muster **alle** Kandidaten, gilt die Nullmengen-Regel (`closure-note-missing` auf dem Verzeichnis) — es sei denn, `planning.closure.skip-allows-empty: true` erklärt diese Leere zum Ruhezustand eines Repos, dessen Slices alle archiviert sind; dann **kein** Befund. Ohne `skip-pattern` ist der Schlüssel ein Nutzungsfehler (Exit 2).
- **fail-closed (Unterverzeichnis und Muster):** Given `planning.closure.recursive: true` und ein unlesbares Unterverzeichnis, when `d-check --enable planning` läuft, then `closure-note-missing` mit dem Pfad des Unterverzeichnisses; Given ein nicht kompilierendes `planning.closure.skip-pattern`, when `d-check` startet, then Abbruch mit Exit-Code 2 und einer Meldung, die den Schlüssel nennt.
- **fail-closed (leerer Glob):** Given `planning.closure.glob` **explizit** auf den leeren String gesetzt, when `d-check` startet, then Abbruch mit Exit-Code 2 und einer Meldung, die den Schlüssel nennt.
- **Boundary (Platzhalter-Erkennung aus):** Given `planning.closure.placeholder` nicht gesetzt oder `false`, when das Modul läuft, then ist der Befundsatz byte-identisch zu einem Lauf ohne diese Bedingung.
- **Negative (Template-Rumpf):** Given eine Closure-Notiz mit vier Platzhalter-Sätzen und aktivem Schalter, when das Modul läuft, then **genau ein** Befund `closure-note-placeholder` (erster Treffer), Exit-Code 1.
- **Boundary (technische Prosa):** Given eine Closure-Notiz mit `p95 < 1 s`, `Recall > 0,9`, einem Generic, einem Autolink, einer Mail-Adresse, einem HTML-Tag und einer in **Inline-Code** gezeigten Meta-Syntax, when das Modul mit aktivem Schalter läuft, then **kein** Befund.
- **Boundary (kombinierbar):** Given eine Notiz, die zugleich unter der Substanz-Schwelle liegt und einen Platzhalter trägt, when das Modul läuft, then **beide** Befunde.
- **Negative (Satzende-Form):** Given eine Closure-Notiz, deren Satzende-Zeichen überwiegend in Versionsnummern und Link-Pfaden stehen, when das Modul läuft, then zählen **nur** die vor Whitespace oder Zeilenende stehenden — liegt die Zahl darunter, ein Befund `closure-note-thin`.
- **Boundary (Inline-Code trägt keine Substanz):** Given eine Notiz, deren Sätze fast ausschließlich in Inline-Code stehen, when das Modul läuft, then zählen sie **nicht** mit.
- **Boundary (zitierte Floskel):** Given eine deklarierte Floskel, die im Abschnitt **in Backticks** steht, when das Modul läuft, then **kein** `closure-note-boilerplate`; dieselbe Phrase im Fließtext meldet weiter.
- **Negative (kurze Phrase, eigenständig):** Given eine deklarierte Phrase, die im Abschnitt als eigenständiges Wort steht, when das Modul läuft, then ein Befund `closure-note-boilerplate`.
- **Boundary (kurze Phrase in einem Wort):** Given dieselbe Phrase **nur** als Teil eines längeren Wortes, when das Modul läuft, then **kein** Befund.
- **fail-closed (kein Kandidat):** Given ein existierendes `planning.closure.dir`, in dem **keine** Datei den **effektiven** Kandidaten-Filter matcht (gesetzter `planning.closure.glob`, sonst `planning.slice-glob`), when `d-check --enable planning` läuft, then ein Befund `closure-note-missing` auf das Verzeichnis, Exit-Code 1.
- **fail-closed (Closure-Verzeichnis):** Given `planning.closure.dir` gesetzt, aber fehlend oder unlesbar, when `d-check --enable planning` läuft, then `closure-note-missing`, Exit 1.
- **fail-closed (Config-Rand):** Given ein `planning.closure.dir` außerhalb der Repo-Wurzel, ein nicht kompilierendes `heading-pattern`, ein explizit gesetztes `min-sentences` < 1 **oder** einen leeren `boilerplate`-Eintrag, when `d-check` startet, then Exit 2 vor dem Lauf; ein **abwesendes** `min-sentences` ist dagegen der Default (kein Fehler).
- **Boundary (Rauten-Fließtext):** Given eine Closure-Notiz, die eine Zeile wie `#1 war ein Thema` enthält, when `d-check --enable planning` läuft, then gilt diese Zeile **nicht** als Überschrift — der Abschnitt reicht über sie hinaus und eine dahinter stehende Floskel wird gefunden.
- **Preset-Kopplung:** Given dieselbe Datei, einmal über diese Fähigkeit und einmal über eine gleichwertig konfigurierte `structure`-Regel im Modus `one`, when beide laufen, then melden sie an **denselben Zeilen** — die Semantiken fallen aus einer Mechanik.
- **Negative (mehrdeutig):** Given einen Slice mit **zwei** auf `heading-pattern` passenden Überschriften, when `d-check --enable planning` läuft, then `closure-note-ambiguous` mit der Zeile der **zweiten**, Exit 1 — und **kein** `closure-note-thin`/`-boilerplate` (ohne eindeutigen Abschnitt wird nicht gemessen).

**Out-of-Scope:** eine git-/VCS-basierte Lifecycle-Prüfung (rein hermetisch, nur
Arbeitsbaum); mehr als eine Roadmap bzw. ein Slice- oder Closure-Verzeichnis pro
Lauf; die Roadmap-Prosa jenseits des Aktiv-Status-Markers; ein `--repair`-Hunk; das
Erzwingen der Lifecycle-Move-Commit-Bündelung selbst — die Bündelung
bleibt Commit-Zeit-Disziplin). Für die Aktiv-Status-Invariante zählt weiterhin nur
die **Existenz** der Slice-Dateien, nicht ihr Inhalt — Slice-Inhalt liest
ausschließlich die opt-in Closure-Fähigkeit, und auch sie nur im
Closure-Verzeichnis und nur strukturell: die **inhaltliche** Bewertung einer
Closure-Notiz (trägt sie Lernsignal, Folge-Slice oder Architektur-Beobachtung?)
ist semantisch und ausdrücklich **nicht** zugesagt.

---

### DC-FA-STRUCT-001 — Struktur-Invarianten innerhalb eines Dokuments (Modul `structure`, opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `structure` prüft d-check, ob
Dokumente einer **Klasse** die Abschnitte tragen, die ihre Klasse verlangt, und
ob diese Abschnitte die zugesagten Bausteine enthalten — die Frage „ist dieses
Dokument selbst richtig gebaut?" statt „zeigt es korrekt auf andere?".

Konfiguriert wird eine **Liste** von Regeln. Jede Regel bindet eine
Dokumentklasse an einen Abschnitts-Typ und an Bedingungen in ihm.

**Kandidaten-Menge.** `files` ist ein Glob (Syntax wie
[`DC-FA-SCAN-001`](#dc-fa-scan-001--datei-auswahl-und-ignorier-regeln)) über
**Wurzel-relative Pfade**, ausgewertet über den gesamten Baum — **unabhängig**
von `scan.roots`/`scan.ignore`: eine Regel benennt ihre Dateien selbst, wie es
die Deklarations-Module bereits tun. Kandidaten sind **nur Markdown-Dateien** (dieselbe Endungs-Menge wie der
Scanner) — `structure` prüft Abschnitts-Struktur, und die gibt es außerhalb von
Markdown nicht; ein Glob, der ausschließlich anderes trifft, hat damit null
Kandidaten. Abgezogen wird `exempt-paths` der Regel, danach jede Datei, deren
Inhalt `skip-pattern` der Regel trifft (etwa ein archivierter Stub); eine
unlesbare Datei bleibt Kandidatin. Die Nullmengen-Regel unten gilt nach
beiden Abzügen. Eine Ausnahme ist deklariert, nicht still: Erklärt
`skip-allows-empty: true` der Regel die Leere zum Ruhezustand, ist eine
Menge, die erst `skip-pattern` geleert hat (es nahm mindestens eine Datei),
**kein** Befund — der Ruhezustand eines Repos, dessen Dokumente alle
archiviert sind.
Trifft eine Regel **null** Dateien ⇒ `section-missing` auf dem Glob (`line` = 1):
eine Regel, die auf nichts zeigt, läuft leer und meldet nicht Erfolg. Der
Befund-`target` trägt dabei die **Regel-Identität** (`files`-Glob **und**
Abschnitts-Selektor), nicht nur den Glob — sonst fielen zwei leer laufende
Regeln über derselben Dateimenge unter der Befund-Deduplikation zu einem Befund
zusammen, und eine der beiden bliebe unsichtbar. Zwei Regeln mit **identischer**
Identität sind ein Konfigurations-Duplikat ⇒ Exit 2. Weil
`structure` seine Eingabe so selbst bestimmt, kennt es **kein** `<modul>.scope`
([`DC-FA-CONF-002`](#dc-fa-conf-002--modul-lokaler-scan-scope) gilt für
scannende Module).

**Abschnitte bestimmen.** `section` (Heading-Klartext, exakter Vergleich der
getrimmten Überschriften-Zeile) **oder** `section-pattern` (RE2 auf dieselbe
Zeile); genau eines von beiden ist Pflicht. Als Überschrift zählt nur eine
**echte ATX-Überschrift außerhalb von Fenced-Code**; ein Abschnitt reicht bis zur
nächsten Überschrift gleicher oder höherer Ebene.

Wie viele Treffer erwartet werden, sagt `sections`:

- **`one`** (Default) — genau einer. 0 ⇒ `section-missing` (`line` = 1);
  **mehr als einer** ⇒ `section-ambiguous` (`line` = zweiter Treffer) und **keine
  Messung für diese Datei**: über dem falschen Abschnitt sagt eine Zahl nichts,
  und ein zweiter, stehengebliebener Abschnitt ist der typische Rest einer
  Vorlage.
- **`each`** — **jeder** Treffer wird einzeln geprüft. Für Klassen, deren
  Abschnitte sich **wiederholen** (Anforderungen in einem Lastenheft, Einträge in
  einem Register). 0 Treffer ⇒ `section-missing`; Mehrfachtreffer sind hier der
  Normalfall und **kein** Befund. Ohne diesen Modus bliebe jede **neu
  hinzukommende** Anforderung ungeprüft — eine Regel je Abschnitt zu schreiben
  ist kein Ausweg, sondern ein stiller.

**Bedingungen im Abschnitt**, je Abschnitt geprüft, jede optional, jede
**fence-treu** (der Abschnitts-Text wird zuvor um Fenced-Code bereinigt;
**vier** Bedingungen lesen einen anderen Text und sind unten je benannt: die
Chronologie-Bedingung, die Zellenlängen-Bedingung und die Bedingung über
**offene** Task-Items je die rohen Abschnitts-Zeilen, die
Überschriften-Bedingung die Überschriften selbst) — und jede mit **eigenem**
Grund-Code, weil jede eine andere Reparatur verlangt:

| Bedingung | verletzt ⇒ | Reparatur |
|---|---|---|
| `non-empty` (bool) | `section-empty` | Inhalt schreiben |
| `min-sentences` (int ≥ 1) | `section-thin` | Substanz ergänzen |
| `max-tasks` (int ≥ 0; erklärte Teilmenge über `tasks-ignore-pattern`) — **alle** Items, **bereinigter** Text | `section-oversized` | zerlegen statt dehnen |
| `max-open-tasks` (int ≥ 0) — **offene** Task-Items, gezählt auf den **rohen** Zeilen | `section-tasks-open` | den Haken setzen oder den Punkt auflösen |
| `max-lines` (int ≥ 1) — Zeilen des **bereinigten** Abschnittstexts (Fenced-Code nicht mitgezählt) | `section-lines-exceeded` | kürzen, zerlegen oder auslagern |
| `forbid-pattern` (RE2) | `section-forbidden` | die Wendung ersetzen |
| `require-pattern` (RE2) | `section-pattern-missing` | die zugesagte Aussage nachtragen |
| `require-all` (Marken-Liste) | `section-marker-missing` | den fehlenden Baustein ergänzen |
| `table.order` (`asc`/`desc`; Schlüsselspalte `table.order-column`, Default 1) | `section-unordered` | die Zeile chronologisch einsortieren (bzw. die zugesagte Tabelle führen) |
| — dieselbe Bedingung, untypisierbare Schlüsselzelle | `section-cell-untyped` | die Schlüsselzelle bzw. die Spaltenwahl korrigieren |
| `headings-match` (RE2; Ebene `headings-level`, Default Abschnitts-Ebene + 1) | `section-heading-mismatch` | die Überschrift in die zugesagte Form bringen |
| `table.column[].name` (Kopfzeilen-Name) + `cell-max-chars` (int ≥ 1) | `section-cell-oversized` | die Zelle kürzen — bzw. den Inhalt dorthin bringen, wo er hingehört |
| — dieselbe Bedingung, Untergrenze `cell-min-chars` | `section-cell-undersized` | die Zelle ausfüllen |
| — dieselbe Bedingung, Spalte nicht adressierbar | `section-column-missing` | den Spaltennamen bzw. die Kopfzeile korrigieren |

**`max-open-tasks` liest die rohen Zeilen, und das ist der ganze Grund für sie.**
`max-tasks` und `forbid-pattern` sehen den bereinigten Text; dessen
Inline-Code-Paarung ist **absatzweise**, also macht ein einzelner überzähliger
Backtick den Rest des Absatzes unsichtbar. Für Prosa ist dieser Preis richtig —
für eine Zusage, die eine **Closure-Vorbedingung** trägt, kippt er: ein Wächter,
den ein Tippfehler abschaltet, meldet grün, wo er nichts gesehen hat.
**Gezählt wird über die Modul-Lexik**, nicht über ein Muster aus der
Konfiguration: alle vier Listen-Marker (`-`, `*`, `+`, geordnete Liste),
eingerückt und mit Tab-Trenner, verengt auf die **leere** Box. Ein
Konfigurations-Muster deckt nur die Form, die sein Autor aufschrieb.
**Ein Befund je Item, auf seiner Zeile** — die Reparatur ist dort, wo der Haken
steht; die ersten `max-open-tasks` Items in Dokument-Reihenfolge sind erlaubt
und melden nicht.

**Vier Grenzen, und sie sind gemessen, nicht geschätzt.** Der **Fence** bleibt
außen vor — ein Dokument, das über Task-Items schreibt, illustriert sie dort.
Eine **einzeilige** Inline-Code-Spanne meldet **nicht** (das Muster ist
zeilen-verankert, der Backtick steht vor dem Listen-Marker); eine
**mehrzeilige** zählt mit, und das ist der ausgewiesene Preis der rohen Lesung.
Und ein Task-Item im **Blockquote** (`> - [ ]`) sowie eine Box mit **Tabulator**
(`- [\t]`) zählen für **keine** der beiden Bedingungen — das ist eine
Eigenschaft der geteilten Modul-Lexik, nicht dieser Bedingung.

**Die vierte Grenze ist die wichtigste, weil sie still ist: ein vergessener
Schluss-Fence blendet alles Folgende aus.** Die fence-bewusste Zeilen-Auswahl
gilt bis Dateiende, wenn kein Schluss kommt — ein offenes Task-Item dahinter
wird dann nicht mehr gesehen, und die Regel meldet grün, ohne etwas geprüft zu
haben. **Die rohe Lesung behebt das nicht** und soll es nicht: sie löst den
Inline-Code-Ausfall, nicht den Fence-Ausfall. Wer diese Bedingung als
Vorbedingung eines Übergangs führt, fährt deshalb
[`DC-FA-SPAN-001`](#dc-fa-span-001--markdown-span-artefakte-modul-spans-opt-in)
im selben Profil — `fence-unclosed` ist der Sensor, der den Fall meldet. **Was
auch dann bleibt:** eine Fence-Folge, die für die eine Lexik schließt und für
die andere nicht, wird von keinem der beiden gemeldet.

**Eine Regel darf ihre Grundmenge erklären — zweimal, und die beiden Muster
sehen VERSCHIEDENE Zeichenketten.** Beide **verkleinern** nur, beide sind
optional, beide tragen **keinen** eigenen Grund-Code.

- `tasks-ignore-pattern` (RE2) nimmt Task-Items aus der `max-tasks`-Zählung
  heraus. Geprüft wird der **Item-Text** hinter Listen-Marker und Checkbox,
  nicht die rohe Zeile: gegen die rohe Zeile bezeichnete `^` immer den
  Listen-Marker, und die **verankerte** Muster-Form wäre unschreibbar. Sie ist
  die tragfähige, aber nur zusammen mit der zweiten Hälfte — gemessen an 444
  Items eines gewachsenen Bestands: ein freies Muster traf 13 Items, davon
  **zwei** echte Liefer-Zusagen; **dasselbe** Muster verankert traf **eines**,
  und auch das war eine. Erst ein Muster, das **verankert ist und auf Text
  zielt, den die Bereinigung übrig lässt**, traf 26 Items ohne einen falschen.
  Der Schlüssel ohne `max-tasks` ⇒ Exit 2.
- `exempt-section-pattern` (RE2) nimmt **Abschnitte** aus dieser Regel heraus —
  das Geschwister von `exempt-paths` eine Granularitätsstufe tiefer, für
  Bestände, die **innerhalb einer Datei** leben. Geprüft wird **dieselbe**
  Zeichenkette, die `section-pattern` sieht: die getrimmte
  Überschriften-Zeile **einschließlich** der `#`-Folge. Zwei RE2 in einer Regel
  mit zwei verschiedenen Zielen wären eine Falle — ein Muster, analog zum
  Nachbarn geschrieben, träfe still nichts. Ein **gesetztes** Muster gehört zur
  **Regel-Identität**: zwei Regeln über denselben Selektor, von denen eine
  einen Bestand ausnimmt, sind verschiedene Zusagen — und genau diese Paarung
  (Bedingung A für alle Abschnitte, Bedingung B nur für die übrigen) ist die
  Form, die Grandfathering braucht; ohne den Zusatz wäre sie ein
  Konfigurations-Duplikat ⇒ Exit 2 und damit unschreibbar. Ein **leeres**
  Muster geht nicht ein, sonst änderte sich das `target` jeder Bestandsregel.

Es läuft **vor** der Kardinalitäts-Prüfung: was ausgenommen ist, kann
`sections: one` nicht mehrdeutig machen. **Leert es die Menge ⇒
`section-missing`**, und die Meldung nennt den Schlüssel, der es tat — dieselbe
Nullmengen-Härte wie bei `exempt-paths`; ohne sie schaltete ein zu breites
Muster die Regel still ab.

**Die Härte kennt einen erklärten Ausnahmefall: `exempt-expect-count`** (int ≥ 0,
nur mit `exempt-section-pattern`). Er deklariert, **wie viele** Abschnitte die
Ausnahme nehmen soll. **Stimmt die Zahl, ist die geleerte Menge kein Befund** —
der Bestand ist gerade vollständig ausgenommen, und die Regel wartet auf den
ersten nicht ausgenommenen Abschnitt. **Weicht sie ab ⇒
`section-exempt-mismatch`**, und zwar in **beide** Richtungen und **unabhängig**
davon, ob noch Abschnitte übrig sind: eine erweiterte Aufzählung ohne
nachgezogene Zahl ist dieselbe Lücke wie eine veraltete. Er trägt einen
**eigenen** Grund-Code, obwohl die beiden Ventile darüber keinen tragen: die
Reparatur ist eine andere — *Aufzählung oder Zahl nachziehen* statt *Selektor
korrigieren*.

**Zwei Zusagen, die er NICHT trägt, und beide gehören genannt.** Die Zahl gilt
**je Datei**, nicht je Regel: eine Regel über einen Glob prüft sie gegen
**jede** getroffene Datei einzeln — für einen Bestand, der in **einer** Datei
lebt, ist das der Normalfall, für einen Glob über viele Dateien ist es fast nie
die gemeinte Aussage. Und der Befund **bricht die Datei ab**: was hinter dem
Mismatch stünde, wird nicht mehr geprüft. Eine falsche Zahl verdeckt also den
Rest, bis sie stimmt.

**Die Trennung, um die es geht:** trifft schon `section-pattern` nichts, bleibt
es `section-missing` — auch mit gesetzter Zahl. Ein Konfigurationsdefekt und ein
Bestandszustand sahen vorher gleich aus. **Eine deklarierte Null bedeutet
etwas** (*„das Muster soll heute noch nichts treffen"*) und ist von einem
abwesenden Schlüssel unterscheidbar.

**Die Überdeckung ist sichtbar:** ist `tasks-ignore-pattern` gesetzt, nennt die
`section-oversized`-Meldung die Zahl der ignorierten Items — *„Abschnitt trägt
4 Task-Items (3 ignoriert), erlaubt sind 3"* —, **auch bei null**: ein Muster,
das nichts trifft, ist eine Zusage, die nicht wirkt. Ohne den Schlüssel bleibt
die Meldung unverändert. **Zwei Grenzen, benannt statt zugesagt:** die
Sichtbarkeit greift, **solange die Regel meldet** — wer so breit ignoriert,
dass die Schwelle nie fällt, sieht nichts; und ein **`hint`** an derselben
Regel **ersetzt** die Meldung samt dieser Zahl (er gewinnt gegen jede
modul-eigene Meldung einer verletzten Bedingung). Der Nullmengen-Befund der
Abschnitts-Ausnahme ist davon **ausgenommen** und behält seinen Text: dort hat
die Regel nicht gemessen.

**Fence- und Inline-Code-Treue: für die beiden Muster verschieden, und der
Grund ist ihr Vergleichsgegenstand.** `tasks-ignore-pattern` liest den
bereinigten Abschnitts-Text und ist damit **fence- und inline-code-treu** — ein
Muster, das auf einen Ausdruck in **Backticks** zielt, trifft Leerzeichen
(gemessen: `make gates` trifft null von 444 Items, weil die Wendung
durchgängig in Inline-Code steht). `exempt-section-pattern` ist **fence-treu**
(eine Überschrift im Fenced-Block ist keine), **sieht aber Inline-Code** — weil
`section-pattern`, dessen Zeichenkette es teilt, ihn ebenfalls sieht. Eine
andere Wahl hier hieße, dass zwei Muster derselben Regel dieselbe Zeile
verschieden lesen.


**Die Regel sagt, welche Zusage sie hütet (`hint`).** Der Grund-Code sagt die
**Art** des Defekts — *„die Wendung ersetzen"* gilt für jede `forbid`-Regel
gleich. Welche Zusage **diese** Regel hütet und was der Leser tun soll, kann
nur die Regel selbst sagen: `hint` ist freier, vom Konfigurations-Autor
**verfasster** Text, der die **Erläuterung** des Befunds
(das Befund-Feld `message`) schreibt und damit
in der vierten Spalte der Befund-Zeile und in `--doctor` erscheint
([`DC-FA-CLI-004`](#dc-fa-cli-004--ausgabeformate),
[`DC-FA-CLI-007`](#dc-fa-cli-007--diagnose-modus)). Er **gewinnt** gegen die
modul-eigene Meldung. Ein **explizit leerer** Wert ⇒ Exit 2: ein leerer Hinweis
sagt nichts zu.


**Drei Befunde sind ausgenommen, und der Grund ist nicht technisch:** der
unlesbare Dateibaum, die **leer laufende** Regel und die unlesbare
**Einzeldatei** verletzen **keine Bedingung** — dort hat die Regel gar nicht
gemessen, und ein Hinweis auf die gehütete Zusage verdrängte die
fail-closed-Ursache. Sie behalten ihre eigene Meldung.
**Der Hinweis wird zur vierten Spalte einer tab-getrennten Zeile**
([`DC-FA-CLI-004`](#dc-fa-cli-004--ausgabeformate)). Ein `hint` mit **Tab oder
Zeilenumbruch** wird deshalb abgewiesen (Exit 2) statt still begradigt: der
Autor meinte etwas anderes als das Ergebnis.

**Abgegrenzt gegen den Fix-Kandidaten**
([`DC-FA-CLI-007`](#dc-fa-cli-007--diagnose-modus)): der ist **abgeleitet**,
nur dort vorhanden, wo er eindeutig ableitbar ist, und wird von
[`DC-FA-CLI-008`](#dc-fa-cli-008--reparatur-patch) zu einem **anwendbaren**
Patch. Ein `hint` wird nie angewendet.

Ein Sammel-Code schiede aus: die Befund-Deduplikation vergleicht (Datei, Zeile,
Regel, Ziel, Grund) — zwei verletzte Bedingungen desselben Abschnitts fielen
darunter zu **einem** Befund zusammen, und die Meldung müsste die Unterscheidung
tragen, die laut §4 der Spezifikation gerade **nicht** stabil zugesagt ist.

**Jede Überschrift des Abschnitts, positiv geprüft.** `headings-match` sagt:
*jede* Überschrift **innerhalb** des Abschnitts genügt diesem Muster. Geprüft
wird der **Überschriften-Text** (ohne die `#`-Folge, getrimmt) jeder
Überschrift, deren Ebene `headings-level` nennt — Default ist die **Ebene des
Abschnitts + 1**, also seine unmittelbaren Unterabschnitte. Verletzt eine
Überschrift das Muster ⇒ ein Befund **je Überschrift**, auf **ihrer** Zeile
(nicht auf der des Abschnitts): die Reparatur ist dort, wo die Überschrift
steht.

Diese Bedingung ist — neben der Chronologie-Bedingung — die **zweite**, die
nicht den bereinigten Abschnitts-Text liest: sie liest die Überschriften
selbst, mit **derselben** Erkennung, die den Abschnitt findet ([`DC-FA-ANCH-001`](#dc-fa-anch-001--heading-anker-validierung-modul-anchors)-Lexik:
beliebig viel führender Weißraum, Leerzeichen **oder** Tab als Trenner,
außerhalb von Fenced-Code). Der Anlass ist gemessen: dieselbe Aussage war
vorher nur als **Negation** über den Abschnitts-Text formulierbar (RE2 kennt
keinen Lookahead), und diese Ersatz-Konstruktion sprach die Lexik des Moduls
**nicht** — eine eingerückte Sektion entkam still. Eine Bedingung, die ihre
eigene Heading-Lexik nachbaut, behauptet eine Deckung, die sie nicht hat.

**Grenzen, benannt statt zugesagt:** trägt ein Abschnitt **keine** Überschrift
der geprüften Ebene, ist die Bedingung wirkungslos (kein Befund) — deshalb
gehört zu ihrer Einführung dieselbe Messung wie zu jedem Sensor: vorher rot,
nachher grün. Und ein `headings-level` **flacher als der Abschnitt** kann
innerhalb des Abschnitts nicht vorkommen (der Abschnitt endet dort); die
Bedingung ist dann ebenfalls wirkungslos.

**Marken sind Auszeichnungs-Marken, nicht Wörter.** Eine Marke `M` aus
`require-all` gilt als vorhanden, wenn eine Zeile des bereinigten Textes — nach
optionalem **Listen-Marker** und Whitespace — mit einem **hervorgehobenen**
Textlauf beginnt, dessen Inhalt mit `M` anfängt und dort endet oder mit einem
nicht-alphanumerischen Zeichen weitergeht. Gemessen an den beiden Repos, die den
Antrag tragen, deckt genau das die gelebten Formen ab: `- **Boundary:**`
(Listen-Item), `**Boundary:**` (bare) und `- **Boundary (Modul-aus):**`
(qualifiziert). Ein `Boundary` im Fließtext genügt **nicht**: die Zusage ist eine
Gliederungs-Marke.

`require-pattern` ist das Spiegelbild von `forbid-pattern` und deckt den Fall,
den Marken **nicht** decken: eine zugesagte Aussage, die **innerhalb** einer
Auszeichnung steht (gemessen: 37 von 61 Lerneintrag-Marken tragen die geforderte
Form-Angabe im Inneren des Textlaufs, nicht an seinem Anfang). Eine
Marken-Alternative („eine von dreien") wird dadurch überflüssig und ist
**nicht** Teil der Zusage.

**Chronologie-Monotonie (`table.order`).** Eine chronologische Tabelle kippt
still ihre Richtung — wer eine Zeile anfügt, schaut auf die Zeile daneben statt
auf die Regel, und danach führt dieselbe Tabelle zwei gegenläufige Blöcke; kein
anderes Gate liest Reihenfolge. Ist `table.order` gesetzt (`asc` oder `desc` —
die Richtung ist **Regel**-Konfiguration, weil legitime Bestände beide führen),
prüft d-check jede **zusammenhängende** Tabelle des Abschnitts: die Zellen der
Schlüsselspalte (`table.order-column`, 1-basiert, Default 1) werden **typisiert** und
über benachbarte Datenzeilen **nicht-strikt** monoton verglichen (gleiche
Schlüssel erlaubt — mehrere Releases an einem Tag sind der Normalfall). Kopf-
und Trennzeile deklarieren keine Daten. Jede Zeile, die die Richtung bricht ⇒
`section-unordered` an dieser Zeile; **null Datenzeilen im Abschnitt** ⇒
derselbe Code als Leerlauf-Befund an der Abschnitts-Überschrift (die Bedingung
zu setzen **ist** die Behauptung, dass hier eine chronologische Tabelle steht).

Die Typ-Menge ist **geschlossen**: **ISO-Datum** (`JJJJ-MM-TT`) und
**Punkt-Version** (optionales `v`-Präfix, mindestens zwei numerische Segmente,
segmentweise numerisch verglichen — `1.10` > `1.9`, `0.60.2` > `0.60.0`; bei
gleichem Präfix ist die kürzere Segmentfolge kleiner). Der Typ ist Pflicht,
kein Komfort: ein zeichenweiser Vergleich meldet gemessen drei **korrekt**
sortierte Bestandstabellen rot. Getypt wird der **erste** Treffer beider Muster
in der **rohen** Zelle — die Bedingung liest die rohen
Abschnitts-Zeilen, weil die Bereinigung Inline-Code leert und reale
Schlüsselspalten (Release-Register) genau dort stehen; das ist die **erste** von zwei
ausdrücklich benannten Ausnahmen (die zweite ist die Überschriften-Bedingung). Die **Tabellenzeilen-Auswahl** bleibt
fence-treu (eine Tabelle in einem Fenced-Code-Block deklariert nichts). Eine
Zelle ohne typisierbaren Schlüssel, eine Zeile mit zu wenigen Zellen oder eine
**Typ-Mischung** innerhalb der Spalte ⇒ `section-cell-untyped` an dieser Zeile
— kein stilles Überspringen, sonst schaltete ein Tippfehler die Prüfung der
restlichen Tabelle wortlos ab; hinter der gemeldeten Zelle setzt der Vergleich
beim nächsten typisierbaren Nachbar-Paar wieder auf.

**Zellenlänge (`table.column`).** Eine Tabellenspalte, die
einen **Titel** trägt, nimmt still die ganze Entscheidung auf: wer eine Zeile
anfügt, schreibt so viel hinein, wie er gerade weiß, und niemand misst nach.
Aus einer derivativen Sicht wird so eine **zweite Quelle**, die von der
eigentlichen abdriften kann. Nennt `table.column` eine Spalte, prüft d-check jede
**zusammenhängende** Tabelle des Abschnitts: die Zellen dieser Spalte tragen
höchstens `cell-max-chars` **Zeichen** ⇒ sonst `section-cell-oversized` an
**dieser Zeile**, nicht am Abschnittskopf — dort ist die Reparatur.

**`table.column` ist eine Liste, und jeder Eintrag ist eine eigene Zusage.**
Mehrere Spalten desselben Abschnitts stehen damit unter **einem** Selektor —
sie kosten keine zweite Regel, die `files` und `section` wortgleich
wiederholt. Jeder Eintrag wird unabhängig ausgewertet, und das Befund-Ziel
trägt die Spalte; ohne diesen Zusatz fielen zwei zu lange Zellen **derselben
Zeile** unter die Deduplikation zusammen. Dieselbe Spalte zweimal zu nennen ist
deshalb ein Config-Fehler, kein doppeltes Gate.

Die Spalte wird über ihren **Kopfzeilen-Namen** adressiert, nicht über eine
Position: eine eingefügte Spalte verschöbe eine Positions-Angabe **still** auf
die falsche Spalte, während ein umbenannter Kopf **laut** meldet. Adressierbar
heißt: **genau eine** Kopfzelle trägt den Namen. Trägt ihn keine, ist die
Tabelle für diese Bedingung irrelevant (eine Nebentabelle im selben Abschnitt
schaltet die Messung nicht ab); trägt ihn eine Kopfzeile **mehrfach**, oder
bindet **keine** Tabelle des Abschnitts die Spalte, oder reicht eine Datenzeile
nicht bis zu ihr ⇒ `section-column-missing`. Der Leerlauf-Fall ist dieselbe
Doppel-Rolle wie bei der Chronologie: die Bedingung zu setzen **ist** die
Behauptung, dass es diese Spalte gibt.

**Eine Obergrenze allein lässt die leere Zelle durch.** Null Zeichen liegen
unter jeder Schwelle; eine Spalte, die nur nach oben begrenzt ist, darf leer
sein. Wer zusagt, dass sie **gefüllt** ist, sagt das mit `cell-min-chars` ⇒
sonst `section-cell-undersized`. Die beiden Grenzen tragen **eigene**
Grund-Codes, weil die Reparatur eine andere ist: ausfüllen statt kürzen.
Mindestens eine der beiden ist Pflicht, sobald ein Eintrag eine Spalte nennt.

**Gezählt werden Zeichen, nicht Bytes** — die Schwelle beschreibt einen Text,
und ein Umlaut ist ein Zeichen. Die Zell-Zerlegung ist **escape- und
backtick-bewusst**: `\|` ist ein Zeichen der Zelle und **kein** Zelltrenner. Das
ist keine Bequemlichkeit, sondern die Bedingung dafür, dass die Zusage trägt —
ein naiver Split zerteilte genau die Zellen, die ein Autor mit einer Pipe
füllt, und ließe die zu lange Zelle **unbemerkt** durch. **Grenze, benannt
statt zugesagt:** gemessen wird die Zelle, **wie sie dasteht**, Markdown-Syntax
eingeschlossen — eine Zelle aus einem einzigen langen Link ist lang, auch wenn
ihr sichtbarer Text kurz ist.

**Verhältnis zur Closure-Note-Struktur.** Die zweite Fähigkeit des Moduls
`planning` ([`DC-FA-PLAN-001`](#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in))
ist ein **Preset** dieser Semantik im Modus `one`: gleiche Abschnitts-Bestimmung,
gleiche Bereinigung, gleiche Zählung. Sie behält ihre eigenen Grund-Codes —
Grund-Codes sind stabil zugesagt — und bleibt für bestehende Konsumenten
unverändert. Doppelt ist die Konfigurations-Oberfläche, nicht die Mechanik; ein
Akzeptanzkriterium hält beide zusammen.

**Strikt opt-in, hermetisch, diagnose-only:** ohne aktives `structure` bzw. ohne
Regeln ist der Befundsatz byte-identisch
([`DC-QA-02`](#dc-qa-02--determinismus)); nur lesend, netzlos
([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)); kein
`--repair`-Hunk. **fail-closed** (Exit 2, vor dem Lauf): Regel ohne `files`;
ungültiges Glob in `files`/`exempt-paths`; weder `section` noch
`section-pattern` **oder** beide; unbekannter `sections`-Wert; nicht
kompilierendes `section-pattern`/`forbid-pattern`/`require-pattern`/`tasks-ignore-pattern`/`exempt-section-pattern`/`open-tasks-require-marker-section`/`skip-pattern`;
ein `exempt-expect-count` **ohne** `exempt-section-pattern` oder mit einem Wert **< 0**;
ein `skip-allows-empty` **ohne** `skip-pattern`;
ein `tasks-ignore-pattern` **ohne** `max-tasks` (dieselbe halbe Aktivierung wie
`table.order-column` ohne `table.order`); ein `open-tasks-require-marker`
**ohne** `max-open-tasks`, oder ein `open-tasks-require-marker-section`
**ohne** `open-tasks-require-marker` (dieselbe halbe Aktivierung, zwei Stufen
tief); explizit
gesetztes `min-sentences` < 1, `max-tasks` < 0, `max-open-tasks` < 0 oder
`max-lines` < 1 (Untergrenze **1**, nicht 0: der bereinigte Abschnittstext
ist so gut wie nie leer, `max-lines: 0` wäre faktisch ein
Abschnitts-Verbot); leerer Eintrag in
`require-all`; **explizit leerer** `hint` oder einer, der nur Whitespace trägt;
ein `hint` mit **Tab oder Zeilenumbruch** (die Befund-Zeile ist tab-getrennt und
einzeilig); `table.order` außerhalb `asc`/`desc`; explizit gesetztes
`table.order-column` < 1; `table.order-column` ohne `table.order` (eine halbe Aktivierung
ist ein Config-Fehler, kein Zustand); ein `table` **ohne** `order` und ohne
`column`-Eintrag (eine leere Klammer sagt nichts zu); ein `table.column[].name`
aus lauter Weißraum; **derselbe Name zweimal** in einer Spalten-Liste (beide
Einträge trügen dasselbe Befund-Ziel);
explizit gesetztes `cell-max-chars`/`cell-min-chars` < 1; eine Untergrenze
**über** der Obergrenze (keine Zelle erfüllt beides); und ein Spalten-Eintrag
**ohne** jede Grenze — hier gibt es, anders als
bei `table.order-column`, auf **keiner** Seite einen Default, den man still annehmen
könnte. **Ebenfalls Exit 2, und mit dem neuen Ort in der Meldung:** die fünf
flachen Vorgänger-Schlüssel auf Regel-Ebene (`table-order`, `table-column`,
`cell-max-column`, `cell-max-chars`, `cell-min-chars`) — eine Zusage, die
dasteht und nicht wirkt, wäre der schlimmste Ausgang.
**`exempt-paths` hebelt den Leerlauf-Befund nicht aus:** bleiben
nach Abzug null Kandidaten, ist das derselbe `section-missing` — sonst schaltete
ein Ventil die Regel still ab.

**Akzeptanzkriterien:**

- **Happy Path:** Given `structure` aktiv mit einer Regel im Default-Modus, deren Dokumente den geforderten Abschnitt samt erfüllter Bedingungen tragen, when `d-check --enable structure` läuft, then kein Befund, Exit 0.
- **Boundary (Modul-aus):** Given **kein** aktives `structure` oder eine leere Regel-Liste, when `d-check` läuft, then ist der Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)) und keine Datei wird zusätzlich gelesen.
- **`sections: each`:** Given eine Datei mit **drei** passenden Abschnitten, von denen einer eine Bedingung verletzt, when `d-check --enable structure` läuft, then **genau ein** Befund — für den verletzenden Abschnitt, mit dessen Zeile — und **kein** `section-ambiguous`.
- **`sections: one` (Default):** Given eine Datei mit **zwei** passenden Abschnitten, when `d-check --enable structure` läuft, then `section-ambiguous` mit der Zeile des **zweiten**, Exit 1 — und **kein** Bedingungs-Befund für diese Datei.
- **Negative (Abschnitt fehlt):** Given ein Dokument der Klasse **ohne** passende Überschrift, when `d-check --enable structure` läuft, then `section-missing` (`line` = 1), Exit 1.
- **Boundary (Inhalts-Ausnahme):** Given eine Regel mit `skip-pattern`, das den Marker eines archivierten Stubs trifft, when `d-check --enable structure` läuft, then wird der Stub nicht geprüft und der Volltext daneben schon, und eine unlesbare Datei bleibt Kandidatin. Nimmt das Muster **alle** übrigen Dateien, gilt die Nullmengen-Regel (`section-missing` auf dem Glob) — es sei denn, `skip-allows-empty: true` der Regel erklärt diese Leere zum Ruhezustand eines archivierenden Repos; dann **kein** Befund. Ohne `skip-pattern` ist der Schlüssel ein Nutzungsfehler (Exit 2). **Ohne** den Schlüssel ist der Befundsatz byte-identisch.
- **fail-closed (Inhalts-Ausnahme):** Given eine Regel mit nicht kompilierendem `skip-pattern` — oder mit `skip-allows-empty: true` ohne `skip-pattern` (halbe Aktivierung) —, when `d-check` startet, then Abbruch mit Exit-Code 2 und einer Meldung, die den Schlüssel nennt.
- **Negative (je Bedingung ein Code):** Given einen Abschnitt, der **zwei** Bedingungen zugleich verletzt, when `d-check --enable structure` läuft, then **zwei** Befunde mit **verschiedenen** Grund-Codes — die Deduplikation fasst sie nicht zusammen.
- **Boundary (fence-treu):** Given einen Abschnitt, dessen Sätze, Task-Items oder Marken **ausschließlich** in einem Fenced-Code-Block stehen, when `d-check --enable structure` läuft, then zählen sie nicht — die Bedingung gilt als verletzt.
- **Teilmenge (`tasks-ignore-pattern`):** Given einen Abschnitt mit sieben Task-Items, von denen vier dem Muster genügen, und `max-tasks: 3`, when `d-check --enable structure` läuft, then kein Befund; **ohne** den Schlüssel `section-oversized`, und die Meldung ist dann **byte-identisch** zu der vor dieser Fähigkeit. Ein fünfter, **nicht** getroffener Punkt ⇒ wieder `section-oversized`, dessen Meldung die Zahl der ignorierten nennt — auch wenn sie null ist.
- **Teilmenge (Muster-Ziel):** Given dieselben Items, when das Muster am **Item-Text** verankert ist (`^…`), then trifft es; when es am **Listen-Marker** verankert ist (`^- \[ \]…`), then trifft es **nicht** — geprüft wird der Text hinter der Checkbox. Given ein Item, dessen Wendung in **Inline-Code** steht, when ein Muster auf diese Wendung zielt, then trifft es **nicht** (die Zählung liest den bereinigten Text).
- **Teilmenge (`exempt-section-pattern`):** Given eine Datei mit drei gleichartigen Abschnitten, von denen zwei dem Muster genügen, `sections: each` und eine verletzte Bedingung in allen dreien, when `d-check --enable structure` läuft, then **genau ein** Befund; **ohne** den Schlüssel drei. Given ein Muster **ohne** die `#`-Folge, when es läuft, then trifft es **keinen** Abschnitt — geprüft wird dieselbe Zeile wie bei `section-pattern`.
- **Erklärte Leermenge (`exempt-expect-count`):** Given eine Datei mit drei gleichartigen Abschnitten, die **alle** von `exempt-section-pattern` getroffen werden, und `exempt-expect-count: 3`, when `d-check --enable structure` läuft, then **kein Befund**, Exit 0 — **ohne** den Schlüssel `section-missing`. Given dieselbe Datei mit `exempt-expect-count: 2` **oder** `: 4`, then je ein `section-exempt-mismatch`, dessen Meldung beide Zahlen nennt. Given einen vierten, **nicht** getroffenen Abschnitt und weiterhin `: 3`, then wird nur dieser geprüft; bei `: 4` meldet die Regel den Mismatch, obwohl noch eine Restmenge da ist.
- **Erklärte Leermenge (Trennung und Null):** Given ein `section-pattern`, das **nichts** trifft, und ein gesetztes `exempt-expect-count`, when der Lauf endet, then `section-missing` — ein Konfigurationsdefekt bleibt einer. Given ein Muster, das nichts ausnimmt, und `exempt-expect-count: 0`, then werden **alle** Abschnitte geprüft und es entsteht kein Mismatch; given dasselbe `: 0`, aber ein Muster, das **einen** Abschnitt nimmt, then `section-exempt-mismatch` — die deklarierte Null ist eine Aussage und wird widerlegt, nicht übergangen.
- **Erklärte Leermenge (Reichweite):** Given eine Regel, deren `files`-Glob **mehrere** Dateien trifft, und ein gesetztes `exempt-expect-count`, when der Lauf endet, then wird die Zahl gegen **jede** Datei einzeln gehalten — nicht gegen die Summe; und given eine Datei mit einem `section-exempt-mismatch`, then trägt sie **genau diesen einen** Befund: die Prüfung dieser Datei bricht ab, die übrigen Bedingungen laufen für sie nicht mehr.
- **Offene Task-Items roh gezählt (`max-open-tasks`):** Given ein Abschnitt, in dem ein offenes Task-Item von einer **mehrzeiligen** Inline-Code-Spanne umschlossen ist, when `d-check --enable structure` mit `max-open-tasks: 0` läuft, then meldet die Regel `section-tasks-open` auf der **Zeile des Items** — während `forbid-pattern` über denselben Abschnitt **nichts** meldet, weil die absatzweise Paarung das Item leert. Given denselben Abschnitt ohne den Schlüssel, then meldet die Regel nichts (abwesender Schlüssel ⇒ Bedingung aus); die **explizit gesetzte Null** ist davon unterscheidbar.
- **Offene Task-Items — Lexik und Granularität:** Given Task-Items mit den Markern `-`, `*`, `+` und als geordnete Liste, eingerückt und mit Tabulator als Trenner, when der Lauf endet, then meldet **jedes offene** und **kein gehaktes** (`[x]`/`[X]`); given zwei offene Items in einem Abschnitt, then **zwei** Befunde auf ihren je eigenen Zeilen, nicht einer. Given `max-open-tasks: 2` und vier offene Items, then genau **zwei** Befunde — auf dem dritten und vierten Item in Dokument-Reihenfolge.
- **Offene Task-Items — Fence und Abschnittsgrenze:** Given ein offenes Task-Item **innerhalb** eines Fenced-Blocks, when der Lauf endet, then **kein** Befund; given dasselbe Item außerhalb, then einer. Given ein offenes Item im **folgenden** Abschnitt, then zählt es nicht mit — die Bedingung endet an der Abschnittsgrenze.
- **Bedingte Pflicht-Marke, Erlaubnis (`open-tasks-require-marker`):** Given `max-open-tasks: 0`, `open-tasks-require-marker: "Gegenstand"` und einen Abschnitt mit **drei** offenen Task-Items sowie der Marke `**Gegenstand:**` im bereinigten Text, when `d-check --enable structure` läuft, then **kein** Befund — die drei `section-tasks-open` entfallen vollständig.
- **Bedingte Pflicht-Marke, Pflicht:** Given dieselbe Regel und denselben Abschnitt **ohne** die Marke, when der Lauf endet, then **genau ein** `section-open-tasks-marker-missing` auf der Überschriftszeile — **nicht** die drei `section-tasks-open`, die ohne den Schlüssel entstünden.
- **Bedingte Pflicht-Marke, Normalfall unberührt:** Given dieselbe Regel und einen Abschnitt **ohne** offene Task-Items (alle gehakt), when der Lauf endet, then kein Befund — unabhängig davon, ob die Marke dasteht; die Kopplung greift nur, wenn `max-open-tasks` selbst bereits meldet.
- **Marken-Suche in einem anderen Abschnitt (`open-tasks-require-marker-section`):** Given dieselbe Regel plus `open-tasks-require-marker-section: '^#{1,3} [0-9]+\. Closure-Notiz'`, einen DoD-Abschnitt mit **zwei** offenen Task-Items und **keiner** Marke darin, aber einem **separaten** Abschnitt „## 7. Closure-Notiz" mit `**Gegenstand:** entfallen: …`, when `d-check --enable structure` läuft, then **kein** Befund — die Marke gilt als vorhanden, weil sie im benannten Abschnitt steht, nicht im gezählten. Given denselben Aufbau **ohne** `open-tasks-require-marker-section`, then **ein** `section-open-tasks-marker-missing` — der Vorzustand vor dieser Erweiterung, der Baseline `v6.9.0`s eigene Ziel-Form (Marke ausschließlich in einem eigenen Closure-Abschnitt) fälschlich als „Marke fehlt" liest.
- **Marken-Suche, fehlender benannter Abschnitt:** Given dieselbe Kopplung, aber eine Datei **ohne** einen zu `open-tasks-require-marker-section` passenden Abschnitt, when der Lauf endet, then gilt die Marke als fehlend — `section-open-tasks-marker-missing`, nicht Exit 2 und keine stille Ausnahme.
- **Marken-Suche, abweichende Nummerierung:** Given `open-tasks-require-marker-section: '^#{1,3} [0-9]+\. Closure-Notiz'` und einen Abschnitt „## 9. Closure-Notiz (nach `done/`)" mit der Marke, when der Lauf endet, then wird sie gefunden — das Muster ankert nur den Präfix, nicht die vollständige Zeile.
- **Bedingte Pflicht-Marke, abwesender Schlüssel:** Given dieselbe Regel **ohne** `open-tasks-require-marker`, when derselbe Abschnitt ohne Marke geprüft wird, then die **drei** `section-tasks-open`-Befunde wie vor dieser Fähigkeit — byte-identisches Verhalten.
- **Teilmenge (Nullmenge und Kardinalität):** Given ein `exempt-section-pattern`, das **alle** Treffer nimmt, when der Lauf endet, then `section-missing` (`line` = 1) und die Meldung nennt `exempt-section-pattern` samt Zahl — kein stilles Grün. Given zwei Treffer bei `sections: one`, von denen einer ausgenommen ist, when der Lauf endet, then **kein** `section-ambiguous`: die Ausnahme läuft vor der Kardinalitäts-Prüfung.
- **Marken-Formen:** Given einen Abschnitt, der eine `require-all`-Marke als Listen-Item (`- **M:**`), bare (`**M:**`) oder qualifiziert (`- **M (Zusatz):**`) trägt, when `d-check --enable structure` läuft, then gilt sie in **allen drei** Formen als vorhanden; trägt er sie nur als Wort im Fließtext, dann `section-marker-missing`.
- **`require-pattern`:** Given einen Abschnitt, dessen zugesagte Aussage **innerhalb** einer Auszeichnung steht, when eine `require-pattern`-Regel sie beschreibt, then kein Befund; fehlt sie, dann `section-pattern-missing`.
- **Chronologie (Happy):** Given eine Regel mit `table.order: desc` und einen Abschnitt, dessen Tabelle in der Schlüsselspalte absteigend sortiert ist — gleiche Schlüssel in Folge eingeschlossen —, when `d-check --enable structure` läuft, then kein Befund.
- **Chronologie (Bruch):** Given dieselbe Regel und eine Datenzeile, deren Schlüssel größer als der ihrer Vorgänger-Zeile ist, when der Lauf endet, then `section-unordered` mit der Zeile der **brechenden** Datenzeile, Exit 1.
- **Chronologie (Typ-Pflicht):** Given eine absteigend sortierte Versions-Spalte, in der `0.10.0` über `0.9.0` steht, when der Lauf endet, then **kein** Befund — segmentweise numerisch ist `0.10.0` größer; ein zeichenweiser Vergleich meldete rot.
- **Chronologie (Roh-Lesung):** Given eine Schlüsselspalte, deren Zellen in Inline-Code stehen — eine davon zusätzlich mit HTML-Anker —, when der Lauf endet, then wird jede Zelle getypt und die Ordnung geprüft; auf dem bereinigten Abschnitts-Text wäre jede Zelle leer.
- **Chronologie (untypisierbar):** Given eine Datenzeile, deren Schlüsselzelle kein Datums-/Versions-Token trägt (oder zu wenige Zellen hat, oder deren Typ vom typisierbaren **Vorgänger** abweicht), when der Lauf endet, then `section-cell-untyped` an **genau dieser** Zeile — der Vergleichs-Anker wird nach jedem Befund zurückgesetzt: eine gesunde Folge-Zeile hinter einer Misch-Zelle meldet **nicht**, und benachbarte typisierbare Paare werden weiterhin verglichen.
- **Chronologie (Kopf/Fence/Leerlauf):** Given eine Tabelle, deren Kopfzeile ein Wort in der Schlüsselspalte trägt, when der Lauf endet, then zählen Kopf- und Trennzeile nicht als Datenzeilen; Given ein Abschnitt, dessen einzige Tabellenzeilen in einem Fenced-Code-Block stehen oder der gar keine trägt, then `section-unordered` als Leerlauf-Befund an der Abschnitts-Überschrift.
- **Ventil:** Given ein Dokument, dessen Pfad einem `exempt-paths`-Glob der Regel entspricht, when `d-check --enable structure` läuft, then kein Befund für dieses Dokument.
- **Preset-Kopplung:** Given dieselbe Datei, einmal über eine `structure`-Regel und einmal über die Closure-Fähigkeit mit gleichwertiger Konfiguration, when beide laufen, then melden sie an **denselben Zeilen** — die Semantiken fallen aus einer Mechanik.
- **fail-closed (Leerlauf):** Given eine Regel, deren `files`-Glob keine Datei trifft — auch nach Abzug von `exempt-paths` —, when `d-check --enable structure` läuft, then `section-missing` auf dem Glob, Exit 1.
- **fail-closed (Config-Rand):** Given eine Regel mit einem der oben aufgezählten Config-Fehler, when `d-check` startet, then Exit 2 vor dem Lauf.
- **Überschriften-Muster (Happy Path):** Given eine Regel mit `headings-match` und einen Abschnitt, dessen sämtliche Unterabschnitte dem Muster genügen, when `d-check --enable structure` läuft, then kein Befund, Exit 0.
- **Überschriften-Muster (Negative, je Überschrift):** Given einen Abschnitt mit **zwei** verletzenden Unterabschnitten, when der Lauf endet, then **zwei** Befunde `section-heading-mismatch`, jeder auf der **Zeile seiner** Überschrift, jeder mit dem Überschriften-Text in der Meldung.
- **Überschriften-Muster (Lexik des Moduls):** Given verletzende Überschriften in den Formen, an denen eine nachgebaute Lexik scheitert — **eingerückt**, mit **Tab** statt Leerzeichen getrennt, und eine gleichlautende Zeile **innerhalb** eines Fenced-Blocks —, when der Lauf endet, then melden die ersten beiden, die dritte nicht.
- **Überschriften-Muster (Ebene):** Given einen Abschnitt der Ebene 2 mit einer verletzenden Überschrift der Ebene 3 **und** einer der Ebene 4, when die Regel keine `headings-level` nennt, then meldet nur die der Ebene 3 (Default = Abschnitts-Ebene + 1); mit `headings-level: 4` nur die der Ebene 4.
- **Überschriften-Muster (wirkungslos, benannt):** Given einen Abschnitt **ohne** Überschrift der geprüften Ebene, when der Lauf endet, then kein Befund — die Bedingung ist dann vacuously wahr, und genau deshalb wird ihre Einführung vorher rot gemessen.
- **Überschriften-Muster (Modul-aus):** Given eine Regel **ohne** `headings-match`, when `d-check` läuft, then ist der Befundsatz byte-identisch zum Lauf ohne den Schlüssel ([`DC-QA-02`](#dc-qa-02--determinismus)); ein nicht kompilierendes Muster ⇒ Exit 2, ein `headings-level` außerhalb 1–6 ⇒ Exit 2.
- **Zellenlänge (Happy Path):** Given eine Regel mit einem `table.column`-Eintrag (`name` plus `cell-max-chars`) und einen Abschnitt, dessen Zellen dieser Spalte unter der Schwelle bleiben — während eine **Nachbar**-Spalte sie deutlich überschreitet —, when `d-check --enable structure` läuft, then kein Befund, Exit 0: die Bedingung ist **spalten**-gebunden, nicht zeilen-pauschal.
- **Zellenlänge (Negative, auf ihrer Zeile):** Given dieselbe Regel und eine Datenzeile, deren Zelle die Schwelle überschreitet, when der Lauf endet, then `section-cell-oversized` mit der Zeile **dieser Datenzeile** (nicht der Abschnitts-Überschrift), und die Meldung nennt Ist- und Soll-Zahl.
- **Zellenlänge (Grenzfall):** Given eine Zelle mit **genau** `cell-max-chars` Zeichen, when der Lauf endet, then kein Befund; Given eine mit **einem** Zeichen mehr, then genau ein Befund — die Schwelle ist die größte zulässige Länge.
- **Zellenlänge (Zeichen, nicht Bytes):** Given eine Zelle aus 20 Umlauten (40 Byte) bei `cell-max-chars: 20`, when der Lauf endet, then **kein** Befund — eine Byte-Zählung meldete sie rot.
- **Zellenlänge (escapte Pipe):** Given eine zu lange Zelle, die eine escapte Pipe (`\|`) enthält, when der Lauf endet, then wird sie als **eine** Zelle gemessen und gemeldet, und die escapte Pipe zählt als **ein** Zeichen — ein naiver Split an `|` zerteilte sie und ließe sie unbemerkt durch.
- **Zellenlänge (Spalte nicht adressierbar):** Given einen Abschnitt, dessen Tabellen den Namen **nicht** tragen, when der Lauf endet, then `section-column-missing` an der Abschnitts-Überschrift; Given eine Kopfzeile, die ihn **zweimal** trägt, then derselbe Code auf der **Kopfzeile**; Given eine Datenzeile mit zu wenigen Zellen, then derselbe Code auf **dieser** Zeile.
- **Zellenlänge (Leerlauf und Fence-Treue):** Given einen Abschnitt **ohne** Tabelle — oder einen, dessen einzige Tabelle in einem Fenced-Code-Block steht —, when der Lauf endet, then `section-column-missing` als Leerlauf-Befund: eine Tabelle im Fence deklariert nichts, und eine Bedingung, die nichts misst, meldet nicht Erfolg.
- **Zellenlänge (zwei Tabellen):** Given einen Abschnitt mit zwei Tabellen, von denen nur die zweite die Spalte trägt, when der Lauf endet, then meldet **nur** die zu lange Zelle der zweiten — eine Tabelle ohne die Spalte schaltet die Messung der anderen **nicht** ab.
- **Zellenlänge (leere Zelle):** Given eine Regel mit **nur** `cell-max-chars` und eine **leere** Zelle der benannten Spalte, when der Lauf endet, then **kein** Befund — null Zeichen liegen unter jeder Obergrenze; Given dieselbe Regel **mit** `cell-min-chars`, then `section-cell-undersized` auf **ihrer** Zeile, mit einem **anderen** Grund-Code als die zu lange Zelle.
- **Zellenlänge (zwei Spalten, eine Zeile):** Given **eine** Regel, deren `table.column` **zwei** Einträge über verschiedene Spalten trägt, und eine Zeile, die in **beiden** verletzt, when der Lauf endet, then **zwei** Befunde — das Befund-Ziel trägt die Spalte, sonst fielen sie unter die Deduplikation (Datei, Zeile, Regel, Ziel, Grund) zusammen. Die **Regel-Identität** trägt die Zellen-Spalten **nicht**: sie leben innerhalb einer Regel und können keine zwei Regeln kollidieren lassen.
- **Hinweis (Happy Path):** Given eine Regel mit `hint` und einen Abschnitt, der ihre Bedingung verletzt, when `d-check --enable structure` läuft, then trägt der Befund den **verfassten** Text als Erläuterung — nicht die modul-eigene Meldung —, und der Grund-Code bleibt unverändert.
- **Hinweis (Modul-aus):** Given dieselbe Regel **ohne** `hint`, when der Lauf endet, then ist der Befundsatz byte-identisch zum Lauf vor der Einführung des Schlüssels ([`DC-QA-02`](#dc-qa-02--determinismus)): gleiche Zeile, gleicher Grund-Code, modul-eigene Meldung.
- **Hinweis (Nicht-Mess-Befunde):** Given eine Regel mit `hint`, deren `files`-Glob **keine** Datei trifft, deren Dateibaum **unlesbar** ist oder deren Kandidat als **Einzeldatei** unlesbar ist, when der Lauf endet, then trägt der Befund die **fail-closed-Ursache**, nicht den Hinweis — die Regel hat dort nicht gemessen.
- **Hinweis (Config-Rand):** Given `hint` **explizit leer** oder nur Whitespace, when `d-check` startet, then Exit 2 vor dem Lauf; Given einen `hint` mit **Tab oder Zeilenumbruch**, then ebenfalls Exit 2 — die Befund-Zeile ist tab-getrennt und einzeilig ([`DC-FA-CLI-004`](#dc-fa-cli-004--ausgabeformate)).
- **Zellenlänge (ein Selektor, viele Spalten):** Given einen Abschnitt und **vier** zu begrenzende Spalten, when sie als vier Einträge **einer** Regel konfiguriert sind, then gilt jede Zusage einzeln und `files`/`section` stehen **einmal** da; Given denselben `name` **zweimal** in einer Liste, then Exit 2 vor dem Lauf — zwei Einträge derselben Spalte trügen dasselbe Befund-Ziel.
- **Zellenlänge (Modul-aus / Config-Rand):** Given eine Regel **ohne** `table`, when `d-check` läuft, then ist der Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)); Given einen Spalten-Eintrag ohne jede Grenze, ein `table` ohne `order` und ohne `column`, einen `name` aus lauter Weißraum, ein explizit gesetztes `cell-max-chars`/`cell-min-chars` < 1 oder eine Untergrenze **über** der Obergrenze, then Exit 2 vor dem Lauf.
- **Zellenlänge (Vorgänger-Schlüssel):** Given eine Regel, die einen der fünf flachen Vorgänger-Schlüssel auf Regel-Ebene trägt (`table-order`, `table-column`, `cell-max-column`, `cell-max-chars`, `cell-min-chars`), when `d-check` startet, then Exit 2 **mit dem neuen Ort in der Meldung** — nicht stilles Ignorieren und nicht die generische Unbekannt-Feld-Meldung des Decoders.
- **Zeilenbudget (Grenzwert):** Given eine Regel mit `max-lines: N` und ein Abschnitt, dessen bereinigter Text genau `N` Zeilen trägt, when `d-check --enable structure` läuft, then kein Befund; trägt er `N+1` Zeilen, then `section-lines-exceeded` auf der **Überschriften-Zeile** des Abschnitts, Exit 1 — der Grenzwert ist inklusiv, wie bei `cell-max-chars`.
- **Zeilenbudget (Fenced-Code zählt nicht mit):** Given denselben Abschnitt, dem ein Fenced-Code-Block mit beliebig vielen Zeilen hinzugefügt wird, when derselbe Lauf läuft, then ändert sich die gezählte Zeilenzahl **nicht** — dieselbe Grundmenge wie bei `min-sentences`, aus der `SectionProse` Fenced-Code vollständig entfernt.
- **Zeilenbudget (Config-Rand):** Given `max-lines` explizit `0` oder negativ, when `d-check` startet, then Exit 2 vor dem Lauf — die Untergrenze ist `1`, nicht `0`.
- **Zeilenbudget (Modul-aus):** Given eine Regel **ohne** `max-lines`, when derselbe Abschnitt geprüft wird, then ist der Befundsatz byte-identisch zum Lauf vor der Einführung des Schlüssels ([`DC-QA-02`](#dc-qa-02--determinismus)).

**Out-of-Scope:** Aussagen über den **Ort** eines Dokuments (Dateinamens-,
Verzeichnis- oder Nummerierungs-Konventionen) — keine Struktur *innerhalb* eines
Dokuments; eine **Stichtags**-Regel („erst ab Kennung N"), die die
Kennungs-Konvention des Adopters interpretieren müsste (d-check führt keinen
zweiten Regel-Interpreter, dieselbe Grenze wie die Index-Wahrheit in
[`DC-FA-TRK-001`](#dc-fa-trk-001--getrackt-status-auflösbarer-referenz-ziele-modul-tracked-opt-in));
**namentliche Ausnahmen innerhalb einer Datei** (einzelne Abschnitte einer Klasse
ausnehmen) — ausdrückbar ist nur die Pfad-Ausnahme, alles andere wäre eine
zweite Kennungs-Semantik; die **Bedeutung** des Inhalts; verschachtelte Regeln
und mehr als ein Abschnitts-Typ pro Regel (wer zwei Typen prüfen will, schreibt
zwei Regeln — das ist hier kein Ausweg, sondern der Normalfall, weil die Typen
verschieden sind); weitere **Schlüssel-Typen** der Chronologie-Bedingung
jenseits von ISO-Datum und Punkt-Version (geschlossene Menge — ein dritter Typ
ist ein Change Request, kein konfigurierbares Muster: kein zweiter
Regel-Interpreter, dieselbe Grenze wie oben); **Ordnungs-Aussagen über
Tabellen- oder Spalten-Grenzen hinweg** (zwei getrennt sortierte, gegenläufige
Tabellen im selben Abschnitt bleiben unerkannt — benannte Grenze; der belegte
Anlassfall ist der Richtungs-Bruch **innerhalb** einer Tabelle).

**Aufgelöste Grenze (0.72.0, Form seit 0.73.0):** *zwei Zusagen über
verschiedene Spalten desselben Abschnitts* waren bis 0.71.0 ein
Konfigurations-Duplikat (Exit 2), weil die Regel-Identität nur aus Glob und
Abschnitts-Selektor bestand. Seit 0.73.0 sind die Zellen-Spalten eine **Liste
innerhalb einer Regel** und können zwei Regeln gar nicht mehr kollidieren
lassen; getrennt werden ihre **Befunde**, über das Ziel `… :: Spalte <name>` —
ohne das fielen zwei Befunde über **dieselbe Zeile** mit **demselben**
Grund-Code unter die Deduplikation zusammen, und einer bliebe unsichtbar. Die
**Regel-Identität** trägt weiterhin ein **explizit** gesetztes
`table.order-column`: zwei Chronologie-Zusagen über denselben Abschnitt sind
zwei Regeln und brauchen zwei Identitäten. Eine Regel, die **keine** Spalte
nennt, behält ihre Identität unverändert.

---

### DC-FA-TRK-001 — Getrackt-Status auflösbarer Referenz-Ziele (Modul `tracked`, opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `tracked` prüft d-check für
jedes **auflösbare, existierende** repo-interne **Datei**-Ziel eines Links oder
Bildes (die Datei-Ebene
der [`DC-FA-LINK-001`](#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links)-Auflösung
— dieselbe Auflösungs-**Mechanik**, unabhängig davon, ob das Modul `links`
aktiv ist; Anker sind hier irrelevant), ob die Zieldatei im **git-Index
getrackt** ist. Verzeichnis-Ziele sind kein Kandidat (der Index führt nur
Dateien); Symlink-Referenzen — das Ziel ist oder durchläuft einen Symlink —
sind kategorisch die Domäne von
[`DC-FA-LINK-002`](#dc-fa-link-002--symlink-ablehnung) (`links`
meldet `symlink`), `tracked` prüft sie nicht (der Index führt den realen
Pfad, nicht den Alias — sonst false-positive hinter getrackten
Verzeichnis-Symlinks).
Existiert das Ziel nur im Arbeitsbaum — untracked, gleich ob vergessen oder
gitignoriert —, entsteht der Befund `target-untracked`: die Referenz ist beim
Erzeuger grün, wäre aber auf **jedem frischen Klon** ein `target-missing`
(Umgebungs-Drift zwischen Arbeitsbäumen). Das Modul fängt diese Falle am
Entstehungsort statt erst in der CI des nächsten Checkouts.

Die **Wahrheit ist der Index**, nicht die `.gitignore`-Syntax: d-check parst
keine ignore-Regeln (kein zweiter Regel-Interpreter); eine frisch per `git add`
gestagte, noch nie committete Datei gilt als **getrackt** — neue Doku wird mit
dem Staging grün, der Inner-Loop bleibt arbeitsfähig.

Dafür liest `tracked` das im read-only-Mount vorhandene `.git` über den
**VCS-Port** ([`DC-FA-VCS-001`](#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in)/[`DC-FA-COMMITS-001`](#dc-fa-commits-001--traceability-kennung-in-commit-messages-über-eine-commit-range-modul-commits-opt-in):
reine-Go-Implementierung, **ohne git-Binary**, **ohne Netz**) — aber **ohne
Commit-Range**: geprüft wird ausschließlich der Index-Stand des Arbeitsbaums.
Die Eingabe ist gegenüber den hermetischen Modulen erweitert (das `.git`),
bleibt aber **lokal, lesend und deterministisch**: derselbe Arbeitsbaum +
derselbe Index ⇒ derselbe Befundsatz ([`DC-QA-02`](#dc-qa-02--determinismus)),
kein Netzzugriff, kein Schreiben
([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).

**Kein Doppelbefund:** ein nicht existierendes Ziel bleibt `target-missing`
([`DC-FA-LINK-001`](#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links));
`tracked` prüft nur Ziele, die die Link-Auflösung erfolgreich fand (dasselbe
Prinzip wie [`DC-FA-PIN-001`](#dc-fa-pin-001--content-pin-gegen-inhaltlichen-drift-modul-pins-opt-in)
— struktureller Befund bleibt beim Struktur-Modul). Ventil:
`tracked.exempt-targets` (Glob über den **aufgelösten** Zielpfad, Syntax wie
`scan.ignore`) nimmt absichtlich untrackte Ziele aus (z. B. lokal generierte
Artefakte, deren Erzeugung der Konsument selbst verantwortet).

**Strikt opt-in, fail-closed, diagnose-only:** `tracked` ist nie Default-Modul
(wie `vcs`/`commits`); ohne aktives `tracked` ist der Befundsatz byte-identisch
und nichts wird über den Markdown-Baum hinaus gelesen. **fail-closed:** aktives
`tracked` ohne lesbares `.git` ⇒ Fehler (Exit 2) mit Hinweis auf stderr — kein
stilles Grün. `target-untracked` liefert keinen `--repair`-Hunk (`git add` bzw.
Committen ist eine menschliche Entscheidung; vgl.
[`DC-FA-CLI-008`](#dc-fa-cli-008--reparatur-patch)).

**Akzeptanzkriterien:**

- **Happy Path:** Given `tracked` aktiv und ein Link auf eine existierende, im git-Index getrackte Datei, when `d-check --enable tracked` läuft, then kein Befund, Exit 0.
- **Boundary (Index-Wahrheit):** Given ein Link auf eine existierende Datei, die frisch per `git add` gestagt und noch nie committet ist, when `d-check --enable tracked` läuft, then kein Befund — der Index entscheidet, nicht die Commit-Historie.
- **Boundary (Modul-aus / git-frei):** Given **kein** aktives `tracked`, when `d-check` in einer netzlosen, read-only Umgebung läuft, then ist der Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)) und es erfolgt kein `.git`-Zugriff ([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
- **Negative:** Given `tracked` aktiv und ein Link auf eine Datei, die im Arbeitsbaum existiert, aber nicht im Index getrackt ist (untracked oder gitignoriert), when `d-check --enable tracked` läuft, then ein Befund `target-untracked` (Datei, Zeile, aufgelöstes Ziel), Exit 1.
- **Kein Doppelbefund:** Given `tracked` aktiv und ein Link auf eine **nicht existierende** Datei, when `d-check --enable tracked` läuft, then nur `target-missing` (Modul `links`), kein zusätzliches `target-untracked`.
- **Ventil:** Given ein untracktes, existierendes Ziel, dessen aufgelöster Pfad einem `tracked.exempt-targets`-Glob entspricht, when `d-check --enable tracked` läuft, then kein Befund für dieses Ziel.
- **fail-closed (git-Eingabe fehlt):** Given `tracked` aktiv, aber **kein** lesbares `.git` unter der Scan-Wurzel, when `d-check --enable tracked` läuft, then **Exit 2** mit Hinweis auf stderr — kein stilles Grün.

**Out-of-Scope:** Inline-Code-Pfade
([`DC-FA-CODE-001`](#dc-fa-code-001--explizite-pfade-in-inline-code-modul-codepaths-opt-in)-Ziele)
in der ersten Ausbaustufe (Re-Evaluierung nach Praxis-Evidenz); der
Getrackt-Status **gescannter Dateien selbst** (würde jede WIP-Datei vor dem
ersten `git add` flaggen — die Gegenrichtung der Drift bleibt bei der
`scan.ignore`-Disziplin und der CI als Netz); **Verzeichnis**-Ziele (der
Index führt nur Dateien — ein gitignoriertes Verzeichnis ohne getrackte
Dateien als Linkziel bleibt ungefangen, Re-Evaluierung nach
Praxis-Evidenz) und **Symlink**-Referenzen (kategorisch
[`DC-FA-LINK-002`](#dc-fa-link-002--symlink-ablehnung)-Domäne);
Interpretation der `.gitignore`-Syntax (der Index ist die einzige
Wahrheit); intent-to-add-Feinheiten (`git add -N` gilt als getrackt);
Submodule und verschachtelte Arbeitsbäume (linked worktree ⇒ Exit 2);
Schreiben/`git add` durch das Werkzeug (read-only).

---

### DC-FA-TGT-001 — Deklarations-Konsistenz zwischen Doku und Build-Targets (Modul `targets`, opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `targets` prüft d-check, dass
die in der Doku als ` `make X` ` **behaupteten** Build-Targets und die real im
Makefile definierten Targets übereinstimmen — die maschinelle Form des
Vertrags „kein halluziniertes Gate / kein undokumentiertes Gate" (Meta-Gate
gegen Harness-Lügen). Zwei Richtungen mit je eigenem Grund-Code (dazu opt-in
die Disjunktheit mehrerer Autoritäts-Dateien, unten):

- **Phantom-Gate (`gate-phantom`):** ein ` `make X` `-Token in einer
  konfigurierten Doku-Datei (`targets.doc-tables`), zu dem **keine** Regel in
  einer konfigurierten Makefile-Quelle (`targets.makefiles`) existiert — die
  Doku behauptet ein Gate, das es nicht gibt (Befund an Datei:Zeile der
  Doku-Behauptung).
- **Undeklariertes Gate (`gate-undocumented`):** eine Makefile-Regel (minus
  `targets.exempt-targets`), die in keiner Autoritäts-Doku (`targets.authority`)
  als ` `make X` ` steht — ein Gate ohne Deklaration (Befund an
  Datei:Zeile der Makefile-Regel).

**Tabellen-Scoping (Erkennungs-Vertrag):** ` `make X` ` gilt **nur in
Tabellenzeilen** (Zeilen mit `|`-Präfix) als Existenz-/Vollständigkeits-
Behauptung — Prosa-Erwähnungen (z. B. „Richtig: ` `make gates` `") zählen
**nicht**. Ohne diese Regel würden in Prosa erwähnte, entfernte Targets zu
spuriösen `gate-phantom`-Befunden.

Dafür liest `targets` die konfigurierten Doku- und Makefile-Dateien über den
**Filesystem-Port** (`ReadFile`) — **hermetisch** wie das Modul `planning`
([`DC-FA-PLAN-001`](#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in)):
**kein** git, **kein Ausführen** des Makefile, **kein** Netz. Die
Target-Erkennung im Makefile ist eine Zeilen-Heuristik (literale Regelnamen am
Zeilenanfang, ohne Zuweisungen und `.PHONY`); Pattern-Rules und variabel
benannte Targets sind kein Kandidat. Die Eingabe bleibt lokal, lesend und
deterministisch ([`DC-QA-02`](#dc-qa-02--determinismus)/[`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
Dieselbe Klasse wie `planning` — „Doku-Behauptung ↔ Repo-Struktur": dort
Roadmap ↔ Verzeichnis, hier Doku-Tabelle ↔ Makefile-Regeln.

**Strikt opt-in, fail-closed, diagnose-only:** `targets` ist nie Default-Modul;
ohne aktives `targets` ist der Befundsatz byte-identisch
([`DC-QA-02`](#dc-qa-02--determinismus)) und nichts über den Markdown-Baum
hinaus wird gelesen. **fail-closed:** aktiv mit einer fehlenden konfigurierten
Datei (Makefile oder Doku-Datei) ⇒ **Exit 2** mit Hinweis auf stderr — kein
stilles Grün. Leeres `targets.makefiles` ⇒ Richtungen 1 und 2 inert (keine
Regelmenge; die opt-in-Disjunktheit läuft unabhängig davon);
leeres `targets.doc-tables` ⇒ Richtung 1 (Phantom) entfällt, leeres
`targets.authority` ⇒ Richtung 2 entfällt — die beiden Richtungen sind
voneinander unabhängig.
`gate-phantom`/`gate-undocumented`/`gate-declared-twice` liefern keinen `--repair`-Hunk
([`DC-FA-CLI-008`](#dc-fa-cli-008--reparatur-patch)) — Doku- bzw. Makefile-Edit
ist eine menschliche Entscheidung.

**Makefile-Quellen als Glob:** Ein `targets.makefiles`-Eintrag mit
Glob-Zeichen (Stern, Fragezeichen, öffnende eckige Klammer) ist ein
Muster und expandiert gegen die Repo-Wurzel — mit derselben segmentweisen
Glob-Semantik wie die übrigen Glob-Schlüssel, Doppelstern für beliebig
viele Verzeichnisse. Jede Treffer-Datei wird wie ein wörtlicher Eintrag
gelesen, Befunde nennen den echten Dateipfad. Eine Datei, die wörtlich und
per Glob (oder von zwei Globs) erfasst wird, zählt ihre Regeln einmal. Ein
Glob **ohne Treffer** bricht mit **Exit 2** ab — wie eine fehlende wörtliche
Datei; ein leerer Glob prüfte sonst unbemerkt nichts. Ein ungültiges Muster
ist beim Laden ein Konfigurationsfehler, und Glob-Einträge unterliegen
derselben Pfad-Regel wie wörtliche (relativ, kein führender Schrägstrich,
keine Elternverweise). **Grenzen:** Die Expansion ist von `scan.roots` und
`scan.ignore` unabhängig — wie ein wörtlicher Eintrag, denn Makefiles
gehören nicht zur Markdown-Scan-Menge. Gesucht wird ab dem festen
Verzeichnis-Präfix eines Musters (die führenden Segmente ohne
Glob-Zeichen) und nur, wenn jede Komponente dieses Präfixes ein echtes
Verzeichnis ist — ein symbolischer Link im Präfix ergibt keine Treffer und
damit Exit 2. **Unterhalb** des Präfixes werden die fest übersprungenen
Verzeichnisnamen (etwa `build`, `vendor`) nicht betreten, auch wenn das
Muster sie ausdrücklich nennt; im Präfix selbst gilt das nicht. Ein
symbolischer Link unterhalb, den das Muster trifft, bricht mit Exit 2 ab
(Hinweis: wörtlich eintragen), statt still übergangen zu werden; ein
symbolisch verlinktes Verzeichnis unterhalb wird nicht betreten. Ob zwei
Nennungen dieselbe Datei meinen, entscheidet der bereinigte Pfad (etwa
mit und ohne führendes `./`); gelesen und gemeldet wird die Form der
ersten Nennung. Einträge ohne Glob-Zeichen
verhalten sich unverändert, ohne Glob-Eintrag ist der Befundsatz — bis auf
eine wörtlich doppelt, in zwei Schreibweisen genannte Datei, die jetzt
einmal zählt —
byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)).

**Mehrere Autoritäts-Dateien:** `targets.authority` ist ein Pfad oder eine
**Liste** wörtlicher Pfade. Eine Regel gilt als dokumentiert, wenn sie in
**mindestens einer** dieser Dateien als Tabellenzeile steht (Vereinigung);
steht sie in mehreren, ist das für `gate-undocumented` **kein** Befund. Jede
Datei der Liste muss
existieren, sonst **Exit 2**. Einträge sind wörtliche Pfade, auch wenn sie
Glob-Zeichen enthalten. Ein leerer, Null- oder Nicht-Skalar-Listeneintrag (Liste, Abbildung) ist
ein Konfigurationsfehler, und jeder Eintrag unterliegt derselben Pfad-Regel
wie `makefiles`. Ein leerer oder Null-Pfad und eine leere Liste
lassen Richtung 2 entfallen. Mit **einer** Datei — als String oder als
einelementige Liste — ist der Befundsatz samt Meldungstext byte-identisch
zur bisherigen String-Form ([`DC-QA-02`](#dc-qa-02--determinismus)); mit
mehreren nennt die Meldung alle Autoritäts-Dateien.

**Disjunktheit der Autoritäts-Dateien (opt-in):** Mit
`targets.authority-disjoint: true` meldet `targets` ein Target, das in **mehr
als einer** Autoritäts-Datei von einer Tabellenzeile **geführt** wird — das
` `make X` ` steht in der **ersten Zelle** der Zeile —, mit dem Grund-Code
`gate-declared-twice`. Die Datei, die es in Konfigurations-Reihenfolge zuerst
führt, ist seine Heimat; gemeldet wird jede führende Zeile in einer
**späteren** Datei, und die Meldung nennt die Heimat. Teile eines Gate-Index
sind disjunkt, sonst führen zwei Zeilen dasselbe Target und laufen
auseinander. Eine Erwähnung in einer anderen Zelle (etwa „eingehängt in
` `make gates` `" in der Vertrag-Spalte) führt kein Target und zählt hier
nicht — für Richtung 2 zählt sie weiterhin. `targets.exempt-targets` nimmt
von der Disjunktheit nicht aus. Die Prüfung braucht keine Regelmenge und
läuft auch ohne `targets.makefiles`. Eine Doppelung innerhalb **einer** Datei
ist keine Verletzung der Disjunktheit; zwei Einträge gelten als dieselbe
Datei, wenn ihr bereinigter Pfad gleich ist — ein symbolischer Link auf
eine andere Autoritäts-Datei zählt als zweite Datei. Mit nur einer
Autoritäts-Datei ist der Schalter wirkungslos. Ohne den Schalter ist der
Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)).

**Akzeptanzkriterien:**

- **Happy Path:** Given `targets` aktiv, eine Doku-Tabellenzeile mit ` `make foo` `, ein Makefile mit der Regel `foo:` und ein Eintrag ` `make foo` ` in der Autoritäts-Doku, when `d-check --enable targets` läuft, then kein Befund, Exit 0.
- **Boundary (Prosa zählt nicht):** Given `targets` aktiv und ein ` `make bar` ` **nur in Prosa** (keine Tabellenzeile), zu dem keine Makefile-Regel existiert, when `d-check --enable targets` läuft, then **kein** `gate-phantom` — nur Tabellenzeilen sind Existenz-Behauptung.
- **Boundary (Modul-aus):** Given **kein** aktives `targets`, when `d-check` in einer netzlosen, read-only Umgebung läuft, then ist der Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)) und weder das Makefile noch die Doku-Tabellen-Konsistenz werden gelesen/geprüft ([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
- **Negative (Phantom):** Given `targets` aktiv und eine Doku-Tabellenzeile mit ` `make ghost` `, zu der **keine** Makefile-Regel existiert, when `d-check --enable targets` läuft, then ein Befund `gate-phantom` (Datei, Zeile, Target `ghost`), Exit 1.
- **Negative (undokumentiert):** Given `targets` aktiv und eine Makefile-Regel `secret:` (nicht in `targets.exempt-targets`), die in der Autoritäts-Doku fehlt, when `d-check --enable targets` läuft, then ein Befund `gate-undocumented` (Makefile, Zeile, Target `secret`), Exit 1.
- **Boundary (exempt):** Given `targets` aktiv und eine Makefile-Regel `clean:`, die in `targets.exempt-targets` steht und in der Autoritäts-Doku **fehlt**, when `d-check --enable targets` läuft, then **kein** `gate-undocumented` für `clean` (Utility-Regeln sind von der Doku-Pflicht ausgenommen).
- **fail-closed (fehlende Datei):** Given `targets` aktiv und eine konfigurierte Makefile-/Doku-Datei existiert nicht, when `d-check --enable targets` läuft, then **Exit 2** mit Hinweis auf stderr — kein stilles Grün.
- **Glob (Expansion):** Given `targets` aktiv, `targets.makefiles` mit dem Makefile und einem Glob über ein Fragment-Verzeichnis, und eine Regel in einem der Fragmente ohne Doku-Zeile, when `d-check --enable targets` läuft, then ein Befund `gate-undocumented` mit Fundstelle in **diesem Fragment**, Exit 1.
- **Glob (Dublette):** Given eine Datei, die wörtlich **und** per Glob in `targets.makefiles` steht, when `d-check --enable targets` läuft, then je Regelzeile höchstens **ein** Befund.
- **Glob (leer):** Given ein Glob-Eintrag ohne Treffer, when `d-check --enable targets` läuft, then **Exit 2** mit Hinweis auf das Muster — kein stilles Grün.
- **Glob (Config-Rand):** Given ein ungültiges Glob-Muster oder ein Glob mit führendem Schrägstrich oder Elternverweis in `targets.makefiles`, when d-check die Konfiguration lädt, then Exit 2.
- **Autorität (Liste):** Given `targets` aktiv, `targets.authority` als Liste zweier Dateien, ein Target nur in der zweiten, eines in beiden und eines in keiner, when `d-check --enable targets` läuft, then genau ein Befund `gate-undocumented` für das Target in keiner Datei, mit Fundstelle an seiner Regelzeile und allen Autoritäts-Dateien in der Meldung, Exit 1.
- **Autorität (fehlender Eintrag):** Given `targets.authority` als Liste mit einer nicht existierenden Datei, when `d-check --enable targets` läuft, then **Exit 2** mit dem Namen dieser Datei.
- **Autorität (leerer Listeneintrag):** Given `targets.authority` als Liste mit einem leeren oder Null-Eintrag (auch neben einem gültigen Pfad), when d-check die Konfiguration lädt, then **Exit 2** — der Eintrag fällt nicht still weg.
- **Disjunktheit (Negative):** Given `targets.authority-disjoint: true` und ein Target, das zwei Autoritäts-Dateien je in der ersten Zelle einer Tabellenzeile führen, when `d-check --enable targets` läuft, then ein Befund `gate-declared-twice` an der Tabellenzeile der späteren Datei, die Meldung nennt die frühere, Exit 1 — auch wenn das Target in `targets.exempt-targets` steht.
- **Disjunktheit (Boundary):** Given dasselbe ohne den Schalter, oder mit dem Schalter und einer Doppelung nur innerhalb einer Datei, when `d-check --enable targets` läuft, then **kein** `gate-declared-twice`.
- **Disjunktheit (führende Zelle):** Given `targets.authority-disjoint: true`, ein Target, das eine Datei in der ersten Zelle führt, und eine zweite Datei, die es nur in einer anderen Zelle erwähnt, when `d-check --enable targets` läuft, then **kein** `gate-declared-twice`; Given dasselbe ohne `targets.makefiles` und mit einer echten Doppelung, then der Befund erscheint trotzdem.
- **Autorität (String unverändert):** Given `targets.authority` als einzelner Pfad, when `d-check --enable targets` läuft, then Befundsatz und Meldungstext wie vor dieser Erweiterung.

**Out-of-Scope:** Ausführen des Makefile oder Auflösen von `include`-Direktiven,
Variablen- oder Pattern-Rule-Targets (rein statische Zeilen-Heuristik, identisch
zum abgelösten `tools/gate-consistency.sh`); Section-/Heading-Scoping innerhalb
der Autoritäts-Doku (die **ganze** Datei wird nach Tabellenzeilen gescannt — ein
optionaler `authority`-Section-Anker bleibt spätere Anforderung); die
`.d-check.yml`-Modul-Listen-Selbstkonsistenz des netzlosen doc-check
(repo-spezifische Prüfung der Netzlos-Gate-Config, **kein** cross-repo-Kern,
verbleibt im repo-lokalen Rest von `gate-consistency.sh`); Nicht-Make-Build-
Systeme; ein Auto-Fix (`--repair`); Glob-Muster für `targets.doc-tables` und
`targets.authority` (dort bleiben Einträge wörtliche Pfade); eine Prüfung, dass ein
Target in höchstens einer Autoritäts-Datei steht **als Default** (sie ist
opt-in über `targets.authority-disjoint`, weil Adopter älterer Baselines die
Regel nicht kennen); eine Prüfung auf Doppelungen innerhalb einer Datei.

---

### DC-FA-SRC-001 — Upstream-Content-Drift externer Quellen (Modul `sources`, opt-in, Netz)

**Beschreibung:** Bei explizit aktiviertem Modul `sources` prüft d-check, dass
eine auf einen `sha256` **gepinnte externe Quelle** seit dem Pinnen inhaltlich
unverändert ist: d-check holt die Quelle über den Netz-Port, errechnet ihren
Hash und vergleicht ihn mit dem hinterlegten Pin. Weicht er ab, meldet es
`source-drift`; ist die Quelle nicht erreichbar, `source-unreachable`. Das ist
das **Netz-Gegenstück** zum in-repo-Content-Pin `pins`
([`DC-FA-PIN-001`](#dc-fa-pin-001--content-pin-gegen-inhaltlichen-drift-modul-pins-opt-in))
und teilt die Netz-Natur mit `external`
([`DC-FA-EXT-001`](#dc-fa-ext-001--externe-links-modul-external-opt-in)) — es
prüft aber **Inhalt** (Hash), nicht bloße Erreichbarkeit.

**Zwei Deklarations-Flächen (beide gültig):**

- **Marker** am externen Link: `[text](https://…) <!-- source-pin: sha256:<hex> -->`
  bindet an den unmittelbar vorausgehenden `http(s)`-Link derselben Zeile (wie
  `pins`), sonst inert. Für Archiv-Ziele trägt der Marker das explizite
  Schlüsselwort `zip` (parallel zu `unpack: zip`):
  `<!-- source-pin: zip sha256:<hex> -->`.
- **Config** in `.d-check.yml`: ein Top-Level-Block `sources:` mit Einträgen
  `{url, sha256, unpack: none|zip}`.

**Zwei Quelltypen:**

- **Einzeldatei (`unpack: none`, Default):** Hash über die **rohen
  Antwort-Bytes**.
- **Archiv (`unpack: zip`):** Hash über ein **Content-Manifest**, nicht über die
  Zip-Roh-Bytes (die durch Recompression/Framing instabil sind): je enthaltene
  Datei ihr Inhalts-`sha256`, die Zeilen **nach dem normalisierten Pfad**
  sortiert konkateniert, davon der `sha256` (byte-genaue Kanonisierung in der
  Spezifikation). Damit ist der Pin **invariant gegen die
  Zip-Eintrags-Reihenfolge**; konzeptionell wie das committet-vendored
  `SHA256SUMS`-Muster, aber eigenständig kanonisiert (kein byte-identischer
  `sha256sum`-Abzug).

**Nur externe http(s)-Ziele, kein Doppelbefund:** `sources` prüft ausschließlich
absolute `http`/`https`-URLs; repo-interne Ziele bleiben Domäne von
`links`/`pins` (kein zweiter Befund). Strukturelle Erreichbarkeit ohne Pin
bleibt Sache von `external`.

**Ergonomie (voller Hash):** Der `source-drift`-Befund führt den
**vollständigen** errechneten `sha256` in der Meldung — Pinnen ist damit „einmal
laufen, gemeldeten Hash in Marker/Config kopieren", ohne externes Hash-Werkzeug.

**Strikt opt-in, Netz nur hier, fail-closed, diagnose-only:** `sources` ist nie
Default-Modul und — neben `external` — die einzige Netz-Tür
([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)); ohne
aktives `sources` ist der Befundsatz byte-identisch
([`DC-QA-02`](#dc-qa-02--determinismus)) und **keine** Netzverbindung wird
geöffnet. Der `sha256` wird **case-insensitiv** geführt. Der Fetch ist
**größenbegrenzt** (Body- und Entpack-Obergrenze, Zip-Bomben-Schutz); jede nicht
materialisierbare Antwort — Netzfehler, HTTP-Status ≥ 400, Timeout,
überschrittenes Limit **oder** ein unter `unpack: zip` ungültiges Zip — ⇒
`source-unreachable` (getrennt von `source-drift`). **fail-closed:** eine
malformte Direktive (kein `sha256:<hex>`) oder ein ungültiger Config-Eintrag
(fehlende `url`/`sha256`, unbekanntes `unpack`) ⇒ **Exit 2** mit Hinweis auf
stderr — kein stilles Grün.
`source-drift`/`source-unreachable` liefern keinen `--repair`-Hunk
([`DC-FA-CLI-008`](#dc-fa-cli-008--reparatur-patch)) — ein Re-Pin ist eine
menschliche Entscheidung.

**Akzeptanzkriterien:**

- **Happy Path:** Given `sources` aktiv, eine per Marker gepinnte URL und ein per Config gepinntes Archiv (`unpack: zip`), deren Inhalte den hinterlegten `sha256` treffen, when `d-check --enable sources` läuft, then kein Befund, Exit 0.
- **Boundary (Archiv-Determinismus):** Given ein gepinntes Archiv, dessen Zip-Einträge upstream **umsortiert**, inhaltlich aber identisch sind, when `d-check --enable sources` läuft, then **kein** `source-drift` — der Manifest-Hash ist eintrags-reihenfolge-invariant.
- **Boundary (Modul-aus / netzlos):** Given **kein** aktives `sources`, when `d-check` in einer netzlosen, read-only Umgebung läuft, then ist der Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)) und es wird **keine** Netzverbindung geöffnet ([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
- **Negative (Drift):** Given `sources` aktiv und ein gepinntes Ziel, dessen Inhalt sich seit dem Pinnen geändert hat, when `d-check --enable sources` läuft, then genau ein Befund `source-drift` (Datei/Zeile bzw. Config-Eintrag, URL, **vollständiger** errechneter `sha256`), Exit 1.
- **Boundary (unerreichbar ≠ Drift):** Given `sources` aktiv und ein gepinntes Ziel, das nicht materialisierbar ist (Netzfehler, HTTP-Status ≥ 400, Timeout, Größenlimit **oder** unter `unpack: zip` kein gültiges Zip), when `d-check --enable sources` läuft, then ein Befund `source-unreachable` (nicht `source-drift`), Exit 1.
- **Boundary (kein Doppelbefund / repo-intern):** Given `sources` aktiv und ein `source-pin`-Marker an einem **repo-internen** Link, when `d-check --enable sources` läuft, then **kein** `sources`-Befund — repo-interne Ziele bleiben `pins`/`links`-Domäne.
- **Boundary (Marker-Bindung):** Given `sources` aktiv und ein `source-pin`-Marker **ohne** unmittelbar vorausgehenden `http(s)`-Link auf derselben Zeile, when `d-check --enable sources` läuft, then ist der Marker **inert** (kein Befund); bei **mehreren** Links auf der Zeile bindet der Marker an den **unmittelbar links** stehenden.
- **fail-closed (malform):** Given `sources` aktiv und eine malformte `source-pin`-Direktive (kein `sha256:<hex>`) oder ein ungültiger `sources`-Config-Eintrag (unbekanntes `unpack`), when `d-check` läuft, then **Exit 2** mit Hinweis auf stderr — kein stilles Grün.

**Out-of-Scope:** Currency/„neuerer Tag verfügbar" (bleibt der Bash-Helfer
`tools/harness/fetch-baseline-cache.sh --check-latest`, Schwester-Adoption);
Nicht-`http`/`https`-Schemata (`file:`, `git:`, …); Authentifizierung,
Custom-Header oder Credentials; repo-interne Ziele (Domäne `links`/`pins`);
Verzeichnis-/Listing-Ziele ohne Archiv-Bundle; andere Archiv-Formate als `zip`
(spätere Anforderung); ein Auto-Fix/Re-Pin (`--repair`); die Hash-Emission des
Bestandsmoduls `pins`/`dpin` (separater Kleinst-Change am Bestandsmodul); ein
modul-lokaler `sources.scope` (die Config-Fläche ist eine bare Liste `sources[]`
— `source-pin`-Marker werden über den **globalen** Scan-Scope gesammelt;
`sources.scope` ⇒ Exit 2 als unbekannter Schlüssel, bewusste Ausnahme zu
[`DC-FA-CONF-002`](#dc-fa-conf-002--modul-lokaler-scan-scope)).

---

### DC-FA-WF-001 — Deklarations-Konsistenz von Workflow-Referenzen (Modul `workflows`, opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `workflows` prüft d-check die
`uses:`-Referenzen von CI-Workflow-Dateien auf zwei Deklarations-Zusagen: dass
eine **fremde** Referenz unbeweglich gepinnt ist, und dass eine **lokale**
Referenz auflöst **und** vom aufrufenden Job die Rechte bekommt, die sie
verlangt. Geprüft wird die **Deklaration**, nicht die Lauffähigkeit.

| Bedingung | Grund-Code | Reparatur |
|---|---|---|
| fremde Referenz nennt einen **vollen 40-stelligen** Commit-SHA | `uses-pin-missing` | den beweglichen Tag durch den SHA ersetzen |
| … und dahinter einen Kommentar, der den Tag nennt | `uses-pin-untagged` | den Tag-Kommentar ergänzen |
| … und derselbe SHA trägt innerhalb der Scan-Menge **überall denselben** Tag-Kommentar | `uses-pin-tag-conflict` | den falschen Kommentar korrigieren (welcher stimmt, ist Netz — siehe unten) |
| lokale Referenz (`./…`) zeigt auf eine existierende Datei | `uses-local-missing` | den Pfad korrigieren |
| der aufrufende **Job** trägt ein eigenes `permissions:`, wenn das Ziel Rechte verlangt | `uses-local-perms-undeclared` | dem Job die Rechte deklarieren |
| … und führt jeden geforderten Scope mindestens so hoch | `uses-local-perms-narrow` | den Scope anheben |
| jede gelesene Datei ist gültiges YAML | `workflow-unparsable` | die Datei reparieren |

**Warum der Pin.** Ein Tag lässt sich umhängen, ein SHA nicht; eine bewegliche
Referenz ist eine Supply-Chain-Fläche. Geprüft wird die **Form** des Pins, nicht
seine **Gültigkeit** — ob der SHA existiert und den Commit bezeichnet, den der
Tag-Kommentar behauptet, ist eine Netz-Frage und ausdrücklich außerhalb.

**Warum der Tag-Konflikt zusätzlich zur Untagged-Bedingung.** `uses-pin-untagged`
prüft nur, *dass* ein Kommentar dasteht — nicht, *ob* er überall gleich lautet.
Ein SHA, der an zwei Stellen mit unterschiedlichen Tag-Kommentaren steht, sagt
zwei sich widersprechende Dinge über denselben Commit, und **eine** der beiden
Stellen liegt falsch (Anlass: ein eingehender Change Request maß genau diesen
Fall — derselbe SHA mit `# v4.2.0` an der einen und `# v3.6.0` an der anderen
Stelle, aufgelöst über die GitHub-API). Die Bedingung ist **dateiübergreifend**
— die erste des Moduls, die nicht je Datei urteilt — und meldet **jede**
beteiligte Zeile, nicht nur eine je SHA: Ein SHA mit zwei Kommentar-Werten über
drei Zeilen ist drei Befunde, nicht einer. **Welcher der widersprechenden
Kommentare stimmt, sagt die Regel nicht** — das wäre die Gültigkeitsfrage von
oben und bleibt Netz. **Benannte Grenze:** zwei *legitime* Tags auf demselben
Commit (ein unversionierter Major-Tag `v4` neben seinem spezifischen
Patch-Release `v4.2.0`, unmittelbar nach dessen Erscheinen) sind textuell
verschieden und lösen **denselben** Befund aus — die Regel unterscheidet nicht
zwischen einem echten Fehler und zwei wahren, aber unterschiedlich präzisen
Namen für denselben Commit. Diese Unterscheidung wäre ein
Versions-Kompatibilitäts-Urteil (welcher Tag "umfasst" den anderen), keine
Deklarations-Prüfung, und bleibt bewusst außerhalb.

**Warum die lokale Referenz anders behandelt wird.** Sie kann keinen SHA tragen
und **braucht keinen**: sie löst auf denselben Commit auf wie ihr Aufrufer und
ist damit **stärker** gebunden als ein Pin. An die Stelle des Pin-Checks treten
zwei Fragen, die dort Sinn ergeben — **existiert** das Ziel, und **bekommt es
die Rechte, die es verlangt?** Ein aufgerufener Workflow erhält nur, was der
aufrufende **Job** selbst führt; verlangt er mehr, bricht der ganze Lauf vor dem
ersten Job ab. Ein Job **ohne** eigenes `permissions:` erbt den Workflow-Kopf —
genau diese stille Vererbung ist der belegte Ausfall.

**Rechte-Vergleich.** Die Stufen sind geordnet: `none` < `read` < `write`. Ein
Scope, den der Aufrufer **nicht nennt**, zählt als `none`. `read-all` und
`write-all` setzen alle Scopes auf die jeweilige Stufe; ein leeres Mapping
(`{}`) verlangt bzw. gewährt nichts.

**Scan-Menge und die Grenze, die daraus folgt.** Das Modul liest die
Workflow-Dateien unterhalb eines **konfigurierten** Verzeichnisses
(`workflows.dir`) — der Ort ist nicht verdrahtet, weil er CI-System-spezifisch
ist. **Es liest darüber hinaus Dateien, die es nicht scannt:** das Ziel jeder
lokalen Referenz. Für diese Ziele gilt **dieselbe** Zusage wie für die
Scan-Menge — sie werden geparst, und ein Parse-Fehler ist ein Befund, kein
Übersprung. Ein Ziel **außerhalb** des konfigurierten Verzeichnisses wird
ebenso gelesen; die Referenz bestimmt die Eingabe, nicht die Scan-Wurzel.

**Hermetisch und netzlos:** nur der Filesystem-Port, **kein** git, **kein**
Netz, **kein Ausführen** eines Workflows.

**Strikt opt-in, fail-closed:** `workflows` ist nie Default-Modul; ohne
`workflows.dir` ist es **inert** (keine Datei wird geöffnet, der Befundsatz ist
byte-identisch, [`DC-QA-02`](#dc-qa-02--determinismus)). Ist es aktiv und das
Verzeichnis fehlt, enthält keine Workflow-Datei oder keine einzige
`uses:`-Referenz, ist das ein **Befund**, kein stilles Grün: ein Wächter, der
nichts gefunden hat, und einer, der nichts zu prüfen hatte, sähen im Exit-Code
sonst identisch aus.

**Exit 2 vor dem Lauf** bei: leerem `workflows.dir` (nur Weißraum) und
ungültigem Glob in `workflows.exempt-paths`.

**Akzeptanzkriterien:**

- **Happy Path:** Given `workflows` aktiv, eine fremde Referenz mit vollem SHA plus Tag-Kommentar und eine lokale Referenz, deren Ziel existiert und deren aufrufender Job die geforderten Rechte deklariert, when `d-check --enable workflows` läuft, then kein Befund, Exit 0.
- **Negative (Pin):** Given eine fremde Referenz auf einen beweglichen Tag (`actions/checkout@v4`), when der Lauf endet, then `uses-pin-missing` auf **ihrer** Zeile; Given einen vollen SHA **ohne** Tag-Kommentar, then `uses-pin-untagged`.
- **Negative (Tag-Konflikt, dateiübergreifend):** Given denselben SHA in **zwei** Workflow-Dateien mit unterschiedlichem Tag-Kommentar, when der Lauf endet, then `uses-pin-tag-conflict` auf **beiden** Zeilen, mit den genannten widersprüchlichen Werten in der Meldung; Given denselben SHA mit zwei Kommentar-Werten über **drei** Zeilen einer Datei, then **drei** Befunde, nicht einer.
- **Boundary (Wiederholung ist kein Konflikt):** Given denselben SHA mit **identischem** Tag-Kommentar an beliebig vielen Stellen über beliebig viele Dateien, when der Lauf endet, then **kein** `uses-pin-tag-conflict` — Wiederholung ist keine Abweichung.
- **Negative (lokale Referenz):** Given eine lokale Referenz auf eine nicht existierende Datei, when der Lauf endet, then `uses-local-missing` auf ihrer Zeile.
- **Negative (stille Vererbung):** Given einen Workflow-Kopf mit `permissions: {}`, einen Job **ohne** eigenes `permissions:` und ein lokales Ziel, das `contents: read` verlangt, when der Lauf endet, then `uses-local-perms-undeclared` — der Job erbt sonst den Kopf, und der Lauf bricht vor dem ersten Job ab.
- **Negative (zu enger Scope):** Given einen Job mit `contents: read` und ein Ziel, das `contents: write` verlangt, then `uses-local-perms-narrow`; Given ein Ziel, das einen vom Aufrufer **nicht genannten** Scope verlangt, then derselbe Code — ein nicht genannter Scope ist `none`.
- **Boundary (`read-all`):** Given einen Aufrufer mit `permissions: read-all` und ein Ziel, das `contents: read` verlangt, when der Lauf endet, then **kein** Befund; verlangt das Ziel `contents: write`, then `uses-local-perms-narrow`.
- **Boundary (Ziel ohne Forderung):** Given ein lokales Ziel **ohne** `permissions`, when der aufrufende Job ebenfalls keines trägt, then **kein** Befund — es gibt nichts zu vergleichen.
- **Boundary (fremdes Repository):** Given eine Referenz der Form `owner/repo/.github/workflows/x.yml@<sha>`, when der Lauf endet, then wird sie wie jede Action auf den Pin geprüft und **nicht** auf Rechte — ihr Inhalt liegt nicht im Repo.
- **fail-closed (leere Prüfmenge):** Given `workflows` aktiv und ein Verzeichnis ohne Workflow-Datei — oder ohne eine einzige `uses:`-Referenz —, when der Lauf endet, then ein Befund, nicht Exit 0.
- **fail-closed (unlesbares YAML):** Given eine Workflow-Datei oder ein Referenz-Ziel, das kein gültiges YAML ist, when der Lauf endet, then `workflow-unparsable` — nicht Übersprung.
- **Boundary (Modul-aus):** Given **kein** aktives `workflows`, when `d-check` läuft, then ist der Befundsatz byte-identisch zum Lauf ohne den Konfigurations-Block ([`DC-QA-02`](#dc-qa-02--determinismus)), und keine Workflow-Datei wird geöffnet.

**Out-of-Scope:** die **Gültigkeit** eines SHA (Netz — gehört zur
Freshness-Familie); **welcher** von zwei widersprechenden Tag-Kommentaren
stimmt (dieselbe Netz-Frage); zwei textuell verschiedene, aber beide
**legitime** Tags auf demselben Commit (Major- neben Patch-Tag) — die Regel
meldet sie wie einen echten Widerspruch, weil die Unterscheidung ein
Versions-Kompatibilitäts-Urteil wäre; die **Rechte** einer Referenz in ein
fremdes Repository (deren Inhalt liegt nicht vor); das Ausführen oder
Simulieren eines Workflows; jede weitere Semantik von GitHub Actions
(Matrix-Auflösung, Bedingungs-Auswertung, Secrets-Verfügbarkeit) — das Modul
deckt **eine** Deklarations-Klasse, und ein grüner Lauf sagt „diese Klasse
liegt nicht vor", nicht „der Workflow läuft".

---

### DC-FA-RVW-001 — Review-Report-Deckung (Modul `reviews`, opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `reviews` prüft d-check, ob
jeder `done/`-Slice mit einer **Review-Zusage** — ein DoD-Punkt, dessen Text
auf `reviews.promise-pattern` passt (ohne den Schlüssel: die Phrase
„unabhängiger Review" oder die Form der Slice-Vorlage „Review durchgeführt",
diese nur, wo sie einen Teil des Punkts eröffnet: hinter der Task-Box, hinter
`;` oder `,`, auch über einen Zeilenumbruch),
in jeder der drei CommonMark-Bullet-Formen (`-`/`*`/`+`), unabhängig vom
Haken-Zustand — mindestens einen Report unter einem konfigurierten Verzeichnis
hat, der ihn **deckt**. Gedeckt ist er nach `reviews.match`: mit `id`
(Default) durch einen Report, dessen Dateiname dieselbe `slice-<NNN>`-Kennung
trägt; mit `name` durch einen Report, dessen Dateiname den Basisnamen des
Slice ohne `.md` enthält, gefolgt von einem Zeichen, das weder Buchstabe noch
Ziffer ist (in jeder Schrift), oder dem Namensende — nötig für Slug-Kennungen der Form
`slice-<titel>`. Beides als Teilstring, 1:N zulässig (Datums-Präfix, Suffixe
wie `-r1`/`-r2`).

| Bedingung | Grund-Code | Reparatur |
|---|---|---|
| jede Review-Zusage hat mindestens einen Report unter `reviews.reviews-dir` | `review-missing` | den Report ergänzen — oder, falls fälschlich zugesagt, den Haken korrigieren |
| unter `match: id` trägt der Dateiname eines Slice mit Zusage eine `slice-<NNN>`-Kennung | `review-missing` | `match: name` setzen oder die Datei umbenennen |
| die Kandidatenmenge ist nicht leer und `reviews.reviews-dir` lesbar | `review-missing` (fail-closed) | Konfiguration/Pfad korrigieren |
| mit `reviews.require-promises` trägt mindestens ein Kandidat eine Zusage | `review-missing` (fail-closed) | `promise-pattern` an die DoD-Zeilen des Bestands anpassen |

**Warum diese beiden Formen als Default.** Bloßes „Review" wäre zu breit —
gemessen an einem realen Fall, dessen DoD-Zeile ein anderes, in der
Slice-Datei selbst dokumentiertes Konzept („Adaptions-Review") ohne externen
Report nennt. Die Phrase „unabhängiger Review" und die Form der Slice-Vorlage
„Review durchgeführt" tragen beide die Zusage, dass ein externer Report
entsteht; ohne die zweite liefe ein Repo, das der Vorlage folgt, grün über
einer leeren Menge. Die Vorlagen-Form zählt nur, wo sie einen Teil des Punkts
eröffnet (hinter der Task-Box oder hinter `;` oder `,`, auch über einen Zeilenumbruch): „Adaptions-Review durchgeführt" oder „kein Review durchgeführt" — auch umbrochen —
sagen keinen Report zu. Ein Bestand mit eigener Formulierung setzt
`promise-pattern`.

**Warum ein Haken-Zustand nicht zählt.** Ein **geschlossener** Haken ist eine
schwächere Zusage als ein Report: Er sagt „hier wurde etwas erledigt", nicht
„der Report existiert". Ein Modul, das nur offene Haken meldet, sieht einen
geschlossenen Haken ohne Report nicht — genau der Fall, den dieses Modul
zusätzlich zu einem reinen Struktur-Wächter deckt.

**Unterverzeichnisse nur auf Wunsch.** Ohne `reviews.recursive` liest das
Modul nur die **unmittelbaren** Einträge von `reviews.done-dir`; ein
archivierter Slice-Stub unter `done/<welle-id>/…` fällt damit aus der
Kandidatenmenge. Mit dem Schlüssel zählen auch die Slices in den
Unterverzeichnissen; `reviews.skip-pattern` nimmt dann eine Datei nach ihrem
Inhalt aus (etwa einen Stub an seinem Marker), eine unlesbare Datei bleibt
Kandidatin. `reviews.reviews-dir` wird nie rekursiv gelesen.

**Scan-Menge und die Grenze, die daraus folgt.** Das Modul liest Dateien
unterhalb zweier **konfigurierter** Verzeichnisse (`reviews.done-dir`,
`reviews.reviews-dir`) — beide sind Repo-Konvention, nicht verdrahtet.
Geprüft wird die **Deckung** (ein Report existiert), nicht seine **Qualität**
— dieselbe Grenze wie beim DoD-Haken selbst: eine Selbstauskunft. Unter
`match: name` deckt ein Report einen Slice **nicht**, wenn sein Name auch
einen **längeren** Slice-Basisnamen trägt, der den kürzeren enthält: der
Report zu `slice-a-foo-bar` deckt `slice-a-foo` nicht. Gezählt werden alle
Slice-Dateien, die das Modul in `reviews.done-dir` sieht, auch die von
`exempt-paths` oder `skip-pattern` ausgenommenen — sonst deckte der Report
eines archivierten längeren Namens wieder den kürzeren. **Grenze:** ein
Report, dessen Name beide Basisnamen trägt, deckt nur den längeren. Als
DoD-Punkt zählt jeder Checkbox-Punkt der Datei, auch einer außerhalb des
DoD-Abschnitts oder in einem Codeblock.

**Hermetisch und netzlos:** nur der Filesystem-Port, **kein** git, **kein**
Netz.

**Strikt opt-in, fail-closed:** `reviews` ist nie Default-Modul; ohne
`reviews.done-dir` ist es **inert** (keine Datei wird geöffnet, der Befundsatz
ist byte-identisch, [`DC-QA-02`](#dc-qa-02--determinismus)). Ist es aktiv und
die Kandidatenmenge leer, `reviews.reviews-dir` unlesbar oder unter `recursive`
ein Unterverzeichnis unlesbar, ist das ein **Befund**, kein stilles Grün.
**Ausgenommen ist die Menge, die erst `reviews.skip-pattern` leert, wenn
`reviews.skip-allows-empty: true` es erklärt:** Hat das Muster mindestens
eine Datei ausgenommen und bleibt keine übrig, ist das dann der Ruhezustand
eines Repos, dessen Slices alle archiviert sind, und **kein** Befund; ohne
den Schlüssel bleibt es einer, sonst schaltete ein Umzug der Volltexte in
ein nicht gelesenes Verzeichnis die Prüfung still ab. **Null gefundene
Review-Zusagen unter vorhandenen Kandidaten** ist ohne
`reviews.require-promises` **kein** Fail-Closed-Auslöser — ein kleiner oder
junger Bestand ohne jede Zusage ist ein legitimer Zustand; mit dem Schlüssel
ist es ein Befund, denn sonst prüfte das Modul über nichts. Gezählt werden
dabei nur die Kandidaten, die `skip-pattern` übrig lässt.

**Exit 2 vor dem Lauf** bei: leerem `reviews.done-dir` (nur Weißraum),
gesetztem `reviews.done-dir` ohne `reviews.reviews-dir`, ungültigem Glob in
`reviews.exempt-paths`, **explizit** leerem oder nicht kompilierendem
`reviews.promise-pattern`, `reviews.match` außerhalb `id`/`name` und nicht
kompilierendem `reviews.skip-pattern` und `reviews.skip-allows-empty` ohne
`reviews.skip-pattern`; die Meldung nennt den Schlüssel. Ein
`promise-pattern` ohne Wert (YAML-`null`) gilt als abwesend.

**Akzeptanzkriterien:**

- **Happy Path:** Given `reviews` aktiv, ein `done/`-Slice mit einer Review-Zusage-Zeile und ein Report unter `reviews.reviews-dir`, dessen Dateiname dieselbe `slice-<NNN>`-Kennung trägt, when `d-check --enable reviews` läuft, then kein Befund, Exit 0.
- **Negative:** Given einen Slice mit Review-Zusage und **keinem** passenden Report, when der Lauf endet, then `review-missing` auf der Zusage-Zeile.
- **Boundary (Bullet-Formen):** Given dieselbe Zusage einmal je Bullet-Form (`-`/`*`/`+`), when der Lauf endet, then in jedem Fall dieselbe Erkennung — unabhängig vom Haken-Zustand (`[ ]`/`[x]`/`[X]`).
- **Boundary (kein Kandidat, keine Zusage):** Given einen `done/`-Slice **ohne** Review-Zusage-Zeile, when der Lauf endet, then kein Befund auf ihm — und für sich allein **kein** Fail-Closed, solange andere Kandidaten existieren und `require-promises` nicht gesetzt ist.
- **fail-closed (leere Kandidatenmenge):** Given `reviews` aktiv und `reviews.done-dir` ohne eine einzige `slice-*.md`-Datei, when der Lauf endet, then ein Befund, nicht Exit 0.
- **Boundary (exempt-paths):** Given einen Kandidaten, der über `reviews.exempt-paths` ausgenommen ist, when der Lauf endet, then kein Befund auf ihm — der Leerlauf-Befund bleibt bestehen, falls die Ausnahme die Kandidatenmenge auf null bringt.
- **Boundary (archivierte Stubs):** Given einen archivierten Slice-Stub unterhalb eines Unterverzeichnisses von `reviews.done-dir` (`done/<welle-id>/…`) und **kein** `reviews.recursive`, when der Lauf endet, then ist er **kein** Kandidat.
- **Boundary (Modul-aus):** Given **kein** aktives `reviews`, when `d-check` läuft, then ist der Befundsatz byte-identisch zum Lauf ohne den Konfigurations-Block ([`DC-QA-02`](#dc-qa-02--determinismus)), und keine Datei wird geöffnet.
- **Happy Path (Vorlagen-Form):** Given einen Slice, dessen DoD-Punkt „Review durchgeführt, Report unter `docs/reviews/` liegt vor" trägt, und **kein** `promise-pattern`, when der Lauf endet, then `review-missing` ohne passenden Report — ebenso für „`make gates` grün; Review durchgeführt", auch mit Zeilenumbruch nach dem `;` — und kein Befund mit dem Report `<datum>-slice-<NNN>-<titel>-review.md`.
- **Happy Path (eigenes Muster):** Given `reviews.promise-pattern: 'Code-Review erledigt'` und einen Slice, dessen DoD-Punkt diese Wortfolge trägt, when der Lauf endet, then `review-missing` ohne passenden Report; ohne den Schlüssel ist derselbe Punkt keine Zusage.
- **Negative (Default):** Given einen DoD-Punkt, der nur „Adaptions-Review" oder „Review-Report liegt vor" trägt, die Vorlagen-Form hinter einem Wort („Adaptions-Review durchgeführt", „kein Review durchgeführt" auch über einen Zeilenumbruch, „das Review durchgeführt zu haben"), oder die Wortfolge „Review durchgeführt" bzw. „unabhängiger Review" außerhalb eines Checkbox-Punkts, when der Lauf endet, then keine Zusage.
- **Boundary (Slug-Kennung):** Given einen Slice `slice-<titel>.md` mit Zusage, when `match` nicht gesetzt ist, then `review-missing` mit dem Hinweis auf `match: name` statt eines stillen Übersprungs; mit `match: name` deckt ihn ein Report, dessen Dateiname den Basisnamen gefolgt von einem Zeichen enthält, das weder Buchstabe noch Ziffer ist — eine Kennung `slice-<N>` wird nicht vom Report zu `slice-<N>5-…` gedeckt, und `slice-cache` nicht vom Report zu `slice-cache-warmup`, wenn `slice-cache-warmup` ebenfalls als Slice-Datei existiert, auch als archivierter Stub; existiert er nicht, deckt der Report `slice-cache` weiter.
- **fail-closed (keine Zusage):** Given `reviews.require-promises: true` und Kandidaten ohne eine einzige Zusage, when der Lauf endet, then ein Befund auf `reviews.done-dir`.
- **Boundary (alles archiviert):** Given `reviews.skip-pattern`, das den Stub-Marker trifft, `reviews.skip-allows-empty: true` und ein `reviews.done-dir`, dessen Slices **alle** Stubs sind — flach, oder unter Unterverzeichnissen mit `reviews.recursive: true` —, when der Lauf endet, then **kein** Befund, auch mit `require-promises: true`; **ohne** `skip-allows-empty` bleibt die geleerte Menge ein Befund, ebenso eine Menge, aus der `skip-pattern` nichts genommen hat, und ein unlesbares `reviews.reviews-dir`.
- **fail-closed (halbe Aktivierung):** Given `reviews.skip-allows-empty: true` ohne `reviews.skip-pattern`, when `d-check` startet, then Abbruch mit Exit-Code 2 und einer Meldung, die den Schlüssel nennt.
- **Boundary (Unterverzeichnisse und Stubs):** Given `reviews.recursive: true` und `reviews.skip-pattern`, das den Stub-Marker trifft, when der Lauf endet, then wird der Volltext unter einem Unterverzeichnis geprüft, der Stub daneben nicht; ein unlesbares Unterverzeichnis ist ein Befund mit seinem Pfad, die übrigen Einträge werden weiter geprüft, und ein Leerlauf-Befund entfällt neben ihm.

**Out-of-Scope:** die **Qualität** eines Reports (Selbstauskunft, wie der
DoD-Haken selbst); ein rekursives Lesen von `reviews.reviews-dir`; die
zeitliche Reihenfolge von Review-Commit und Closure-Commit (das wäre eine
Historien-Aussage und gehört zur `vcs`-Familie).

### DC-FA-MENT-001 — Erwähnungs-Deckung einer Artefakt-Menge (Modul `mentions`, opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `mentions` hält d-check eine
konfigurierte **Soll-Menge** von Artefakten gegen eine konfigurierte
**Ist-Menge** von Dokumenten und meldet jedes Mitglied der Soll-Menge, das in
**keinem** Dokument der Ist-Menge vorkommt (`artifact-unmentioned`). Beide
Mengen werden über Pfad-Globs relativ zur Scan-Wurzel adressiert
(`mentions.artifacts`, `mentions.documents`).

**Die Achse ist eine andere als die der RTM.** Die RTM
([`DC-FA-CLI-009`](#dc-fa-cli-009--requirements-traceability-matrix)) und ihre
Kreuzprüfung
([`DC-FA-XREF-001`](#dc-fa-xref-001--kreuzverweis-konsistenz-zweier-traceability-sichten-tracecross-consistency-opt-in))
messen, ob eine Anforderung **verfolgt** ist — sie arbeiten über **Kennungen**
und setzen voraus, dass beide Seiten dieselben führen. Dieses Modul misst, ob
ein Artefakt **erwähnt** ist, und arbeitet über **Pfade**: Es braucht auf
keiner Seite eine Kennung und ist damit unabhängig vom ID-Schema des Repos.
Ebenso wenig ist es
[`DC-FA-TGT-001`](#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in):
jenes vergleicht Doku gegen **Build-Regeln**, dieses Doku gegen den
**Datei-Bestand**.

**Was „kommt vor" heißt, ist eine erklärte Wahl, keine Selbstverständlichkeit.**
Geprüft wird das Vorkommen einer Zeichenkette im Dokument-Text — und zwar als
Geprüft wird das Vorkommen einer Zeichenkette im Dokument-Text — und zwar als
**eigenständige Nennung**, nicht als beliebige Teilzeichenkette. **Die Grenze
ist asymmetrisch und eng geschnitten**, weil eine weite Grenze das Gegenteil
des Gewollten tut und *erwähnte* Artefakte meldet: **links** blockiert ein
Buchstabe oder eine Ziffer (jeder Schrift) sowie `-` und `.`; **rechts**
blockiert nur ein Buchstabe oder eine Ziffer.

**Was damit erlaubt bleibt, ist der Regelfall in Prosa** — alle vier Formen am
Bestand gemessen: `/` links trägt die `../`-relative Verlinkung (ohne sie
meldete ein Adopter mit dem üblichen Layout seine **gesamte** Soll-Menge als
Befund), `_` beidseitig die Kursivierung, `.` rechts den Satz-Schlusspunkt und
`-` rechts das deutsche Kompositum.

**Der Preis ist eine offene Klasse, und drei Vertreter stehen hier:** ein Unterstrich-Kompositum
deckt das kürzere Mitglied, eine angehängte Endung ebenso, und ein fremdes
Pfad-Präfix deckt das Mitglied darunter. Eine rein textuelle Regel kann
Namensteil und Satzzeichen nicht trennen, wo dasselbe Zeichen beides ist; die
Wahl fällt auf die Seite, die die häufigen Formen zählen lässt. Was die Klasse **schließt**, ist nicht ihre Aufzählung, sondern der Kollisions-Wächter unten: Der gefährliche Fall — ein Mitglied, das ein anderes deckt — bricht ab, statt still grün zu werden.

`mentions.match` wählt die Form: `path` (Default) sucht den Pfad relativ zur
Scan-Wurzel, `basename` nur den Dateinamen. **Der Default ist der strengere
und mit Grund gewählt:** ein bloßer Dateiname kollidiert (`README.md` träfe
überall), ein Pfad ist im Repo eindeutig. **Und die Messung stützt ihn:** über
zwölf Artefakte aus drei Repos weichen die Formen **einmal** ab — ein
`harness/README.md` ist per Pfad nicht erwähnt, per Dateiname doch, und die
Nennung meint dort die Projekt-Wurzel-`README.md`. Der einzige gemessene
Unterschied ist damit ein **Fehlalarm der laxen Form**, und genau die
Kollision, gegen die der Default steht.

**Das Modul liest zwei Eingaben, und es scannt nur eine.** Die
**Ist**-Dokumente werden als Text gelesen — dort gilt die Zusage. Die
**Soll**-Artefakte werden **nie geöffnet**: Sie werden aus dem Dateibaum als
Pfade aufgesammelt, und ihre Mitgliedschaft ist eine Aussage über das
Verzeichnis, nicht über ihren Inhalt. Ein Artefakt, das existiert, aber leer
oder unlesbar ist, bleibt Mitglied der Soll-Menge. Diese Asymmetrie ist die
Grenze des Moduls und keine Nachlässigkeit.

**Und eine zweite Achse, benannt statt vorausgesetzt:** Die Soll- und
Ist-Mengen werden aus dem **ganzen** Baum ab der Repository-Wurzel aufgesammelt
— unter der festen Skip-Liste und unter `scan.ignore`, aber **nicht**
eingeschränkt auf `scan.roots`. Das ist eine Wahl: Ein Artefakt liegt typisch
außerhalb der Doku-Wurzeln (`tools/`, `harness/`), und die Globs **sind** hier
der Geltungsbereich. „Relativ zur Scan-Wurzel" meint die Pfad-**Form**, nicht
eine Beschränkung auf die konfigurierten Wurzeln. Ein **unlesbares
Verzeichnis** unterhalb der Wurzel ist dabei ein **Fehler** (Exit 2), kein
stilles Überspringen — es verkleinerte sonst die Soll-Menge, ohne dass eine
Zahl oder ein Befund das zeigte.

**Fail-closed bei leerer Prüfmenge, auf beiden Seiten.** Trifft
`mentions.artifacts` kein Artefakt oder `mentions.documents` kein Dokument,
ist das **Exit 2**, nicht „0 Befunde". Ein Lauf über null Mitglieder oder
gegen null Dokumente behauptete Deckung, ohne etwas geprüft zu haben — die
gefährlichste Form eines grünen Laufs. Dieselbe Strenge führen
[`DC-FA-RVW-001`](#dc-fa-rvw-001--review-report-deckung-modul-reviews-opt-in)
und
[`DC-FA-WF-001`](#dc-fa-wf-001--deklarations-konsistenz-von-workflow-referenzen-modul-workflows-opt-in).
**Null Befunde unter vorhandenen Mitgliedern** sind dagegen ein gültiges
Ergebnis und kein Fehler.

**Ein Befund ist ein Befund.** Das Modul kennt keinen modul-lokalen
Berichts-Modus: Ist es aktiviert, führt ein Fund zu Exit 1
([`DC-FA-CLI-003`](#dc-fa-cli-003--exit-codes)) wie bei jedem anderen Modul.
Der Berichts-Hebel liegt eine Ebene höher — das Modul ist **opt-in**, und die
Soll-Menge ist eine kuratierte Wahl. Wer nur berichten will, aktiviert es in
einem eigenen Lauf.

**Ein Block ist EIN Paar, und das ist eine Grenze mit Preis.** Die Ist-Menge
wird als **Vereinigung** gelesen; wer zwei voneinander unabhängige Invarianten
in einen Block legt, hält **keine** von beiden. Gemessen am eigenen Bestand:
zwei Paare in einem Block (ADRs gegen ihren Index, Sensor-Dateien gegen ihre
Tabelle) meldeten `108 von 108` auch dann noch, als eine ADR vollständig aus
dem Index entfernt war — 21 der 84 ADR-Namen kommen auch im anderen Dokument
vor. Zwei Invarianten brauchen zwei Läufe.

**Die Mengen-Wahl ist das Urteil, nicht die Differenz.** Am eigenen Bestand
gemessen: die Menge `tools/**/*.sh` gegen `docs/user/` liefert **elf** Funde,
und **keiner davon ist ein Mangel** — Harness-Skripte gehören nicht ins
Benutzerhandbuch. An einem Fremd-Bestand, dieselbe Mengen-Form: `scripts/*.sh`
plus `tools/*.py` gegen dessen acht Ist-Dokumente liefert **vier** Funde bei
**fünf** Mitgliedern — und auch hier trägt das Modul das Urteil nicht: einer
der vier ist eine Test-Datei, deren Fehlen im Benutzerhandbuch kein Mangel ist.
Die Begründung der Menge gehört deshalb zu ihr — so wie bei
`matrix.exclude-sections` und `trace.cross-consistency`s `exclude-req`.

**Die Erkennungsform ist am Bestand zu wählen, nicht aus dem Gefühl.** Gemessen
an diesem Repo: Beide Ist-Dokumente verlinken **relativ**, und `match: path`
meldete deshalb **84 von 84** ADRs und **24 von 24** Sensor-Dateien —
ausnahmslos falsch. Am Fremd-Bestand oben lieferten **beide** Formen dasselbe
Ergebnis, weil jenes Handbuch mit vollem Pfad nennt, wo es überhaupt nennt. Der
Default bleibt der strengere.

**Die Kollisions-Vorbedingung prüft das Modul, nicht der Konfigurierende.**
Steckt der Suchbegriff eines Mitglieds im Suchbegriff eines anderen — als
eigenständige Nennung, nach derselben Grenz-Regel —, dann kann dieses Mitglied
**nie** als unerwähnt gemeldet werden: Die Nennung des längeren Geschwisters
deckt es. Das ist **Exit 2** und kein Befund, mit Nennung **beider**
Mitglieder. Gewöhnliche Bestände treffen das: `x.md`/`x.md.bak`,
`x.yml`/`x.yml.example`, `x.sh`/`x.sh.in`, und unter `basename` zusätzlich
derselbe Dateiname in zwei Verzeichnissen. **Warum das Modul und nicht der
Mensch:** Die Bedingung hängt an der Grenz-Regel, und die ist Produkt-Interna —
eine von Hand nachzurechnende Vorbedingung ist bei jeder Änderung der Grenze
still falsch. Sie war es zweimal.

**Eine Kalibrierungs-Messung, die hier ausdrücklich nicht als Beleg zählt.**
Der Bestand der Regelmodul-Namen gegen dieselbe Ist-Menge liefert null Funde —
diese Menge ist aber eine **Literal**-Menge und damit von Out-of-Scope (2)
ausgeschlossen. Sie hat die Grenze sichtbar gemacht und steht deshalb hier;
als Beleg **für** diese Anforderung taugt sie nicht, weil sie unter ihr nicht
laufen könnte.

**Wo ein Befund steht.**
[`DC-FA-CLI-004`](#dc-fa-cli-004--ausgabeformate) verlangt für **jeden** Befund
`<pfad>:<zeile>`. Für `artifact-unmentioned` ist `file` der **Artefakt-Pfad**
und `line` der Platzhalter `1`: Das Artefakt wird nicht geöffnet, der Befund
hat keine Zeile, und diese Anforderung sagt auch keine zu — der Platzhalter
erfüllt den Ausgabevertrag und behauptet nichts. `target` trägt das Glob der
Ist-Menge, gegen die geprüft wurde.

**Die Bezugsmenge steht in der Zusammenfassung, nicht im Befund.** Der Lauf
sagt, worüber er geurteilt hat: `N von M Artefakt(en) erwähnt`, über `D`
Dokument(e) — damit ein Lauf ohne Befund benennt, worüber er nichts gefunden
hat. **In beiden Ausgabe-Formen**, und das ist eine Festlegung, keine
Selbstverständlichkeit: im Default-Modus als Teil der Zusammenfassung auf
stderr, unter `--json`/`--yaml` als zusätzliche Felder des `summary`-Objekts —
[`DC-FA-CLI-004`](#dc-fa-cli-004--ausgabeformate) fordert dort **mindestens**
`filesChecked` und `findingCount` und lässt weitere ausdrücklich zu. Eine
Zusammenfassung, die es nur auf stderr gäbe, wäre unter `--json` nicht
vorhanden, und das Kriterium darunter prüfte einen Modus mit und einen ohne.
Sie gehört **nicht** ins `message`-Feld eines Befundes: dessen **Wortlaut**
sagt derselbe Vertrag ausdrücklich nicht zu, und ein Akzeptanzkriterium darf
nicht prüfen, was der Vertrag nicht zusagt.

**Akzeptanzkriterien:**

- **Happy Path:** Given eine Soll-Menge von fünf Artefakten, deren Pfade alle in mindestens einem Dokument der Ist-Menge stehen, when `d-check --enable mentions` läuft, then Exit 0 und kein Befund; ein read-only gemountetes Repository genügt.
- **Bezugsmenge im sauberen Lauf:** Given eine Soll-Menge, deren Mitglieder alle erwähnt sind, when der Lauf erfolgt, then nennt die Zusammenfassung die Bezugsmenge (`N von M Artefakt(en) erwähnt`, über `D` Dokument(e)) — im Default-Modus auf stderr, unter `--json`/`--yaml` als Felder des `summary`-Objekts. Ein Lauf ohne Befund sagt damit in **beiden** Formen, worüber er nichts gefunden hat.
- **Boundary (Ist-Seite ist eine Menge):** Given ein Artefakt, das in **einem** von acht Dokumenten der Ist-Menge steht, when der Lauf erfolgt, then **kein** Befund — ein Vorkommen genügt, die Ist-Menge wird als Vereinigung gelesen.
- **Negative (Fund):** Given ein Artefakt der Soll-Menge, dessen Pfad in keinem Dokument der Ist-Menge steht, when der Lauf erfolgt, then Exit 1 und ein Befund `artifact-unmentioned`, dessen `file` der Artefakt-Pfad und dessen `line` der Platzhalter `1` ist ([`DC-FA-CLI-004`](#dc-fa-cli-004--ausgabeformate)).
- **Erkennungsform:** Given `mentions.match: basename` und ein Dokument, das `coverage-gate.sh` ohne Pfad nennt, when der Lauf erfolgt, then kein Befund; unter dem Default `path` **ein** Befund — dieselbe Eingabe, zwei Urteile, und der Unterschied steht in der Konfiguration.
- **Eigenständige Nennung (linke Grenze):** Given ein Mitglied `test.md` und ein Dokument, das **nur** `image-test.md` nennt, when der Lauf unter `basename` erfolgt, then **ein** Befund für `test.md` — eine Teilzeichenketten-Nennung deckt nicht.
- **Eigenständige Nennung (was zählen muss):** Given ein Mitglied `a/x.md`, when ein Dokument es als `siehe a/x.md.`, als `a/x.md-Datei`, als `_a/x.md_` oder als `../a/x.md` nennt, then **kein** Befund: Satzzeichen, Kompositum-Fuge, Kursivierung und relative Verlinkung sind keine Namensbestandteile. <!-- d-check:ignore (Illustrations-Pfade im Akzeptanzkriterium) -->
- **Grenze ist runen-basiert:** Given ein Dokument, das `Ätest.md` nennt, when unter `basename` gegen das Mitglied `test.md` geprüft wird, then **ein** Befund — ein Nicht-ASCII-Buchstabe links blockiert wie jeder andere.
- **`scan.ignore` prunt beide Mengen:** Given ein Artefakt in einem per `scan.ignore` ausgenommenen Teilbaum und ein Glob, das ihn treffen würde, when der Lauf erfolgt, then ist es **kein** Mitglied — ein bewusst ausgenommener Fremdbaum kommt nicht über die Soll-Menge zurück.
- **Negative (unlesbares Verzeichnis, fail-closed):** Given ein Verzeichnis unterhalb der Wurzel, das nicht gelesen werden kann, when der Lauf erfolgt, then Exit 2 — eine unvollständige Soll-Menge ist keine.
- **Negative (kollidierende Suchbegriffe, fail-closed):** Given eine Soll-Menge mit `x.md` **und** `x.md.bak`, when der Lauf erfolgt, then Exit 2 mit Nennung **beider** Mitglieder — `x.md` könnte nie als unerwähnt gemeldet werden, und ein grüner Lauf über dieser Menge wäre eine Deckungs-Aussage, die nicht gilt. Unter `basename` gilt dasselbe für denselben Dateinamen in zwei Verzeichnissen.
- **Negative (leere Soll-Menge, fail-closed):** Given ein `mentions.artifacts`, das kein Artefakt trifft, when der Lauf erfolgt, then Exit 2 mit Nennung des leeren Globs — **nicht** Exit 0 mit „0 Befunde".
- **Negative (leere Ist-Menge, fail-closed):** Given ein `mentions.documents`, das kein Dokument trifft, when der Lauf erfolgt, then Exit 2 — eine Deckungs-Aussage gegen null Dokumente ist keine.
- **Negative (Config):** Given ein fehlender oder leerer `mentions.artifacts`- bzw. `mentions.documents`-Schlüssel bei aktiviertem Modul, when der Lauf erfolgt, then Exit 2 — der fehlende Schlüssel **bricht ab**, statt still übersprungen zu werden. („Inert" heißt in diesem Lastenheft der byte-identische Nulllauf und ist hier ausdrücklich **nicht** gemeint.)
- **Determinismus:** Given dieselbe Eingabe, when der Lauf zweimal erfolgt, then byte-identische Ausgabe in stabiler Sortierung ([`DC-QA-02`](#dc-qa-02--determinismus)); nichts wird geschrieben ([`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
- **Default byte-identisch:** Given **kein** `mentions`-Block und kein `--enable mentions`, when `d-check` läuft, then Ausgabe und Exit byte-identisch zur Fassung vor dieser Anforderung.

**Out-of-Scope:** (1) **Die Gegenrichtung** — ein Dokument, das ein Artefakt
nennt, das nicht existiert; das decken
[`DC-FA-LINK-001`](#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links)
und
[`DC-FA-CODE-001`](#dc-fa-code-001--explizite-pfade-in-inline-code-modul-codepaths-opt-in)
bereits. (2) **Eine Soll-Menge aus Literalen** statt aus Pfaden (Modulnamen,
Build-Targets) — für die Makefile-Achse existiert `targets`; eine allgemeine
Literal-Menge wäre eine zweite Quell-Form und braucht ihren eigenen Beleg.
(3) **Die Angemessenheit einer Erwähnung** — ob ein genanntes Artefakt
*beschrieben* oder nur erwähnt ist, bleibt Urteil. (4) **Eine Struktur-Bindung
der Fundstelle** (nur in Links, nur außerhalb von Fenced Blocks): geprüft wird
der rohe Text; eine Nennung im Code-Block zählt. (5) **Die Zeile, an der die
Soll-Menge ein Artefakt führt** — der CR wünscht sie im Befund; eine Menge aus
Pfad-Globs führt ihre Mitglieder an keiner Zeile, und eine erfundene wäre
falsch. Wer die Herkunft eines Mitglieds sehen will, liest das Glob in der
Konfiguration.

---

---

### DC-FA-CONF-001 — Konfigurationsdatei

**Beschreibung:** Eine optionale Datei `.d-check.yml` in der
Repository-Wurzel deklariert: Scan-Wurzeln, Ignorier-Muster, aktive
Module, Kennungs-Muster (für `ids`), Dokumentklassen und
Referenzregeln (für `matrix`) sowie Modul-Parameter (z. B. Timeout für
`external`). Der Datei**pfad** ist Konvention, nicht Zwang: er lässt sich pro
Lauf überschreiben ([`DC-FA-CLI-012`](#dc-fa-cli-012--konfigurations-pfad-überschreiben)) —
Format, Validierung und Fehlerverhalten bleiben davon unberührt.
Ohne Konfigurationsdatei gelten die in den jeweiligen
Anforderungen definierten Defaults; eine vorhandene Datei wird beim
Start vollständig validiert — Syntax **und** Inhalt (z. B. ungültige
Regexe, unbekannte Modulnamen). Jeder Konfigurationsfehler führt zu
Exit-Code 2; es findet keine Prüfung mit stillschweigenden Defaults
statt.

**Akzeptanzkriterien:**

- **Happy Path:** Given eine `.d-check.yml` mit einem Ignorier-Muster `docs/archive/**`, when `d-check` läuft, then erzeugen kaputte Links unter `docs/archive/` keine Befunde. <!-- d-check:ignore (AK-Beispiel) -->
- **Boundary:** Given keine `.d-check.yml`, when `d-check` läuft, then laufen genau die Default-Module (`links`, `anchors`) auf den Default-Scan-Wurzeln.
- **Negative:** Given eine syntaktisch ungültige `.d-check.yml`, when `d-check` läuft, then Exit-Code 2 mit Fehlermeldung inkl. Zeilenangabe; es wird keine Prüfung mit stillschweigenden Defaults durchgeführt.

**Out-of-Scope:** Konfigurations-Vererbung über mehrere Verzeichnisebenen; Migrations-Assistent von Alt-Tool-Konfigurationen.

---

### DC-FA-CONF-002 — Modul-lokaler Scan-Scope

**Beschreibung:** Jedes **scannende** Regelmodul akzeptiert in der
Konfigurationsdatei optional einen Schlüssel `<modul>.scope` mit den
Unterschlüsseln `roots` und `ignore`. **Nicht** scannende Module kennen ihn
nicht und lehnen ihn ab: `planning` und `targets` sind Post-Pässe über
benannte Dateien, `sources` arbeitet über eine Pin-Liste, und
[`DC-FA-STRUCT-001`](#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in)
bestimmt seine Eingabe je Regel selbst. Ein `scope` wäre dort wirkungslos —
und ein wirkungsloser Schlüssel, den der Decoder annimmt, ist ein stilles Grün. Ist er gesetzt, **ersetzt** er
für genau dieses Modul den globalen Scan-Scope
(`scan.roots`/`scan.ignore`) — bewusst keine Schnittmengen- oder
Vererbungs-Semantik (einfachste ehrliche Form). Module ohne `scope`
erben den globalen Scan unverändert; bestehende Konfigurationen
bleiben unverändert gültig (additiv, abwärtskompatibel). Für
`scope.roots` und `scope.ignore` gelten dieselben Regeln und
Constraints wie für die globalen Schlüssel: deklarierte Wurzeln
müssen existieren und innerhalb der Repository-Wurzel liegen (jede
Verletzung Exit 2,
[`DC-FA-CONF-001`](#dc-fa-conf-001--konfigurationsdatei)),
Ignorier-Muster prunen den Verzeichnis-Abstieg, die `SKIP_DIRS`
gelten immer, und eine explizit leere `roots`-Liste prüft nichts
(Leere-Menge-Semantik wie `scan.roots`).

**Akzeptanzkriterien:**

- **Happy Path:** Given global `scan.roots: ["."]` und ein `ids`-`scope` mit `roots: ["spec"]`, when `d-check` läuft, then stammen `id-unlinked`-Befunde ausschließlich aus `spec/`, während `links`/`anchors` weiterhin den globalen Scope prüfen.
- **Boundary:** Given ein Modul ohne `scope`-Schlüssel, when `d-check` läuft, then verhält es sich byte-identisch zum Verhalten ohne diese Anforderung.
- **Boundary:** Given ein Modul-`scope` mit explizit leerer `roots`-Liste, when `d-check` läuft, then prüft dieses Modul nichts — bewusste Setzung, kein Fehler.
- **Negative:** Given ein `scope.roots`-Eintrag, der nicht existiert oder die Repository-Wurzel verlässt, when `d-check` startet, then Exit-Code 2 mit Fehlermeldung; es findet keine Prüfung mit stillschweigenden Defaults statt.

**Out-of-Scope:** Scope je Muster (`ids.patterns[].roots` — erst bei zweitem Bedarfsträger); Schnittmengen-/Unions-Semantik zwischen globalem und Modul-Scope; alternative Konfigurationsdateien, Mehrfach-Configs und Vererbung (Out-of-Scope-Linie von [`DC-FA-CONF-001`](#dc-fa-conf-001--konfigurationsdatei)).

---

### DC-FA-DIST-001 — Docker-Image

**Beschreibung:** Das Tool wird als Container-Image
`ghcr.io/pt9912/d-check` mit Semver-Tags veröffentlicht. Aufruf:
`docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:<tag>`
prüft das nach `/repo` gemountete Repository. Das Image läuft als
Non-root-Prozess; ein read-only-Mount genügt, da das Tool das geprüfte
Repository nie beschreibt. Default-Befehl des Images ist die Prüfung
von `/repo`; CLI-Optionen werden als Container-Argumente angehängt.
Ergebnis und Exit-Code sind identisch zur nativen Ausführung.

Jeder Tag trägt einen **Multi-Plattform-Index** mit den Plattformen
`linux/amd64` und `linux/arm64`; die Container-Laufzeit wählt die Variante
ihres Hosts selbst, ohne Emulation. Die Identität zur nativen Ausführung gilt
**je Plattform** — gegen das Binary derselben Plattform —, und jede Variante
ist vor ihrer Veröffentlichung daraufhin geprüft.

**Akzeptanzkriterien:**

- **Happy Path:** Given ein Repo mit einem kaputten Link, when der Container mit gemountetem Repo läuft, then identische Befund-Ausgabe und Exit-Code 1 wie beim nativen Aufruf.
- **Boundary:** Given ein read-only gemountetes Repo (`:ro`), when der Container läuft, then keine Schreibfehler und vollständige Prüfung.
- **Boundary (Plattform):** Given ein veröffentlichtes Release, when das Image auf einem `linux/arm64`-Host bezogen und mit einem Repo mit kaputtem Link gestartet wird, then läuft die `linux/arm64`-Variante, und Befund-Ausgabe und Exit-Code sind identisch zur nativen Ausführung des `linux/arm64`-Binaries.
- **Negative:** Given kein Mount auf `/repo` (Verzeichnis leer oder fehlt), when der Container läuft, then Exit-Code 2 mit Hinweis auf den erwarteten Mount.

**Out-of-Scope:** Distributionswege jenseits der Container-Registries (Homebrew, Paketmanager, Release-Binaries); deren Bewertung erfolgt später per ADR. Weitere Plattformen (`linux/arm/v7`, `linux/s390x`, Windows-Container) — jede wäre eine Erweiterung dieser Zusage. Der **Spiegel** nach Docker Hub ist seit [`DC-FA-DIST-002`](#dc-fa-dist-002--docker-hub-spiegel) **nicht** mehr out-of-scope; das Bezugs-Ziel dieser Anforderung bleibt GHCR.

### DC-FA-DIST-002 — Docker-Hub-Spiegel

**Beschreibung:** Jedes nach GHCR veröffentlichte Image wird zusätzlich als
`docker.io/pt9912/d-check` gespiegelt — **dasselbe Bild unter denselben Tags**,
nicht ein zweiter Bau. Prüfgröße ist der **Index-Digest**, aus **beiden
Registries** gelesen: er bindet alle Plattform-Varianten samt ihrem Inhalt, und
er bleibt beim Spiegeln erhalten, weil der Spiegel den Index mit seinen Blobs
unverändert überträgt, statt ihn neu zu verpacken. Wer
`docker.io/…@sha256:…` pinnt, nimmt deshalb **denselben** Digest wie auf GHCR.
GHCR bleibt die **Quelle**, Docker Hub
der Spiegel; die Richtung ist Teil der Zusage. Die Tagging-Disziplin ist die von
[`DC-FA-DIST-001`](#dc-fa-dist-001--docker-image): volle Semver-Tags, und
`:latest` bewegt sich ausschließlich für stabile Releases. Die Spiegelung ist
**fail-closed** — schlägt sie fehl, ist das Release fehlgeschlagen, auch wenn
GHCR bereits trägt; die Meldung nennt dann, was schon veröffentlicht ist, damit
der Zustand nicht geraten werden muss.

**Akzeptanzkriterien:**

- **Happy Path:** Given ein veröffentlichtes Release `vX.Y.Z`, when der Index-Digest von `docker.io/pt9912/d-check:vX.Y.Z` und der von `ghcr.io/pt9912/d-check:vX.Y.Z` **aus den Registries** gelesen werden, then sind beide identisch.
- **Boundary:** Given ein Release mit Prerelease-Suffix (`vX.Y.Z-rc1`), when die Veröffentlichung läuft, then trägt Docker Hub den Versions-Tag, und `:latest` bleibt dort unverändert auf dem letzten stabilen Release.
- **Negative:** Given fehlende oder ungültige Docker-Hub-Zugangsdaten, when die Veröffentlichung läuft, then bricht sie **vor** dem Spiegel-Push mit einer Fehlermeldung ab, die den bereits veröffentlichten GHCR-Stand ausdrücklich benennt — kein stiller Durchlauf und keine Teil-Veröffentlichung ohne Aussage.

**Out-of-Scope:** Spiegel auf weitere Registries; ein vom GHCR-Bild **abweichender** Docker-Hub-Bau (etwa andere Basis oder andere Plattform-Matrix) — die Zusage ist Inhalts-Gleichheit, nicht Parallelbau; der **Inhalt** der Hub-Beschreibungsseite — er wird aus der Packaging-Doku gesetzt, ist aber nicht Teil der Distributions-Zusage: sein Fehlschlag lässt das Release grün.

---

### DC-FA-FILE-001 — Zeilen- und Byte-Obergrenzen einer ganzen Datei (Modul `file`, opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `file` prüft d-check für eine
konfigurierte Liste von Regeln, ob eine **ganze** Datei mehr **Zeilen** oder
mehr **Bytes** trägt, als die Regel erlaubt — unabhängig von ihrer Dateiart:
anders als [`DC-FA-STRUCT-001`](#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in)
braucht die Regel keinen Abschnitt und ist nicht auf Markdown beschränkt,
denn eine Zeilen-/Byte-Zahl gibt es für jede Dateiart. Jede Regel benennt
ihre Dateien selbst über einen Glob (`file[].files`, Syntax wie
[`DC-FA-SCAN-001`](#dc-fa-scan-001--datei-auswahl-und-ignorier-regeln)) über
den **gesamten** Baum, unabhängig von `scan.roots`/`scan.ignore` — wie
`structure` kennt das Modul deshalb kein `<modul>.scope`.

**Zwei unabhängige Schwellen, mindestens eine Pflicht.** `max-lines` und
`max-bytes` stehen nebeneinander in derselben Regel; eine Regel ohne beide
prüfte nichts und ist ein Konfigurationsfehler (Exit 2) — dieselbe
halbe-Aktivierung-Disziplin wie bei den `tasks-ignore-pattern`/`max-tasks`-Paaren
von `structure`. `file[].exempt-paths` nimmt Dateien aus (Glob über den
aufgelösten Pfad, Syntax wie `scan.ignore`); `file[].hint` ist die vom
Konfigurations-Autor **verfasste** Erläuterung, die das Befund-Feld `message`
schreibt (dieselbe Form wie `structure[].hint`).

**Zählregel.** Zeilen sind Zeilenumbrüche plus eine unvollständige
Schlusszeile (dieselbe Zählung wie `codepaths`/`citations`; deckungsgleich
mit `wc -l`, solange die Datei mit einem Zeilenumbruch endet). Bytes sind die
rohe Dateigröße — keine Zeichen-, Wort- oder Token-Zählung, und **kein**
bereinigter Text: Fenced-Code und Inline-Code zählen mit, denn `file` prüft
die Datei, die geladen wird, nicht ihren Fließtext-Anteil.

**Nullmengen-Härte wie `structure`:** Eine Regel, die keine Datei trifft
(auch nach Abzug von `exempt-paths`), meldet `file-no-match` auf ihrem Glob,
statt leer zu laufen — eine Regel zu setzen ist die Behauptung, dass sie
Dateien trifft. Eine **unlesbare Einzeldatei** ist ebenso fail-closed
(derselbe Grund-Code, `structure`s eigene Wahl für denselben Fall): sie still
zu überspringen wäre genau der Grün-Pfad, den die Nullmengen-Härte
ausschließt.

**Akzeptanzkriterien:**

- **Happy Path:** Given eine Regel mit `max-lines: 500` und eine Kandidaten-Datei mit 500 Zeilen, when `d-check --enable file` läuft, then kein Befund, Exit 0.
- **Boundary (Grenzwert):** Given dieselbe Regel und eine Kandidaten-Datei mit 501 Zeilen, when `d-check --enable file` läuft, then ein Befund `file-lines-exceeded` (`line` = 1), Exit 1 — 500 bleibt grün, 501 rot.
- **Boundary (Bytes zählen roh):** Given eine Regel mit `max-bytes` knapp unter der Größe einer Datei mit einem Fenced-Code-Block, when `d-check --enable file` läuft, then meldet die Regel den Fund — anders als eine `structure[].forbid-pattern`-Zusage auf denselben Text, die den Fenced-Block ausblendet.
- **Negative (Nullmenge):** Given eine Regel, deren Glob nach Abzug von `exempt-paths` keine Datei trifft, when `d-check --enable file` läuft, then ein Befund `file-no-match` auf dem Glob, Exit 1.
- **Negative (halbe Aktivierung):** Given eine Regel ohne `max-lines` **und** ohne `max-bytes`, when die Konfiguration geladen wird, then **Exit 2**.
- **Modul-aus:** Given **kein** aktives `file`, when `d-check` läuft, then ist der Befundsatz byte-identisch ([`DC-QA-02`](#dc-qa-02--determinismus)).

**Out-of-Scope:** Zeichen-, Wort- oder Token-Zählung; Zählung des
**bereinigten** Textes (das ist `structure`s Domäne); `--repair`-Kandidaten
(eine zu große Datei ist keine mechanische Reparatur); eine Schwelle für
`AGENTS.md` oder eine andere Datei dieses Repos — diese Anforderung legt die
Fähigkeit fest, nicht ihre Nutzung.

---

### DC-FA-MET-001 — Kennzahl eines Planungsdokuments gegen Messung aus git (Modul `metrics`, opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `metrics` prüft d-check pro
Planungsdokument mit einem **maschinenlesbaren Block**, ob die im Block genannte
Obergrenze („Marke“) der konfigurierten Formel entspricht, ob die **Messung**
aus git — die Summe aus Einfügungen und Löschungen von `git diff --numstat`
zwischen der Basis des Blocks und `HEAD` über die Pfade des Blocks — auf oder
unter der Obergrenze liegt, und ob ein **Ausnahme-Eintrag** einen nicht leeren
Grund trägt. Geprüft wird jede Datei `slice-*.md` **unmittelbar** im
konfigurierten Plan-Verzeichnis (nicht rekursiv); der Block, die Felder, die
Formel samt allen Zahlen und das Tabellenformat sind Konfiguration, keine feste
Regel — die Faktoren sind Fachlogik des Repos, das Modul liefert den Mechanismus.

**Der Block** ist ein Fenced-Block (Backticks oder Tilden) mit dem
konfigurierten Info-String, genau einer je Plan. Zäune und Tabellenzeilen erkennt das
Modul mit dem Öffner-Test und dem Zeilen-Teiler des Produkts; wo das Programm des Anlass-Repos
strenger liest (Einrückung des Zauns höchstens drei Leerzeichen, Anfangsstrich der
Tabellenzeile Pflicht, ein Strich im Code-Span ist ein Fehler), gilt die Leseweise des
Produkts (ein Strich im Code-Span gehört zur Zelle; Kopf und Datenzeilen beginnen an Spalte 0,
Tabellen in Zitat, Liste oder HTML-Kommentar werden nicht gelesen), und die Abnahme zeigt, ob ein
Plan davon abhängt. Der Block trägt eine Zeile je Eintrag
`<schluessel>: <wert>`, getrennt am ersten `:`, beide Seiten getrimmt; Pfade
und Ausnahme-Einträge dürfen mehrfach stehen, jeder andere Schlüssel höchstens
einmal. Keine Verschachtelung, keine Listen-Syntax, **kein YAML**. Zahlen sind
ASCII-Ziffern ohne führende Null und ohne Tausendertrennung. Felder des Blocks,
die die Konfiguration nicht nennt, werden ignoriert. Die Basis ist ein Feld des
Blocks (Kurz- oder Voll-Hash); `HEAD` ist fest.

**Die Formel ist ganzzahlig und hat zwei Stufen.** Die **Schätzung** ist die
Summe aus Klassenfaktor mal Zeilenzahl je Klasse der Tabelle des Plans und
Feldfaktor mal Feld des Blocks. Die **Obergrenze** ist
`Einheit · ⌈Zähler · Schätzung / Nenner⌉` — genau eine Aufrundung auf ein
Vielfaches der Einheit, ohne Gleitkomma. Dazu eine **Schwellenregel**: übersteigt
`Zähler · Schätzung des Blocks` die konfigurierte Schwelle, ist ein konfiguriertes weiteres
Feld Pflicht. Die Formel ändert sich nie mit dem Zustand eines Plans.

**Die Tabelle** ist **genau eine** Markdown-Tabelle des Plans außerhalb
umzäunter Blöcke, mit konfiguriertem Kopf (Zellen bytegleich), konfigurierter
Schlüsselspalte (nicht leer, eindeutig) und Klassenspalte; jede Zelle der
Klassenspalte ist genau eine der konfigurierten Klassen. Gezählt werden Zeilen je
Klasse, nicht Zusagen.

**Die Zustände eines Plans ergeben sich aus dem Plan:** *kein Block* (nicht
gemessen, Hinweis), *Marke ausstehend* (Block ohne Basis, Schätzung und Marke:
Hinweis mit berechneter Schätzung und Marke), *vollständig* (alle Felder, wird
geprüft). Innerhalb von *vollständig* gilt: Messung 0 bedeutet „vor dem ersten
Code-Commit“, Messung ≥ 1 „im Code“.

**Die fünf Prüfungen** eines vollständigen Plans: (1) die Marke entspricht der
Formel über der Schätzung des Blocks (`metrics-limit-mismatch`); (2) die
Schätzung des Blocks entspricht der aus der Tabelle (`metrics-estimate-mismatch`,
nur solange die Messung 0 ist, danach nur ein Hinweis); (3) die Messung liegt auf
oder unter der Marke, oder ein Ausnahme-Eintrag `<N> | <Grund>` mit `N` ≥ Messung
deckt sie (`metrics-over-limit`); (4) ein Ausnahme-Eintrag mit leerem Grund ist
ein Befund, unabhängig von der Messung (`metrics-reason-empty`) — er deckt die
Überschreitung trotzdem; (5) übersteigt `Zähler · Schätzung des Blocks` die Schwelle, fehlt das
Pflichtfeld (`metrics-cut-reason-missing`). Ein Ausnahme-Eintrag bei einer Messung
im Rahmen ist nur ein Hinweis; wächst die Messung über `N`, braucht es einen neuen
Eintrag.

**Ein Eingabefehler eines Plans ist Exit 2 und kein Befund:** Block
unvollständig, ungeschlossen oder doppelt, Zahl ungültig, Tabelle fehlt,
mehrdeutig oder ohne Zeilen, Trennzeile fehlt, Zeile mit falscher Zellenzahl,
Schlüsselzelle leer oder doppelt, Klasse unbekannt, Basis nicht auflösbar oder
kein Vorfahr von `HEAD`, `git` nicht lesbar. Der Lauf bricht beim ersten Fehler in
der Reihenfolge der Plan-Namen ab: Exit 2, ein Klartext mit Plan und Ursache, **kein**
Befund und kein Hinweis aus keinem Plan.

**Die Messung** läuft über den VCS-Port ohne git-Binary und ohne Netz, **ohne
Rename-Erkennung** (eine Umbenennung zählt als Löschung plus Einfügung), über
**literale** Pfade (keine Glob-Muster; ein Verzeichnis zählt rekursiv; ein Pfad
ohne Treffer trägt 0 bei und erscheint in einem Hinweis; dieselbe Datei über zwei Pfade zählt einmal). Eine
Binärdatei zählt 0 mit Hinweis; die konfigurierten Teilbäume sind immer
ausgenommen; nicht eingecheckte Änderungen zählt die Messung nicht. Ohne `.git`
endet der Lauf mit Exit 2.

**Das Modul liest Eingaben, die es nicht scannt, und dort gilt die Zusage der
Scan-Menge nicht.** Die Plan-Dateien werden als Text gelesen — dort gilt sie. Die
**Pfade des Blocks** liegen außerhalb der Scan-Wurzeln und sind keine
Markdown-Dateien, und die **git-Revisionen** (Basis, `HEAD`) sind kein Dateibaum:
Ihre Auflösung und Zählung ist eine Aussage über den Stand von `.git`, nicht über
den Arbeitsbaum. **Ein Tippfehler im Pfad liefert still 0** und hält die Prüfung der
Messung dauerhaft grün; der Hinweis zum Pfad ohne Treffer macht ihn sichtbar, und die
Bezeichnung „vor dem ersten Code-Commit“ für Messung 0 ist ein Stellvertreter, kein
Beleg. Das Plan-Verzeichnis wird nicht auf `scan.roots` beschränkt; `scan.ignore` und
die Skip-Liste gelten für dieses ausdrücklich benannte Verzeichnis nicht.

**Die Zeilen-Summe gleicht `git diff --numstat --no-renames` am Fixture** mit den
Randformen Ändern, Löschen, Hinzufügen, leere Datei (neu und gelöscht), Umbenennung
mit Inhaltsänderung, Binärdatei, CRLF ohne Schluss-Umbruch, Moduswechsel, Pfad mit
Leerzeichen und Nicht-ASCII, Datei außerhalb der Pfade und ausgenommener Teilbaum
(Summe aus dem Kommando am gleichen Inhalt). **Das ist eine Zusage über diese Formen,
keine über jede Eingabe:** der Zeilen-Diff ist der der reinen-Go-Bibliothek, nicht der
des git-Binarys. Er kann bei verschobenen Blöcken eine andere Summe liefern als git
(die Bibliothek nutzt eine Halb-Treffer-Heuristik, git eine andere Abkürzung);
`.gitattributes` (`-diff`, `binary`) und `core.bigFileThreshold` wertet er nicht aus; ein
Submodul trägt 0 statt der Zeilen von git bei (es erscheint im Hinweis zu den nicht
gezählten Dateien); ein Dateiname mit `*`, `?` oder `[` ist als Pfad nicht angebbar;
ein mehrdeutiger Kurz-Hash löst auf den ersten Treffer auf, wo git einen Fehler meldet;
ein flacher Klon ohne die Basis endet mit Exit 2. **Die Fachlogik (Formel, Tabellenformat, Block-Form) ist aus den Angaben des
Anlass-Repos übernommen, nicht an seinem Repo gemessen;** die Abnahme führt dessen
Eigentümer mit dem veröffentlichten Image und vergleicht je Plan Exit-Code und
Inhalt der Befunde und Hinweise.

**Akzeptanzkriterien:**

- **Happy Path:** Given ein Plan mit vollständigem Block, dessen Marke der Formel entspricht und dessen Messung auf oder unter der Marke liegt, when `metrics` aktiviert läuft, then Exit 0 und keine Befunde.
- **Formel (belegte Zahlen):** Given die Konfiguration Zähler 135, Nenner 10000, Einheit 100 und Schwelle 300000 und die Schätzungen 6790, 5036, 5430, 9215 und 4670, when die Obergrenze berechnet wird, then 9200, 6800, 7400, 12500 und 6400; die Grenzfälle 2000, 2001, 2222 und 2223 ergeben 2700, 2800, 3000 und 3100, und nur bei 2223 übersteigt `Zähler · Schätzung` (300105) die Schwelle (bei 2222: 299970).
- **Negative (Marke ≠ Formel):** Given eine Marke, die nicht der Formel entspricht, when der Lauf erfolgt, then Befund `metrics-limit-mismatch`.
- **Negative (Schätzung ≠ Tabelle):** Given eine Schätzung im Block, die von der aus der Tabelle abweicht, when die Messung 0 ist, then Befund `metrics-estimate-mismatch`; bei Messung ≥ 1 nur ein Hinweis.
- **Negative (Überschreitung):** Given eine Messung über der Marke ohne Ausnahme-Eintrag, when der Lauf erfolgt, then Befund `metrics-over-limit`; mit Eintrag `N` ≥ Messung und Grund kein Befund.
- **Negative (leerer Grund):** Given ein Ausnahme-Eintrag mit leerem oder nur-Leerraum-Grund, when der Lauf erfolgt, then Befund `metrics-reason-empty`, unabhängig von der Messung.
- **Negative (Schnittfrage):** Given einen Block, dessen `Zähler · Schätzung` die Schwelle übersteigt, ohne das Pflichtfeld, when der Lauf erfolgt, then Befund `metrics-cut-reason-missing`.
- **Zustände:** Given ein Plan ohne Block, when der Lauf erfolgt, then ein Hinweis und kein Befund; Given ein Block ohne Basis, Schätzung und Marke, then ein Hinweis mit berechneter Schätzung und Marke.
- **Negative (Eingabefehler, fail-closed):** Given einen Plan mit unvollständigem Block, ungültiger Zahl, fehlender oder mehrdeutiger Tabelle, unbekannter Klasse oder nicht auflösbarer Basis, when der Lauf erfolgt, then Exit 2 mit Klartext und kein Befund aus keinem Plan.
- **Negative (kein `.git`):** Given ein Repo ohne `.git`, when `metrics` aktiviert läuft, then Exit 2, nicht „0 Befunde“.
- **Messung:** Given die Randformen Hinzufügen, Löschen, Ändern, leere Datei, Binärdatei, Rename, Pfad außerhalb der Pfade, Zeilenenden-Wechsel, ausgenommener Teilbaum, Pfad ohne Änderung, when die Summe gebildet wird, then sie gleicht `git diff --numstat --no-renames` über denselben Pfaden.
- **Hinweis (Pfad):** Given ein Pfad des Blocks, der weder an der Basis noch an `HEAD` existiert, when der Lauf erfolgt, then ein Hinweis mit dem Pfad und der Beitrag 0; Given ein vorhandener, unveränderter Pfad, then kein Hinweis.
- **Betrieb:** Given das gebaute Image, when der Lauf unter `:ro` und gegen ein Repo mit anderem Eigentümer erfolgt, then dasselbe Ergebnis wie gegen ein eigenes beschreibbares Repo.
- **Determinismus:** Given dieselbe Eingabe, when der Lauf zweimal erfolgt, then byte-identische Ausgabe in stdout, stderr und Exit-Code.
- **Default byte-identisch:** Given **kein** `metrics`-Block und kein `--enable metrics`, when `d-check` läuft, then Ausgabe und Exit-Code sind byte-identisch zu einem Lauf ohne dieses Modul.

**Out-of-Scope:** (1) **Eine feste Regel statt der konfigurierbaren Formel** —
die Faktoren sind Fachlogik des Repos. (2) **Andere Messgrößen** als die
`numstat`-Summe (Dateizahl, Commit-Zahl, Zyklomatik) — eine neue Größe ist eine
neue Anforderung. (3) **Schreibende Wege** — den Block fortschreiben, die
Obergrenze eintragen: [`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)
schließt sie aus; ein Vorschlag wäre Ausgabe, nie Schreiben. (4) **Mehrere
Tabellen oder andere Tabellen-Auswertungen** als die Zählung je Klasse. (5) **Eine
Rename-Erkennung nach git-Art, Kopien-Erkennung, Gewichtung von Binärdateien.**
(6) **Plan-Dateien außerhalb des konfigurierten Verzeichnisses** (offen,
nächste, erledigt) — sie werden nicht geprüft. (7) **Die Erkennung einer älteren
Prosa-Form** statt des Blocks — falls gewünscht, eine eigene Anforderung.

### DC-FA-PSYNC-001 — Gleichheit eines Wertes an mehreren Stellen (Modul `pinsync`, opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `pinsync` prüft d-check, dass ein
benannter Wert — etwa eine Versionsnummer — an **allen** konfigurierten Stellen
gleich ist. Er prüft **Gleichheit mehrerer Dateien**, nicht Aktualität (kein Abgleich
mit einer Netz-Quelle) und nicht den Inhalt einer Datei gegen einen Hash. Die Pins, ihre
Quellen und die Ausdrücke sind Konfiguration, keine feste Regel.

**Ein Pin** trägt einen Namen und mindestens **zwei Quellen**. Eine **Quelle** ist ein
Dateipfad (relativ zur Scan-Wurzel) und ein regulärer Ausdruck (RE2) mit **genau einer**
Fanggruppe; der Wert der Quelle ist der Text der Gruppe. Ein Pin mit nur einer Quelle
ist ein Konfigurationsfehler: ohne zweite Stelle gibt es nichts zu vergleichen, und ein
stilles Grün wäre ein Gate ohne Prüfung. Ein führendes `v` steuert der Ausdruck selbst
(`v?` vor der Fanggruppe); einen Schalter dafür und jede andere Normalisierung der Werte
gibt es nicht. Verglichen wird byte-genau.

**Die Datei wird zeilenweise gelesen** (Trenner `\n`; ein `\r` am Zeilenende gehört nicht
zur Zeile; eine letzte Zeile ohne Zeilenende zählt). Der Ausdruck läuft **je Zeile**, `^`
und `$` bedeuten Zeilenanfang und Zeilenende; einen mehrzeiligen Modus gibt es nicht.
Eine Zeile **trifft**, wenn die **erste** Passung des Ausdrucks in ihr eine nicht leere
Fanggruppe hat. **Genau ein Treffer** heißt: genau eine Zeile der Datei trifft; mehrere
Vorkommen innerhalb einer Zeile zählen als eine Zeile.

**Drei Befund-Klassen:** (1) die Werte zweier Quellen eines Pins sind ungleich
(`pinsync-mismatch`); (2) der Ausdruck einer Quelle trifft in ihrer Datei keine Zeile
(`pinsync-no-match`); (3) er trifft mehr als eine Zeile (`pinsync-ambiguous`). Ein Wert
wird nur verglichen, wenn seine Quelle genau einen Treffer hat; eine Quelle ohne oder mit
mehreren Treffern trägt zum Vergleich nichts bei und ist ihr eigener Befund.

**Ein Eingabefehler ist Exit 2 und kein Befund:** kein Pin konfiguriert, obwohl das Modul
aktiv ist; ein Pin ohne Namen, mit doppeltem Namen oder mit weniger als zwei Quellen; ein
Pfad, der leer, absolut, mit leerem, `.`- oder `..`-Segment, mit Glob-Zeichen oder mit
Steuerzeichen angegeben ist; zwei Quellen eines Pins mit gleichem Pfad **und** gleichem
Ausdruck (eine Stelle gegen sich selbst); ein Ausdruck, der nicht übersetzt, oder der
nicht genau eine Fanggruppe trägt (benannte Gruppen zählen, nicht fangende `(?:…)` nicht);
eine Quelle, die nicht existiert (auch ein Datei-Segment mitten im Pfad), ein Verzeichnis ist, nicht gelesen werden kann oder
selbst — oder in einem Verzeichnis-Segment ihres Pfades — ein Symlink ist. Der Lauf bricht
beim ersten Fehler ab — zuerst die Konfiguration aller Pins (Pins nach Namen, Quellen in der
Reihenfolge der Konfiguration), dann das Lesen der Quellen in derselben Reihenfolge:
Exit 2, ein Klartext mit Pin und Ursache, **kein** Befund aus keinem Modul.

**Die Reihenfolge ist deterministisch:** das Modul liefert Befunde nach Pin-Name, innerhalb
eines Pins nach der Reihenfolge der Quellen in der Konfiguration; die Ausgabe sortiert wie
bei jedem Modul ([`DC-QA-02`](#dc-qa-02--determinismus)). Ein Befund trägt Datei und Zeile
der Quelle, soweit sie einen Treffer hat (sonst Zeile 1), und den Pin-Namen als Ziel;
`pinsync-mismatch` nennt in der Meldung alle Quellen des Pins mit ihrem Wert. Bei ungleichen
Werten meldet das Modul jede Quelle, deren Wert vom Wert der **ersten** Quelle mit genau
einem Treffer abweicht.

**Der Lauf trägt seine Bezugsmenge:** eine Zeile `pinsync: <P> Pin(s) geprüft, <S>
Quelle(n) gelesen` (im Default-Modus auf stderr, unter `--json`/`--yaml` in `summary.notes`).
Die Zeile sagt, was das Modul gelesen hat — nicht, dass jeder Pin des Repos erfasst ist: ein
Pin, den niemand konfiguriert hat, wird nicht geprüft.

**Das Modul liest Eingaben, die es nicht scannt, und dort gilt die Zusage der Scan-Menge
nicht.** Die Quelldateien (`Dockerfile`, `Makefile`, jede Textdatei) sind keine
Markdown-Dateien und liegen außerhalb der Scan-Menge; `scan.roots`, `scan.ignore` und die
Skip-Liste schränken sie nicht ein. Die Zusage gilt für diese **ausdrücklich benannten**
Dateien, nicht für den Rest des Repos. Das Modul liest Text und kennt kein Format: ein
Ausdruck, der eine Kommentarzeile mit dem richtigen Wortlaut trifft, ist ein Treffer — ob
der Ausdruck die **richtige** Stelle meint, ist die Aussage des Ausdrucks, nicht des Moduls
(„genau ein Treffer“ fängt nur die Doppeldeutigkeit). Gleichheit ist Textgleichheit:
`1.27` und `1.27.0` sind ungleich. Wo ein Wert über mehrere Zeilen läuft (eine `ARG` mit
Zeilenfortsetzung `\`), erreicht ihn der Ausdruck nicht. Ein Symlink wird nicht gelesen
(Exit 2): das Modul folgte ihm sonst still an eine Stelle, die kein Scan sieht.
Gelesen wird der **Arbeitsbaum**: eine nicht eingecheckte, untrackte oder von git ignorierte
Quelle gilt wie jede andere, und was git nicht kennt, prüft das Modul nicht. Der
Symlink-Schutz erfasst Symlinks, nicht Hardlinks und nicht Bind-Mounts.

**Akzeptanzkriterien:**

- **Happy Path:** Given einen Pin mit zwei Quellen, deren Ausdrücke je genau eine Zeile treffen und denselben Wert fangen, when `pinsync` aktiviert läuft, then Exit 0 und keine Befunde.
- **Negative (ungleiche Werte):** Given zwei Quellen mit den Werten `1.27.3` und `1.27.4`, when der Lauf erfolgt, then Befund `pinsync-mismatch` an der abweichenden Quelle, die Meldung nennt beide Werte und beide Dateien; Exit 1.
- **Negative (kein Treffer):** Given einen Ausdruck, der in seiner Datei keine Zeile trifft (auch einen, dessen Gruppe nur leer fängt), when der Lauf erfolgt, then Befund `pinsync-no-match`, und der Wert dieser Quelle geht in keinen Vergleich ein.
- **Negative (mehrdeutig):** Given einen Ausdruck, der zwei Zeilen trifft, when der Lauf erfolgt, then Befund `pinsync-ambiguous`; mehrere Vorkommen **innerhalb** einer Zeile zählen nicht doppelt.
- **Randformen des Lesens:** Given Dateien mit CRLF-Zeilenenden, ohne Zeilenende in der letzten Zeile, mit einem `v`-Präfix vor dem Wert (Ausdruck mit und ohne `v?`), mit einer Kommentarzeile desselben Wortlauts und mit einer `FROM`-Zeile ähnlichen Werts, when der Lauf erfolgt, then verhält sich jede Form wie oben beschrieben.
- **Negative (Eingabefehler, fail-closed):** Given einen Pin mit einer Quelle, einen Ausdruck ohne oder mit zwei Fanggruppen, einen Pfad mit `..`, eine fehlende Datei oder einen Symlink als Quelle, when der Lauf erfolgt, then Exit 2 mit Klartext und kein Befund.
- **Bezugsmenge:** Given einen Lauf mit zwei Pins und vier Quellen, when der Lauf erfolgt, then stderr (Default) bzw. `summary.notes` (`--json`/`--yaml`) trägt `pinsync: 2 Pin(s) geprüft, 4 Quelle(n) gelesen`.
- **Scan-Menge:** Given eine Quelle, die unter `scan.ignore` oder außerhalb von `scan.roots` liegt oder keine Markdown-Endung trägt, when der Lauf erfolgt, then wird sie gelesen und geprüft.
- **Negative (Eingabefehler, Reihenfolge):** Given einen Pin `a` mit fehlender Quelldatei und einen Pin `b` mit ungültigem Ausdruck, when der Lauf erfolgt, then Exit 2 mit der Ursache von `b` (die Konfiguration aller Pins vor dem ersten Lesen); Given nur Lesefehler, then die Ursache der ersten Quelle in Pin-Namen- und Konfigurations-Reihenfolge.
- **Negative (weitere Eingabefehler):** Given einen Symlink als Verzeichnis-Segment des Pfades, ein Verzeichnis als Quelle, ein Datei-Segment mitten im Pfad, zwei Quellen mit gleichem Pfad und gleichem Ausdruck, einen doppelten Pin-Namen oder ein aktives Modul ohne Pin, when der Lauf erfolgt, then jeweils Exit 2 mit Klartext und kein Befund.
- **Treffer:** Given den Ausdruck `a(b*)` auf der Zeile `a ab`, when der Lauf erfolgt, then trifft die Zeile nicht (die erste Passung fängt leer).
- **Reihenfolge:** Given mehrere Pins mit Befunden, when der Lauf zweimal erfolgt, then byte-identische Ausgabe, Befunde nach Pin-Name und Quellen-Reihenfolge.
- **Betrieb:** Given das gebaute Image, when der Lauf unter `:ro` und gegen ein Repo mit anderem Eigentümer erfolgt, then dasselbe Ergebnis wie gegen ein eigenes beschreibbares Repo.
- **Determinismus:** Given dieselbe Eingabe, when der Lauf zweimal erfolgt, then byte-identische Ausgabe in stdout, stderr und Exit-Code.
- **Default byte-identisch:** Given **keinen** `pinsync`-Block und kein `--enable pinsync`, when `d-check` läuft, then Ausgabe und Exit-Code sind byte-identisch zu einem Lauf ohne dieses Modul.
- **Eigener Bestand:** Given die zwei Pins, die dieses Repo in `Dockerfile` und `Makefile` doppelt führt, when `pinsync` im eigenen Profil läuft, then Exit 0; wird der Wert in nur einer der beiden Dateien geändert, then Exit 1 mit `pinsync-mismatch`.

**Out-of-Scope:** (1) **Aktualität** — ob der Wert der neueste ist: ein anderes Modul mit
Netzzugriff. (2) **Ein Schalter `strip-prefix` oder jede andere Normalisierung** — der
Ausdruck trägt sie; ein zweiter Mechanismus wäre eine zweite Stelle für dieselbe
Entscheidung. (3) **Schreibende Wege** — den Wert in der zweiten Datei angleichen:
[`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit) schließt sie aus; ein
Vorschlag wäre Ausgabe, nie Schreiben. (4) **Mehrzeilige Werte und ein mehrzeiliger
Ausdruck.** (5) **Der Vergleich von Digests und Prüfsummen als solche** — der Ausdruck kann
sie fangen, welche Digests zusammengehören, ist Fachwissen des Repos. (6) **Eine Quelle ohne
Datei** (Umgebungsvariable, Kommandozeile, Netz). (7) **Die übrigen Spiegel einer
Pin-Hebung** (Release-URLs, Prosa-Pins): ein anderer Gegenstand als Wertgleichheit zwischen
Dateien.

### DC-FA-LLEN-001 — Zeilenlänge in Markdown-Dateien (Modul `linelength`, opt-in)

**Beschreibung:** Bei explizit aktiviertem Modul `linelength` prüft d-check, dass keine Zeile
einer Markdown-Datei seiner Eingabemenge mehr **Zeichen** trägt, als `linelength.max-chars`
erlaubt. Gemessen wird die **Breite** einer Zeile — nicht die Höhe einer Datei oder eines
Abschnitts und nicht die Länge einer Tabellenzelle; diese Achsen gehören
[`DC-FA-FILE-001`](#dc-fa-file-001--zeilen--und-byte-obergrenzen-einer-ganzen-datei-modul-file-opt-in)
(Zeilen und Bytes einer ganzen Datei jeder Art, roh) und
[`DC-FA-STRUCT-001`](#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in)
(Zeilen eines Abschnitts im bereinigten Text, Zeichen einer getrimmten Tabellenzelle). Die
Grenze ist eine Zahl je Lauf, keine feste Regel.

**Eingabemenge.** Das Modul ist ein **scannendes** Modul: es prüft die Markdown-Dateien der
Scan-Menge ([`DC-FA-SCAN-001`](#dc-fa-scan-001--datei-auswahl-und-ignorier-regeln)), ersetzbar
durch einen modul-lokalen `linelength.scope`
([`DC-FA-CONF-002`](#dc-fa-conf-002--modul-lokaler-scan-scope)) und verkleinert um
`linelength.exempt-paths` (Glob über den wurzel-relativen Pfad, Syntax wie `scan.ignore`). Außer
der Konfiguration liest das Modul **keine** Datei außerhalb dieser Menge; was es zusagt, gilt
genau für sie. Eine Datei, die nicht auf `.md` endet (auch `.markdown` oder `.MD`), die nur über
einen Symlink erreichbar ist oder unter einem ausgenommenen Verzeichnis liegt, prüft es nicht.

**Zählregel.** Eine Zeile endet am Zeilenumbruch `\n`; ein einzelnes `\r` am Zeilenende gehört
nicht zur Zeile, auch am Ende einer letzten Zeile ohne `\n`. Ein Inhalt, der mit `\n` endet, hat
danach keine leere Schlusszeile; eine letzte Zeile ohne `\n` zählt; eine leere Datei hat keine
Zeile. Die **Länge** einer Zeile ist die Zahl ihrer Unicode-Codepunkte, gemessen an
der **rohen** Zeile: Einrückung, Inline-Code, Link-Ziele, HTML und Kommentare zählen mit, ein
Tab ist **ein** Zeichen, und eine ungültige UTF-8-Folge zählt je Byte als ein Zeichen. Eine
Zeile überschreitet die Grenze, wenn ihre Länge **größer** als `max-chars` ist; eine Zeile genau
auf der Grenze ist befundfrei.

**Drei Ausnahmen, je einzeln schaltbar, im Default an.** (a) `exempt-code-blocks`: Zeilen in
Fenced-Code-Blöcken samt ihrer Zäune werden nicht gemessen. (b) `exempt-tables`: Zeilen
außerhalb von Fenced-Code, die nach null bis drei Leerzeichen (U+0020) mit `|` beginnen, werden
nicht gemessen. (c)
`exempt-unbreakable`: eine Zeile über der Grenze, die ein **Wort** trägt, das allein mehr als
`max-chars` Zeichen hat, ist ausgenommen — kein Umbruch bringt sie unter die Grenze (eine lange
URL, ein langer Link, ein langer Pfad). Ein **Wort** ist eine längste Folge von Zeichen ohne
Leerraum; **Leerraum** sind Space und Tab, kein anderes Zeichen. Umgekehrt gilt das nicht: Nicht
jede andere überlange Zeile bringt ein Umbruch unter die Grenze — eine ATX-Überschrift lässt sich
nicht umbrechen, und ein Präfix der Markdown-Form kann das erste Wort eines Listenpunkts oder
Zitats über die Grenze schieben. Jede
andere überlange Zeile ist ein Befund; die Ausnahme prüft das Wort, nicht die Form. Überschriften
zählen mit; einen Front-Matter-Block kennt das Modul nicht als eigene Form, seine Zeilen werden
gemessen.

**Was Fenced-Code und was eine Tabellenzeile ist, beantwortet die geteilte Lexik des
Produkts.** Für Fenced-Code ist es dieselbe Antwort, die die übrigen Module auf diese Frage geben,
keine zweite. Für die Tabellenzeile fragt `linelength` etwas anderes als die Module `targets`,
`planning.waves` und `structure` — nicht
„deklariert diese Zeile etwas in einer Tabelle ab Spalte 0“, sondern „ist diese Zeile Teil einer
Tabelle und deshalb nicht umbrechbar“; die Lexik beantwortet sie als eigene, benannte Frage. Ihre
Antwort schließt die Spalte-0-Antwort dieser drei Module ein und erweitert sie um die Einrückung;
diese Module lesen eine eingerückte Zeile weiter nicht als Tabellenzeile. Daraus folgen
Grenzen, die diese Anforderung zusagt, statt sie zu verschweigen:

- **Jede Zaun-Zeile schaltet um.** Eine Zeile, die nach beliebiger Einrückung aus Space und Tab
  mit ```` ``` ```` oder `~~~` beginnt, öffnet oder schließt einen Block — ohne Abgleich von
  Zeichen und Länge. Ein ````` ```` `````-Block mit einer inneren ```` ``` ````-Zeile und ein
  ```` ``` ````-Block mit einer `~~~`-Zeile schließen deshalb früh, und die Zeilen dahinter werden
  gemessen. Eine Backtick-Zaun-Zeile, deren Rest hinter der Backtick-Folge einen Backtick
  enthält, schaltet nicht um.
- **Kein Zaun, kein Fenced-Code.** Ein eingerückter Code-Block (vier Leerzeichen, ohne Zaun)
  und ein Zaun hinter dem Zitat-Zeichen `>` sind kein Fenced-Code; ihre Zeilen werden
  gemessen.
- **Ein nie geschlossener Zaun nimmt den Rest der Datei aus.** Jede überlange Zeile dahinter
  fällt still aus der Prüfung. Diesen offenen Zaun meldet
  [`DC-FA-SPAN-001`](#dc-fa-span-001--markdown-span-artefakte-modul-spans-opt-in) (Modul
  `spans`, Grund `fence-unclosed`), wenn es aktiv ist; `linelength` meldet ihn nicht ein zweites
  Mal.
- **Tabellenzeile heißt: die rohe Zeile beginnt mit `|`, davor stehen null bis drei Leerzeichen
  (U+0020) und sonst nichts.** Eine Trennzeile wird nicht verlangt — eine Prosa-Zeile, die nach
  null bis drei Leerzeichen mit `|` beginnt, ohne dass eine Tabelle dasteht, ist ausgenommen. Vier
  und mehr Leerzeichen, ein Tab oder ein geschütztes Leerzeichen (U+00A0) vor `|`, eine Zeile in
  einem Zitat (`> |`) und eine Tabellenzeile ohne führende Pipe (`a | b`) sind keine
  Tabellenzeilen und werden gemessen. Daraus folgt für Tabellen in Listenpunkten: Eine Tabelle
  auf der Zeile der Listenmarke (`- | a | b |`) beginnt nicht mit Leerzeichen und `|` und wird
  gemessen; eine Tabelle unter einer Marke von vier Spalten (`10. `) oder in einer verschachtelten
  Liste steht mit vier und mehr Leerzeichen davor und wird gemessen. Die Schalter sind
  unabhängig: mit (a) aus und (b) an ist eine `|`-Zeile **im** Zaun — auch eine eingerückte —
  keine Tabellenzeile und wird gemessen.

Die Ausnahme (c) prüft das Wort, nicht den Rest der Zeile, und auch diese Grenze sagt die
Anforderung zu: eine Zeile mit einem Wort über der Grenze ist **ganz** ausgenommen, auch wenn
davor oder dahinter umbrechbarer Text steht, der auf eine eigene Zeile passte. (c) liest keine
Markdown-Form. Ein Wort von höchstens `max-chars` Zeichen, das das **erste** Wort hinter einem
Listen- oder Zitat-Marker (`- `, `1. `, `> `) ist und erst mit dem Marker und der Einrückung davor
über die Grenze ragt, macht die Zeile zu einem Befund, den kein Umbruch behebt: Das erste Wort
bleibt hinter seinem Marker, oder es rückt, wo CommonMark das erlaubt, mit einem Marker oder einer
Einrückung derselben Breite auf die nächste Zeile. Ein Rand: Stehen zwischen Listen-Marker und
Wort mehrere Leerzeichen (`-   wort`), ist die Einrückung auf der nächsten Zeile schmaler, und ein
solcher Umbruch kürzt die Zeile um die überzähligen — so viel wie ihr Streichen, also eine
Reparatur der Form. Wie das erste Wort hinter dem Marker verhält sich jedes Wort einer
ATX-Überschrift (`#` bis `######`), die sich nicht umbrechen lässt, und jedes Wort eines
eingerückten Code-Blocks, dessen Zeilen alle ihre Einrückung tragen. Ein späteres Wort eines
Listenpunkts oder Zitats lässt sich dagegen umbrechen: Eine Fortsetzungszeile braucht nach
CommonMark weder Marker noch Einrückung. Die Reparatur der Befunde, die kein Umbruch behebt, ist
Kürzen des Worts oder der Form. Die Bezugsmenge zählt die über (c) ausgenommenen Zeilen.

**Kein Zeilen-Marker.** `linelength` honoriert `d-check:ignore` nicht. Eine überlange Zeile ist
deterministisch und behebbar; die Ventile sind (a) bis (c), `scope` und `exempt-paths`. Ein
Marker-Kommentar, den ein anderes Modul auf einer Zeile verlangt, verlängert diese Zeile und
zählt mit. Für (c) ist er Text wie jeder andere: Trägt er ein Wort, das länger als `max-chars`
ist, nimmt (c) die Zeile über dieses Wort aus. Das geschieht, sobald die Grenze kleiner ist als ein
Wort des Kommentars — `d-check:ignore` hat 14 Zeichen, `d-check:status-provenance` 25, ein Pfad in
`d-check:cite` oft mehr; zulässig ist `max-chars` ab 1. Ist die Grenze mindestens so groß wie jedes
Wort des Kommentars, nimmt (c) die Zeile nur aus, wenn ein anderes Wort auf ihr länger als die
Grenze ist.

**Befund und Reihenfolge.** Je überlanger Zeile ein Befund `line-chars-exceeded` mit Datei und
Zeile; die Meldung nennt gemessene Länge und Grenze. Die Reihenfolge ist Pfad, dann Zeile
([`DC-QA-02`](#dc-qa-02--determinismus)). Eine ATX-Überschrift lässt sich nicht umbrechen; ihre
Reparatur ist Kürzen, und Kürzen ändert ihren Anker — die gebrochenen Verweise darauf melden
[`DC-FA-LINK-001`](#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links) und
[`DC-FA-ANCH-001`](#dc-fa-anch-001--heading-anker-validierung-modul-anchors).

**Der Lauf trägt seine Bezugsmenge:** eine Zeile `linelength: <D> Datei(en), <Z> Zeile(n)
geprüft, <U> davon mit einem Wort über der Grenze ausgenommen` (im Default-Modus auf stderr, unter
`--json`/`--yaml` in `summary.notes`). Zeilen zählen wie bei
[`DC-FA-FILE-001`](#dc-fa-file-001--zeilen--und-byte-obergrenzen-einer-ganzen-datei-modul-file-opt-in)
(Zeilenumbrüche plus eine unvollständige Schlusszeile). **Geprüft** ist, was nach `scope`,
`exempt-paths`, (a) und (b) bleibt; `U` sind die Zeilen daraus, die (c) ausnimmt. Die Zeile sagt,
was gemessen wurde — ein grünes Ergebnis über wenigen Zeilen behauptet nicht mehr als diese.

**Eine leere Menge ist kein Fehler.** Trifft die Eingabemenge keine Markdown-Datei, meldet das
Modul nichts, und die Bezugsmenge nennt `0 Datei(en)`; eine gänzlich leere Scan-Wurzel bleibt der
Umgebungsfehler aus [`DC-FA-DIST-001`](#dc-fa-dist-001--docker-image) (Exit 2). Eine explizit leere
`linelength.scope.roots` prüft nichts, wie
[`DC-FA-CONF-002`](#dc-fa-conf-002--modul-lokaler-scan-scope) es jedem scannenden Modul zusagt.

**Ein Eingabefehler ist Exit 2 und kein Befund:** ein aktives Modul ohne `max-chars`; ein
`max-chars`, das keine ganze Zahl oder kleiner als 1 ist; ein Ausnahme-Schalter, der kein
Wahrheitswert ist; ein unbekannter Schlüssel im Block; ein leeres oder ungültiges Glob in
`exempt-paths`; ein `scope` außerhalb der Regeln von
[`DC-FA-CONF-002`](#dc-fa-conf-002--modul-lokaler-scan-scope). Die Konfiguration wird vollständig
validiert ([`DC-FA-CONF-001`](#dc-fa-conf-001--konfigurationsdatei)): ein ungültiger Block ist
Exit 2 auch ohne aktives Modul; ein gültiger Block bleibt ohne aktives Modul wirkungslos. Eine
Datei der Eingabemenge, die nicht gelesen werden kann, beendet den Lauf mit Exit 2, wie bei
jedem Modul, das die Scan-Menge liest.

**Akzeptanzkriterien** (wo nicht anders genannt, trägt eine überlange Zeile kein Wort über der
Grenze, sodass (c) sie nicht ausnimmt):

- **Happy Path:** Given `max-chars: 80` und eine Markdown-Datei, deren längste Zeile 80 Zeichen trägt, when `d-check --enable linelength` läuft, then Exit 0 und keine Befunde.
- **Boundary (Grenzwert):** Given dieselbe Grenze, `exempt-unbreakable: false` und eine Zeile mit 81 Zeichen, when der Lauf erfolgt, then ein Befund `line-chars-exceeded` an ihrer Zeile, die Meldung nennt 81 und 80; Exit 1 — 80 bleibt grün, 81 rot.
- **Boundary (Zähleinheit):** Given eine Zeile aus Umlauten und Emoji mit genau `max-chars` Codepunkten, aber mehr Bytes, when der Lauf erfolgt, then kein Befund; Given eine Zeile mit `\r\n`-Ende und `max-chars` Zeichen davor, then kein Befund; Given eine letzte Zeile mit `max-chars` Zeichen und einem `\r`, aber ohne `\n`, then kein Befund; Given eine Zeile mit Tabs, then zählt jeder Tab als ein Zeichen; Given eine ungültige UTF-8-Folge, then zählt jedes ihrer Bytes als ein Zeichen.
- **Ausnahme (a), an und aus:** Given eine überlange Zeile in einem Backtick-Block, eine in einem Tilde-Block und eine überlange Zaun-Zeile, when der Lauf im Default erfolgt, then keine Befunde; with `exempt-code-blocks: false`, then je ein Befund.
- **Ausnahme (a), Grenzen:** Given eine `~~~`-Zeile in einem Backtick-Block, then werden die Zeilen danach bis zur nächsten Zaun-Zeile gemessen; Given einen eingerückten Code-Block ohne Zaun, then werden seine Zeilen gemessen; Given einen Zaun, der bis zum Dateiende nicht schließt, then wird keine Zeile dahinter gemessen.
- **Ausnahme (b), an und aus:** Given eine überlange `|`-Zeile ohne Trennzeile, when der Lauf im Default erfolgt, then kein Befund; with `exempt-tables: false`, then ein Befund.
- **Ausnahme (b), eingerückt, an und aus:** Given je eine überlange `|`-Zeile mit einem, zwei und drei Leerzeichen davor, when der Lauf im Default erfolgt, then kein Befund; with `exempt-tables: false`, then je ein Befund.
- **Ausnahme (b), Grenzen:** Given je eine überlange `|`-Zeile mit vier Leerzeichen davor, mit einem Tab davor und mit einem geschützten Leerzeichen (U+00A0) davor, eine `> |`-Zeile und eine Zeile `a | b` ohne führende Pipe, when der Lauf im Default erfolgt, then je ein Befund — „Leerzeichen“ ist hier U+0020 und kein anderes Zeichen, anders als der Leerraum der Wortgrenze in Ausnahme (c), zu dem auch der Tab gehört; Given `exempt-code-blocks: false` und `exempt-tables: true` und eine überlange `|`-Zeile in einem Zaun, then ein Befund.
- **Ausnahme (b), eingerückt im Zaun:** Given `exempt-code-blocks: false`, `exempt-tables: true` und eine überlange `|`-Zeile mit drei Leerzeichen davor in einem Zaun, when der Lauf erfolgt, then ein Befund.
- **Ausnahme (b), Bezugsmenge:** Given eine Datei, deren eine Zeile mit drei Leerzeichen vor `|` beginnt, when der Lauf im Default erfolgt, then zählt die Bezugsmengen-Zeile diese Zeile nicht zu den geprüften Zeilen; with `exempt-tables: false`, then zählt sie.
- **Ausnahme (b), andere Module unverändert:** Given eine Zeile mit ein bis drei Leerzeichen vor `|`, when die Module `targets`, `planning.waves` und `structure` laufen, then liest keines von ihnen sie als Tabellenzeile.
- **Ausnahme (b), Rest unverändert:** Given Dateien ohne eine Zeile mit ein bis drei Leerzeichen vor `|`, when der Lauf im Default erfolgt, then nimmt (b) genau die Zeilen aus, die mit `|` beginnen (außerhalb von Fenced-Code, wie bisher).
- **Ausnahme (c), an und aus:** Given eine überlange Zeile mit einem Wort, etwa einer URL, das länger als `max-chars` ist, when der Lauf im Default erfolgt, then kein Befund; with `exempt-unbreakable: false`, then ein Befund.
- **Ausnahme (c), Ränder:** Given eine überlange Zeile, deren längstes Wort genau `max-chars` Zeichen hat, then ein Befund; mit `max-chars + 1` Zeichen, then kein Befund. Given eine überlange Prosa-Zeile, deren kurzes letztes Wort über die Grenze ragt, then ein Befund. Given umbrechbaren Text vor einem Wort mit mehr als `max-chars` Zeichen, then kein Befund. Given zwei Wörter von je höchstens `max-chars` Zeichen, die nur ein Tab trennt, then ein Befund; Given dieselben Wörter, getrennt durch ein geschütztes Leerzeichen (U+00A0), sodass sie ein Wort mit mehr als `max-chars` Zeichen bilden, then kein Befund. Given ein Wort mit höchstens `max-chars` Zeichen, das nur mit seiner Einrückung über die Grenze reicht, then ein Befund. Given `max-chars: 120` und eine Zeile aus `- ` und einem Wort mit 119 Zeichen, then ein Befund; Given dasselbe mit `> `, then ein Befund. Given `max-chars: 120` und eine Zeile aus `- foo ` und einem Wort mit 119 Zeichen, then ein Befund — vor dem Wort umbrechbar, die Fortsetzungszeile trägt 119 Zeichen. Given `max-chars: 120` und eine Zeile aus `-   ` (drei Leerzeichen) und einem Wort mit 117 Zeichen, then ein Befund.
- **Überschrift:** Given eine überlange ATX-Überschrift ohne Wort über der Grenze, when der Lauf erfolgt, then ein Befund.
- **Kein Zeilen-Marker:** Given eine Grenze von mindestens 14 und eine Zeile über der Grenze, die `<!-- d-check:ignore -->` trägt, when der Lauf erfolgt, then ein Befund; Given `max-chars: 10` und eine überlange Zeile mit `<!-- d-check:ignore -->` und sonst nur kurzen Wörtern, then kein Befund (das Marker-Wort ist länger als die Grenze).
- **Eingabemenge:** Given eine Datei unter `linelength.exempt-paths`, eine Datei außerhalb von `linelength.scope` und eine Nicht-Markdown-Datei in `scan.roots`, jede mit überlanger Zeile, when der Lauf erfolgt, then kein Befund aus diesen Dateien.
- **Leere Menge:** Given ein Repo mit Inhalt, aber ohne Markdown-Datei in der Eingabemenge, when der Lauf erfolgt, then Exit 0, kein Befund, und die Bezugsmenge nennt `0 Datei(en)`; Given eine explizit leere `linelength.scope.roots`, then prüft das Modul nichts, kein Fehler.
- **Bezugsmenge:** Given eine Datei mit fünf Zeilen, davon eine Tabellenzeile und eine über (c) ausgenommene Zeile, when der Lauf einmal mit und einmal ohne abschließendes `\n` erfolgt, then trägt stderr (Default) bzw. `summary.notes` (`--json`/`--yaml`) beide Male `linelength: 1 Datei(en), 4 Zeile(n) geprüft, 1 davon mit einem Wort über der Grenze ausgenommen`; Given eine leere Markdown-Datei als einzige Datei, then kein Befund und `linelength: 1 Datei(en), 0 Zeile(n) geprüft, 0 davon mit einem Wort über der Grenze ausgenommen` — dieselbe Zeilenzahl 0 wie bei `file`.
- **Negative (Eingabefehler):** Given ein aktives Modul ohne `max-chars`, ein `max-chars: 0`, ein `max-chars: "80"`, ein `exempt-tables: "nein"`, einen unbekannten Schlüssel unter `linelength`, ein leeres Glob in `exempt-paths` oder einen `scope` ohne `roots`, when der Lauf erfolgt, then jeweils Exit 2 mit Klartext und kein Befund.
- **Reihenfolge und Determinismus:** Given zwei Dateien mit mehreren Befunden, when der Lauf zweimal erfolgt, then byte-identische Ausgabe in stdout, stderr und Exit-Code, Befunde nach Pfad, dann Zeile.
- **Default byte-identisch:** Given **keinen** `linelength`-Block und kein `--enable linelength`, when `d-check` läuft, then Ausgabe und Exit-Code sind byte-identisch zu einem Lauf ohne dieses Modul.

**Out-of-Scope:** (1) **Andere Dateiarten** als die Markdown-Dateien der Scan-Menge — auch
nicht über einen Glob-Schalter dieses Moduls oder über
[`DC-FA-FILE-001`](#dc-fa-file-001--zeilen--und-byte-obergrenzen-einer-ganzen-datei-modul-file-opt-in);
das wäre eine eigene Anforderung. (2) **Anzeigebreite** statt Codepunkten (breite ostasiatische
Zeichen, Emoji als zwei Spalten) — sie hängt an einer Tabelle, die sich mit der Unicode-Version
ändert. (3) **Ein Zeilen-Marker** zum Ausnehmen einzelner Zeilen. (4) **Eine eigene, strengere
Lesart** von Fenced-Code (längengleiches Schließen) oder Tabellen (Trennzeile verlangt, Zeile ohne
führende Pipe) und eine Erkennung von Links und URLs für (c) — sie gäben eine zweite Antwort neben
der geteilten. Ebenso **eine Erkennung des Listenkontexts** für die Einrückung vor `|` (mehr als
drei Leerzeichen unter `10. ` oder in einer verschachtelten Liste): die geteilte Lexik kennt keinen,
und eine Anforderung dafür wäre ein eigener Vorgang. Die Antwort auf die eigene Frage der
Tabellenzeile (oben) ist keine zweite Antwort, sie kommt aus der geteilten Lexik. (5) **Schreibende Wege** — Umbrechen oder Kürzen:
[`DC-QA-03`](#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit) schließt sie aus.
(6) **Front-Matter als eigene Form.** (7) **Verschiedene Grenzen** je Datei, Verzeichnis oder
Zeilenart in einem Lauf. (8) **Eine Grenze für die Markdown-Dateien dieses Repos** — diese
Anforderung legt die Fähigkeit fest, nicht ihre Nutzung. (9) **Weitere Lint-, Stil- oder
Rechtschreib-Regeln** — der Ausschluss in [§5](#5-globale-out-of-scope-punkte) gilt für sie weiter.

---

## 4. Nichtfunktionale Anforderungen

### DC-QA-01 — Performance

- **Anforderung:** Ein vollständiger Lauf der Default-Module über ein Repository mit 1.000 Markdown-Dateien (insgesamt ≤ 20 MB) terminiert in < 5 s auf Standard-Entwickler-Hardware (2 vCPU); das Modul `external` ist von dieser Schranke ausgenommen.
- **Messmethode:** Benchmark-Lauf gegen ein generiertes Fixture-Repo, Definition in `spec/specification.md`.

### DC-QA-02 — Determinismus

- **Anforderung:** Identische Eingabe (Repo-Stand + Konfiguration + Optionen) liefert byte-identische Ausgabe; Befunde sind stabil sortiert (Pfad, dann Zeilennummer).
- **Messmethode:** Test führt denselben Lauf 10× aus und vergleicht Hashes der Ausgabe.

### DC-QA-03 — Seiteneffektfreiheit und Netzwerk-Sparsamkeit

- **Anforderung:** Das Tool schreibt nie in das geprüfte Repository und öffnet außer in den explizit aktivierten Modulen `external` und `sources` keine Netzwerkverbindungen.
- **Messmethode:** Integrationstest mit read-only-Mount und netzwerkloser Umgebung (`docker run --network none`), alle Module außer `external`, `sources` und `vcs` aktiv (alle drei brauchen eine explizite Eingabe jenseits des gescannten Markdown-Baums — `external` und `sources` das Netz, `vcs` eine git-Range — und sind nie Teil des netzlosen Default-Laufs; `sources` fetcht nur die explizit gepinnten Quellen, nie den Markdown-Baum; `vcs` liest `.git` zwar read-only/netzlos, fail-closed ohne Range).

### DC-QA-04 — Migrationsabdeckung der Alt-Tools

- **Anforderung:** Jedes der dreizehn Quell-Tool-Vorkommen ist durch `d-check` mit passender Konfiguration ersetzbar: Auf dem jeweiligen Repo-Stand meldet `d-check` mindestens dieselben echten Befunde wie das Alt-Tool und erzeugt keine False-Positives, die eine bislang grüne CI brechen.
- **Messmethode:** Pilot-Migration in mindestens drei Repos — je ein Vertreter der Shell-Familie (`verify-doc-refs.sh`), der Python-Familie (`check_refs.py`, inkl. u-boot-Vollausbau) und der JS-Familie (`docs-check.js`) — mit Vergleichslauf Alt-Tool vs. `d-check`.

## 5. Globale Out-of-Scope-Punkte

- Architektur-/Boundary-Checks (C++-Include-Regeln, Go-Package-Graph, Rust-Crate-Grenzen) — bleiben repo-lokale, sprachspezifische Tools.
- Build-Reproduzierbarkeits-Prüfung (Funktionalität von `repro-check.sh`).
- Mathematik-/Formel-Validierung (MathJax-Rendering-Checks aus `euler-fourier-hilbert`) — Kandidat für eine spätere Version, nicht Teil von 0.x.
- Automatisches Reparieren kaputter Referenzen (Auto-Fix) — das Tool berichtet nur.
- Prüfung von Nicht-Markdown-Formaten (reStructuredText, AsciiDoc, HTML, Jupyter-Notebooks) als eigenständige Dateien. Inline-HTML-Anker *innerhalb* von Markdown sind hiervon ausgenommen und werden geprüft ([`DC-FA-ANCH-001`](#dc-fa-anch-001--heading-anker-validierung-modul-anchors)).
- Rechtschreib-, Stil- oder Markdown-Lint-Prüfungen (dafür existieren etablierte Tools). **Ausgenommen** ist die Zeilenlänge in Markdown-Dateien ([`DC-FA-LLEN-001`](#dc-fa-llen-001--zeilenlänge-in-markdown-dateien-modul-linelength-opt-in)): Sie läuft hermetisch über dieselbe Scan-Menge wie die übrigen scannenden Module und mit derselben Markdown-Lexik wie die übrigen Module, die Markdown lesen, ohne ein zweites Werkzeug im Lauf. Die Ausnahme ist kein Präzedenzfall — jede weitere Prüfung dieser Art bleibt ausgeschlossen, bis eine eigene Anforderung sie aufnimmt.

## 6. Glossar

| Begriff | Bedeutung im Lastenheft |
|---|---|
| Befund | Eine einzelne festgestellte Regelverletzung mit Datei, Zeile, Ziel und Grund. |
| Regelmodul | Benannte, einzeln aktivierbare Prüf-Einheit (`links`, `anchors`, `ids`, `matrix`, `external`, `codepaths`, `spans`, `hostpaths`, `diagrams`, `versions`, `pins`, `immutable`, `vcs`, `commits`, `planning`, `tracked`, `targets`, `citations`, `sources`, `structure`, `workflows`, `reviews`, `mentions`, `file`, `metrics`, `pinsync`, `linelength`). |
| Scan-Wurzel | Verzeichnis, unterhalb dessen Markdown-Dateien gesucht werden; zugleich Bezugspunkt der Pfadauflösung. |
| Anker | Fragment-Teil eines Links (`#…`), das auf ein Heading der Zieldatei zeigt (GitHub-Slug-Verfahren). |
| Repo-Escape | Linkziel, dessen aufgelöster Pfad außerhalb der Repository-Wurzel liegt. |
| Kennung | Textuelle ID nach deklariertem Muster (z. B. `ADR-0042`), für die Linkpflicht gelten kann. | <!-- d-check:ignore (Beispiel-ID, fiktiv) -->
| Dokumentklasse | Knoten der Referenzmatrix. **Regelfall:** eine über Pfad-Muster definierte Gruppe von Dokumenten (z. B. Contract-Spec, ADR, Slice). **Token-Ziel:** eine Klasse darf allein ein `token`-Muster tragen, ohne Pfade ([`DC-FA-MTX-003`](#dc-fa-mtx-003--token-basierte-referenz-richtung-mit-provenance-marker-modul-matrix)); sie hat dann keine Mitglieder, und ihr Gegenstand ist eine Zeichenkette statt eines Dokuments — eine Regel, die sie als **Quelle** nennt, kann deshalb nie feuern. |
| Referenzmatrix | Deklaration, welche Dokumentklasse auf welche verweisen darf, inkl. Status-Bedingungen. |
| Aktives ADR | ADR, dessen Status-Feld keinen verbotenen Wert (`superseded`, `deprecated`) trägt. |
| Quell-Tools | Die dreizehn konsolidierten Alt-Tool-Vorkommen in den Schwester-Repositories des Entwicklungs-Workspace: zwölf aus drei Familien (Shell: `verify-doc-refs.sh`, Python: `check_refs.py`, JavaScript: `docs-check.js`) plus eine eigenständige Python-Linie (`check_markdown_links.py`, Inventur-Nachtrag 2026-06-12). |

## 7. Historie

| Version | Datum | Änderung | Verweis |
|---|---|---|---|
| 0.116.2 | 2026-11-30 | Nachzug nach Review an [`DC-FA-CLI-001`](#dc-fa-cli-001--aufruf-und-scan-wurzel) (0.116.1), präzisiert — keine Verhaltensänderung: das Kriterium „Version (Kombination)“ nennt, dass `-h`/`--help` vorgeht. Anlass: Review | — |
| 0.116.1 | 2026-11-30 | Nachzug nach Review an [`DC-FA-CLI-001`](#dc-fa-cli-001--aufruf-und-scan-wurzel) (0.116.0), präzisiert — keine Verhaltensänderung: das Kriterium „Version (Kombination)“ nennt die Fehler, die mit `--version` Exit-Code 2 bleiben, statt „ein Nutzungsfehler“. Anlass: Review | — |
| 0.116.0 | 2026-11-30 | [`DC-FA-CLI-001`](#dc-fa-cli-001--aufruf-und-scan-wurzel): neue Option `--version` — eine Zeile `d-check <version>` auf stdout, Exit-Code 0, ohne das geprüfte Repository zu lesen; ein Satz, zwei Akzeptanzkriterien und der Out-of-Scope-Zusatz. Keine neue Anforderung, kein Grund-Code | — |
| 0.115.2 | 2026-11-26 | Redaktionell: der Pfad der Messmethode zu [`DC-QA-01`](#dc-qa-01--performance) folgt der Umbenennung der Spezifikation (`spec/specification.md`); keine inhaltliche Änderung, kein `DC-*` ändert sich | — |
| 0.115.1 | 2026-11-24 | Nachzug nach Review an [`DC-FA-LLEN-001`](#dc-fa-llen-001--zeilenlänge-in-markdown-dateien-modul-linelength-opt-in) (0.115.0), präzisiert — keine Verhaltensänderung: der Satz, die übrigen Module lasen eine eingerückte Zeile weiter nicht als Tabellenzeile, gilt nur für `targets`, `planning.waves` und `structure`; der Leser der Requirements Traceability Matrix und der Leser des Beobachtungs-Registers in `planning` trimmen die Zeile und lesen eine eingerückte Tabellenzeile. Der Absatz zur geteilten Lexik nennt die drei Module, wie das Kriterium „Ausnahme (b), andere Module unverändert“ sie nennt. Anlass: Review | — |
| 0.115.0 | 2026-11-24 | [`DC-FA-LLEN-001`](#dc-fa-llen-001--zeilenlänge-in-markdown-dateien-modul-linelength-opt-in) (`linelength.exempt-tables`): die Ausnahme (b) nimmt auch eine `\|`-Zeile aus, vor deren erstem `\|` null bis drei Leerzeichen (U+0020) und sonst nichts stehen — eine Verhaltensänderung. Vier und mehr Leerzeichen, ein Tab, ein geschütztes Leerzeichen (U+00A0), `> \|` und eine eingerückte `\|`-Zeile im Zaun bei `exempt-code-blocks: false` bleiben Befund; der Punkt „Tabellenzeile heißt …“ nennt die Grenzen mit ihrer Bedingung (Prosa-Zeile mit `\|` ohne Tabelle ausgenommen, `- \| a \| b \|` gemessen, Tabelle unter `10. ` oder in einer verschachtelten Liste gemessen). Die Zusage „dieselbe Antwort … keine zweite“ und der Out-of-Scope-Satz (4) sind umgeschrieben: die Antwort auf die Tabellenzeile kommt weiter aus der geteilten Lexik, auf eine eigene, benannte Frage; die übrigen Module lesen eine eingerückte Zeile weiter nicht als Tabellenzeile. Das Kriterium „Ausnahme (b), Grenzen“ ist ersetzt, fünf Kriterien kommen hinzu. Gegen §5 gehalten: kein globaler Ausschluss getroffen — die Zeilenlänge läuft weiter mit der Markdown-Lexik der übrigen Module. Anlass: Feldmeldung eines Adopters (GitHub-Issue 20). Begründung in begleitender ADR | — |
| 0.114.3 | 2026-11-24 | Nachzug nach Review an [`DC-FA-VCS-001`](#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in) (`vcs.follow-renames`), präzisiert — die Teilnahme-Regel von 0.114.2 bleibt, ihr Satz lässt sich aber nicht mehr als Ausschluss der Rotation lesen. Er sagt, dass eine Umbenennung, deren Ende in BASE lag oder auch Ende einer zweiten Quelle ist, keinen ihrer Pfade **über sich** teilnehmen lässt, und dass ein Pfad aus BASE, der Ende einer solchen und Quelle einer teilnehmenden Umbenennung ist, als deren Quelle teilnimmt (Rotation). Eine Grenze benennt die drei Fälle, die etwas durchlassen, das man als Drift erwarten könnte — freigemachter Name, zwei Quellen auf ein Ende, Rotation. Zwei Kriterien kommen hinzu (zwei Quellen auf ein Ende, Rotation). Anlass: Review | — |
| 0.114.2 | 2026-11-23 | Nachzug nach Review an [`DC-FA-VCS-001`](#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in) (`vcs.follow-renames`): eine Umbenennung nimmt nur teil, wenn ihr Ende in HEAD existiert, in BASE nicht und Ende keiner zweiten Quelle ist — ein Tausch zweier Namen und ein Name, den die Range freimacht und neu belegt, nehmen nicht teil. Mit beiden Schlüsseln wird ein teilnehmendes Ziel wie mit `vcs.follow-renames` allein gleichgesetzt und jedes andere wie mit `vcs.ignore-link-targets` allein normiert; die beiden Formen gleichen sich nie, ein Befund von `vcs.ignore-link-targets` allein entfällt nur, wo beide Ziele teilnehmen und dasselbe Ende haben, und die Bedingung „die Umbenennung wechselt den Dateinamen“ entfällt. Eine Linie, auf der der Pfad nicht liegt oder in jedem Schritt bestehen bleibt, ist unberührt; Löschen und Neuanlegen im selben Schritt ist eine Inhaltsänderung an Ort und Stelle, die Neubelegung und die Merge-Grenze verlangen ein Löschen in einem Commit und ein Neuanlegen in einem späteren. Gelesen werden auch die Bäume der Eltern-Commits vor BASE; der fail-closed-Fall nennt jedes Objekt, das allein der Schlüssel liest. Vier Kriterien kommen hinzu, fünf sind angeglichen. Anlass: Review | — |
| 0.114.1 | 2026-11-23 | Nachzug nach Review an [`DC-FA-VCS-001`](#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in) (`vcs.follow-renames`): ein Schritt ist ein Commit mit genau einem Eltern-Commit. Quelle einer Umbenennung ist nur ein Pfad aus BASE, ein Zwischenpfad einer Kette ist weder Quelle noch Ende; eine Kette, deren Pfad ohne Umbenennung verschwindet, endet ohne Ende, auch bei späterer Neuanlage und auf einer Merge-Seite, die ihn nicht umbenennt — neben einem Ende ist das Mehrdeutigkeit. Die Kriterien, die `core-drift-vcs` zusagen, gelten ohne `vcs.ignore-link-targets`, ein Kriterium bindet sie für beide Schlüssel; der Satz „ohne den Schlüssel kein Befund, mit ihm keiner“ steht unter seinem Given und nennt den fail-closed-Fall. Die Grenze mit beiden Schlüsseln gilt nur bei wechselndem Dateinamen; neue Grenzen zur Neubelegung und zum Merge (Überschreiben an Ort und Stelle folgt, Löschen und Neuanlegen auf einer Seite ist Mehrdeutigkeit). Vier Kriterien kommen hinzu. Anlass: Review | — |
| 0.114.0 | 2026-11-23 | [`DC-FA-VCS-001`](#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in): neuer opt-in-Schlüssel `vcs.follow-renames` — `vcs` liest die Umbenennungen der Range aus der git-Historie (Inhalts-Gleichheit je Nicht-Merge-Commit gegen seinen Eltern-Commit, mit `--staged` HEAD → Index; Kette entlang der Abstammung; Mehrdeutigkeit, fehlendes Ende und eine Basis, die kein Vorfahr ist, ergeben keine Umbenennung) und setzt ein aufgelöstes Datei-Ziel auf beiden Fassungen gleich auf das Ende: ein Link-Nachzug auf den neuen Namen ist keine Drift. Unabhängig von `vcs.ignore-link-targets`, mit ihm erst gleichgesetzt, dann normiert; ein unlesbarer Commit oder Baum der Range ist Exit 2; kein neuer Grund-Code; ohne den Schlüssel byte-identisch. Die Grenzen stehen in der Anforderung (die immutable Datei selbst, umbenennen und ändern in einem Commit, Tausch, gleiche Inhalte, `--staged`, fremde Basis, Merge). Das Kriterium „Boundary (Pfad-Nachzug)“ gilt nur noch ohne den Schlüssel, die Sätze zum anderen Namen und zu „dieselbe Datei“ sind darauf eingeschränkt, fünfzehn Kriterien kommen hinzu; der Out-of-Scope-Satz trennt die Umbenennung der immutablen Datei von der Ähnlichkeits-Erkennung. Gegen §5 gehalten: kein globaler Ausschluss getroffen — von Dateien außerhalb des Markdown-Baums liest die Erkennung nur die Kennung des Inhalts. Anlass: Feldmeldung eines Adopters (GitHub-Issue 18). Begründung in begleitender ADR | — |
| 0.113.2 | 2026-11-23 | Registrierung des Moduls `linelength` (Nachzug zu 0.112.0, keine Verhaltensänderung der Anforderung): der Modulsatz in [`DC-FA-CLI-002`](#dc-fa-cli-002--regelmodul-auswahl) und das Glossar nennen `linelength`, sobald es registriert ist | — |
| 0.113.1 | 2026-11-23 | §5, Ausnahme für [`DC-FA-LLEN-001`](#dc-fa-llen-001--zeilenlänge-in-markdown-dateien-modul-linelength-opt-in) präzisiert, keine Verhaltensänderung: dieselbe Scan-Menge wie die übrigen scannenden Module, dieselbe Markdown-Lexik wie die übrigen Module, die Markdown lesen — die Tabellenzeilen-Antwort nutzen heute nur nicht scannende Module | — |
| 0.113.0 | 2026-11-23 | Entscheidung des Auftraggebers: §5 nimmt die Zeilenlänge in Markdown-Dateien ([`DC-FA-LLEN-001`](#dc-fa-llen-001--zeilenlänge-in-markdown-dateien-modul-linelength-opt-in)) vom globalen Ausschluss der Rechtschreib-, Stil- und Markdown-Lint-Prüfungen aus — sie läuft hermetisch über dieselbe Scan-Menge und Lexik, ohne zweites Werkzeug; die Ausnahme ist kein Präzedenzfall. Ihr Out-of-Scope nennt als (9) weitere Lint-, Stil- oder Rechtschreib-Regeln | — |
| 0.112.4 | 2026-11-23 | [`DC-FA-LLEN-001`](#dc-fa-llen-001--zeilenlänge-in-markdown-dateien-modul-linelength-opt-in) präzisiert, keine Verhaltensänderung: der Rand mehrerer Leerzeichen zwischen Listen-Marker und erstem Wort ist benannt — der Umbruch kürzt die Zeile um die überzähligen, so viel wie ihr Streichen; neues Teilkriterium dazu | — |
| 0.112.3 | 2026-11-23 | [`DC-FA-LLEN-001`](#dc-fa-llen-001--zeilenlänge-in-markdown-dateien-modul-linelength-opt-in) präzisiert, keine Verhaltensänderung: ein Präfix der Markdown-Form schiebt nur das **erste** Wort eines Listenpunkts oder Zitats unumbrechbar über die Grenze, dazu jedes Wort einer ATX-Überschrift und eines eingerückten Code-Blocks; ein späteres Wort lässt sich umbrechen, weil eine Fortsetzungszeile weder Marker noch Einrückung braucht. Neues Teilkriterium dazu | — |
| 0.112.2 | 2026-11-23 | [`DC-FA-LLEN-001`](#dc-fa-llen-001--zeilenlänge-in-markdown-dateien-modul-linelength-opt-in) präzisiert, keine Verhaltensänderung der Ausnahmen: nicht jede andere überlange Zeile bringt ein Umbruch unter die Grenze — ein Präfix der Markdown-Form (Einrückung, Listen-, Zitat-, Überschriften-Marker) kann ein kurzes Wort über die Grenze schieben, die Zeile bleibt ein Befund; ein Marker-Kommentar nimmt die Zeile über (c) aus, sobald eines seiner Wörter länger als `max-chars` ist. Eine leere Datei hat keine Zeile. Kriterien für Listen- und Zitat-Präfix, für die Marker-Zeile bei kleiner Grenze und für die leere Datei | — |
| 0.112.1 | 2026-11-23 | [`DC-FA-LLEN-001`](#dc-fa-llen-001--zeilenlänge-in-markdown-dateien-modul-linelength-opt-in) nach Neu-Bestätigung durch den Auftraggeber: die dritte Ausnahme (`exempt-unbreakable`) nimmt nur noch eine überlange Zeile aus, die ein Wort trägt, das allein länger als `max-chars` ist (Wort = längste Folge ohne Space und Tab) — eine Prosa-Zeile mit kurzem Überhang ist ein Befund, eine Zeile mit einem überlangen Wort bleibt ganz ausgenommen; die Grenze, die Marker-Zeile, die Bezugsmengen-Zeile (`<U> davon mit einem Wort über der Grenze ausgenommen`) und die Kriterien zu (c) entsprechend. Ein einzelnes `\r` am Zeilenende gehört nicht zur Zeile, auch am Ende einer letzten Zeile ohne `\n`; neues Teilkriterium dazu | — |
| 0.112.0 | 2026-11-22 | Neue Anforderung [`DC-FA-LLEN-001`](#dc-fa-llen-001--zeilenlänge-in-markdown-dateien-modul-linelength-opt-in) — **Zeilenlänge in Markdown-Dateien** (Modul `linelength`, opt-in) samt neuem Bereichskürzel `LLEN` in §3: ein scannendes Modul über die Markdown-Dateien der Scan-Menge (`scope`, `exempt-paths`) misst jede Zeile in Codepunkten der rohen Zeile gegen `max-chars`; drei je einzeln schaltbare Ausnahmen, im Default an — Fenced-Code samt Zäunen, Zeilen, die mit `\|` beginnen, Zeilen ohne Leerraum ab der Grenze —, mit der Antwort der geteilten Lexik und deren benannten Grenzen (Umschalten bei jeder Zaun-Zeile, offener Zaun bis Dateiende, keine Trennzeile verlangt). Kein Zeilen-Marker; eine leere Menge ist kein Fehler; die Bezugsmenge nennt geprüfte Dateien und Zeilen und die über die dritte Ausnahme ausgenommenen. Fehlendes oder ungültiges `max-chars` ist Exit 2. Andere Dateiarten sind ausgeschlossen. Die Modul-Aufzählung in [`DC-FA-CLI-002`](#dc-fa-cli-002--regelmodul-auswahl) und das Glossar nennen `linelength` erst, wenn das Modul registriert ist. Begründung in begleitender ADR | — |
| 0.111.1 | 2026-10-31 | Registrierung des Moduls `pinsync` (Nachzug zu 0.111.0, keine Verhaltensänderung der Anforderung): der Modulsatz in [`DC-FA-CLI-002`](#dc-fa-cli-002--regelmodul-auswahl) und das Glossar nennen `pinsync`, sobald es registriert ist | — |
| 0.111.0 | 2026-10-31 | Neue Anforderung [`DC-FA-PSYNC-001`](#dc-fa-psync-001--gleichheit-eines-wertes-an-mehreren-stellen-modul-pinsync-opt-in) — **Gleichheit eines Wertes an mehreren Stellen** (Modul `pinsync`, opt-in) samt neuem Bereichskürzel `PSYNC` in §3: pro benanntem Pin mindestens zwei Quellen (Datei und regulärer Ausdruck mit genau einer Fanggruppe), gelesen zeilenweise; Befund bei ungleichen Werten, bei keinem und bei mehr als einem Treffer. Ein Pin mit nur einer Quelle, ein Ausdruck ohne genau eine Fanggruppe, eine fehlende Quelle und ein Symlink als Quelle sind Eingabefehler (Exit 2). Kein Schalter `strip-prefix`, keine Aktualitätsprüfung, kein Netz. Die Quelldateien liegen außerhalb der Scan-Menge; die Grenze steht in der Anforderung. Die Modul-Aufzählung in [`DC-FA-CLI-002`](#dc-fa-cli-002--regelmodul-auswahl) und das Glossar nennen `pinsync` erst, wenn das Modul registriert ist. Begründung in begleitender ADR | GitHub-Issue 14 |
| 0.110.3 | 2026-10-30 | [`DC-FA-MET-001`](#dc-fa-met-001--kennzahl-eines-planungsdokuments-gegen-messung-aus-git-modul-metrics-opt-in): die Tabellenzählung ist umgesetzt; die Abweichungen der Leseweise vom Programm des Anlass-Repos sind vollständig benannt — ein Strich im Code-Span gehört zur Zelle (dort ein Fehler), Kopf und Datenzeilen beginnen an Spalte 0, Tabellen in Zitat, Liste oder HTML-Kommentar werden nicht gelesen | — |
| 0.110.2 | 2026-10-30 | [`DC-FA-MET-001`](#dc-fa-met-001--kennzahl-eines-planungsdokuments-gegen-messung-aus-git-modul-metrics-opt-in): die Zeilen-Summe ist am Fixture belegt (Randformen und Summe aus `git diff --numstat --no-renames`); die Zusage nennt jetzt ihre Grenzen — Diff-Heuristik der Bibliothek bei verschobenen Blöcken, `.gitattributes` und `core.bigFileThreshold` nicht ausgewertet, Submodul trägt 0 bei, Dateinamen mit Glob-Zeichen nicht angebbar, mehrdeutiger Kurz-Hash, flacher Klon ohne Basis ⇒ Exit 2 | — |
| 0.110.1 | 2026-10-30 | Registrierung des Moduls `metrics` (Nachzug zu 0.110.0, keine Verhaltensänderung der Anforderung): der Modulsatz in [`DC-FA-CLI-002`](#dc-fa-cli-002--regelmodul-auswahl) und das Glossar nennen `metrics`, sobald es registriert ist. Dieselbe Änderung schreibt die Leseweise des Plan-Verzeichnisses fest: ein Plan, der ein Symlink ist, ist ein Eingabefehler (Exit 2), `scan.ignore` und die Skip-Liste gelten dafür nicht | — |
| 0.110.0 | 2026-10-30 | Neue Anforderung [`DC-FA-MET-001`](#dc-fa-met-001--kennzahl-eines-planungsdokuments-gegen-messung-aus-git-modul-metrics-opt-in) — **Kennzahl eines Planungsdokuments gegen Messung aus git** (Modul `metrics`, opt-in) samt neuem Bereichskürzel `MET` in §3: pro Plan mit einem maschinenlesbaren Block hält d-check die Obergrenze gegen die konfigurierte Formel, die Zeilen-Summe aus `git diff --numstat` gegen die Obergrenze und einen Ausnahme-Eintrag auf einen nicht leeren Grund; die Tabelle des Plans liefert die Schätzung. **Anlass ist ein GitHub-Issue** eines Repos, das diese Prüfung mit einem eigenen Programm von rund 5300 Zeilen fährt. **Die Fachlogik (Block, Formel, Tabellenformat, Messregeln) stammt aus den anonymisierten Angaben des Issue-Autors, nicht aus einer Messung am Anlass-Repo** — es ist nicht lesbar; die Abnahme führt dessen Eigentümer mit dem veröffentlichten Image. Die Modul-Aufzählung in [`DC-FA-CLI-002`](#dc-fa-cli-002--regelmodul-auswahl) und das Glossar nennen `metrics` erst, wenn das Modul registriert ist. Begründung in begleitender ADR | GitHub-Issue 13 |
| 0.109.0 | 2026-10-30 | Change Request (Auftraggeber): [`DC-FA-CLI-010`](#dc-fa-cli-010--makefile-fragment-ausgeben) (`--print-mk`-Fragment) um ein **vierzehntes** Target erweitert — `doc-manual` exponiert `--manual` aus [`DC-FA-CLI-013`](#dc-fa-cli-013--handbuch-und-spezifikation-aus-dem-werkzeug-lesen) als Target (Begriff aus der Variablen `MANUAL`, Recipe-Echo unterdrückt, Abschnitte auf stdout, leerer Begriff ⇒ Exit 2 des Werkzeugs), ohne Modul-Wahl. Out-of-Scope: Begriffe mit `"`, `$` oder Backtick (Shell-Quoting von make). Happy Path, Boundary und Out-of-Scope nachgezogen. Anlass: Frage des Auftraggebers, ob `d-check.mk` ein `manual`-Target habe | — |
| 0.108.0 | 2026-10-29 | [`DC-FA-HOST-001`](#dc-fa-host-001--host-lokale-absolute-pfade-modul-hostpaths-opt-in): Neuer opt-in-Schlüssel `hostpaths.variables` (Liste von Shell-Variablen-Namen): `$NAME/…`, `${NAME}/…` und `"$NAME"/…` gelten dann als Home-Verweis, mit der Punkt-Segment-Regel der Tilde. `hostpaths.exempt-targets` akzeptiert `$`-Globs mit gelisteter Variable; ein `$`-Glob ohne sie ist Exit 2. Ohne den Schlüssel ist der Befundsatz byte-identisch. Der Out-of-Scope-Satz zu Variablen-Formen gilt nur noch außerhalb der Liste. Anlass: Feldmeldung eines Adopters | — |
| 0.107.0 | 2026-10-29 | [`DC-FA-CLI-009`](#dc-fa-cli-009--requirements-traceability-matrix): Ohne `trace.slices.file-pattern` erkennt die RTM auch Slices mit Namens-Kennung (`slice-<name>.md`, Kennung = Basisname ohne `.md`); Namens-Belege unter einem Segment `observations` sind im Default keine Slices. Das Kriterium *Default byte-identisch* gilt für den Ziffern-Fall `slice-NNN-titel.md`; neues Kriterium *Namens-Slice*. Anlass: Feldmeldung eines Adopters | —
| 0.106.0 | 2026-10-20 | [`DC-FA-REQ-001`](#dc-fa-req-001--anforderungsquellen-als-headings-oder-tabellen): `trace.requirements` darf eine nichtleere Liste von Quellen-Objekten sein — Vereinigung in Listenreihenfolge, doppelte Kennung über Einträge und leere Liste sind Konfigurationsfehler (Exit 2), der Nullmengen-Guard gilt je Eintrag; die Objekt-Form bleibt byte-identisch. Der Ausschluss „Mischen von Heading- und Tabellen-Definitionen / mehrere Quelldateien" entfällt, der Ausschluss einer Politik über Einträge hinweg tritt an seine Stelle. Anlass: CR eines Adopters | — |
| 0.105.1 | 2026-10-09 | Nachzug nach Verifikation an [`DC-FA-CLI-013`](#dc-fa-cli-013--handbuch-und-spezifikation-aus-dem-werkzeug-lesen): das Kriterium „Drift" vergleicht einen Abschnitt ohne Kopfzeile mit derselben Zeilenspanne der Quelle, bis auf die Leerzeilen am Ende — die Ausgabe trägt Kopfzeilen | — |
| 0.105.0 | 2026-10-09 | Neue Anforderung [`DC-FA-CLI-013`](#dc-fa-cli-013--handbuch-und-spezifikation-aus-dem-werkzeug-lesen): `--manual <begriff>` gibt die Abschnitte von Benutzerhandbuch und Spezifikation aus, deren Überschrift den Begriff nennt — netzlos, aus dem Werkzeug selbst, byte-gleich zu den Quelldateien des Build-Stands. Anlass: CR eines Adopters (Arbeit ohne Netz) | — |
| 0.104.0 | 2026-10-09 | [`DC-FA-RVW-001`](#dc-fa-rvw-001--review-report-deckung-modul-reviews-opt-in): unter `match: name` deckt ein Report einen Slice nicht mehr, wenn sein Name auch einen längeren Slice-Basisnamen trägt, der den kürzeren enthält — gezählt über alle Slice-Dateien in `reviews.done-dir`, auch die ausgenommenen; die Grenze zur Präfix-Deckung entfällt, Kriterium „Boundary (Slug-Kennung)" entsprechend. Anlass: Befund eines Adopters | — |
| 0.103.1 | 2026-10-09 | Nachzug nach Verifikation an [`DC-FA-RVW-001`](#dc-fa-rvw-001--review-report-deckung-modul-reviews-opt-in): das Kriterium „Boundary (alles archiviert)" nennt für Stubs unter Unterverzeichnissen `reviews.recursive: true` — ohne liest das Modul sie nicht, und die Menge bleibt leer, ohne dass `skip-pattern` etwas genommen hat | — |
| 0.103.0 | 2026-10-09 | [`DC-FA-RVW-001`](#dc-fa-rvw-001--review-report-deckung-modul-reviews-opt-in), [`DC-FA-PLAN-001`](#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in), [`DC-FA-STRUCT-001`](#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in): der neue Schlüssel `skip-allows-empty` neben `skip-pattern` erklärt eine Kandidatenmenge, die erst `skip-pattern` leert, zum Ruhezustand eines Repos, dessen Dokumente alle archiviert sind — dann **kein** Befund; ohne ihn bleibt die Nullmengen-Regel, ohne `skip-pattern` ist er ein Nutzungsfehler; neue Kriterien „Boundary (alles archiviert)" und „fail-closed (halbe Aktivierung)", die Stub-Kriterien von planning und structure entsprechend. Anlass: Befund eines Adopters | — |
| 0.102.6 | 2026-10-09 | [`DC-FA-VCS-001`](#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in) Pfad-Nachzug: ein Ziel löst auf, wenn es in BASE oder HEAD existiert — ein unveränderter Link auf eine gelöschte Datei ist keine Drift; Kriterium „Boundary (Pfad-Nachzug)" entsprechend. Anlass: Review | — |
| 0.102.5 | 2026-10-09 | [`DC-FA-VCS-001`](#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in) Pfad-Nachzug: ein Link-Ziel wird nur normiert, wenn es im jeweiligen Stand auflöst, und dann auf Dateiname und Anker — Inhaltstext löst nicht auf und bleibt Drift, ebenso ein Nachzug auf eine Datei mit anderem Namen; Kriterium „Boundary (Pfad-Nachzug)" entsprechend gefasst. Anlass: Review | — |
| 0.102.4 | 2026-10-09 | [`DC-FA-VCS-001`](#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in) Pfad-Nachzug: auch Zitate und Klammertext ohne gültiges Ziel bleiben Teil des Vergleichs. Anlass: Review | — |
| 0.102.3 | 2026-10-09 | [`DC-FA-VCS-001`](#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in) Pfad-Nachzug: was ein Link ist, beantwortet die Link-Erkennung des Moduls `links` statt eigener Muster — ein Link mit Code-Span im Linktext wird wieder geleert; eingerückte Zeilen, HTML-Blöcke und escapte Klammern bleiben Teil des Vergleichs. Anlass: Review | — |
| 0.102.2 | 2026-10-09 | [`DC-FA-VCS-001`](#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in) Pfad-Nachzug: auch eingerückter Code und ein Code-Span, der den Link berührt, bleiben Teil des Vergleichs; die zwei Grenzen der zeilenweisen Erkennung sind benannt (Code-Span über mehrere Zeilen, Absatz-Folgezeile in Referenz-Form). Anlass: Review | — |
| 0.102.1 | 2026-10-09 | [`DC-FA-VCS-001`](#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in) präzisiert den Pfad-Nachzug: geleert wird nur, was die Link-Syntax trägt — ein vollständiger Link außerhalb von Code und Escapes, eine Referenz-Definition mit pfadartigem Ziel; Fußnoten und link-förmiger Text bleiben Teil des Vergleichs, ein nicht erkannter Link bleibt Drift. Anlass: Review des Schlüssels, der sonst inhaltliche Änderungen still durchließ | — |
| 0.102.0 | 2026-10-09 | [`DC-FA-VCS-001`](#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in) erlaubt mit `vcs.ignore-link-targets` einen reinen Pfad-Nachzug: vor dem Vergleich des Core wird jedes Link-Ziel geleert, eine Änderung nur an Zielen ist keine Drift. Anlass: die Baseline nimmt den Referenz-/Pfad-Nachzug von der Immutabilität einer angenommenen Entscheidung aus, das Modul meldete ihn als Körper-Änderung. Opt-in, ohne den Schlüssel byte-identisch; neues Kriterium „Boundary (Pfad-Nachzug)" | — |
| 0.101.3 | 2026-10-09 | Nachzug nach Review an [`DC-FA-RVW-001`](#dc-fa-rvw-001--review-report-deckung-modul-reviews-opt-in): die Vorlagen-Form zählt hinter der Task-Box oder hinter `;` oder `,`, auch über einen Zeilenumbruch — nicht mehr an jedem Zeilenanfang; dort machte sie eine umbrochene Verneinung („… kein" / „Review durchgeführt") zur Zusage. „Negative (Default)" nennt die umbrochene Verneinung | — |
| 0.101.2 | 2026-10-09 | Nachzug nach Review an [`DC-FA-RVW-001`](#dc-fa-rvw-001--review-report-deckung-modul-reviews-opt-in): die Vorlagen-Form zählt am Anfang **jedes** Teils eines Punkts — hinter der Task-Box, hinter `;` oder `,` und am Anfang einer Folgezeile; nur hinter der Task-Box schloss sie eine im Bestand gelebte Zusage aus („`make gates` grün; Review durchgeführt, Report unter …"). Die Kriterien „Happy Path (Vorlagen-Form)" und „Negative (Default)" nennen beide Seiten | — |
| 0.101.1 | 2026-10-09 | Nachzug nach Review an [`DC-FA-RVW-001`](#dc-fa-rvw-001--review-report-deckung-modul-reviews-opt-in): die Vorlagen-Form „Review durchgeführt" zählt im Default nur dort, wo sie den Punkt direkt hinter der Task-Box eröffnet — an beliebiger Stelle traf sie „Adaptions-Review durchgeführt" und „kein Review durchgeführt"; das Kriterium „Negative (Default)" nennt diese Formen. Die Wortgrenze von `match: name` gilt für Buchstaben und Ziffern jeder Schrift. Berichtigt zu 0.100.0/0.101.0: ersetzt wurden die Kriterien „Happy Path (eigenes Muster)" (neu gefasst), „Negative (Muster)" (jetzt „Negative (Default)") und „Boundary (benannte Kennung)" (jetzt „Boundary (Slug-Kennung)"); „Happy Path (Vorlagen-Form)" kam hinzu | — |
| 0.101.0 | 2026-10-09 | [`DC-FA-RVW-001`](#dc-fa-rvw-001--review-report-deckung-modul-reviews-opt-in): der Default erkennt **zusätzlich** die Form der Slice-Vorlage „Review durchgeführt" — ohne sie liefe jedes Repo, das der Vorlage folgt, grün über einer leeren Menge; das ändert den Befundsatz dort, wo bisher nichts geprüft wurde. `match: name` verlangt nach dem Basisnamen ein Zeichen, das weder Buchstabe noch Ziffer ist; ein unlesbares Unterverzeichnis lässt die übrigen Einträge geprüft und ersetzt den Leerlauf-Befund; als DoD-Punkt zählt jeder Checkbox-Punkt der Datei; ein `promise-pattern` ohne Wert gilt als abwesend. Kriterien „Happy Path (Vorlagen-Form)", „Negative (Default)" und „Boundary (Slug-Kennung)" ersetzen die Vorgänger, die die alte Default-Annahme trugen | — |
| 0.100.0 | 2026-10-09 | [`DC-FA-RVW-001`](#dc-fa-rvw-001--review-report-deckung-modul-reviews-opt-in) nimmt die Review-Zusage über `reviews.promise-pattern` (Default bleibt die Phrase „unabhängiger Review"), ordnet mit `reviews.match: name` benannte Kennungen über den Basisnamen zu, macht mit `reviews.require-promises` Kandidaten ohne Zusage zum Befund und liest mit `reviews.recursive`/`reviews.skip-pattern` die Unterverzeichnisse ohne Stubs. Eine Zusage, deren Kennung unter `match: id` nicht lesbar ist, wird gemeldet statt still übersprungen. Anlass: eingehender Change Request eines Adopters, dessen DoD-Zeilen und Kennungen anders lauten als die Konvention — das Modul lief dort grün über einer leeren Menge. Out-of-Scope nennt die Formulierung und den rekursiven Scan nicht mehr; fünf neue Kriterien | — |
| 0.99.1 | 2026-10-09 | Nachzug nach Review an [`DC-FA-PLAN-001`](#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in) und [`DC-FA-STRUCT-001`](#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in): die Nullmengen-Regel gilt der **gesamten** Kandidatenmenge, ein einzelnes Unterverzeichnis ohne Kandidaten ist kein Befund; `skip-pattern` steht in der Exit-2-Aufzählung von `structure`; zwei neue Kriterien „fail-closed (Unterverzeichnis und Muster)" und „fail-closed (Inhalts-Ausnahme)"; der Absatz zur Kandidatenmenge in kürzeren Sätzen | — |
| 0.99.0 | 2026-10-09 | [`DC-FA-PLAN-001`](#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in) liest die Closure-Kandidaten mit `planning.closure.recursive` auch aus den Unterverzeichnissen von `planning.closure.dir` und nimmt mit `planning.closure.skip-pattern` eine Datei nach ihrem Inhalt aus; [`DC-FA-STRUCT-001`](#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in) zieht mit `skip-pattern` dasselbe ab. Anlass: abgeschlossene Slices liegen in Unterverzeichnissen neben archivierten Stubs, und die Prüfung sah sie nicht. Beide Schlüssel opt-in, ohne sie byte-identisch; die Nullmengen-Regel gilt nach dem Abzug, eine unlesbare Datei bleibt Kandidatin. Neue Kriterien „Happy Path (Unterverzeichnisse)", „Boundary (Stub ausgenommen)", „Boundary (Inhalts-Ausnahme)" | — |
| 0.98.0 | 2026-10-07 | [`DC-FA-DIST-001`](#dc-fa-dist-001--docker-image) sagt einen **Multi-Plattform-Index** (`linux/amd64`, `linux/arm64`) zu; die Identität zur nativen Ausführung gilt je Plattform, neues Kriterium „Boundary (Plattform)", weitere Plattformen ausdrücklich Out-of-Scope. [`DC-FA-DIST-002`](#dc-fa-dist-002--docker-hub-spiegel) wechselt die Prüfgröße vom Config-Digest auf den **Index-Digest**: ein Index hat keinen einzelnen Config-Digest, und ein Spiegel, der den Index samt Blobs unverändert kopiert, erhält dessen Digest — die Zusage wird damit schärfer (ein Pin für beide Registries), der Out-of-Scope-Punkt „Gleichheit des Manifest-Digests" entfällt. Begründung in begleitender ADR | — |
| 0.97.2 | 2026-10-07 | Nachzug nach Verifikation, **vor** der ersten Closure dieser Erweiterung: in [`DC-FA-TGT-001`](#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in) einen doppelten Satzrest gestrichen und das Akzeptanzkriterium „Disjunktheit (Negative)" auf die führende erste Zelle präzisiert (es nannte noch jede Tabellenzeile). Keine Verhaltensänderung der Zusage | — |
| 0.97.1 | 2026-10-07 | Nachzug nach unabhängigem Review, **vor** der ersten Closure dieser Erweiterung: die Disjunktheit in [`DC-FA-TGT-001`](#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in) präzisiert (Begründung in begleitender ADR). Der Erstentwurf (0.97.0) zählte jedes Vorkommen eines Targets in irgendeiner Zelle als Deklaration — ein Werkzeug-Teil, der in seiner Vertrag-Spalte das Einhängen in ein Sammel-Target nennt, wäre als Doppelung gemeldet worden; die Baseline meint die Zeile, die das Target führt. Zudem lief die Prüfung ohne `targets.makefiles` nicht, was nirgends stand. Die Zusage ist jetzt: nur die erste Zelle führt, die Prüfung läuft auch ohne Regelmenge, Symlink-Alias zählt als zweite Datei; neues Akzeptanzkriterium „führende Zelle" | — |
| 0.97.0 | 2026-10-07 | [`DC-FA-TGT-001`](#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in) erweitert (Erweiterung statt neues Kürzel — Einzelmodul-Frage): opt-in-Prüfung der **Disjunktheit** der Autoritäts-Dateien über `targets.authority-disjoint`. Ein Target, das als Tabellenzeile in mehr als einer Autoritäts-Datei steht, meldet den neuen Grund-Code `gate-declared-twice` an der Tabellenzeile jeder späteren Datei (die Meldung nennt die Datei der ersten Nennung); `exempt-targets` nimmt davon nicht aus, eine Doppelung innerhalb einer Datei ist kein Fall. Ohne Schalter byte-identisch. Anlass: die adoptierte Baseline-Konvention führt seit `v6.16.0` die Regel, dass kein Target in zwei Teilen des Gate-Index steht — ein Re-Evaluierungs-Trigger der begleitenden ADR der Vorgänger-Erweiterung. Zwei neue Akzeptanzkriterien; Out-of-Scope präzisiert. Begründung in begleitender ADR | [Hinweis `ai-harness-course` 2026-10-07](../docs/plan/cr/2026-10-07-hinweis-eingehend-ai-harness-course-disjunktheit.md) |
| 0.96.2 | 2026-10-06 | Nachzug nach Verifikation, **vor** der ersten Closure dieser Erweiterung: in [`DC-FA-TGT-001`](#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in) kehrte eine doppelte Verneinung die Definition von `gate-undocumented` um (eine Regel, die „in keiner Autoritäts-Doku nicht" steht) — gestrichen. „Nicht-Pfad-Listeneintrag" auf „Nicht-Skalar-Listeneintrag" präzisiert: ein Skalar wie eine Zahl wird als Pfad gelesen und scheitert erst zur Laufzeit. Keine Verhaltensänderung | — |
| 0.96.1 | 2026-10-06 | Nachzug nach unabhängigem Review, **vor** der ersten Closure dieser Erweiterung: [`DC-FA-TGT-001`](#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in) präzisiert (Begründung in begleitender ADR). Der Erstentwurf (0.96.0) sagte „leerer Eintrag ⇒ Konfigurationsfehler" zu, aber ein Null-Element einer Liste verschwand beim Dekodieren still und ließ Richtung 2 unbemerkt entfallen; zugleich lehnte er Einträge mit Glob-Zeichen ab und brach damit die zugesagte Byte-Identität der String-Form (ein wörtlicher Pfad mit eckiger Klammer, ein Null-Wert, ein Alias verhielten sich anders als zuvor). Die Zusage ist jetzt: Einträge sind wörtlich auch mit Glob-Zeichen, die String-Form dekodiert wie zuvor, ein leerer, Null- oder Nicht-Pfad-Listeneintrag ist Exit 2; neues Akzeptanzkriterium „leerer Listeneintrag" | — |
| 0.96.0 | 2026-10-06 | [`DC-FA-TGT-001`](#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in) erweitert (Erweiterung statt neues Kürzel — Einzelmodul-Frage): `targets.authority` nimmt neben einem Pfad eine **Liste** wörtlicher Pfade an; `gate-undocumented` misst gegen die Vereinigung, eine Doppelnennung ist kein Befund, eine fehlende Datei Exit 2, ein leerer Eintrag oder ein Muster ein Konfigurationsfehler. Mit einer Datei byte-identisch samt Meldungstext. Drei neue Akzeptanzkriterien; Out-of-Scope um die Disjunktheits-Prüfung ergänzt (Regel nur in einem offenen CR an den Kurs). Begründung in begleitender ADR. **Anlass ist ein Change Request** des Adopters `ai-harness-init` | [CR `ai-harness-init` 2026-10-06](../docs/plan/cr/2026-10-06-cr-eingehend-ai-harness-init-targets-authority-liste.md) |
| 0.95.1 | 2026-10-06 | Nachzug nach unabhängigem Review, **vor** der ersten Closure dieser Erweiterung: [`DC-FA-TGT-001`](#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in) präzisiert (Begründung in begleitender ADR). Der Erstentwurf (0.95.0) sagte „keine Symlinks" und übersprungene Verzeichnisse „wie beim Modul `file`" zu — der Review zeigte, dass ein Symlink im Präfix verfolgt, ein passender Symlink darunter still übergangen und ein ausdrücklich genannter übersprungener Verzeichnisname anders behandelt wurde als beschrieben. Die Zusage ist jetzt: jede Präfix-Komponente muss ein echtes Verzeichnis sein, ein passender Symlink darunter ist Exit 2, übersprungene Namen werden nur unterhalb des Präfixes nicht betreten; Dubletten werden über den bereinigten Pfad erkannt | — |
| 0.95.0 | 2026-10-06 | [`DC-FA-TGT-001`](#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in) erweitert (Erweiterung statt neues Kürzel — Einzelmodul-Frage): ein `targets.makefiles`-Eintrag mit Glob-Zeichen expandiert gegen die Repo-Wurzel (segmentweise, Doppelstern erlaubt); Treffer werden wie wörtliche Einträge gelesen, eine mehrfach erfasste Datei zählt einmal, ein Glob ohne Treffer ist Exit 2, ein ungültiges Muster ein Konfigurationsfehler. Benannte Grenzen: unabhängig von `scan.roots`/`scan.ignore`, fest übersprungene Verzeichnisse unterhalb des Präfixes, keine Symlinks. Vier neue Akzeptanzkriterien; Out-of-Scope um Globs für `doc-tables`/`authority` ergänzt. Ohne Glob-Eintrag byte-identisch. Begründung in begleitender ADR. **Anlass ist ein Change Request** des Adopters `ai-harness-init` | [CR `ai-harness-init` 2026-10-06](../docs/plan/cr/2026-10-06-cr-eingehend-ai-harness-init-targets-makefiles-glob.md) |
| 0.94.1 | 2026-10-05 | Nachzug nach unabhängigem Review, **vor** der ersten Closure dieser Erweiterung: [`DC-FA-HOST-001`](#dc-fa-host-001--host-lokale-absolute-pfade-modul-hostpaths-opt-in) präzisiert (Begründung in begleitender ADR). Der Erstentwurf (0.94.0) sperrte die Tilde pauschal als Vorgänger eines Unix-Treffers — der Review zeigte, dass damit ein durchgestrichener und ein am Wort klebender absoluter Host-Pfad, die bisher gemeldet wurden, still verschwanden. Die Zusage ist jetzt: nur ein Unix-Treffer **innerhalb** eines Home-relativen Treffers entfällt; neues Akzeptanzkriterium „kein Verlust". Ein Ventil-Glob, das weder mit Schrägstrich noch mit Tilde beginnt, ist ein Konfigurationsfehler (es träfe nie) | — |
| 0.94.0 | 2026-10-05 | [`DC-FA-HOST-001`](#dc-fa-host-001--host-lokale-absolute-pfade-modul-hostpaths-opt-in) erweitert (Erweiterung statt neues Kürzel — Einzelmodul-Frage): **Home-relative Pfade** (Tilde, Schrägstrich, erstes Segment ohne führenden Punkt) werden erkannt und in voller Form genau einmal gemeldet; bisher traf das Unix-Muster eine Tilde-Angabe nur zufällig und abgeschnitten, wenn ihr erstes Segment ein Präfix-Name war, sonst gar nicht. Punkt-Segmente (Werkzeug-Konventionen) bleiben still. Neues **Ziel-Ventil** `hostpaths.exempt-targets` (Globs über den gemeldeten Pfad, Unix- und Home-relative Funde; ohne Schlüssel byte-identisch); ein Präfix-Name mit Tilde ist ein Konfigurationsfehler. Der Satz „keinen Opt-out-Marker" ist auf den **Zeilen-Marker** präzisiert. Die Erkennung **schärft**: Dokumente mit Home-relativen Layout-Pfaden in Prosa werden rot. Vier neue Akzeptanzkriterien; Out-of-Scope um Benutzername-Tilde, Variablen-Formen und ein Windows-/UNC-Ventil ergänzt. Begründung in begleitender ADR | — |
| 0.93.4 | 2026-10-05 | Verweis-Nachzug ohne Anforderungs-Änderung: die Referenz-Richtung verbietet den Straten jetzt auch Verweise in den Harness-Bestand (Agenten-Briefing, Konventionsspeicher, Harness-Einstieg, Packaging, vendorte Baseline); die lebenden Verweise dieser Art sind entfernt bzw. als Text-Form mit Version gesetzt, die Historie bleibt Zeitdokument. Keine `DC-*`-Semantik berührt | — |
| 0.93.3 | 2026-09-29 | [`DC-FA-VCS-002`](#dc-fa-vcs-002--leere-commit-range-im-modul-vcs-ist-laut-zu-melden-opt-in) neu — eine aufgelöste, aber leere Commit-Range im Modul `vcs` ist laut zu melden (Exit ≠ 0): das Grün über leerem Prüfbereich behauptet eine Prüfung ohne Gegenstand (shallow-Klon, `HEAD..HEAD`). Spezifikation §DC-FA-VCS-002.a ergänzt |
| 0.93.2 | 2026-09-27 | Nachzug nach unabhängigem Review, **vor** der ersten Closure dieser Erweiterung: [`DC-FA-LINK-001`](#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links) präzisiert (Begründung in begleitender ADR, supersedet eine vorherige). Der Erstentwurf (0.93.1) behauptete implizit dieselbe Titel-Abtrennung wie bei einem Inline-Link. Der Review (R1-H1, HIGH) fand: ohne echte Titel-Delimiter-Prüfung liest die Erkennung eine gewöhnliche Prosazeile wie `[TERM]: First In, First Out` fälschlich als Definition mit erfundenem Ziel „First". Die Zusage ist jetzt präzise: nach dem Ziel-Token darf nur noch optionaler Whitespace oder ein korrekt delimitierter Titel (`"…"`, `'…'`, `(…)`) folgen, sonst bleibt die ganze Zeile unerkannt |
| 0.93.1 | 2026-09-27 | Nachzug **vor** dem ersten Test, **vor** der ersten Closure dieser Erweiterung: [`DC-FA-LINK-001`](#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links) präzisiert (Begründung in begleitender ADR, supersedet eine vorherige). Der Erstentwurf (0.93.0) behauptete, ein `\]` im Label einer Referenz-Definition führe nur zu einer falschen Label-Grenze, während die Ziel-Prüfung korrekt bliebe. Eigene Verifikation der Erkennungs-Regex ergab das Gegenteil: die verankerte Regex scheitert an dieser Eingabe vollständig, die **ganze** Zeile bleibt unerkannt, keine Ziel-Prüfung läuft. Die zugesagte Form (welche Definitionen erkannt werden) ändert sich nicht, nur die Beschreibung dieser einen Grenze |
| 0.93.0 | 2026-09-27 | [`DC-FA-LINK-001`](#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links) um die Prüfung von Link-Referenz-Definitionen (`[label]: ziel "titel"`) erweitert (additiv, standardmäßig an; Erweiterung statt neues Kürzel — dieselbe Prüfung, verengter Out-of-Scope-Satz): eine Definition mit Datei-Ziel wird von der gemeinsamen Extraktion erkannt und **unabhängig von ihrer Verwendung** geprüft — ein totes Ziel meldet `target-missing` auf der Definitions-Zeile, mit derselben Auflösung, Escape-/Symlink-Prüfung und demselben `ignore-refs`-Ventil wie ein Inline-Link. Gilt für dieselben sechs Module wie die gemeinsame `[]Line`-Extraktion, mit einer Ausnahme: das Modul `anchors` behandelt Definitionen nicht (neuer Out-of-Scope-Satz dort). Drei Grenzen bleiben benannt: kein Blockquote-/Listen-Präfix, kein Backslash-Escape im Label, kein Zeilenumbruch vor Ziel oder Titel. Zwei neue Akzeptanzkriterien (Happy, Negative); der Out-of-Scope-Satz „Reference-Style-Links" ist auf die **Verwendungs-Auflösung** verengt. Begründung in begleitender ADR. **Anlass ist ein Change Request** eines Konsumenten | — |
| 0.92.1 | 2026-09-27 | Nachzug nach unabhängigem Review, **vor** der ersten Closure dieser Erweiterung: [`DC-FA-LINK-001`](#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links) präzisiert (Begründung in begleitender ADR, supersedet eine vorherige). Der Erstentwurf (0.92.0) sagte eine **absatzweise** Erkennung zu (ganzer Absatz als ein String). Der Review fand: die zugrunde liegende Klammer-Zählung kennt keine Zeilengrenzen — ein unbalanciertes `[` in gewöhnlicher Prosa konnte dadurch mit einer späteren, unabhängigen `](…)`-Sequenz zu einem **erfundenen Link** verschmelzen, empirisch nachgewiesen. Die Zusage ist jetzt enger: **nur** die Adress-Klammer darf um die unmittelbare Folgezeile verlängert werden, die Linktext-Klammer bleibt **strikt zeilenlokal** — dieselbe Fehlerklasse ist damit strukturell ausgeschlossen. Die zugesagte Form (Zeilenumbruch hinter `](`, Fundzeile = öffnende Zeile, zwei Akzeptanzkriterien) ändert sich nicht |
| 0.92.0 | 2026-09-27 | [`DC-FA-LINK-001`](#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links) um die Erkennung eines Zeilenumbruchs unmittelbar hinter `](` erweitert (additiv, standardmäßig an; Erweiterung statt neues Kürzel — dieselbe Prüfung, verengte Extraktions-Grenze): die gemeinsame `[]Line`-Extraktion (`ExtractLinks`, sechs Konsumenten `links`/`links.resolve-from`/`anchors`/`matrix`/`external`/`tracked`) erkennt eine Zieladresse jetzt **absatzweise**, wenn sie einen einzigen Zeilenumbruch hinter `](` trägt — wie die bestehende absatzweise Inline-Code-Erkennung. Der Fund wird der öffnenden Zeile des Links zugeschrieben; Bilder teilen den Parser und werden mitgezogen. Zwei Grenzen bleiben benannt: Zeilenumbruch im Linktext bzw. vor einem Titel-Suffix bleibt unerkannt, und die string-basierte Extraktion (`ids`, `pins`, `--repair`, `planning`-Zitate) bleibt strikt zeilenbasiert — `--repair` erzeugt für die neue Form keinen Fix-Kandidaten. Zwei neue Akzeptanzkriterien (Happy, Negative). Begründung in begleitender ADR. **Anlass ist ein Change Request** eines Konsumenten | — |
| 0.91.0 | 2026-09-27 | [`DC-FA-CLI-006`](#dc-fa-cli-006--konfigurations-vorschlag-aus-autoritäts-dokumenten) um die Randbedingungs-Reihe `RB` erweitert (additiv; Erweiterung statt neues Kürzel — dieselbe Präfix-Ableitung wie `FA`/`QA`): der `ai-harness`-Ableitungs-Durchlauf (repo-bewusst, ohne `--id-prefix`) erkennt `<PREFIX>-RB-<NN>`-Kennungen jetzt sowohl bei der Präfix-Ableitung als auch im erzeugten Anforderungs-`ids`-Muster — Letzteres nur, wenn derselbe Durchlauf mindestens eine `-RB-`-Überschrift sah, sonst bleibt die Ausgabe **byte-gleich** (dieselbe Bedingung gilt nicht für `--id-prefix` oder `ai-harness-init`, die das Lastenheft für diesen Zweck nicht lesen — benannte Grenze). Drei neue Akzeptanzkriterien (Happy, Abwesend, Mehrdeutigkeit — Letztere verschärft das bestehende Verhalten bei mehreren Präfixen auf den Fall, dass das zweite Präfix nur über `-RB-` auftritt). Ein neuer Out-of-Scope-Satz benennt die Grenze zur Requirements Traceability Matrix ([`DC-FA-CLI-009`](#dc-fa-cli-009--requirements-traceability-matrix)): die Erweiterung wirkt nur auf die Prüfungs-Musterableitung, nicht auf die RTM-Anforderungsmenge. **Anlass ist ein Change Request** des Konsumenten `ai-harness-course` (2026-09-27) — die Randbedingungs-Reihe selbst ist dort noch in einer ungetaggten Welle, die hier gepinnte Baseline kennt sie nicht; d-check trägt die Form als Konsument dieses CR, nicht als adoptierte Baseline-Regel. Begründung (Alternativen, benannte Grenzen) in begleitender ADR | — |
| 0.90.0 | 2026-09-27 | [`DC-FA-STRUCT-001`](#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in) um `max-lines` erweitert (**zwölfte** Bedingung, opt-in; Erweiterung statt neues Kürzel nach dem etablierten Schnitt-Kriterium — Einzelmodul-Frage ⇒ bestehende Anforderung ändern): Obergrenze der Zeilen des **bereinigten** Abschnittstexts (dieselbe Grundmenge wie `min-sentences` — Fenced-Code **nicht** mitgezählt), Grund-Code `section-lines-exceeded`, Meldung auf der Überschriften-Zeile. Untergrenze `1`, nicht `0` (ein Abschnitt hat so gut wie nie null bereinigte Zeilen; `0` wäre faktisch ein Verbot). Vier neue Akzeptanzkriterien (Grenzwert, Fenced-Code-Ausnahme, Config-Rand, Modul-aus). Ohne den Schlüssel byte-identisch. **Anlass ist ein eingehender Change Request** des Adopters `ai-harness-course`, der die Bedingung als „zehnte" zählt und einen Out-of-Scope-Satz zu Alters-Mechaniken als Beleg zitiert, der tatsächlich einen ID-Stichtag ausschließt, nicht eine Alters-Prüfung — die eigene Ordinal-Zählung dieser Historie (achte bis elfte Bedingung s. u.) macht `max-lines` zur zwölften; der Schluss des CR (keine Alters-Mechanik) bleibt richtig, nur der zitierte Beleg nicht. Begründung in begleitender ADR | [CR `ai-harness-course` 2026-09-27](../docs/plan/cr/2026-09-27-cr-eingehend-ai-harness-course-structure-max-lines.md) |
| 0.89.0 | 2026-09-27 | Neue Anforderung [`DC-FA-FILE-001`](#dc-fa-file-001--zeilen--und-byte-obergrenzen-einer-ganzen-datei-modul-file-opt-in) (Modul `file`, 25.): Obergrenze für Zeilen (`max-lines`) und/oder Bytes (`max-bytes`) einer **ganzen** Datei, unabhängig von Dateiart und `scan.roots`/`scan.ignore` — eigenes Modul statt einer Erweiterung von [`DC-FA-STRUCT-001`](#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in), weil jenes den bereinigten Abschnittstext einer Markdown-Datei zählt und `file` die rohe Datei jeder Art (Begründung in begleitender ADR). Zeilen zählen wie `wc -l` plus eine unvollständige Schlusszeile (dieselbe Zählung wie `codepaths`/`citations`), Bytes roh. Mindestens eine Schwelle ist Pflicht; ohne sie Exit 2. `DC-FA-CLI-002`s Modul-Liste um `file` erweitert. Anlass: Auftraggeber-Auftrag, keine Schwelle für den eigenen Bestand gesetzt (Folge-Slice). Sechs Akzeptanzkriterien (Happy, Grenzwert, rohe Bytes, Nullmenge, halbe Aktivierung, Modul-aus) | — |
| 0.88.0 | 2026-09-18 | [`DC-FA-MTX-003`](#dc-fa-mtx-003--token-basierte-referenz-richtung-mit-provenance-marker-modul-matrix) um die **Instanz-Identitäts-Ausnahme** erweitert (`matrix.rules[].allow-if-same-id`, opt-in; Erweiterung statt neues Kürzel nach dem etablierten Schnitt-Kriterium — Einzelmodul-Frage ⇒ bestehende Anforderung ändern): eine sonst verbotene Token-Referenz wird ausgenommen, wenn Quelle und Ziel dieselbe Instanz-ID tragen — dasselbe Freigabe-Prinzip wie die Supersede-Lineage-Ausnahme aus [`DC-FA-MTX-001`](#dc-fa-mtx-001--referenzmatrix-zwischen-dokumentklassen-modul-matrix), hier auf `matrix-forbidden` (Token-Form) statt `matrix-inactive` angewandt und über den **Quell-Pfad** statt ein deklariertes Feld korreliert (ein Slice trägt keine „Supersedes"-Zeile, die Zugehörigkeit liegt in der Namenskonvention). Nutzt das **bereits vorhandene** `token`-Muster der beteiligten Klassen doppelt — gegen den Fließtext (Fund-Erkennung, unverändert) und gegen den Pfad der Quelldatei (neu, Instanz-Ermittlung) —, kein neues Klassen-Feld. Fail-closed am Config-Rand: `allow-if-same-id: true` ohne `token` mit genau einer Capture-Gruppe auf **beiden** beteiligten Klassen ⇒ Exit 2. **Anlass ist ein eingehender CR** des Adopters `pg-change-feed` (`docs/plan/cr/2026-09-18-cr-eingehend-pg-change-feed-matrix-instanz-identitaet.md`): die Klassen-Engine konnte „eigenes Zitat" (harmlos) nicht von „fremdes Zitat" (Archivierungs-Risiko) unterscheiden. Fünf neue Akzeptanzkriterien (Happy, Boundary, keine Korrelation, Fehlkonfiguration, Default). Ohne den Schlüssel byte-identisches Verhalten. Begründung in begleitender ADR | — |
| 0.87.1 | 2026-09-17 | Nachzug nach unabhängigem Review, **vor** der ersten Closure dieser Fähigkeit: [`DC-FA-STRUCT-001`](#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in) um `open-tasks-require-marker-section` erweitert (**Erweiterung** der elften Bedingung, kein neues Kürzel; Begründung in begleitender ADR-Geschichte). **Der Erstentwurf (0.87.0) traf nur den Gleichschnitt-Fall:** die Marken-Suche lief ausschließlich im selben Abschnitt, den `max-open-tasks` bereits zählt. Baseline `v6.9.0` verortet die Zeile `Gegenstand:` aber in einem **eigenen** Abschnitt „Closure-Notiz", nicht im DoD-Abschnitt — ein Dokument, das exakt der Baseline-Ziel-Form folgt, erhielt fälschlich `section-open-tasks-marker-missing`, **empirisch reproduziert** (unabhängiger Review, isolierte Fixture gegen das gebaute Image). Der einzige Grund, warum der Anlassfall (`slice-221` <!-- d-check:status-provenance -->) zuvor grün lief, war eine zweite, undokumentierte Kopie der Marke direkt im DoD-Abschnitt — nirgends als Voraussetzung genannt. **Der neue Schlüssel** (RE2, dieselbe Zeile wie `section-pattern`) durchsucht **jeden** Abschnitt, dessen Überschrift trifft (Vereinigung mehrerer Treffer); **abwesend** bleibt das Verhalten wie 0.87.0 (byte-identisch für Bestandskonfigurationen ohne den neuen Schlüssel). Trifft das Muster keinen Abschnitt, gilt die Marke als fehlend — dieselbe Lesart wie eine Datei ohne den Abschnitt. Vier neue Akzeptanzkriterien (Erkennung im anderen Abschnitt, Vorzustand-Gegenprobe, fehlender Abschnitt, abweichende Nummerierung). **Ohne** `open-tasks-require-marker` ⇒ Exit 2 | — |
| 0.87.0 | 2026-09-17 | [`DC-FA-STRUCT-001`](#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in) um `open-tasks-require-marker` erweitert (elfte Bedingung, opt-in; Erweiterung statt neues Kürzel nach dem etablierten Schnitt-Kriterium — Einzelmodul-Frage ⇒ bestehende Anforderung ändern): eine Marke, konditioniert auf `max-open-tasks` — greift nur, wenn dessen Zählung für den Abschnitt bereits meldet. Vorhanden ⇒ **alle** `section-tasks-open`-Einzelbefunde des Abschnitts entfallen (Erlaubnis); fehlt sie ⇒ **ein** neuer Grund-Code `section-open-tasks-marker-missing` ersetzt sie (Pflicht) — nie beide zugleich für denselben Abschnitt. **Anlass ist ein eingehender CR** des Adopters `ai-harness-init` (`docs/plan/cr/2026-09-17-cr-eingehend-ai-harness-init-stilllegungs-form.md`), der die Pflicht-Hälfte bittet, um Baseline `v6.9.0`s neuen Slice-Lifecycle-Zweig „Gegenstand entfallen/übernommen" gate-tragfähig zu machen — die Erlaubnis-Hälfte trägt denselben Zweck für den eigenen Bestand (Träger slice-225 <!-- d-check:status-provenance -->). **Der CR nennt selbst `DC-FA-PLAN-001`**; zutreffend ist `DC-FA-STRUCT-001`, weil `max-open-tasks` und diese Bedingung im Modul `structure` leben, nicht `planning` — beide Module laufen unter `.d-check.closure.yml` nebeneinander, was die Verwechslung erklärt. Fünf neue Akzeptanzkriterien (Erlaubnis, Pflicht, Normalfall unberührt, abwesender Schlüssel, Config-Rand). Ohne den Schlüssel byte-identisches Verhalten. Begründung in begleitender ADR | — |
| 0.86.5 | 2026-09-06 | Dritte Review-Runde: **die Grenz-Regel trägt — geprüft, indem beide Gegenrichtungen gebaut und gefahren wurden** (symmetrisch streng bricht die vier reparierten Formen, symmetrisch lax holt die Teilzeichenketten-Kollision zurück). Nicht getragen hat der **Vertrag um sie herum**. **(1) Die Kollisions-Vorbedingung ist vom Menschen zum Modul gewandert.** Die Grenze wurde dreimal geändert, die zugesagte Prüfung — *„keiner darf Endstück eines anderen sein"* — kein Mal. Unter der vorigen Fassung war sie vollständig; seit die rechte Seite `.`/`-`/`_` öffnet, ist sie die **falsche Richtung**: Gefährlich ist jetzt das **Anfangs**stück. Gemessen: die Soll-Menge `x.md`, `x.md.bak` meldete `2 von 2 erwähnt`, Exit 0, obwohl `x.md` nirgends stand — und beide bestanden die zugesagte Zwei-Punkte-Prüfung. **Das Modul prüft es jetzt selbst und bricht ab** (Exit 2, mit Nennung beider Mitglieder), weil eine Vorbedingung, die an der Grenz-Regel hängt, bei jeder Änderung der Grenze still falsch wird — sie war es zweimal. Gewöhnliche Bestände treffen das: `x.md`/`x.md.bak`, `x.yml`/`x.yml.example`, `x.sh`/`x.sh.in`. **(2) Die Runen-Basiertheit der RECHTEN Grenze hielt kein Test** — eine byte-basierte Fassung lief grün durch; jetzt gewächtert. **(3) Ein Akzeptanzkriterium führte unter `path` den Preis vor statt der Eigenschaft** und fror ihn als Vertrag ein. **(4) „Drei benannte Grenzen" war eine geschlossene Zahl über einer offenen Menge** — gemessen decken weitere Formen (`x.md~`, `x.md+2`, `a@x.md`, …). Die Klasse schließt nicht ihre Aufzählung, sondern der Wächter aus (1): Der gefährliche Fall bricht ab, statt still grün zu werden. **Zwei Akzeptanzkriterien nachgetragen** (Kollisions-Abbruch, rechte Runen-Grenze) | — |
| 0.86.4 | 2026-09-06 | Zweite Review-Runde an der Implementierung: **die Härtung aus 0.86.3 kippte die Fehlerpolitik in die andere Richtung.** **(1) Die Grenz-Prüfung war zu weit und meldete ERWÄHNTE Artefakte als unerwähnt** — vier am Bestand gemessene Formen fielen durch: der Satz-Schlusspunkt (`siehe x.md.`), das deutsche Kompositum (`x.md-Datei`), die Kursivierung (`_x.md_`) und, unter dem **Default** `path`, **jede** `../`-relative Verlinkung. Letzteres ist das schwerste: An diesem Bestand kippten dadurch 21 von 84 korrekt verlinkten ADRs auf Befund, und ein Adopter mit dem üblichen Layout (Doku im Unterverzeichnis, relative Links) hätte seine **gesamte** Soll-Menge gemeldet bekommen. Die Grenze ist jetzt **asymmetrisch und eng**: links blockiert Buchstabe, Ziffer, `-` und `.`, rechts nur Buchstabe und Ziffer. **(2) Sie ist runen-basiert statt byte-basiert.** Die alte Fassung sah bei `Ätest.md` das zweite Byte des Umlauts und ließ durch — das stille Grün, gegen das die Härtung angetreten war, bestand bei jedem Nicht-ASCII-Nachbarn fort. **(3) Drei Grenzen sind der ausgewiesene Preis** und stehen jetzt in der Anforderung: ein Unterstrich-Kompositum, eine angehängte Endung und ein fremdes Pfad-Präfix decken das Mitglied darunter. Eine rein textuelle Regel kann Namensteil und Satzzeichen nicht trennen, wo dasselbe Zeichen beides ist; gewählt ist die Seite, die die häufigen Formen zählen lässt. **(4) Fünf Akzeptanzkriterien nachgetragen** — die drei Vertrags-Aussagen der Fassung 0.86.3 (eigenständige Nennung, `scan.ignore`-Pruning, unlesbares Verzeichnis) hatten keines, und die Liste stand unverändert bei zehn. **Nachgemessen und bestätigt:** die Erkennungsform-Aussage („zwölf Artefakte aus drei Repos, **einmal** abweichend") hält auch unter der neuen Semantik — nachgefahren mit dem ausgelieferten Modul statt mit `grep` | — |
| 0.86.3 | 2026-09-06 | Nachzug nach dem unabhängigen Review der **Implementierung** (drei HIGH, alle über Bruch-Tests belegt). **Die Anforderung ändert sich an einer Stelle wirklich: (1) „Vorkommen" heißt jetzt EIGENSTÄNDIGE NENNUNG, nicht beliebige Teilzeichenkette.** Die alte Fassung sagte „das wörtliche Vorkommen einer Zeichenkette" — damit deckte die Nennung von `image-test.md` das Mitglied `test.md` ab und ein Pfad mit fremdem Präfix das Mitglied darunter; ein Mitglied galt als erwähnt, das nirgends genannt war. Geprüft wird jetzt die linke und die rechte Grenze der Fundstelle, links unter `basename` mit Ausnahme des `/` (dort steht legitim ein Pfad-Präfix). **Das ist genau die Kollision, gegen die der Default `path` laut derselben Anforderung steht** — die Messung, die sie ausschließen sollte, prüfte Gleichheit von Basisnamen und nicht Enthaltensein. **(2) Ein Block ist EIN Paar, mit Preis.** Die Ist-Menge ist eine Vereinigung; zwei unabhängige Invarianten in einem Block halten **keine** von beiden. Gemessen: zwei Paare in einem Block meldeten „108 von 108" auch dann noch, als eine ADR vollständig aus ihrem Index entfernt war. Die Grenze steht jetzt in der Anforderung. **(3) Die zweite Scan-Achse ist benannt statt vorausgesetzt:** aufgesammelt wird aus dem ganzen Baum ab der Repository-Wurzel, unter der Skip-Liste **und** `scan.ignore`, aber **nicht** eingeschränkt auf `scan.roots`; ein unlesbares Verzeichnis ist Exit 2 statt stillem Schrumpfen. **(4) Die Erkennungsform-Wahl bekommt ihre Mess-Regel:** Wer `basename` wählt, prüft **zwei** Dinge — Eindeutigkeit der Basisnamen **und** dass keiner Endstück eines anderen ist. **(5) Die Zahlen sind neu gemessen und teils berichtigt:** am eigenen Bestand meldet `match: path` **84 von 84** ADRs und **24 von 24** Sensor-Dateien (nicht 23), ausnahmslos falsch; am Fremd-Bestand lieferten **beide** Formen dasselbe Ergebnis (4 Funde bei 5 Mitgliedern), weil jenes Handbuch mit vollem Pfad nennt — und eines der vier ist eine Test-Datei und damit kein Mangel. Damit ist der Kalibrierungs-Beleg am **fremden** Bestand erstmals mit dem Modul selbst gefahren; als Messung führte ihn die Zeile 0.86.1 bereits | — |
| 0.86.2 | 2026-09-06 | Zweite Review-Runde am selben, noch nicht veröffentlichten Stand: **drei Befunde, von denen zwei die Berichtigung 0.86.1 selbst betreffen.** **(1) Die widerlegte Aussage stand weiter im Anforderungstext.** 0.86.1 dementierte die Behauptung, Vollpfad und Dateiname lieferten „dasselbe Ergebnis" — der Absatz §Was „kommt vor" heißt führte sie unverändert fort. Anders als bei einer `Accepted`-ADR verbot hier nichts das Editieren: Dieses Dokument steht auf `Status: Draft`. Der Absatz trägt jetzt die gemessene Fassung — zwölf Artefakte aus drei Repos, **eine** Abweichung, und diese ist ein Fehlalarm der laxen Form. Eine Historie-Zeile ersetzt keine Korrektur am Ort; sie belegt sie. **(2) Das Ersatz-Kriterium für die Bezugsmenge war an eine Ausgabe-Form gebunden, die es unter `--json`/`--yaml` nicht gibt.** Die 0.86.1-Fassung verlangte die Zusammenfassung „auf stderr" — im maschinenlesbaren Modus liegt die gesamte Ausgabe auf stdout, und das Kriterium hätte einen Modus geprüft und einen nicht. Das ist dieselbe Klasse, die 0.86.1 gerade behoben hatte (eine Zusage an einen Ort, den der Vertrag nicht trägt), nur von `message` in die Zusammenfassung verschoben. Festgelegt: **beide** Formen — stderr im Default, zusätzliche Felder des `summary`-Objekts unter `--json`/`--yaml`, wo [`DC-FA-CLI-004`](#dc-fa-cli-004--ausgabeformate) **mindestens** `filesChecked` und `findingCount` fordert und weitere ausdrücklich zulässt. **(3) Drei Absatz-Grenzen waren beim Editieren zerstört** — eine eingefügte Leerzeile mitten in einem Satz und eine fehlende vor `**Akzeptanzkriterien:**`. Kein Gate sieht das; gefunden hat es der zweite Reviewer. Die Inventur-Zahlen der Zeile 0.86.0 sind weiterhin dort nicht berichtigt — sie stehen in der begleitenden ADR (§Geschichte), jetzt in zweiter, methodisch tragfähiger Fassung | — |
| 0.86.1 | 2026-09-06 | Nachzug nach unabhängigem Review, vor dem Release: **Tatsachenberichtigung und zwei Vertrags-Festlegungen** an [`DC-FA-MENT-001`](#dc-fa-ment-001--erwähnungs-deckung-einer-artefakt-menge-modul-mentions-opt-in) — die Anforderung selbst bleibt in Achse, Bauform und Verdikt unverändert. **(1) Die eigene grüne Gegenprobe war keine.** Die Zeile „die 22 Regelmodule gegen `docs/user/` liefern null Funde" benutzt eine **Literal**-Menge und ist damit von Out-of-Scope (2) derselben Anforderung ausgeschlossen — sie könnte unter ihr nicht laufen. Sie steht jetzt ausdrücklich als **Kalibrierungs-Messung ohne Beleg-Kraft** dort, und an ihre Stelle tritt eine zweite **Pfad**-Menge an einem Fremd-Repo (`scripts/*.sh` + `tools/*.py`: vier Funde bei fünf Mitgliedern). **(2) Die Erkennungsform-Messung war falsch zusammengefasst.** Die Behauptung, Vollpfad und Dateiname lieferten „dasselbe Ergebnis", hält nicht: über **zwölf** Artefakte aus **drei** Repos weichen die Formen **einmal** ab, und die Abweichung ist ein Falsch-Positiv der laxen Form — ein `README.md` im Fremd-Handbuch meint die Projekt-Wurzel, nicht das gleichnamige Artefakt der Soll-Menge. Das stützt den Default `path` **stärker** als die vorige, unhaltbare Fassung: nicht „kein Unterschied", sondern „der einzige gemessene Unterschied ist ein Fehlalarm". **(3) Der einzige Grund-Code hatte keinen Ort im Ausgabevertrag.** [`DC-FA-CLI-004`](#dc-fa-cli-004--ausgabeformate) verlangt für jeden Befund `<pfad>:<zeile>`; `artifact-unmentioned` betrifft ein Artefakt, das die Anforderung „nie geöffnet" nennt. Festgelegt: `file` ist der Artefakt-Pfad, `line` der Platzhalter `1`, `target` das Glob der Ist-Menge. **(4) Ein Akzeptanzkriterium prüfte einen nicht zugesagten Wert.** Die „Zahl der geprüften Dokumente" stand im Befund und hätte nur ins `message`-Feld gekonnt, dessen **Wortlaut** derselbe Vertrag ausdrücklich nicht zusagt; sie steht jetzt in der **Zusammenfassung**. Damit ist zugleich eine offene Bitte des CR eingelöst, die die erste Fassung überging: der saubere Lauf nennt seine Bezugsmenge (`N von M`), statt bloß „0 Befunde" zu sagen. **(5) Zweite überhörte CR-Bitte, als Grenze aufgenommen:** die Zeile, an der die Soll-Menge ein Artefakt führt, gibt es nicht — ein Glob führt seine Mitglieder an keiner Zeile (Out-of-Scope 5). **(6) „inert" war doppeldeutig** und bezeichnete im selben Kriterium einen Abbruch und den byte-identischen Nulllauf; der Abbruch heißt jetzt Abbruch. Die Inventur-Zahlen der Zeile 0.86.0 bleiben stehen und werden in der begleitenden ADR berichtigt — sie tragen die Richtung des Arguments, nicht seine Ziffern | — |
| 0.86.0 | 2026-09-06 | Neue Anforderung [`DC-FA-MENT-001`](#dc-fa-ment-001--erwähnungs-deckung-einer-artefakt-menge-modul-mentions-opt-in) — **Erwähnungs-Deckung** (Modul `mentions`, opt-in) samt neuem Bereichskürzel `MENT` in §3: eine über Pfad-Globs konfigurierte **Soll-Menge** von Artefakten wird gegen eine ebenso konfigurierte **Ist-Menge** von Dokumenten gehalten; gemeldet wird jedes Mitglied, das in **keinem** Dokument vorkommt (`artifact-unmentioned`). **Anlass ist ein eingehender Change Request** des Adopters `ai-harness-init` (`docs/plan/cr/2026-09-06-cr-eingehend-ai-harness-init-rtm-soll-ist.md`, Vorschlag A angenommen), **die Grundlage aber eine Inventur**: zehn Repos unter demselben Wurzelverzeichnis führen das Paar Soll (`spec/lastenheft.md`) und Ist (`docs/user/`), und ihre Soll-Seiten führen **fünf verschiedene ID-Schemata**. Genau daraus folgt die Bauform: Die RTM-Familie ([`DC-FA-CLI-009`](#dc-fa-cli-009--requirements-traceability-matrix), [`DC-FA-XREF-001`](#dc-fa-xref-001--kreuzverweis-konsistenz-zweier-traceability-sichten-tracecross-consistency-opt-in)) misst **verfolgt** und arbeitet über Kennungen; diese Achse misst **erwähnt** und arbeitet über Pfade — schema-frei, damit über alle zehn ohne eine einzige Schema-Angabe tragfähig. **Zwei Merkmale folgen aus Messungen, nicht aus dem CR:** die Ist-Seite ist eine **Menge** (ein Fremd-Repo führt acht Dokumente; wer gegen eines prüft, misst an sieben vorbei), und der Lauf ist **fail-closed bei leerer Prüfmenge auf beiden Seiten** — eine erste Stichprobe meldete „nichts gefunden", nachdem ihr Glob keine Datei getroffen hatte. **Die Erkennungsform ist gemessen entschieden:** an sieben Artefakten aus zwei Repos lieferten Vollpfad und Dateiname **dasselbe** Ergebnis; der Default `path` trägt deshalb das Kollisions-Argument (`README.md` träfe überall), nicht einen Messwert. **Am eigenen Bestand gemessen:** die 22 Regelmodule gegen `docs/user/` liefern **null** Funde, die Menge `tools/**/*.sh` gegen dieselbe Ist-Menge **elf** — und keiner davon ist ein Mangel; die Mengen-Wahl ist damit als Urteil ausgewiesen, nicht als Detail. Begründung in begleitender ADR. **Mit derselben Änderung berichtigt:** die Modul-Aufzählung in [`DC-FA-CLI-002`](#dc-fa-cli-002--regelmodul-auswahl) nannte 20 Module und ließ `workflows` und `reviews` aus, obwohl beide seit 0.83.0 bzw. 0.84.0 eigene Anforderungen tragen — und dieses Kopf-Feld stand auf 0.84.0, während die Historie darunter bereits 0.85.0 führte — der Kopf-Bump unterblieb bei jenem Eintrag und fiel seither nicht auf. Beide sind Deklarations-Drift derselben Klasse, die diese Anforderung beschreibt, und kein Gate deckt sie | [CR `ai-harness-init` 2026-09-06](../docs/plan/cr/2026-09-06-cr-eingehend-ai-harness-init-rtm-soll-ist.md) |
| 0.85.0 | 2026-09-03 | [`DC-FA-PLAN-001`](#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in): **fünfte Fähigkeit, additiv zur vierten** — Register-Deckung im **Verzeichnis-Modus** (`planning.observations.dir`). Statt einer Tabellen-Datei prüft die Fähigkeit gegen eine Verzeichnis-Ablage: eine zitierte Kennung `<pfad>` gilt als nachgewiesen, wenn `<dir>/<pfad>/observation.md` existiert. `.register` und `.dir` schließen sich aus (Exit 2 beim Konfigurations-Laden). **Anlass:** die adoptierte Baseline gestaltet ihr eigenes Beobachtungs-Register komplett neu (Tabelle → Verzeichnis, Kennung wird Pfad, abgeleiteter statt gepflegter Zähler); die vierte Fähigkeit bleibt unverändert für Rückwärtskompatibilität und den eigenen Zwischenzustand (der Bestand migriert erst mit einem Folge-Slice). Kein neuer Grund-Code — derselbe `observation-unregistered` wie im Tabellen-Modus | — |
| 0.84.0 | 2026-09-03 | Neue Anforderung [`DC-FA-RVW-001`](#dc-fa-rvw-001--review-report-deckung-modul-reviews-opt-in) — **Review-Report-Deckung** (Modul `reviews`, opt-in): jeder `done/`-Slice mit einer Review-Zusage (DoD-Haken, dessen Zeile „unabhängiger Review" nennt, jede Bullet-Form, Haken-Zustand egal) braucht mindestens einen Report unter einem konfigurierten Verzeichnis mit derselben `slice-<NNN>`-Kennung im Dateinamen. **Anlass ist eine ausdrücklich benannte Lücke eines vorherigen `structure`-Wächters**, der nur den **offenen** DoD-Haken deckt, nicht die Deckung zweier Mengen zwischen zwei Verzeichnissen — das sei eine neue Fähigkeit und gehöre in einen eigenen Anlauf. **Am eigenen Bestand gemessen:** fünf reale Funde, davon zwei mit
**geschlossenem** Haken — für `structure`s Wächter unsichtbar, weil der Haken
gesetzt ist. Bloßes „Review" wäre als Phrase zu breit gewesen (ein realer Fund trägt „Adaptions-Review", ein anderes, selbst-dokumentiertes Konzept ohne externen Report); die engere Phrase „unabhängiger Review" trägt exakt die gemessene Konvention. Kein rekursiver Scan — ein archivierter Slice-Stub trägt keine DoD mehr und fällt natürlich aus der Kandidatenmenge. Fail-closed bei leerer Kandidatenmenge, **nicht** bei null gefundenen Zusagen unter vorhandenen Kandidaten (ein junger Bestand ohne jede Zusage ist legitim). Begründung in begleitender ADR | — |
| 0.83.0 | 2026-09-02 | [`DC-FA-WF-001`](#dc-fa-wf-001--deklarations-konsistenz-von-workflow-referenzen-modul-workflows-opt-in): dritter Grund-Code `uses-pin-tag-conflict` — derselbe SHA trägt innerhalb der Scan-Menge **überall denselben** Tag-Kommentar, sonst ein Befund je beteiligter Zeile. **Anlass ist ein eingehender CR** der Schwester-Anwendung `a-check` (`docs/plan/cr/2026-08-30-cr-a-check-uses-tag-kohaerenz.md`): ihr eigenes Bash-Sensor-Äquivalent fand denselben SHA zweimal gepinnt mit unterschiedlichem Tag-Kommentar, einmal innerhalb einer Datei, einmal dateiübergreifend — über die GitHub-API aufgelöst (`v4.2.0` korrekt, `v3.6.0` falsch). **Die tragende Neuerung ist dateiübergreifend** — die erste Bedingung des Moduls, die nicht je Datei urteilt, sondern über die gesamte Scan-Menge gruppiert. **Am eigenen Bestand gemessen:** `.github/workflows/` liefert **0** Konflikte (3 distinkte SHAs, je genau ein Tag-Kommentar; `actions/checkout` 5× mit identischem Kommentar — Wiederholung löst keinen Befund aus). **Benannte Grenze:** zwei legitime, aber textuell verschiedene Tags auf demselben Commit (Major- neben Patch-Release) lösen denselben Befund aus wie ein echter Fehler — die Unterscheidung wäre ein Versions-Kompatibilitäts-Urteil, keine Deklarations-Prüfung, und bleibt bewusst außerhalb. Kein neues Konfigurations-Feld — dieselbe Aktivierungs-Schranke wie `uses-pin-untagged`. Begründung in begleitender ADR | — |
| 0.82.0 | 2026-09-01 | [`DC-FA-CLI-001`](#dc-fa-cli-001--aufruf-und-scan-wurzel) und [`DC-FA-CLI-010`](#dc-fa-cli-010--makefile-fragment-ausgeben): **zweite Handbuch-URL-Form** neben der bestehenden — die rohe `raw.githubusercontent.com/…/refs/heads/main/…`-Form neben der gerenderten `github.com/…/blob/main/…`-Form, in beiden Ausgaben. **Anlass ist eine Adressaten-Lücke:** Hauptleser beider Ausgaben ist ein Code-Agent, kein Mensch im Terminal, und für ihn ist die gerenderte Seite die schlechtere Quelle — **siebenfache Nutzlast** für identischen Inhalt (gemessen: 174,6 KB roh gegen 1,2 MB gerendert) und **verlorene Markdown-Linkziele** (`[v0.71.1](../../version.md#v0.71.1)` roh gegen bloßes `v0.71.1` gerendert). Das übliche Argument „Agenten können `blob` nicht lesen" trifft **nicht** zu; entscheidend sind die zwei genannten Achsen, nicht Lesbarkeit. **Was hier nicht umgedreht wird:** der Zweig bleibt `main`, ohne Versionsangabe, in beiden Formen — dieselbe mit 0.77.0 begründete Entscheidung. Kein neues Verhalten jenseits der zweiten Zeile, kein Grund-Code | — |
| 0.81.0 | 2026-08-31 | [`DC-FA-PLAN-001`](#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in): **vierte** Fähigkeit `planning.observations` (opt-in innerhalb des opt-in Moduls) — die eine **urteilsfreie** Richtung der Register-Paarung: eine **zitierte** Beobachtungs-Kennung hat eine Zeile im Register, sonst `observation-unregistered`. Die Umkehrung bleibt ausgeschlossen, weil die meisten Zeilen unter der Verkörperungs-Schwelle stehen und nirgends zitiert sind. **Die tragende Festlegung ist die Erkennungs-Form, und sie ist gemessen:** gezählt werden **Prosa und Linktext**, ein reines Inline-Code-Span nicht — am eigenen Bestand stehen **366** echte Zitate als Link **mit** Backticks im Linktext, während beide gefundenen Beispiel-Nennungen reine Code-Spans sind; eine Regel „Inline-Code zählt nicht" (wie bei der Platzhalter-Bedingung) übersähe genau die Zitate. Deklarierend ist **nur die erste Zelle** einer Tabellenzeile, sonst deklarierte sich jede Quer-Referenz selbst. Scan-Menge und Kennungs-Gestalt sind konfigurierbar, die **Richtung** nicht; die Scan-Mengen-Grenze steht ausdrücklich in der Anforderung ([`AGENTS.md` §3.8](../AGENTS.md#38-ein-modul-verspricht-nur-über-das-was-es-scannt)). **Drei fail-closed-Ränder**, darunter der vertippte `dirs`-Eintrag: er liefert bei manchen Adaptern eine **leere Liste** statt eines Fehlers, und die Fähigkeit ginge still inert — gemessen am In-Memory-Adapter der Kern-Tests. Vor dem Scharfschalten gemessen: eigener Bestand **0** Befunde, konstruierte Kennung als Link **1**, dieselbe als Code-Span **0**. Begründung in begleitender ADR | — |
| 0.80.0 | 2026-08-31 | Change Request (Auftraggeber): [`DC-FA-CLI-010`](#dc-fa-cli-010--makefile-fragment-ausgeben) (`--print-mk`-Fragment) um ein **dreizehntes** Target erweitert — `doc-usage` exponiert den Hilfe-Modus aus [`DC-FA-CLI-001`](#dc-fa-cli-001--aufruf-und-scan-wurzel) als Fragment-Target, damit der Konsument die Oberfläche des gepinnten Image erreicht, ohne sich den `docker run`-Aufruf zusammenzusetzen. Dieselbe Bauform wie 0.27.0 (`doc-doctor`/`doc-repair`): ein **bestehender** Modus bekommt eine Oberfläche, kein neues Verhalten — additiv, kein ADR. **Recipe-Echo unterdrückt** wie bei `doc-repair` und `doc-help`, weil die Ausgabe die Nutzlast ist; **und die Hilfe erscheint auf `stderr`, nicht auf stdout** (gemessen: 0 Byte stdout, 2488 Byte stderr, Exit 0) — eine Eigenschaft des CLI, die das Target erstmals bequem erreichbar macht und deshalb hier benannt gehört. **Namens-Entscheid:** `doc-usage`, nicht `doc-check-help` — `doc-help` ist die Make-Ebene (Liste der Targets), `doc-usage` die Werkzeug-Ebene; die zwei Ebenen liegen im Namen auseinander statt in vier Buchstaben. **Dabei mitkorrigiert:** die Modus-Aufzählung des Boundary-Kriteriums sprang von `doc-targets` direkt zum Satzende und ließ `doc-structure` aus — dieselbe Enumerations-Drift, die diese Historie für diese Stelle in 0.37.1 und 0.57.1 schon protokolliert hat und die parallel in der Spezifikation saniert wurde | — |
| 0.79.0 | 2026-08-30 | [`DC-FA-STRUCT-001`](#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in): neue Bedingung **`max-open-tasks`** (int ≥ 0, opt-in) — Obergrenze der **offenen** Task-Items eines Abschnitts, gezählt auf den **rohen** Zeilen, Grund-Code `section-tasks-open`. **Der Grund ist die absatzweise Inline-Code-Paarung:** `max-tasks` und `forbid-pattern` lesen den bereinigten Text, und ein einzelner überzähliger Backtick macht den Rest des Absatzes unsichtbar. Für Prosa ist dieser Preis richtig; für eine Zusage, die eine **Closure-Vorbedingung** trägt, kippt er — ein Wächter, den ein Tippfehler abschaltet, meldet grün, wo er nichts gesehen hat. **Gezählt wird über die Modul-Lexik**, nicht über ein Konfigurations-Muster: alle vier Listen-Marker, eingerückt und mit Tab-Trenner, verengt auf die leere Box; ein Konfigurations-Muster deckt nur die Form, die sein Autor aufschrieb. **Ein Befund je Item auf seiner Zeile**, die ersten `max-open-tasks` in Dokument-Reihenfolge sind erlaubt. **Drei Grenzen sind gemessen benannt:** der Fence bleibt außen vor, eine **einzeilige** Inline-Spanne meldet nicht und eine **mehrzeilige** zählt mit, und Blockquote bzw. Tabulator in der Box zählen für **keine** der beiden Bedingungen (Eigenschaft der geteilten Lexik). Dabei korrigiert: der Tabellenkopf sprach von **zwei** Bedingungen, die einen anderen Text lesen — es sind **vier**. `max-tasks` bleibt unverändert. Ohne den Schlüssel byte-identisches Verhalten. Begründung in begleitender ADR | — |
| 0.78.0 | 2026-08-30 | [`DC-FA-STRUCT-001`](#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in): die Nullmengen-Härte von `exempt-section-pattern` bekommt einen **erklärten Ausnahmefall** — `exempt-expect-count` (int ≥ 0, opt-in, nur mit dem Muster). **Anlass ist ein eingehender CR** desselben Adopters, aus der Anwendung des vorigen: er grandfathert 19 Anforderungen in einer Datei mit genau 19 passenden Abschnitten, und die Regel meldete rot, wo sein abgelöstes Skript `0 neue, 19 grandfathered` mit Exit 0 meldete — **das Modul machte mehr rot als der Sensor, den es ablöst**. Die Härte bleibt richtig, ihre Reichweite war zu weit: sie trifft ein **generisches** Muster, nicht ein **aufzählendes**, das 19 Kennungen einzeln nennt und nur **veralten** kann. **Zwei Zustände teilten sich einen Grund-Code** — der Konfigurationsdefekt (der Selektor trifft nichts) und der Bestandszustand (die Ausnahme nimmt alle); die Trennung ist jetzt gezogen, und der Defekt bleibt `section-missing`. **Ein neuer Grund-Code `section-exempt-mismatch`**, weil die Reparatur eine andere ist: *Aufzählung oder Zahl nachziehen* statt *Selektor korrigieren*. **Die Drift ist beidseitig und unabhängig von einer Restmenge** — eine erweiterte Aufzählung ohne nachgezogene Zahl ist dieselbe Lücke wie eine veraltete, und eine einseitige Prüfung wäre ein halber Wächter. **Eine deklarierte Null bedeutet etwas** (*„das Muster soll heute noch nichts treffen"*) und bleibt von einem abwesenden Schlüssel unterscheidbar. Zwei neue Config-Ränder: ohne Muster und < 0. **Die Form weicht vom Antrag ab, und der Grund ist gemessen:** der Absender beantragte `exempt-may-empty: true` mit der Sichtbarkeit in `--doctor` und nannte den Preis „schwächer" — der Preis ist nicht „schwächer", sondern **unbestimmt**: `--doctor` läuft in keinem Gate dieses Repos, und das per `--print-mk` verteilte `doc-doctor`-Target ([`DC-FA-CLI-010`](#dc-fa-cli-010--makefile-fragment-ausgeben)) ist ein Target, kein Gate-Lauf — ob ein Konsument es in seine Gate-Kette hängt, weiß dieses Repo nicht. Die gewählte Form hängt an dieser Unbekannten nicht. Eine **Deklaration** statt einer Erlaubnis hält die Prüfung im Gate-Lauf und macht genau das laut, was der Absender als einziges Risiko benennt. Ohne den Schlüssel byte-identisches Verhalten. Begründung in begleitender ADR | — |
| 0.77.0 | 2026-08-30 | [`DC-FA-CLI-001`](#dc-fa-cli-001--aufruf-und-scan-wurzel) und [`DC-FA-CLI-010`](#dc-fa-cli-010--makefile-fragment-ausgeben): **beide Ausgaben nennen das Benutzerhandbuch mit voller URL** — die Hilfe als eigene Trailer-Zeile, das erzeugte `d-check.mk` im Kopfkommentar. **Anlass ist eine Lücke, die gemessen ist:** beide Ausgaben trugen **null** URLs und verwiesen ausschließlich auf **andere Ausgaben** (`--print-config`/`--suggest-config` bzw. die Release-Notes); wer d-check aus dem Werkzeug heraus kennenlernt, fand den aufgabenorientierten Einstieg nicht. Beim Fragment wiegt das schwerer als bei der Hilfe: es reist in ein **fremdes** Repo, und sein Kopf ist der einzige Ort, an dem ein Zeiger dauerhaft mitfährt. **Die URL zeigt auf den Hauptzweig, nicht auf eine Version, und das ist die Entscheidung:** eine versionierte Form wäre eine **neue Release-Prep-Fläche** — und zwar eine, die grundsätzlich kein Sensor dieses Repos erreichen kann: der Fundort ist eine **Go-Konstante**, und d-check scannt ausschließlich Markdown. Der naheliegende Vergleich mit [`DC-FA-VER-001`](#dc-fa-ver-001--versions-pin-konsistenz-modul-versions-opt-in) trägt dabei **nicht**: dessen Muster ist frei konfigurierbar, und dass dieses Repo es nur auf `ghcr`-präfixierte Pins richtet, ist eine Eigenschaft seiner `.d-check.yml`, nicht der Anforderung. **Der Preis ist benannt statt verschwiegen:** wer ein älteres Image fährt, liest ein neueres Handbuch — und eine URL im Werkzeug ist ein Versprechen über ein fremdes System, das **kein** Gate dieses Repos hält (`external` ist strikt opt-in, die Zeichenkette steht zudem unverbunden ein zweites Mal in `packaging/dockerhub/overview.md`). **Kein fremdsprachiger Marker:** anders als `README.md`, das englisch ist und das Handbuch als *(German)* führt, sind Hilfe und Fragment **selbst deutsch** — sie nennen die Sprache trotzdem, nur in eigener Sprache (*„aufgabenorientiert, deutsch"*). Kein neues Verhalten, keine neue Option, kein Grund-Code — zwei Textzeilen und zwei Akzeptanzkriterien | — |
| 0.76.0 | 2026-08-30 | [`DC-FA-STRUCT-001`](#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in): eine Regel darf ihre **Grundmenge erklären** — `tasks-ignore-pattern` nimmt Task-Items aus der `max-tasks`-Zählung, `exempt-section-pattern` nimmt **Abschnitte** aus der Regel. Beide **verkleinern** nur, beide sind opt-in, beide tragen **keinen** neuen Grund-Code; ohne sie ist das Verhalten byte-identisch. **Anlass ist ein eingehender CR** eines Adopters (`docs/plan/cr/2026-08-30-…`), und er gilt hier nachgemessen genauso: `max-tasks: 3` über die **89** DoD-Abschnitte dieses Repos (in 175 Slice-Plänen) liefert **80** `section-oversized` bei **444** Task-Items — der Bestand ist regelkonform, der Zähler misst das Falsche, und die Slice-Vorlage der Baseline liefert den Defekt mit aus. **Zwei Defekte des Antrags sind dabei gemessen und behoben:** das freie Beispiel-Muster nimmt **zwei** echte Liefer-Zusagen mit — und **dasselbe Muster verankert** trifft nur noch ein einziges Item, das ebenfalls eine ist; tragfähig ist erst ein Muster, das **verankert ist und auf Text zielt, den die Bereinigung übrig lässt** (26 Treffer, kein falscher), und seine erste Alternative trifft **null** von 444 Items, weil die Zählung den **bereinigten** Text liest und die Wendung durchgängig in Inline-Code steht — was fence-treu gezählt wird, ist auch fence-treu ignorierbar. **Die beiden Muster sehen deshalb verschiedene Zeichenketten, und das ist die Entscheidung:** `exempt-section-pattern` dieselbe Zeile wie `section-pattern` (samt `#`-Folge, sonst wäre ein analog geschriebenes Muster still wirkungslos), `tasks-ignore-pattern` den **Item-Text** hinter der Checkbox (sonst wäre die verankerte Form unschreibbar). **Die Überdeckung ist sichtbar:** die Meldung nennt die Zahl der ignorierten Items, auch bei null — mit der benannten Grenze, dass sie nur greift, solange die Regel meldet. **Leert `exempt-section-pattern` die Abschnitts-Menge ⇒ `section-missing`** wie bei `exempt-paths`, und es läuft **vor** der Kardinalitäts-Prüfung. Zwei neue Config-Ränder: nicht kompilierendes RE2 je Schlüssel und `tasks-ignore-pattern` **ohne** `max-tasks`. **Der Schlüssel heißt bewusst nicht `exempt-sections`:** `-pattern` bedeutet in diesem Modul RE2, und `exclude-sections` ist in `vcs` und `sources` als **Liste literaler** Überschriften vergeben. Begründung in begleitender ADR | — |
| 0.75.0 | 2026-08-29 | [`DC-FA-CLI-004`](#dc-fa-cli-004--ausgabeformate) und [`DC-FA-STRUCT-001`](#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in): die **Erläuterung eines Befunds** (das Befund-Feld `message`) erreicht den Menschen — als **vierte** tab-getrennte Spalte der Befund-Zeile, **nur wenn gefüllt**, und als eigene Zeile in `--doctor`. **Der Befund bleibt EINE Zeile:** die Zusage *„ein Befund pro Zeile"* und das zählende Akzeptanzkriterium bleiben unberührt, ein Befund ohne Erläuterung ist byte-identisch zu vorher. **Gemessen war der Anlass:** **21 von 23** Regel-Einstiegs-Dateien setzen das Feld (ungedeckt nur `hostpaths` und `spans`), und gerendert wurde es für Menschen nirgends — es erreichte ausschließlich `--json`/`--yaml`. **Die vierte Spalte ist gegen fremden Text abgesichert:** eine Erläuterung stammt aus der Konfiguration oder aus dem geprüften Material (`commits` trägt den Commit-Betreff); ein `hint` mit Tab oder Zeilenumbruch wird **abgewiesen** (Exit 2), und der Reporter ersetzt beides im modul-eigenen Weg durch ein Leerzeichen — sonst wäre die Zusage „ein Befund pro Zeile" über einen Text brechbar, den das Werkzeug nicht kontrolliert. Neu ist außerdem `structure[].hint`: eine Regel **verfasst** ihre Erläuterung selbst und sagt damit, welche **Zusage** sie hütet, während der Grund-Code die **Art** des Defekts sagt; sie gewinnt gegen die modul-eigene Meldung, **außer** bei den **drei** Befunden, die keine Bedingung verletzen (unlesbarer Dateibaum, leer laufende Regel, unlesbare Einzeldatei — dort hat die Regel nicht gemessen). Ein explizit leerer `hint` ⇒ Exit 2. **Abgegrenzt gegen den Fix-Kandidaten** ([`DC-FA-CLI-007`](#dc-fa-cli-007--diagnose-modus)): der ist **abgeleitet** und speist `--repair`, der Hinweis ist **verfasst** und wird nie angewendet. Begründung in begleitender ADR | — |
| 0.74.0 | 2026-08-29 | Neue Anforderung [`DC-FA-WF-001`](#dc-fa-wf-001--deklarations-konsistenz-von-workflow-referenzen-modul-workflows-opt-in) (Modul `workflows`, opt-in) samt neuem Bereichskürzel `WF` in §3: die `uses:`-Referenzen von CI-Workflows tragen **zwei** Deklarations-Zusagen — die fremde Referenz einen vollen 40-stelligen SHA mit Tag-Kommentar (`uses-pin-missing`/`uses-pin-untagged`), die **lokale** ein existierendes Ziel (`uses-local-missing`) **und** einen aufrufenden Job, der die geforderten Rechte führt (`uses-local-perms-undeclared`/`uses-local-perms-narrow`); unlesbares YAML ist ein Befund (`workflow-unparsable`), kein Übersprung. **Die Anforderung entsteht aus einem belegten Ausfall:** ein Job erbte `permissions: {}` vom Workflow-Kopf, sein lokales Ziel verlangte `contents: read`, und der ganze Lauf brach vor dem ersten Job ab — während das damalige Skript-Gate grün meldete. **Sie beantwortet die Grenz-Frage ausdrücklich:** das Modul liest die **Ziele** lokaler Referenzen, die es nicht scannt, und dieselbe Zusage gilt dort. Die Scan-Menge ist **konfigurierbar** (`workflows.dir`), weil der Ort CI-System-spezifisch ist; ohne sie ist das Modul inert. Löst die Mechanik des früheren Harness-Skripts ab. Begründung in begleitender ADR | — |
| 0.73.0 | 2026-08-29 | [`DC-FA-STRUCT-001`](#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in): die **tabellenbezogenen Bedingungen** stehen jetzt unter **einer Klammer** `table` (`order`, `order-column`, `column[]`), und die Zellengrenzen sind eine **Liste je Spalte** statt eines Schlüssel-Tripels je Regel. **Anlass war der eigene Bestand:** vier Spalten desselben Abschnitts kosteten vier Regeln mit viermal wortgleichem `files`/`section` — die Redundanz war die Form, die jede künftige Mehrspalten-Zusage geerbt hätte. Zugleich behoben ist ein **Namens-Defekt**: `cell-max-column` benannte die Spalte und schaltete die Bedingung scharf, trug aber `max` im Namen — auch dort, wo nur eine Untergrenze stand (der eigene Bestand belegte genau das). Die fünf flachen Vorgänger-Schlüssel sind **entfallen** und werden mit dem **neuen Ort** abgewiesen (Exit 2), nicht still ignoriert und nicht mit der generischen Unbekannt-Feld-Meldung des Decoders. **Zwei neue Config-Ränder**, die erst die Liste möglich macht: eine leere `table`-Klammer und derselbe Spaltenname zweimal. **Keine Verhaltensänderung an einem Befund:** Grund-Codes, Zeilen-Zuordnung und die Ziel-Form `… :: Spalte <name>` bleiben, wie sie waren — was sich ändert, ist, wer die Spalte trägt: nicht mehr die Regel-Identität, sondern das Befund-Ziel. Begründung in begleitender ADR | — |
| 0.72.0 | 2026-08-28 | [`DC-FA-STRUCT-001`](#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in) um die **Zellenlängen-Bedingung** erweitert (`cell-max-column`/`cell-max-chars`, neunte Bedingung, opt-in; Erweiterung statt neues Kürzel nach dem etablierten Schnitt-Kriterium — Einzelmodul-Frage ⇒ bestehende Anforderung ändern): jede Zelle einer **benannten** Spalte trägt höchstens N **Zeichen**, gemeldet auf **ihrer** Zeile. Zwei neue Grund-Codes `section-cell-oversized`/`section-column-missing`, vier neue fail-closed Config-Ränder. **Die Spalte wird über ihren Kopfzeilen-Namen adressiert, nicht über eine Position:** eine eingefügte Spalte verschöbe eine Positions-Angabe **still**, ein umbenannter Kopf meldet **laut** — dieselbe Wahl, die die achte Bedingung bei den Überschriften traf. Anlass ist ein gemessener Bestand: eine Titel-Spalte mit Median 442 und Maximum 2206 Zeichen neben H1-Titeln von Median 77, wodurch eine als **derivativ** deklarierte Sicht zur zweiten, driftfähigen Quelle wurde. **Ein `forbid-pattern` konnte die Länge ausdrücken und taugte trotzdem nicht:** sein Befund nennt den Abschnitt statt Zeile und Spalte, er hängt an der Form einer Nachbarzelle, und eine Zelle mit einer Pipe entkam ihm — dieselbe Bauform, die dieses Repo zuletzt zugunsten einer `structure`-Regel aufgegeben hat. **Mit-Wirkung auf drei Bestands-Flächen:** die Zell-Zerlegung des Produkts ist jetzt **eine** statt zwei — escape- und backtick-bewusst (`\|` ist ein Zeichen, kein Trenner) —, womit die dazu benannte Grenze der Chronologie-Bedingung und die von `planning.waves` **entfällt** statt vererbt zu werden; kein Grund-Code und keine Befund-Form dieser beiden ändert sich. Zugleich sagt die Befund-Form jetzt zu, dass die drei zeilen-gebundenen Bedingungen auf **der Zeile melden, an der repariert wird**, und nur im Leerlauf auf die Überschrift zurückfallen — das galt seit der siebten Bedingung und stand so nicht da. Begründung in begleitender ADR | — |
| 0.71.0 | 2026-08-27 | [`DC-FA-DIST-002`](#dc-fa-dist-002--docker-hub-spiegel) sagt die Gleichheit jetzt am **Config-Digest** zu statt am **Manifest**-Digest — die Vorfassung war **am Bestand widerlegt**: derselbe lokale Bild-Push liefert je Registry verschiedene Manifest-Digests (gleicher `mediaType`, gleicher Config-Digest, aber neu komprimierte Layer-Blobs; drei von drei geprüften Tag-Paaren des Schwester-Repos). Die fail-closed-Prüfung der Vorfassung hätte damit **jedes** Release gebrochen. Der Config-Digest ist die Identität des Bild-**Inhalts** und registry-stabil; gelesen wird er aus **beiden Registries**, nicht aus dem lokalen Daemon — zwei aus demselben lokalen Bild abgeleitete Werte wären trivial gleich, und ein Vergleich, der nicht fehlschlagen kann, prüft nichts. **Neu ausgesprochen:** der Manifest-Digest ist registry-lokal, ein `docker.io`-Pin nimmt den Docker-Hub-Digest — verschwiegen wäre das eine Falle, deshalb steht es in der Beschreibung und im Out-of-Scope. **Negative-Kriterium geschärft:** der Abbruch erfolgt **vor** dem Spiegel-Push, weil eine `uses:`-Login-Action mit ihrem eigenen Text scheitert und eine nachgelagerte Meldung nie anliefe. **Out-of-Scope präzisiert:** die Hub-Beschreibungsseite wird aus dem Repo gesetzt, ihr Fehlschlag lässt das Release grün — die Prüfung ihres Zeichen-Limits wandert dafür in `make gates`, wo sie beim Schreiben greift statt beim Veröffentlichen. Anlass: unabhängiger Review. Begründung in begleitender ADR | — |
| 0.70.0 | 2026-08-27 | Neue Anforderung [`DC-FA-DIST-002`](#dc-fa-dist-002--docker-hub-spiegel): jedes nach GHCR veröffentlichte Image wird zusätzlich als `docker.io/pt9912/d-check` **gespiegelt** — dasselbe Bild unter denselben Tags, **kein zweiter Bau**. Prüfgröße ist der **Manifest-Digest**; er ist auf beiden Registries gleich, und damit trägt ein `docker.io`-Pin so weit wie ein `ghcr.io`-Pin. GHCR bleibt die **Quelle**, die Richtung ist Teil der Zusage, und die Tagging-Disziplin ist die von [`DC-FA-DIST-001`](#dc-fa-dist-001--docker-image) (volle Semver-Tags, `:latest` nur stabil). **Fail-closed, und das ist die eigentliche Entscheidung:** eine fehlgeschlagene Spiegelung ist ein fehlgeschlagenes Release, auch wenn GHCR bereits trägt — der Preis ist die Bindung an eine fremde Verfügbarkeit, ausdrücklich gewählt gegen die fail-open-Variante, die ein Schwester-Repo fährt. Damit die Teil-Veröffentlichung nicht geraten werden muss, verlangt das Negative-Kriterium, dass die Meldung den bereits veröffentlichten GHCR-Stand **benennt**. Zugleich **geändert**: der Out-of-Scope-Satz von [`DC-FA-DIST-001`](#dc-fa-dist-001--docker-image) schloss *„Distributionswege jenseits GHCR"* aus und hätte diese Anforderung verboten; er ist auf die verbleibenden Wege (Homebrew, Paketmanager, Release-Binaries) zurückgeschnitten, statt stillschweigend überholt zu werden. **Nicht** zugesagt: weitere Registries, ein vom GHCR-Bild abweichender Hub-Bau, der Inhalt der Hub-Beschreibungsseite (er wird aus dem Repo gesetzt, ist aber nicht Teil der Zusage — sein Fehlschlag lässt das Release grün). Anlass: Auftraggeber. Begründung in begleitender ADR | — |
| 0.69.0 | 2026-08-27 | Die **Form** des Zeilen-Markers folgt der **Kommentar-Lexik seiner Eingabe** und ist damit je Konsument verschieden. Bei [`DC-FA-CODE-001`](#dc-fa-code-001--explizite-pfade-in-inline-code-modul-codepaths-opt-in) und [`DC-FA-ID-001`](#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids) — Eingabe ist Markdown-Prosa — muss er in einem **HTML-Kommentar** stehen; eine **blanke** Erwähnung wirkt nicht mehr. Bei [`DC-FA-DIAG-001`](#dc-fa-diag-001--kennungs-konsistenz-in-diagramm-fences-modul-diagrams-opt-in) bleibt er ein **Token** — das ist eine **ausdrückliche Festlegung der Spezifikation** (in einem `mermaid`-Fence bildet die Diagramm-Sprache den Kommentar; eine Lexik je Fence-Sprache wäre ein Grammatik-Parser) —, und bei [`DC-FA-VER-001`](#dc-fa-ver-001--versions-pin-konsistenz-modul-versions-opt-in) ebenso, weil es alle Zeilen sprachgemischt liest. Damit ist die **blanke** Erwähnung in Prosa entschärft; die in Backticks trug schon 0.68.0 über die **Lage**. Die Bedingung ist **monoton verengend** — sie kann keinen neuen stillen Grün-Pfad erzeugen —, aber sie entschärft nicht *jede* Form: eine escapte oder in einem eingerückten Code-Block stehende Erwähnung wirkt weiter. **Im Bestand kostenlos, und der Grund dafür ist eng:** von **66** wirksamen Markern über 558 Dateien tragen **65** die Form bereits; der 66. ist eine Erwähnung in Backticks, die nur durch das Paritäts-Leck wirkt (benannte Grenze der Vorfassung) und in einem Verzeichnis liegt, das beide Konsumenten datei-weit ausnehmen. Der Repo-Lauf **konnte** also nichts finden — der einzige Zähne-Beleg ist die konstruierte Gegenprobe. Einen **baren** wirksamen Marker gibt es im Bestand nicht. **Konservativ:** ein `>` im Kommentar vor dem Marker lässt ihn nicht gelten (verpasster Marker = Falsch-Rot und laut; erfundener = stilles Grün). Neues Akzeptanzkriterium (Boundary) bei **beiden** Anforderungen. **Preis, ausgewiesen:** wer den Marker setzt, muss wissen, für welches Modul. Begründung in begleitender ADR | — |
| 0.68.0 | 2026-08-27 | Der **Zeilen-Marker** `d-check:ignore` wirkt bei [`DC-FA-CODE-001`](#dc-fa-code-001--explizite-pfade-in-inline-code-modul-codepaths-opt-in) und [`DC-FA-ID-001`](#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids) nur noch **außerhalb** von Fenced-Blöcken **und außerhalb von Inline-Code** — in Backticks ist er eine Erwähnung. Bei [`DC-FA-VER-001`](#dc-fa-ver-001--versions-pin-konsistenz-modul-versions-opt-in) und [`DC-FA-DIAG-001`](#dc-fa-diag-001--kennungs-konsistenz-in-diagramm-fences-modul-diagrams-opt-in) bleibt die Erkennung **roh**, als benannte Skopierung: ihre Eingabe ist keine Prosa (alle Zeilen inkl. Fences bzw. die Zeilen **innerhalb** eines Fence), dort ist ein Backtick literaler Inhalt. Anlass ist ein gemessener stiller Grün-Pfad: von **249** Marker-Prosa-Zeilen über **553** getrackte Dateien tragen **183** ihn nur in Inline-Code (**66** wirken), und der Angleich legt **fünf echte** Befunde frei — Zeilen dieses Dokuments, die das Ventil beschreiben und sich dadurch selbst ausnahmen; sie tragen jetzt einen **gesetzten** Marker. **Erweiterung, kein Ersatz** — die Ventil-Wirkung, die Achsen-Präzedenz und alle Grund-Codes bleiben unverändert; kein Test hatte die alte Roh-Lesung je behauptet. Neues Akzeptanzkriterium (Boundary) mit Gegenprobe in beide Richtungen. **Benannte Grenze:** die **Form** des Markers bleibt ungeregelt — er gilt als gesetzt, sobald die Zeichenkette außerhalb von Code steht, auch ohne Kommentar-Klammer (im Bestand trägt genau **einer** der 66 wirksamen Marker die bare Form). Begründung in begleitender ADR | — |
| 0.67.0 | 2026-08-27 | [`DC-FA-CITE-001`](#dc-fa-cite-001--verbatim-zitat-verifikation-modul-citations-opt-in) sagt jetzt zu, **was als Direktive gilt**: sie wirkt nur außerhalb von Fenced-Blöcken **und außerhalb von Inline-Code** — die Syntax in Backticks ist eine Erwähnung —, während der **Zitattext** ausdrücklich **roh** verglichen wird. Anlass ist ein gemessener Zustand: über 544 getrackte Dateien tragen **25** Zeilen einen geöffneten Marker, **24** davon in Inline-Code (20 malformt, weil sie die Syntax dokumentieren), **eine** im Fence, **keine** frei; **null** ist eine produktive Direktive — und weil ein malformter Marker fail-closed den ganzen Lauf abbricht, war das Modul **nicht aktivierbar**. Eine Doku-Konvention wäre kein Ausweg gewesen: 12 der 25 liegen in fünf Dateien, die per Regel unantastbar sind. **Zwei** neue Akzeptanzkriterien (Boundary), je mit Gegenprobe. **Erweiterung, kein Ersatz** — der Zitat-Vergleich, die Fail-closed-**Regel** und alle Grund-Codes bleiben unverändert; die **Menge**, die die Regel trifft, fällt von 25 auf null, und genau das ist der Zweck. Ohne aktives Modul ist jeder Befundsatz weiterhin byte-identisch. **Drei Grenzen benannt:** eine echte Direktive wird verschluckt, sobald eine Code-Spanne desselben **Absatzes** sie umschließt; ein Pfad in Backticks fällt fail-closed; und das Strippen kann eine Direktive auch **erzeugen**. Zusätzlich ausgewiesen: die **Ziel-Seite** trägt keine dieser Zusagen (roh, typunabhängig, außerhalb von `scan.ignore`), und die **Ventil-Direktive** wird weiterhin roh erkannt — dieselbe Frage hat im Produkt derzeit zwei Antworten. Begründung in begleitender ADR | — |
| 0.66.0 | 2026-08-26 | [`DC-FA-MTX-003`](#dc-fa-mtx-003--token-basierte-referenz-richtung-mit-provenance-marker-modul-matrix) sagt das **Token-Ziel** zu: eine Klasse darf ein `token`-Muster **ausschließlich** tragen, ohne Pfade — sie hat dann keine Mitglieder, ihr Gegenstand ist eine Zeichenkette, und als **Quelle** einer Regel kann sie nie feuern. Zwei Akzeptanzkriterien decken beide Richtungen. Die Glossar-Definition der **Dokumentklasse** ist entsprechend **geweitet** (Regelfall Pfad-Muster, dazu das Token-Ziel) statt einen Gegenbegriff danebenzustellen: so bleibt jede Bestandszeile wahr, die von Dokumentklassen spricht. **Kein Verhaltens-Delta:** die Fähigkeit bestand in der Umsetzung, war aber nicht zugesagt | — |
| 0.65.4 | 2026-08-25 | **Form eines Verweises, keine Anforderungs-Änderung.** Eine Historie-Zeile nannte eine Kennung der zeitlichen Schicht und war damit ein Abwärtsverweis, den §3.4 verbietet; die berichtete Messung bleibt unverändert, der Zeiger auf die zeitliche Schicht entfällt ersatzlos. Sichtbar wurde sie erst, als die Referenzmatrix eine Klasse für diese Schicht bekam — bis dahin fehlte schlicht der Wächter, der sie melden konnte. **Kein Protokoll-Eingriff im Sinne des Kanons:** geändert ist die **Form** eines Verweises, nicht die berichtete Tatsache | — |
| 0.65.3 | 2026-08-23 | **Form der Historie, keine Anforderungs-Änderung.** Die Tabelle trägt die kanonische vierte Spalte `Verweis`; alle Bestandszeilen tragen `—`, weil ohne begonnene CR-Pflicht kein externer Vorgang existiert, den sie nennen könnte. Der Kopf deklariert, dass dieses Repo Bump und Historie **schon vor `Accepted`** führt, obwohl der Kanon vor diesem Status *keine* verlangt — als Adaption in [`MR-032`](../harness/conventions.md#mr-032) geführt. **Zugleich Tatsachenberichtigung:** die Zeilen 0.65.1 und 0.65.2 waren Berichtigungen im Sinne des Kanons, trugen den verlangten Ausweis aber nicht — nachgetragen. Die Spezifikations-Historie bleibt bei zwei Spalten: eine `Verweis`-Spalte trägt nach dem Kanon nur, **was sonst nirgends im Repo steht** — beim Vertrag der externe Change Request, der kein anderes Zuhause hat, während die Technik ihre Aufwärts-Bezüge bereits im Körper verankert; dieselbe Kopplung ein zweites Mal in der Historie zu führen erzeugt keine Information, sondern eine zweite Fassung, die driftet | — |
| 0.65.2 | 2026-08-23 | Nachzug nach unabhängigem Review: **Tatsachenberichtigung** (als solche ausgewiesen,  keine Anforderungs-Änderung.** Die Achsen-Abgrenzung des geteilten Referenz-Ventils ([`DC-FA-REF-001`](#dc-fa-ref-001--geteiltes-referenz-ventil-ignore-refs-mit-quell-skopus)) wies die vier marker-tragenden Module in 0.65.1 als **benannte Liste** aus, nannte aber keinen Gegen-Beleg. Sie nennt jetzt die drei Module, die ebenfalls auf Zeilen melden und den Marker **nicht** tragen — `matrix`, `structure` und [`DC-FA-CITE-001`](#dc-fa-cite-001--verbatim-zitat-verifikation-modul-citations-opt-in). Ohne diesen Gegen-Beleg liest sich die Liste weiter wie ein herleitbares Kriterium, und genau das ist sie nicht. Kein Grund-Code, kein Schema, kein Befundsatz betroffen | — |
| 0.65.1 | 2026-08-23 | Nachzug nach unabhängigem Review, vor dem Release: **Tatsachenberichtigung** (als solche ausgewiesen,  keine Anforderungs-Änderung.** Die Achsen-Abgrenzung des geteilten Referenz-Ventils ([`DC-FA-REF-001`](#dc-fa-ref-001--geteiltes-referenz-ventil-ignore-refs-mit-quell-skopus)) führte den Zeilen-Marker `d-check:ignore` als „Zeile, **nur** `codepaths`“ — die Aussage war seit 0.8.0 falsch ([`DC-FA-ID-001`](#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids) honoriert ihn seither, [`DC-FA-VER-001`](#dc-fa-ver-001--versions-pin-konsistenz-modul-versions-opt-in) seit seiner Einführung, [`DC-FA-DIAG-001`](#dc-fa-diag-001--kennungs-konsistenz-in-diagramm-fences-modul-diagrams-opt-in) seit 0.65.0). Sie nennt jetzt alle **vier** Module und sagt ausdrücklich, dass die Menge eine **benannte Liste** ist und **kein** ableitbares Kriterium: `matrix` und `structure` konfigurieren ebenfalls eigene Muster und melden ebenfalls auf Zeilen, tragen den Marker aber nicht. Anlass war die Nutzer-Doku-Korrektur desselben Satzes — der Spiegel im ranghöheren Stratum wäre sonst stehengeblieben und hätte per Source Precedence gewonnen | — |
| 0.65.0 | 2026-08-22 | [`DC-FA-DIAG-001`](#dc-fa-diag-001--kennungs-konsistenz-in-diagramm-fences-modul-diagrams-opt-in) um die **beiden Ventile** erweitert (`diagrams.exempt-paths` und der Zeilen-Marker `d-check:ignore`, opt-in): das Modul war das einzige mit **konfigurierbaren Mustern**, das **kein** Ventil trug (Module ohne eigene Muster — `hostpaths`, `pins`, `spans` — tragen weiterhin keines; offene Fläche, keine Zusage) — ein Beispiel-Diagramm mit erfundener Kennung war nur durch Herausnehmen ganzer Dateibäume aus dem Scan-Bereich loszuwerden, eine Vermeidung statt einer Ausnahme (am eigenen Profil gemessen). **Zwei Festlegungen aus der Fence-Natur:** der Marker ist ein **Token**, kein HTML-Kommentar — wie der Autor ihn vor dem Renderer versteckt, ist Sache der Diagramm-Sprache (Mermaid: `%%`) —, und er wirkt auf einer Diagramm-Zeile für **diese Zeile**, auf der **Öffnungszeile** für den **ganzen** Block; ohne die zweite Stelle wäre die intuitive Platzierung wirkungslos. Kein neuer Grund-Code. **Ein fail-closed-Rand ist zugleich enger geworden:** ein **Verzeichnis** als `defined-in` bricht jetzt (Exit 2) statt eine leere Definitionsmenge zu liefern und jede Kennung als undefiniert zu melden. Begründung in begleitender ADR | — |
| 0.64.0 | 2026-08-22 | [`DC-FA-STRUCT-001`](#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in) um die **Überschriften-Bedingung** erweitert (`headings-match`/`headings-level`, achte Bedingung, opt-in; Erweiterung statt neues Kürzel nach dem etablierten Schnitt-Kriterium — Einzelmodul-Frage ⇒ bestehende Anforderung ändern): *jede* Überschrift des Abschnitts genügt einem Muster, **positiv** formuliert und **je Überschrift** gemeldet (eigener Grund-Code `section-heading-mismatch`, Befund auf der Zeile der Überschrift — dort ist die Reparatur). Anlass ist eine gemessene Ersatz-Konstruktion: dieselbe Aussage war nur als ausgeschriebene Präfix-Negation über den Abschnitts-Text formulierbar (RE2 kennt keinen Lookahead), und die sprach die Heading-Lexik des Moduls nicht — eine **eingerückte** Sektion entkam still. Die Bedingung ist als **zweite** nicht auf dem bereinigten Abschnitts-Text definiert, sondern auf den Überschriften selbst, mit **derselben** Erkennung, die den Abschnitt findet. Zwei Grenzen benannt statt zugesagt: ohne Überschrift der geprüften Ebene ist sie wirkungslos, und ein `headings-level` flacher als der Abschnitt kann in ihm nicht vorkommen. **Der Schlüssel heißt bewusst nicht `heading-pattern`:** unter `planning.closure` trägt dieser Name bereits einen **Selektor** („welcher Abschnitt"), hier wäre es eine **Bedingung** („welche Form") — und beide Blöcke leben im selben Profil. Begründung in begleitender ADR | — |
| 0.63.1 | 2026-08-22 | Nachzug nach unabhängigem Review, vor dem Release: die Zusage „zwei Paare, zwei Befunde" war **nicht haltbar** — die Befund-Adresse (Datei, Zeile, Regel, `target`, Grund-Code) unterscheidet zwei Befunde an derselben Stelle nicht, und die geteilte Nachrunde verwarf den zweiten samt seiner Erwartung (gemessenes stilles Falsch-Negativ). Jetzt gilt: **eine Befund-Adresse, alle Erwartungen** — die Nachricht nennt jede Erwartung mit ihrer Quelle, in Deklarationsreihenfolge; die **Ausgabe**-Reihenfolge ist die geteilte Sortierung, nicht die Deklarationsreihenfolge (die alte Aussage war als beobachtbare Eigenschaft falsch). Ferner: die Mischform-Erkennung hängt an der **Anwesenheit** des Schlüssels, nicht an seinem Wert (`pin-pattern: ""` neben `patterns` ist eine Mischform), mit der Grenze eines wertlosen Schlüssels; und ab zwei Paaren benennt jede Meldung die Fundstelle, bei genau einem Paar bleibt der Wortlaut byte-identisch | — |
| 0.63.0 | 2026-08-22 | [`DC-FA-VER-001`](#dc-fa-ver-001--versions-pin-konsistenz-modul-versions-opt-in) um **mehrere Muster-Quellen-Paare** erweitert (`versions.patterns`, opt-in; Erweiterung statt neues Kürzel nach dem etablierten Schnitt-Kriterium — Einzelmodul-Frage ⇒ bestehende Anforderung ändern): ein Repo führt mehrere unabhängige Versions-Reihen, das Modul kannte bisher genau **eine**. Anlass ist die Beobachtung BEO-ALL/pin-bump-mirrors-ungated bei Zähler 3, deren benannte mechanische Form (Baseline-Tag in URLs und Prosa gegen den §Baseline-Pin, **zusätzlich** zum Image-Pin gegen das Release-Register) mit einem einzigen `pin-pattern` nicht baubar war. Jedes Paar trägt eigene Quelle und eigene Ausnahmen, die Selbst-Ausnahme der Quell-Datei ist **paar-lokal**; die Kurzform bleibt gültig und **ist** die einelementige Liste (ein Auswertungspfad), beide Schreibweisen zugleich sind fail-closed. Kein neuer Grund-Code, keine Änderung an der Befund-Form. Begründung in begleitender ADR | — |
| 0.62.1 | 2026-08-22 | Präzisierung ohne Verhaltensänderung (Review-Hinweis zur 0.62.0-Erweiterung): [`DC-FA-PLAN-001`](#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in) §Wellen-Invariante (Zeile 1/2 und der Absatz „Zwei Kardinalitäts-Modelle") nennt jetzt die Vergleichsgröße des Prädikats in **beiden** Modi — **Kennungen**, nicht Dateien: zwei flache Wellendokumente derselben Kennung sind ein Element (so zählt die Fähigkeit seit 0.59.0, die Spezifikation sagte es in W2 bereits; der Lastenheft-Wortlaut las sich als Datei-Menge). Neues Akzeptanzkriterium **Wellen-Boundary (gleiche Kennung, beide Modi)** pinnt das Ist-Verhalten; ob ein Doppel-Dokument selbst meldepflichtig sein sollte, bleibt ausdrücklich offen (eigener Change Request). Kein Release-Anlass | — |
| 0.62.0 | 2026-08-21 | **CR des Konsumenten ai-harness-course** („planning.waves: Bijektion statt Singleton"): [`DC-FA-PLAN-001`](#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in) §Wellen-Invariante bekommt den opt-in Kardinalitäts-Modus `planning.waves.mode: one`\|`many` (Default `one`; ohne den Schlüssel ist der Befundsatz byte-identisch, [`DC-QA-02`](#dc-qa-02--determinismus)). **Anlass:** die Baseline v5.7.0 des Adopters (Kurs-Welle 81) schärft §Offene Wellen auf zwei unabhängige Aussagen — der Ruhe-Marker folgt dem **Anspruch** und steht **zusätzlich** zur Liste, nicht an ihrer Stelle; damit ist der Marker kein Stellvertreter für „läuft eine Welle" mehr, und die `one`-Kopplung (Marker gegen Datei-Zahl) widerspricht dem Modell, das sie stützen soll. **Messung statt Herleitung:** Replay-Harness des Konsumenten, 11/11 PASS — der Singleton beißt bei zwei gelisteten offenen Wellen (s04b), die Marker-Hälfte hält beidseitig über `planning-drift` (s04c/s04d) und bleibt unberührt. **Unter `many`** vergleicht `wave-drift` **Kennungs-Mengen** (dasselbe Verfahren wie in den Registern: literales Glob-Präfix + Ziffernfolge, zeilenweise über die Prosa-Zeilen des Blocks — Fence-Inhalte zählen nicht, Mehrfachnennung zählt einmal, layout-agnostisch für Tabellen- wie Listen-Form), beide Richtungen, jede Kardinalität einschließlich null; das Befund-`target` ist die betroffene Kennung, **kein** zweiter Grund-Code (die Reparatur ist dieselbe, die Richtungen unterscheidet das `target` wie bei den Register-Aussagen). **Nicht-Ziele (CR §6):** keine Änderung an `planning-drift`, keine Default-Änderung, keine Festlegung, ob der Aktiv-Block Tabelle oder Liste führt. **fail-closed:** unbekannter oder explizit leerer Modus ⇒ Exit 2 mit Schlüssel-Nennung (Zeiger-Disziplin der übrigen `waves`-Schlüssel, 0.59.1). **Schnitt:** Einzelmodul-Frage ⇒ bestehende Anforderung erweitert statt neues Kürzel (Kriterium seit 0.47.0, zuletzt 0.60.0) | — |
| 0.61.1 | 2026-08-21 | Nachzug nach unabhängigem Review, vor dem Release. **Die Typ-Mischungs-Semantik ist auf genau eine Lesart gepinnt** (der MEDIUM-Befund): Paar-Lesart mit Anker-Reset — die Misch-Zelle meldet sich selbst, die gesunde Folge-Zeile dahinter meldet **nicht**; das Akzeptanzkriterium sagt es jetzt ausdrücklich, der Kaskaden-Fall ist als Test gepinnt. Ferner: ein Versions-Segment außerhalb des Zahlbereichs ist **untypisierbar** statt still kleinstmögliche Version (der LOW-Befund), und die Ausdrucks-Grenze **„eine Chronologie-Zusage je Abschnitt"** ist als Out-of-Scope benannt (die Regel-Identität trägt keine Spalte) | — |
| 0.61.0 | 2026-08-21 | [`DC-FA-STRUCT-001`](#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in) um die **Chronologie-Monotonie** erweitert (`table-order`/`table-column`, siebte Bedingung; Erweiterung statt neues Kürzel nach dem etablierten Schnitt-Kriterium — Einzelmodul-Frage ⇒ bestehende Anforderung ändern): die Schlüsselspalte jeder zusammenhängenden Tabelle des Abschnitts wird **typisiert** (geschlossene Menge: ISO-Datum, Punkt-Version — segmentweise numerisch, ein String-Vergleich meldet gemessen drei korrekt sortierte Bestandstabellen rot) und nicht-strikt monoton in der je Regel konfigurierten Richtung verglichen. Zwei neue Grund-Codes: `section-unordered` (Bruch-Zeile; auch Leerlauf ohne Datenzeile) und `section-cell-untyped` (untypisierbare Zelle/Typ-Mischung — Befund statt stillem Übersprung). **Erste benannte Roh-Lese-Ausnahme** von der Abschnitts-Bereinigung: reale Schlüsselspalten stehen in Inline-Code. Drei neue fail-closed Config-Ränder. Begründung in begleitender ADR | — |
| 0.60.2 | 2026-08-16 | Nachzug der bestätigenden Re-Review (Text-Auflagen, keine Verhaltensänderung): die **Scan-Bereichs-Kopplung** ist als Grenze benannt (Gruppen-Orte müssen im wirksamen Scan-Bereich liegen — eine nie gescannte Datei ist still keine Quelle), die Ventil-Aufzählung von [`DC-FA-REF-001`](#dc-fa-ref-001--geteiltes-referenz-ventil-ignore-refs-mit-quell-skopus) zählt spezifikationsseitig alle **fünf** unterdrückten Codes, und die letzten beiden Flächen des „zeichengenau"-Überclaims (CHANGELOG, Config-Kommentar) sind auf die 15/19-Aussage gezogen | — |
| 0.60.1 | 2026-08-16 | Nachzug nach unabhängigem Review **und** einem CI-Realfund, vor dem Release. **Review:** die fail-closed-Klasse zum dritten Mal (ein `resolve-from`-Verzeichnis mit Tippfehler schaltete die Quellen-Rolle still ab), die Ist-Ort-Vorbedingung stand nur im Code, der Ventil-Wortlaut von [`DC-FA-REF-001`](#dc-fa-ref-001--geteiltes-referenz-ventil-ignore-refs-mit-quell-skopus) widersprach der neuen Wirkung aktiv, und „zeichengenau“ war ein Überclaim — die Retro-19 überlappen den realen Bruch nur zu 15/19; die übrigen vier waren **Ziel**-Wanderungen, jetzt als Grenze benannt. **CI-Realfund:** der erste fail-closed-Zuschnitt meldete auf jedem frischen Klon das legitim **geleerte** `open/`-Verzeichnis — git überträgt leere Verzeichnisse nicht, ein einzelner fehlender Ort ist von einem Tippfehler nicht unterscheidbar. Jetzt meldet fail-closed, wenn **kein** `dirs`-Ort existiert oder ein Ort als Datei existiert; die Rest-Grenze ist benannt. **Und die Beschreibung selbst fehlte:** ein abbrechender Batch-Editor hatte beim 0.60.0-Schnitt nur Historie und Akzeptanzkriterien geschrieben — der Anforderungs-Text ist mit dieser Version nachgeliefert | — |
| 0.60.0 | 2026-08-16 | [`DC-FA-LINK-001`](#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links) um **ortsfeste Verweise** erweitert (`links.resolve-from`, opt-in; Change Request des Konsumenten a-check, Erweiterung statt neues Kürzel nach dem etablierten Schnitt-Kriterium (Einzelmodul-Frage ⇒ bestehende Anforderung ändern)): wo Dateien zwischen Geschwister-Verzeichnissen wandern, muss ein relativer Verweis von **jedem** Ort der Gruppe auflösen — und überall auf **dasselbe** Ziel. Eigener Grund-Code `link-position-dependent` (die Reparatur ist Präfixieren, nicht Ziel-Anlegen). **Zwei Festlegungen aus der Bestandsmessung:** Quellen sind nur die **wandernden** Verzeichnisse (`dirs`) — über alle vier Lifecycle-Orte gerechnet wären heute 108 Befunde Falsch-Positive auf ortsfesten Ruheort-Dokumenten (mit der Einschränkung: 0 von 79); und der **Retro-Beleg** reproduziert einen historischen 19-Link-Bruch zeichengenau. Begründung in begleitender ADR | — |
| 0.59.1 | 2026-08-16 | Nachzug nach unabhängigem Review, vor dem Release. **Der blockierende Befund traf die Motivations-Richtung des Slice selbst:** ein unlesbares `waves.dir` schaltete die Fähigkeit im Ruhe-Zustand **still** ab — mit einem Pfad-Tippfehler wäre genau die zweimal real eingetretene Aussage-2-Verletzung dauerhaft unsichtbar gewesen; jetzt fail-closed über `wave-drift`, ebenso eine **fehlende Register-Überschrift** (die Aktivierung ist die Behauptung, dass die Roadmap beide Register führt). Ferner: die Wellen-Kennung ist ans **literale Glob-Präfix** gebunden statt an ein hartes „welle-“ (beide Globs müssen dasselbe Präfix tragen, Exit 2 sonst), explizit leere `waves`-Schlüssel brechen mit Exit 2 statt still auf den Default zu fallen (Zeiger-Disziplin wie bei `closure.glob`), und das `target` von `wave-unregistered` ist die **Ergebnisnotiz** statt der Kennung (Ventil-Parität). **Und eine eigene Messaussage war falsch:** der zwölfte Befund des Schwester-Repo-Laufs war ein Artefakt des Default-Markers der Probe-Konfiguration, keine Bestands-Verletzung — die elf fehlenden Ergebnisnotizen sind robust | — |
| 0.59.0 | 2026-08-16 | [`DC-FA-PLAN-001`](#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in) bekommt eine **dritte Fähigkeit**: die Lifecycle-Invariante eine Ebene höher, die **Wellen**-Abschnitte der Roadmap gegen die Wellen-Dateien (`planning.waves`, opt-in innerhalb des opt-in Moduls; vier Aussagen, vier Grund-Codes). **Zwei Entwurfsannahmen hat die Bestandsmessung über drei Planungs-Bäume widerlegt:** das verpflichtende Artefakt einer geschlossenen Welle ist die **Ergebnisnotiz**, nicht das Plan-Dokument (gegen dieses geprüft meldet die Aussage 19-mal, weil ältere Wellen vor der Wellendokument-Konvention geschlossen wurden), und die Vorschau-Aussage greift nur auf der **Welle-Spalte** und nur bei Kennungen (zwei der drei Bäume schreiben dort Namen; die Trigger-Spalte darf andere Wellen nennen). Dazu die Gegenrichtung „Ergebnisnotiz ohne Register-Zeile“, die im eigenen Bestand **dreimal eingetreten** war. Begründung in begleitender ADR | — |
| 0.58.3 | 2026-08-16 | Nachzug nach **dritter** Review-Runde. **Die Klasse war nicht geschlossen:** drei Module, die in keinem der beiden Vorgänger-Reports vorkamen, beantworteten eine Lexik-Frage roh — [`DC-FA-VCS-001`](#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in) las `immutable-when` und die Kopf-Status-Zeile über **alle** Zeilen (eine Datei, die ihren Kopf als Beispiel zeigt, galt als immutabel bzw. verschob die gestrippte Zeile ⇒ **stilles Grün** im Immutabilitäts-Gate), [`DC-FA-PLAN-001`](#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in) beendete den Aktiv-Block an einem rohen `## `-Präfix (eingerückte H2, tab-getrennte H2 und H1 wurden übersehen, `planning-drift` entfiel **still**), und [`DC-FA-TGT-001`](#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in) las Tabellenzeilen roh (ein Beispiel-Block ließ ein undokumentiertes Target als dokumentiert gelten). Alle drei repariert, alle drei mit einer Gegenprobe bewacht. **Die Richtungs-Aufzählung ist jetzt ausdrücklich offen** — in drei Runden war sie dreimal unvollständig; ferner trägt die Anker-Menge ihre **Grenze** jetzt in der Anforderung, nicht nur in der ADR | — |
| 0.58.2 | 2026-08-16 | Nachzug nach **bestätigender Re-Review**, vor dem Release — beide blockierenden Befunde der Vorrunde waren nur **teilweise** geheilt, und zwar in derselben Bauform wie zuvor. (1) Die Anker-Vereinheitlichung galt nur der **HTML**-Hälfte; die **Slug**-Hälfte divergierte weiter (Duplikat-Slug `#alt-1`, prozent-kodiertes Fragment `#a%20b`) — jetzt eine Antwort für alle drei Module, mit Akzeptanzkriterien bei [`DC-FA-VER-001`](#dc-fa-ver-001--versions-pin-konsistenz-modul-versions-opt-in) und [`DC-FA-PIN-001`](#dc-fa-pin-001--content-pin-gegen-inhaltlichen-drift-modul-pins-opt-in). (2) Die Richtungs-Aufzählung war erneut **geschlossen** formuliert und übersah eine dritte, bei `pins` stille Stelle: die Auflösung ist jetzt case-sensitiv. Sie ist jetzt offen formuliert. **Ferner:** die Absatz-Zusage aus 0.58.1 war gegen einen Lauf **falsch** — eine Leerzeile trennt gerade nicht, die Direktive paart über Leerzeilen hinweg; das Modul `planning` beantwortete „ist das eine Überschrift“ zweimal roh und meldete dadurch zwei **Falsch-Rot**; und die permissive Anker-Menge ist bei ihrem neuen Konsumenten `versions` **nicht** folgenlos (Anker in HTML-Kommentar oder eingerücktem Block ⇒ Falsch-Rot) — als Grenze benannt, nicht mitgenommen | — |
| 0.58.1 | 2026-08-16 | Nachzug nach unabhängigem Review, vor dem Release. **Zwei blockierende Befunde:** (1) die Anker-Erkennung war nur zur **Fence-Hälfte** vereinheitlicht — `versions`/`pins` behielten ihre eigene Regex und hielten vier Zeichenfolgen für Anker, die [`DC-FA-ANCH-001`](#dc-fa-anch-001--heading-anker-validierung-modul-anchors) nie als solche gelesen hat (Anker in Inline-Code, `data-id`, `name` an beliebigem Element, anker-förmige Prosa ohne Tag); gemessen trug die reparierte Achse **1** Vorkommen, die stehengebliebene **40**. Jetzt **eine** Erkennung für alle drei Module. (2) Die Richtungs-Zusage „findet mehr, und weniger an keiner Stelle“ war **falsch** — zwei Fälle verlieren einen Befund, einer davon still. Beide Richtungen stehen jetzt in Anforderung, ADR und Release-Notiz. Ferner: die Zusagen stehen jetzt in den **Anforderungen** selbst statt nur in Algorithmus und ADR (der Widerspruch zur Fence-Ausnahme von `versions` entstand genau dort), der Fenced-Block ist als **Blockquote-Terminator** benannt, und die `vcs`-Grenze beschreibt die **stille** Richtung samt eines beobachtbaren Re-Evaluierungs-Triggers | — |
| 0.58.0 | 2026-08-16 | Drei Konsumenten der geteilten Lexik: [`DC-FA-CITE-001`](#dc-fa-cite-001--verbatim-zitat-verifikation-modul-citations-opt-in) trennt am **Fenced-Block** wie am Leerzeile-Absatz — ein Code-Block zwischen Direktive und Zitat führt in den zugesagten fail-closed-Abbruch statt in eine Zufalls-Paarung; [`DC-FA-VER-001`](#dc-fa-ver-001--versions-pin-konsistenz-modul-versions-opt-in) und [`DC-FA-PIN-001`](#dc-fa-pin-001--content-pin-gegen-inhaltlichen-drift-modul-pins-opt-in) erkennen **beide Anker-Formen nur außerhalb von Fences**, während ihr roher Span unberührt bleibt (die gescopten Roh-Lesungen sind eine andere **Frage**, keine andere **Antwort**). [`DC-FA-VCS-001`](#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in) bekommt die **benannte Grenze** der Revisions-Achse statt eines zweiten Wächters. **Die Änderung wirkt in beide Richtungen:** sie **findet mehr** (ein grüner Konsumentenlauf kann fail-closed werden, wo ein Fenced-Block trennt) und **findet weniger** an zwei konstruierbaren Stellen — ein von einem Fence unterbrochenes Blockquote meldet kein `citation-mismatch` mehr, und ein `dpin` auf einen Anker im Fence verliert seinen Drift-Schutz **kommentarlos** (das Modul schweigt zu unauflösbaren Zielen). Am eigenen Bestand gemessen ist heute **kein** Fall betroffen (0 wirksame Anker, 0 von 152 Revisions-Blobs). Begründung in begleitender ADR | — |
| 0.57.2 | 2026-08-15 | Nachzug nach bestätigender Re-Review: die Aufnahme-Klausel von [`DC-FA-CLI-006`](#dc-fa-cli-006--konfigurations-vorschlag-aus-autoritäts-dokumenten) nennt sich eine „geschlossene Menge“, klassifizierte aber drei Module gar nicht — `citations`, `sources` und das neue `structure`. Das Akzeptanzkriterium derselben Anforderung tat es; die Klausel jetzt auch | — |
| 0.57.1 | 2026-08-15 | Nachzug nach unabhängigem Review, vor dem Release: die **Akzeptanzkriterien** von [`DC-FA-CLI-010`](#dc-fa-cli-010--makefile-fragment-ausgeben) führten weiter elf Targets ohne `doc-structure` — Beschreibung und Out-of-Scope waren nachgezogen, die Kriterien nicht. Dieselbe Stelle war schon in 0.37.1 als Selbstwiderspruch saniert worden. Ferner nennt [`DC-FA-CLI-006`](#dc-fa-cli-006--konfigurations-vorschlag-aus-autoritäts-dokumenten) `structure` jetzt in der Enumeration der nicht aktivierten situativen Module | — |
| 0.57.0 | 2026-08-15 | Umsetzung von [`DC-FA-STRUCT-001`](#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in) — das **20. Regelmodul** `structure` liegt vor, samt der von [`DC-FA-PLAN-001`](#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in) seit 0.51.0 zugesagten, aber nicht implementierten Mehrdeutigkeits-Härte (`closure-note-ambiguous`). Die Abschnitts-Mechanik ist **geteilt**, nicht kopiert: die Closure-Fähigkeit ist ein Preset derselben Semantik, und ein Kopplungs-Test fährt dieselbe Eingabe durch beide Oberflächen. Neun neue Grund-Codes. **`DC-FA-CLI-010`-Erweiterung (11 → 12 Targets):** `--print-mk` trägt ein `doc-structure`-Target | — |
| 0.56.1 | 2026-08-10 | Nachzug nach unabhängigem Review, vor dem Release: drei Vertragsflächen standen noch auf der Fassung **vor** der Zähl-Angleichung und waren gegen die Umsetzung falsifizierbar — die Aussage, die Zählung sehe Inline-Code weiterhin (sie tut es nicht mehr), und das Akzeptanzkriterium zur Floskel, das einen **Teilstring**-Treffer verlangte (der Lauf meldet nichts). Ferner stand die ASCII-Wortgrenze nur in ihrer günstigen Richtung; sie steht jetzt in beiden: ein Umlaut ist **kein** Wortzeichen, eine Phrase mit angrenzendem Umlaut gilt damit als grenzständig und trifft | — |
| 0.56.0 | 2026-08-10 | Change Request des Auftraggebers: die Floskel-Bedingung von [`DC-FA-PLAN-001`](#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in) vergleicht an **Wortgrenzen** statt als Teilstring. Anlass: kurze Phrasen waren unbrauchbar, und kurze Phrasen sind genau die, für die die Bedingung gedacht ist — eine Notiz, die nur „Ok.“ sagt, ist der Kern-Fall. Am eigenen Bestand gemessen (97 Notizen): `ok` fällt von **68** Treffern auf **1**, `n/a` von 2 auf 0, `fertig` von 3 auf 0; mehrwortige Phrasen sind verhaltensgleich, und die fünf **konfigurierten** Phrasen ändern sich nicht. Die Änderung **findet weniger** — ein roter Konsumentenlauf kann grün werden; sie gehört damit in dieselbe Release-Notiz wie die Lockerung aus 0.55.0. Wortgrenzen machen kurze Phrasen brauchbar, nicht automatisch sicher: der eine verbleibende `ok`-Treffer ist echt | — |
| 0.55.0 | 2026-08-10 | Change Request (Parität zum abzulösenden Adopter-Skript des Schwester-Repos): die **Substanz-Zählung** von [`DC-FA-PLAN-001`](#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in) ist angeglichen — der Abschnitt wird **einmal** bereinigt (Fences **und** Inline-Code), und ein Satzende zählt nur vor **Whitespace oder Zeilenende**. Anlass: eine Notiz, die der Adopter-Sensor als zu dünn meldet, lief bei d-check durch. Gemessen am eigenen Bestand tragen **mehr als die Hälfte** aller Satzende-Vorkommen keinen Satz (Link-Pfade, Versionsnummern); das Minimum fällt von 7 auf 5, bei Schwelle 4 bleibt der Bestand grün. **Die Änderung wirkt in zwei Richtungen:** `closure-note-thin` wird **schärfer** (ein grüner Konsumentenlauf kann rot werden), `closure-note-boilerplate` **lockerer** — eine Floskel in Backticks trifft nicht mehr, weil beide Bedingungen denselben Text lesen. Die Lockerung ist begleitend per ADR entschieden ([`AGENTS.md` §3.6](../AGENTS.md#36-gates-dürfen-nicht-ohne-adr-gelockert-werden)) und gehört in die Release-Notiz: wer eine Floskel zitiert stehen hat, verliert einen bestehenden Befund | — |
| 0.54.1 | 2026-08-10 | Nachzug nach unabhängigem Review, vor dem Release der 0.54.0: die Zusage „Vergleichszeichen sind durch die Form ausgeschlossen“ hielt nur für die Schreibweise **mit** Leerzeichen — `Die Latenz blieb <1 s und der Recall >0,9` meldete. Das Innere eines Platzhalters muss jetzt **frei von Whitespace** sein (ein Feldname, kein Satz); das erledigt zugleich HTML-Tags mit Attributen. Neu ausgeschlossen: das Winkelklammer-**Linkziel** `](<ziel>)`. Der Substanz-Bullet behauptete weiter, ein zurückgelassener Platzhalter falle der Zählung auf — er tut es nur, wenn er kurz ist; ein vollständiger Vorlagen-Rumpf erreicht die Schwelle, und genau deshalb gibt es die vierte Bedingung. Zwei Grenzen sind jetzt **benannt**: der eingerückte Code-Block (in d-check nirgends modelliert) und die ungerade Backtick-Parität im Absatz | — |
| 0.54.0 | 2026-08-10 | Change Request (Konsument `ai-harness-course`, CR 2): [`DC-FA-PLAN-001`](#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in) bekommt eine **vierte**, opt-in Struktur-Bedingung — `closure-note-placeholder` (Schalter `planning.closure.placeholder`, Default `false`) meldet den unausgefüllten Rumpf einer Vorlage. Anlass: ein Template-Rumpf ist syntaktisch vollständig und passiert alle drei bestehenden Bedingungen (gemessen gegen v0.52.0: 0 Befunde). Erkannt wird die Auszeichnungs-Form; drei Einschränkungen halten sie eng, davon die tragende: **Inline-Code zählt nicht** — am eigenen Bestand gemessen (96 Closure-Notizen) liegen **alle zwölf** Treffer in Inline-Code und **null** außerhalb, ohne die Einschränkung wäre jeder ein Falsch-Positiv. Autolinks/Adressen und HTML-Tags fallen per Nachfilter raus; Vergleichszeichen und Generics bereits durch die Form. Erster Treffer je Kandidat, wie bei der Floskel. **Die Substanz-Zählung bleibt unberührt** — ihre Angleichung an dieselbe engere Sicht ist eine eigene Frage, weil sie eine ausgelieferte Schwelle bewegt | — |
| 0.53.1 | 2026-08-10 | Nachzug nach unabhängigem Review: das Akzeptanzkriterium zur Nullmengen-Härte stand **zweimal** in der Anforderung — die ältere Fassung nannte weiter `planning.slice-glob` und war gegen die Umsetzung falsifizierbar (Closure-Verzeichnis nur mit Wellen-Dateien plus gesetztem `closure.glob` ⇒ das Kriterium verlangt einen Befund, der Lauf meldet Exit 0). Beide zu **einem** Kriterium über den **effektiven** Filter zusammengezogen | — |
| 0.53.0 | 2026-08-10 | Change Request (Konsument `ai-harness-course`, CR 1): [`DC-FA-PLAN-001`](#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in) bekommt mit `planning.closure.glob` einen **eigenen** Kandidaten-Filter für die Closure-Fähigkeit; Default ist ein **Verweis** auf `planning.slice-glob`, nicht ein wiederholtes Literal — ohne den Schlüssel ist der Befundsatz byte-identisch. Anlass: die beiden Fähigkeiten stellen verschiedene Fragen mit verschiedenen Grundmengen („liegt hier noch Arbeit?“ gegen „ist jedes abgeschlossene Paket dokumentiert?“) und teilten sich einen Schlüssel, solange beide zufällig dasselbe trafen. Wer die Menge weitet, verbiegt die jeweils andere — im Grenzfall zählt die Roadmap-Datei selbst als Slice und der Ruhe-Marker meldet dauerhaft falsch-rot (gemessen gegen v0.52.0). Ein **explizit** leerer oder ungültiger Glob bricht am Config-Rand mit Exit 2 ab statt still auf den Default zurückzufallen | — |
| 0.52.3 | 2026-08-10 | Nachzug nach dritter Review-Runde. **Konsumenten-relevant:** die Heilung der Fence-Trimmung hat auch das mit 0.52.0 ausgelieferte Closure-Gate ([`DC-FA-PLAN-001`](#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in)) geändert — die Richtung ist **nicht nur** „findet mehr": hinter einer mit Unicode-Whitespace eingerückten Fence-Zeile verstummen `closure-note-thin` und `closure-note-missing`, während `closure-note-boilerplate` neu meldet. Fachlich war das immer die zugesagte Lexik (Spezifikation Schritt C4: Fence-Lexik wie im übrigen Scanner); gemessen wurde bis dahin eine andere. Wer nach dem Update an einem Closure-Gate Befunde **verliert**, verliert Fehlmessungen. Ferner: die §4-Grund-Code-Zeile und der `--doctor`-Klartext trugen weiter die mit 0.52.1 widerrufene Reichweite („von **allen** Modulen übersprungen") und sind nachgezogen | — |
| 0.52.2 | 2026-08-10 | Nachzug nach bestätigender Re-Review: die **Grenze** von `DC-FA-SPAN-001` Klasse 3 nennt jetzt auch `codepaths` und `pins` — bei `pins` ist die Folge **still** (ein offener Fence verdeckt die Überschrift, der Anker wird unauflösbar, die Drift-Prüfung entfällt kommentarlos statt zu melden) — sowie den eingerückten Code-Block, der in keiner Lesart modelliert ist. Die Fundstellen-Klausel war zu eng an die Paritätskippung gebunden: auch die strenge Lesart zeigt daneben, wenn eine längere Fence-Zeile eine kürzere Öffnung geschlossen hat. Das Befund-Ziel verliert zusätzlich das CR einer CRLF-Zeile | — |
| 0.52.1 | 2026-08-09 | Korrektur nach unabhängigem Code-Review, noch vor dem Release der 0.52.0: `DC-FA-SPAN-001` Klasse 3 sagte eine **Reichweite** zu, die die Umsetzung nicht hielt („jede Vorverarbeitung“, „alle Module“). d-check trägt **zwei** Schluss-Lesarten — den naiven Toggle und den längenabgeglichenen CommonMark-Schluss —, und der Wächter wertete nur die erste aus: ein von `~~~` „geschlossener“ Backtick-Block war für ihn balanciert, für den Tabellen-Leser bis Dateiende offen (belegt: ein Vollständigkeits-Gate meldete Exit 0 über eine ungedeckte Anforderung hinter dem Fence). Der Befund wertet jetzt **beide** aus und meldet, sobald eine von beiden offen endet. Zusätzlich: die Trimmung folgt exakt der Vorverarbeitung (Space/Tab, nicht unicode-weit — eine mit U+00A0 eingerückte Fence-Zeile schaltete sonst NUR den Wächter um und machte ihn blind für den echten offenen Fence dahinter); die gemeldete Zeile heißt ehrlich **Fundstelle**, weil unter reiner Paritätskippung nicht bestimmbar ist, welche Öffnung fehlt; der Sammelsatz nennt das Ziel je Klasse; die **Grenze** deckt neben Post-Pässen jetzt auch **Zieldateien** außerhalb der Scan-Wurzeln, aus denen Module lesen | — |
| 0.52.0 | 2026-08-09 | Change Request (eigener Review-Befund): `DC-FA-SPAN-001` um eine **dritte** Artefakt-Klasse erweitert — `fence-unclosed`, eine Fence-Öffnung ohne Schluss bis zum **Dateiende**. Anlass ist ein **ausgelieferter stiller Grün-Pfad**: hinter einem offenen Fence überspringt jede Vorverarbeitung den Rest des Dokuments, und ein Gate meldet grün, ohne geprüft zu haben (reproduziert gegen das veröffentlichte Image). **Gemeldet wird der Zustand, nicht die Paarung:** der längenabgeglichene CommonMark-Schluss bleibt ausdrücklich offen — er löst den Fall nicht (ein nie geschlossener Fence bleibt unter jeder Paarungsregel offen) und wäre auf dem gemessenen Bestand wirkungslos (776 Dateien in drei Repos: null unbalancierte Fences, null gemischte Fence-Längen, null `~~~`). Reichweite ist die **Datei**, nicht der Absatz (ein Fence *ist* eine Absatzgrenze), der Befund steht an der **Öffnungszeile** (dort liegt die Reparatur), genau einer je Datei; kein neuer Config-Schlüssel — `spans` ist als Ganzes opt-in. Einordnung als **Erweiterung** statt neues Kürzel nach dem Kriterium „dieselbe Frageform, eine Ebene höher". Algorithmus (Schritt 3) in der Spezifikation; Begründung (Modul-Wahl, Reichweite, ausdrückliche Nicht-Lösung der Paarung) in begleitender ADR; Implementierung und Release folgen separat | — |
| 0.51.0 | 2026-08-09 | Change Request (Schwester-Repo `a-check`): neue Anforderung `DC-FA-STRUCT-001` — **20. Regelmodul `structure`** (opt-in, hermetisch, Post-Pass): Struktur-Invarianten **innerhalb** eines Dokuments. Eine **Liste** von Regeln bindet je eine Dokumentklasse (`files`-Glob über Wurzel-relative Pfade, unabhängig vom globalen Scan-Scope) an einen Abschnitts-Typ (`section` Klartext **oder** `section-pattern` RE2) und an Bedingungen in ihm. **`sections`** entscheidet die Kardinalität: `one` (Default — genau einer erwartet, mehrere ⇒ `section-ambiguous` und keine Messung) oder `each` (**jeder** Treffer wird geprüft — für Klassen mit **wiederkehrenden** Abschnitten wie Anforderungen; ohne diesen Modus bliebe jede neu hinzukommende Anforderung ungeprüft). Bedingungen mit je **eigenem** Grund-Code, weil jede eine andere Reparatur verlangt: `non-empty`→`section-empty`, `min-sentences`→`section-thin`, `max-tasks` (Task-Items **im Abschnitt**, nicht dateiweit)→`section-oversized`, `forbid-pattern`→`section-forbidden`, `require-pattern`→`section-pattern-missing`, `require-all`→`section-marker-missing`; ein Sammel-Code schiede aus, weil die Befund-Deduplikation zwei Verletzungen desselben Abschnitts zusammenfallen ließe und die Unterscheidung im nicht stabil zugesagten Meldungstext läge. **Marken sind Auszeichnungs-Marken:** hervorgehobener Textlauf am Zeilen-Anfang nach optionalem **Listen-Marker** — gemessen an den beiden Repos, die den Antrag tragen (108× Listen-Item, 44× bare, dazu qualifizierte Formen). `require-pattern` ist das Spiegelbild von `forbid-pattern` und deckt zugesagte Aussagen **innerhalb** einer Auszeichnung; eine Marken-Alternative wird dadurch überflüssig. Fence-treu, opt-in, diagnose-only, fail-closed am Config-Rand **und** bei Leerlauf (null Kandidaten, auch nach `exempt-paths`). **Mit-Modifikation `DC-FA-PLAN-001`:** die Closure-Fähigkeit wird als **Preset** derselben Semantik im Modus `one` ausgewiesen (nicht superseded — ihre Grund-Codes sind stabil zugesagt) und additiv um `closure-note-ambiguous` ergänzt, das die bis dahin stille Übernahme des ersten Treffers beendet; ein Akzeptanzkriterium beider Anforderungen hält die Semantiken zusammen. §1 benennt die Form-Frage als eigene Kategorie (sie lief mit `spans`/`hostpaths` längst mit, war aber nie ausgesprochen), Bereich `STRUCT` in §3, `structure` in `DC-FA-CLI-002`. Ausdrücklich Out-of-Scope: Aussagen über den **Ort** eines Dokuments, eine **Stichtags**-Mechanik und **namentliche** Ausnahmen innerhalb einer Datei — alle drei hießen, die Kennungs-Konvention des Adopters zu interpretieren, und d-check führt keinen zweiten Regel-Interpreter. Algorithmen und Schema-Schlüssel in der Spezifikation; Begründung (Modul-Schnitt, Nicht-Supersede wegen Code-Stabilität, Kardinalitäts-Modus, gemessene Marken-Form, Modul-Grenze) in begleitender ADR; Implementierung, Paritäts-Beleg und Release folgen separat. Anlass: ein Adopter hat 480 Zeilen Shell in drei Prüfskripten vermessen — 11 Prüfungen, davon 2 gedeckt, 3 nach Kalibrierung, 4 ungedeckt, 2 außerhalb | — |
| 0.50.0 | 2026-08-09 | Change Request (Auftraggeber): der **Closure-Note-Qualitäts-Nachlauf** wird mechanisiert, in zwei Teilen. (1) `DC-FA-PLAN-001` geschärft — das Modul `planning` bekommt eine **zweite Fähigkeit**, opt-in über `planning.closure.dir`: für jeden Slice im Closure-Verzeichnis wird der Closure-Notiz-Abschnitt (erste Überschrift auf `heading-pattern`, Default `^#{2,3} .*Closure-Notiz`) **strukturell** geprüft — Abschnitt vorhanden (`closure-note-missing`), mindestens `min-sentences` Satzende-Zeichen **außerhalb Fenced-Code** (Default 4, `closure-note-thin`), keine der literalen `boilerplate`-Phrasen (`closure-note-boilerplate`, Liste per Default **leer** — der Vertrag bringt keine sprach-spezifischen Phrasen mit). Ohne den Schlüssel inert und byte-identisch; fail-closed bei fehlendem Verzeichnis bzw. ungültigem Muster; diagnose-only. Zugesagt ist **Struktur, nicht Bedeutung** — die Floskel-*Semantik* bleibt ausdrücklich unzugesagt und einem inferentiellen Nachlauf überlassen. (2) Neue Anforderung `DC-FA-CLI-012` — `--config <datei>` überschreibt pro Lauf den konventionellen Konfigurations-Pfad (innerhalb der Scan-Wurzel, gleiche strikte Validierung, **kein** stiller Rückfall, ersetzt statt ergänzt). Sie ist die Voraussetzung dafür, dass die Closure-Prüfung an einem **eigenen** Bindepunkt hängt statt im inneren Loop mitzulaufen: ein Repo fährt zwei disjunkte Prüf-Profile, ohne die Modulwahl auf der Kommandozeile nachzubauen. `DC-FA-CONF-001` notiert den Pfad entsprechend als Konvention statt Zwang. Bereiche `PLAN`/`CLI` bestehen, kein neues Modul. Algorithmen, Grund-Codes und Schema-Schlüssel in der Spezifikation; Begründung (Modul-Schnitt statt neues Modul, Bindepunkt-Trennung, Struktur-vs-Bedeutung-Grenze, Schwellenwahl) in begleitender ADR; Implementierung, Realdatenbeleg und Release folgen separat. Anlass: die Baseline vendored beide Ziel-Formen (Struktur-Gate + inferentieller Reviewer-Skill), d-check hatte **keine** von beiden — und die eigene Closure-Note-Pflicht stand ohne jede maschinelle Entsprechung | — |
| 0.49.0 | 2026-07-19 | Neue Anforderung `DC-FA-SRC-001` — **19. Regelmodul `sources`** (opt-in, **Netz**): Upstream-Content-Drift externer Quellen. Ein auf einen `sha256` gepinnter externer Verweis (per Marker `<!-- source-pin: sha256:… -->` am externen Link **oder** per Config-Block `sources:`) wird geholt, gehasht und verglichen; Abweichung → `source-drift` (mit **vollem Ist-Hash** zum Re-Pinnen), Fetch-Fehler → `source-unreachable`. Zwei Quelltypen: Einzeldatei (Roh-Byte-Hash) und Archiv (`unpack: zip` → pfad-sortierter, byte-genau definierter **Content-Manifest**-Hash, Zip-Reihenfolge-invariant; konzeptionell wie `SHA256SUMS`). Content-Hash-Geschwister von `pins` (in-repo) und `external` (Netz-Erreichbarkeit); produktisiert das Kurs-Beispiel `check_regelwerk_drift.py`. **Erweitert `DC-QA-03`** um eine zweite Netz-Tür (`external` **und** `sources`; nie im netzlosen Default-Lauf, Netzlos-Modullisten-Test um `sources` ergänzt). Bereich `SRC` in §3, `sources` in `DC-FA-CLI-002` + Glossar; `DC-FA-SRC-001.a` + Grund-Codes `source-drift`/`source-unreachable` (§4) in der Spezifikation; Begründung (Netz-Modul-Design, DC-QA-03-Amendment, Manifest-Hash, Marker + Config) in begleitender ADR. Implementierung/Realdatenbeleg/Release folgen separat. Anlass: Nutzer-Frage „Drift gegen Upstream in d-check einbauen" — der Bash-Helfer `fetch-baseline-cache.sh --check-latest` deckt d-checks eigene Baseline, das Modul macht es reusable für jeden Adopter (u. a. `ai-harness-course`, dessen `check_regelwerk_drift.py` genau darauf DEFERRED ist) | — |
| 0.48.0 | 2026-07-18 | Change Request (Adopter `ai-harness-init`): **Zitat-Verifikation** von `datei:zeile`-Zitaten, zwei Teile. (1) `DC-FA-CODE-001`-Erweiterung — opt-in `codepaths.check-lines` prüft die Zeilen-Referenz eines Inline-Code-Pfads (`datei:<von>-<bis>`): Ziel existiert **und** hat ≥ `bis` Zeilen (sonst `citation-out-of-range`) **und** `von ≤ bis` (sonst `citation-inverted-range`); Default aus **byte-identisch** (die Zeile wurde bisher erkannt und verworfen). (2) Neue Anforderung `DC-FA-CITE-001` — 18. Regelmodul `citations` (opt-in): ein per Direktive `d-check:cite` ausgezeichneter Zitatblock wird **zeichengenau** gegen die zitierte Quell-Spanne geprüft (`citation-mismatch`), greift die `codepaths`-`datei:zeile`-Erkennung auf (kein zweiter Detektor), hermetisch, fail-closed. Bereich `CITE` in §3, `citations` in `DC-FA-CLI-002` + Glossar; `DC-FA-CODE-001.a`-Erweiterung + `DC-FA-CITE-001.a` + Grund-Codes in der Spezifikation; Begründung (Erweiterung vs. eigenes Modul, `verbatim`/Direktiven-Design) in begleitender ADR. Zweite Direktive `d-check:cite`. §4-Vorfragen entschieden: Adopter-Rückfrage empirisch (33/33 Zitate in Inline-Code ⇒ `codepaths`-Erweiterung, kein Prosa-Scanning), Zuschnitt Form (c). Anlass: die committet-vendored Baseline erzeugt Zeilen-Zitate, die beim nächsten Tag-Bump still verfaulen | — |
| 0.47.0 | 2026-07-18 | Change Request (Konsument `ai-harness-course`): neue Anforderung `DC-FA-REF-001` — **geteiltes Referenz-Ventil** `ignore-refs` mit **Quell-Skopus** (`in:`) und Zwei-Feld-Semantik (`refs ∧ ¬keep`; `keep` gewinnt unbedingt und reihenfolge-unabhängig, **nicht** gitignore-Last-Match). Das bisher **modul-lokal** in `DC-FA-CODE-001` wohnende `ignore-refs` wird zur **querschnittlichen** Anforderung: `links`/`anchors`/`codepaths` verweisen darauf; `codepaths.ignore-refs` bleibt **Alias** (kein Config-Bruch). Ziel-Achsen-Pendant zu `scan.ignore` (`DC-FA-SCAN-001`, Quell-Achse — jene entfernt Dateien, dieses Ziele). Bereich `REF` in §3; `DC-FA-CODE-001`/`DC-FA-LINK-001`/`DC-FA-ANCH-001` an das Ventil angebunden. §4-Vorfrage vom Auftraggeber entschieden (Option a: neues geteiltes Kürzel statt Änderung dreier Anforderungen; **gemeinsames Kriterium**: querschnittlich → neues Kürzel, Einzelmodul → bestehende Anforderung ändern). `DC-FA-REF-001.a` + Schema-Keys (`ignore-refs[].in`/`refs`/`keep`) + Alias-Semantik in der Spezifikation, Begründung (Zwei-Feld vs. `!`-Negation, Alias-Pfad) in begleitender ADR, Implementierung/Realdatenbeleg/Release folgen separat. Anlass: Template-Verzeichnisse mit Ziel-Repo-Platzhaltern zwingen heute das ganze Verzeichnis in `scan.ignore` und machen damit auch die **echten** Verweise blind, deren Auflösung beim Release unveränderlich eingefroren wird | — |
| 0.46.0 | 2026-07-17 | Change Request (Auftraggeber): die **Komma-Kurzform** `<FAM>-AAA, BBB` wird **fail-closed** (Exit 2) statt still verschluckt — betrifft `DC-FA-COV-001` und, über den geteilten Reader, `DC-FA-XREF-001`. Zugesagt waren nur `..`-Range und `/`-Aufzählung; die Kurzform war nie Vertrag, ihr **stiller Drop** aber auch nicht: `GG-SCN-001, 007` deckte nur `GG-SCN-001` und erzeugte eine falsche Waise. Verworfen: (a) Komma-Enum unterstützen — d-check kann eine gemeinte Kurzform nicht von einer Zahl im Fließtext unterscheiden (`GG-QA-001, 007 Sekunden`), das wäre Raten; (b) Status quo — der stille Drop ist die schlechteste Option. Gewählt: die **Gestalt** triggert (Kennung + Komma + Ziffern), der Inhalt ist keine unterstützte Notation ⇒ Exit 2 mit Hinweis — dieselbe Logik wie bei `AAA>BBB`. Ein Komma vor einer **vollständigen** Kennung (`GG-AR-COMP-CORE, GG-AR-COMP-DOMAIN`) bleibt unberührt. Neues Negative- und Boundary-Kriterium; Schritt 3 in `DC-FA-COV-001.a`; Begründung in der begleitenden ADR. Anlass: Konsumenten-Report grid-gym gegen v0.45.1 — reale §27.1-Zeilen `GG-SCN-001, 007` ließen das produktiv verdrahtete `trace.coverage` das Mapping nicht zählen | — |
| 0.45.0 | 2026-07-17 | Change Request (Auftraggeber): `DC-FA-XREF-001` um **`forward.req-pattern`** erweitert (RE2, Default `requirements.id-pattern`) — symmetrisch zum vorhandenen `backward.req-pattern`, ein Denkmodell statt zwei. Bis dahin las die Vorwärts-Sicht ihre Anforderungs-IDs **still** über `requirements.id-pattern`, die Rück-Sicht über ihr eigenes Muster; die Kopplung stand weder im Vertrag noch in der Config-Oberfläche. Folge bei einer bewusst gescopten RTM (Architektur-Meta ausgeschlossen): die Vorwärts-Sicht ist leer, **jede** Rück-Kante wird als „ohne RTM-Eintrag“ gemeldet, und die eigentliche `F \ B`-Drift verschwindet — ein Falschbefund, der wie echter Drift aussieht. Neu festgehalten: **die Vergleichs-Schlüsselmenge ist nicht die RTM-Anforderungsmenge** (belegt: eine ID, die das Muster trifft, aber keine RTM-Zeile hat, wird verglichen). Neues Boundary-Kriterium (RTM-Scope ≠ Vergleichs-Scope); Schema-Zeile + Algorithmus-Schritt 2 in `DC-FA-XREF-001.a`; Begründung in der begleitenden ADR. Anlass: Realdaten-Lauf des Konsumenten grid-gym gegen v0.44.0 (Defekt 1 von zweien), belegt durch Umschalten **nur** dieses Musters bei identischen Dateien | — |
| 0.44.2 | 2026-07-17 | Change Request (Auftraggeber): die Vakuitäts-Stufe aus 0.44.1 von einer **Ursachen-** auf eine **Wirkungs**-Fassung gezogen. 0.44.1 band Vakuum an die Muster-Ursache („Given ein `design-pattern`, das … vorbeigreift“); ein **übergriffiges `exclude-req`** — fehlerfreie Muster, aber ein Ventil, das jede Anforderung verschluckt — schaltete das Gate bei realem Drift ebenso still ab, war aber von keinem Akzeptanzkriterium gedeckt. Vakuität wird daher **nach** dem Ausschluss gemessen (das Ventil ist selbst eine kuratierte, drift-fähige Kante), und geprüft wird die **Wirkung** — ob der Abgleich konstruktionsbedingt überhaupt einen Befund liefern könnte — statt einer Ursachenliste, die bei der nächsten unbekannten Ursache erneut risse. Neues Negative-Kriterium (Ventil, samt ventil-benennender Meldung); Ausschluss-Stufe in der Fehlerpräzedenz von `DC-FA-XREF-001.a`; Begründung in der begleitenden ADR. Anlass: unabhängiges Closure-Review — R3 reproduzierte `exclude-req: '.'` mit `0 Differenz(en)`/Exit 0 bei echtem Drift, R4 wies die AK-Lücke nach | — |
| 0.44.1 | 2026-07-17 | Change Request (Auftraggeber): `DC-FA-XREF-001` um eine **Vakuitäts-Stufe** geschärft — ein Abgleich, aus dem keine Kante fällt, ist **kein bestandener** Abgleich, sondern Exit 2. Vakuum ist definiert als **beide** Sichten kantenleer (typischer Anlass: ein `design-pattern`, das kompiliert, aber am Artefakt-Namensraum vorbeigreift — die Namensraum-Kongruenz war bis dahin nur als Vorbedingung *beschrieben*, nicht mechanisiert) **oder** die Rück-Sicht kantenleer unter `mode: superset` (dann kann `B \ F` konstruktionsbedingt nie einen Befund liefern). Abgegrenzt: eine **einseitig** leere Vorwärts-Sicht bleibt ein wohldefiniertes Ergebnis (Diff über `keys(F) ∪ keys(B)`) und meldet `B \ F` laut — der erwartete Bootstrap-Zustand vor der Restrukturierung der Vorwärts-Sicht, den ein Guard sonst mit einer Config-Fehldiagnose abwürgte. Neues Negative- und Boundary-Kriterium; Vakuitäts-Stufe in der Fehlerpräzedenz von `DC-FA-XREF-001.a` der Spezifikation; Begründung + Abgrenzung zum Nullmengen-Guard der Tabellenquellen in der begleitenden ADR. Anlass: unabhängiges Closure-Review — R1 reproduzierte das stille Grün, R2 wies den ersten, symmetrisch je Sicht feuernden Fix als vertragswidrig nach | — |
| 0.44.0 | 2026-07-16 | Change Request (Auftraggeber): neue Anforderung `DC-FA-XREF-001` — **Kreuzverweis-Konsistenz zweier Traceability-Sichten** (`trace.cross-consistency`, opt-in): der `--trace`-Lauf vergleicht zusätzlich die Vorwärts-RTM-Tabelle (Anforderung → Design-Menge) gegen die Rückwärts-`Bezug`-Kanten (Design → Anforderung) und meldet je Anforderung die beiden Mengendifferenzen `F(R) \ B(R)`/`B(R) \ F(R)` mit Richtungslabel; Modus `equal`/`superset`, `1:N` Normalfall. Beide Sichten kuratierte Tabellen über den header-gebundenen Reader (`DC-FA-REQ-001`) + range-aware Span-Semantik (`DC-FA-COV-001`); Rück-Kanten = Quelle der Wahrheit (Artefakt-ID = erste Spalte via `design-pattern`, `Bezug`-Zelle range-aware). Ableitungssprünge per `exclude-req` (RE2) ausgenommen. Advisory unter `--trace`; Exit-Änderung nur über das globale `--require-complete` (`DC-FA-CLI-011`). Fail-closed (ungültiges Regex/fehlende Spalte/ID-Header nicht genau einmal/unbekannter `mode` ⇒ Exit 2); ohne `trace.cross-consistency`-Block RTM byte-identisch (`DC-QA-02`/`DC-QA-03`). Bereich `XREF` in §3; additive Erweiterung des `--trace`-Laufs (`DC-FA-CLI-009`) **ohne** RTM-Änderung (separate advisory Befunde, keine RTM-Spalte); `DC-FA-XREF-001.a` + Schema-Keys (`trace.cross-consistency.*`) in der Spezifikation; Implementierung, Realdatenbeleg und Release folgen separat. Anlass: Konsument grid-gym (Trigger 088) — §27.1 nannte {GG-AR-COMP-CORE, GG-AR-COMP-DOMAIN}, die `Bezug`-Rück-Kanten {GG-AR-P-005, GG-AR-P-009, GG-AR-COMP-SCHED}, Schnittmenge null, von keinem Gate bemerkt | — |
| 0.43.0 | 2026-07-14 | Change Request (Auftraggeber): neue Anforderung `DC-FA-REQ-001` — **native tabellarische Anforderungsquellen + Nullmengen-Guard** für die RTM. `trace.requirements.format: table` liest Markdown-Pipe-Tabellen über konfigurierte Header-Namen (`table.id-column`, genau eine von `table.text-column`/`.text-columns`, optional `.modality-column`); die ID-Zelle muss als Ganzes auf `id-pattern` passen, die gebundene Textzelle liefert RTM-Titel/Body, eine gesetzte Modalitätsspalte ist die alleinige Keyword-Quelle für `DC-FA-MOD-001`. `table.duplicate-ids` ist `error` (Default), `first` oder `last`. Beide Formate münden in dasselbe RTM-Modell. **Fail-closed:** nichtleer explizite `requirements.source` oder Tabellenmodus mit null erkannten Anforderungen sowie unbekanntes Format/fehlende oder doppelte konfigurierte Spalten ⇒ Exit 2 (auch mit `--require-complete`) statt irreführendem `0 Anforderungen, 0 Waisen`/Exit 0. `source: ""` gilt wie abwesend. Ohne `trace`-Block bleibt der Heading-Default samt Deduplizierung/leerer RTM/Exit 0 byte-identisch (`DC-QA-02`/`DC-QA-03`). Mit-Modifikation `DC-FA-CLI-009`; Bereich `REQ` in §3; Spezifikation, ADR, Implementierung, Realdatenbeleg und Release folgen separat. Anlass: reproduzierter Konsumentenbefund `m-trace` mit d-check v0.42.0 — 371 eindeutige IDs in Tabellen mit den Text-Headern `Anforderung`/`Akzeptanzkriterium`, explizite Quelle und passende Regex ergaben null Anforderungen bei Exit 0 | — |
| 0.42.0 | 2026-07-11 | Change Request (Auftraggeber): neue Anforderung `DC-FA-MOD-001` — **Modalitäts-Klassifikation der Anforderungen** (`trace.requirements.modality`, opt-in): d-check klassifiziert jede RTM-Anforderung anhand **konfigurierbarer Modal-Verb-Schlüsselwörter** (Built-in DE+EN-RFC-2119-Defaults; `modality.levels` Stufe→Keywords, `modality.require-levels` welche Stufen gaten, Default `[must]`) über den **ersten** Treffer im Anforderungs-Body (Längster-Treffer-zuerst gegen `MUSS NICHT`≠`DARF NICHT`, case-insensitiv/wortgrenzen-genau; kein Treffer ⇒ Stufe `unknown`). Neue **Modality-Spalte** (konditional); `--require-complete` ([`DC-FA-CLI-011`](#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code)) bricht dann **nur** bei Waisen der `require-levels`-Stufen (SOLLTE/KANN/`unknown` advisory). Fail-closed (leerer Stufen-Name/Keyword, `require-levels`-Eintrag weder Stufe noch `unknown` ⇒ Exit 2), strikt opt-in, default-aus **byte-identisch** (`DC-QA-02`/`DC-QA-03`; ohne `modality` gaten alle Waisen wie bisher). Bereich `MOD` in §3; `DC-FA-MOD-001.a` + Schema-Keys (`trace.requirements.modality.levels`/`require-levels`) in der Spezifikation; Mit-Modifikation `DC-FA-CLI-009` (Modality-Spalte). `--print-config` führt den `modality`-Block. Begründung + Matching-/Unknown-Semantik in begleitender ADR. Anlass: Konsumenten-Analyse grid-gym — die 10 Coverage-Rest-„Waisen" sind 5× KANN (Future) + 4× Nicht-Ziele + 1× DARF NICHT; die slice-zentrische RTM behandelte MUSS und KANN gleich | — |
| 0.41.0 | 2026-07-11 | Change Request (Auftraggeber): neue Anforderung `DC-FA-COV-001` — **kuratierte Coverage-Quellen der RTM** (`trace.coverage`, opt-in): eine dritte Referenzklasse (Liste benannter `files` + `label` + `ranges` + `sections`/`exclude-sections`), die eine ausgelagerte Traceability-Matrix **range-aware** als Coverage einliest, **ohne** `adrs`/`slices` zu berühren. `<FAM>-AAA..BBB`/`<FAM>-AAA/BBB/CCC` expandieren (breiten-erhaltend, gegen `requirements.id-pattern` validiert); Abschnitts-Whitelist/Blacklist (dieselbe Span-Semantik wie `matrix.exclude-sections` — gegen die „…ohne Design-Artefakt"-Falle). Mit-Modifikationen: `DC-FA-CLI-009` (RTM trägt bei aktiver `trace.coverage` eine **Coverage-Spalte** + `coverage`-Feld in `--json`/`--yaml`) und `DC-FA-CLI-011` (**Waise = ¬slice ∧ ¬coverage**; Slice **oder** Coverage deckt ab, bloße ADR-Referenz weiterhin nicht). Fail-closed (fehlende Datei / ungültige Range `AAA>BBB` / Breiten-Mismatch ⇒ Exit 2), strikt opt-in, default-aus **byte-identisch** (`DC-QA-02`/`DC-QA-03`). Bereich `COV` in §3; `DC-FA-COV-001.a` + Schema-Keys (`trace.coverage[].files`/`label`/`ranges`/`sections`/`exclude-sections`) in der Spezifikation; `--print-config` führt den `coverage`-Block. Begründung + Range-/Sektions-Semantik in begleitender ADR. Anlass: Konsumenten-Analyse grid-gym — 171 „Waisen" waren zu ≥122 anderswo (ADR/traceability.md/Wellen) belegt; d-checks slice-zentrische RTM verfehlte die kuratierte Deckungs-Matrix | — |
| 0.40.0 | 2026-07-11 | Change Request (Auftraggeber): `DC-FA-CLI-009` (Requirements Traceability Matrix) um einen **opt-in `trace`-Config-Block** erweitert — die vier bislang hart an d-checks Konvention gebundenen RTM-Annahmen sind überschreibbar: Anforderungs-Quelldatei + Kennungs-Gestalt (`trace.requirements.source`/`.id-pattern`) sowie je Referenzklasse ADR/Slice das Verzeichnis, die Dateinamen-Gestalt (Capture-Gruppe = Owner-Kennung) und das Owner-Präfix (`trace.adrs.*`/`trace.slices.*`). Jedes Feld optional; abwesend ⇒ d-checks Konventions-Default ⇒ RTM **byte-identisch** (`DC-QA-02`), nichts geschrieben (`DC-QA-03`). Fail-closed: ungültige Regex oder `file-pattern` ohne Capture-Gruppe ⇒ Exit 2. **Kehrt die 0.21.0-Out-of-Scope-Zeile „frei konfigurierbare Quell-Pfade jenseits der adoptierten Harness-Konvention" um** (durch bewusst begrenzte, explizit gesetzte Config ersetzt — kein Ableiten, je eine ADR-/Slice-Klasse, kein leerer ADR-Präfix, kein VCS). Config-Schema `trace.*` + Algorithmus-Konfigurierbarkeit in `DC-FA-CLI-009.a` der Spezifikation; Begründung (Konsumenten-Konventions-Bindung, Design spiegelt `ids.patterns`) in begleitender ADR. `DC-FA-CLI-011` (`--require-complete`) erbt die konfigurierten Quellen unverändert (gleicher RTM-Lauf). Anlass: Konsumenten-Befund grid-gym 2026-07-11 — `make doc-trace` sah nur 6 von 243 Anforderungen (allein die `GG-QA-*`-Familie traf zufällig d-checks `-QA-`-Default-Gestalt), die übrigen 40 Familien und alle `NNN-…md`-Slices blieben unsichtbar | — |
| 0.39.0 | 2026-07-06 | Schärfung `DC-FA-CLI-006` (Auftraggeber): die `--suggest-config ai-harness[-init]`-Vorlage an die **gelebte** Dogfood-Konvention angeglichen — `spans`/`hostpaths` ins fixe Standard-Modulset aufgenommen (revidiert die 0.26.0-„situativ nicht aktiviert"-Einordnung; d-checks eigene `.d-check.yml` führte sie längst) und ein **repo-bewusster `planning`-Block** ergänzt (aktiv bei vorhandener `roadmap`, sonst auskommentiert; im Voll-Kanon `ai-harness-init` aktiv). `vcs`/`commits` (Commit-Range) werden auf `--print-mk` verwiesen statt ins statische `modules` gelegt; `versions`/`targets` bleiben bewusst vertagt (repo-spezifische `pin-pattern`/`authority`). Neu benannt: **Eignungs-Kriterium K1–K4** (konventions-kanonisch · ableitungsfrei/konventions-feste Config · Baum-Scan-tauglich · hermetisch) + die **geschlossene** Aktiv-Menge im Body; die kanonische Vorlage in der Spezifikation (`DC-FA-CLI-006.a`) deckt jetzt die emittierte Ausgabe **1:1** (Kommentarzeile inkl. `--print-mk`-Verweis + `codepaths`-Block ergänzt) — der Normativitäts-Spalt (Code-Kommentar ≠ Norm) ist geschlossen. Zugleich die situativen-Modul-Enumeration (AKs/Out-of-Scope) um das seit 0.38.0 fehlende `targets` vervollständigt. Betrifft nur die `ai-harness`-Vorlage (nicht den generischen Quellen-Modus, nicht die eigene `.d-check.yml`); `DC-QA-02`/`DC-QA-03` unberührt (nur mehr Ausgabe). Begründung + Eignungs-Kriterium in begleitender ADR. Anlass: Nutzer-Analyse „welche Module nutzt `--suggest-config ai-harness` nicht, und warum nicht" (2026-07-06) | — |
| 0.38.0 | 2026-07-05 | Neue Anforderung `DC-FA-TGT-001` (Modul `targets`, opt-in): Deklarations-Konsistenz zwischen Doku und Build-Targets — jedes in einer Doku-**Tabellenzeile** als ` `make X` ` behauptete Target muss eine Makefile-Regel sein (sonst `gate-phantom`), und jede Makefile-Regel (minus `targets.exempt-targets`) muss in der Autoritäts-Doku als ` `make X` ` stehen (sonst `gate-undocumented`) — die maschinelle Form des Vertrags „kein halluziniertes / kein undokumentiertes Gate". **Tabellen-Scoping** (`^\|`, nur Tabellenzeilen — Prosa zählt nicht, sonst spuriöse `gate-phantom`). **Hermetisch** wie `DC-FA-PLAN-001`: Filesystem-Port `ReadFile` auf die konfigurierten Dateien, **kein** Makefile-Ausführen, **kein** git, **kein** Netz (`DC-QA-02`/`DC-QA-03` unberührt); Zeilen-Heuristik für Regelnamen (keine Pattern-Rules/variablen Targets, ≡ dem abgelösten Skript). Strikt opt-in, fail-closed (fehlende konfigurierte Datei ⇒ Exit 2; leeres `makefiles`/`doc-tables` ⇒ inert), diagnose-only, default-aus byte-identisch. 17. Regelmodul; Bereichskürzel `TGT` in §3, `targets` in `DC-FA-CLI-002` + Glossar, Algorithmus-Sektion `DC-FA-TGT-001.a` + Schema-Keys (`targets.makefiles`/`doc-tables`/`authority`/`exempt-targets`) in der Spezifikation; die Grund-Codes `gate-phantom`/`gate-undocumented` (§4) landen mit der Modul-Implementierung (AllReasons-↔-§4-Lockstep). Zugleich **`DC-FA-CLI-010`-Erweiterung** (10→11 Targets): `--print-mk` trägt ein `doc-targets`-Target (`--enable targets` + Fokus-`--disable`, hermetisch ohne Range); `--print-config`/`--suggest-config` führen `targets`. Anlass: Auftraggeber 2026-07-05 — `tools/gate-consistency.sh` driftet über die Repo-Familie (a-check ≠ d-check), Klasse-A-Mechanisierung [`MR-007`](../harness/conventions.md#mr-007--auflösung-von-mr-003-doc-check-als-dogfooding) „verteilen statt kopieren": die verteilbare Modul-Form löst den cross-repo-Kern (Doku↔Makefile), d-check dogfoodet das Modul für sein eigenes `make gate-consistency`-Gate. Identitäts-Ausweitung „Doku-Checker → Deklarations-Konsistenz-Checker" (Makefile-Lesen via Filesystem-Port, wie `planning` die Verzeichnis-Struktur) in begleitender ADR | — |
| 0.37.1 | 2026-07-03 | Review R1 (doc) + R2 (code) zum `DC-FA-TRK-001`-CR, präzisiert: Verzeichnis-Ziele (Index führt nur Dateien) und Symlink-Referenzen (kategorisch [`DC-FA-LINK-002`](#dc-fa-link-002--symlink-ablehnung)-Domäne — sonst false-positive hinter getrackten Verzeichnis-Symlinks) explizit kein Kandidat/Out-of-Scope; Auflösungs-Mechanik ausdrücklich unabhängig von der Aktivierung des Moduls `links`; intent-to-add + linked worktree als Ränder benannt. `DC-FA-CLI-010`-AKs/Out-of-Scope von neun auf **zehn** Targets nachgezogen (`doc-tracked` — Selbstwiderspruch behoben); `DC-FA-CLI-006`-Enumeration der situativen Module um `commits`/`planning`/`tracked` vervollständigt | — |
| 0.37.0 | 2026-07-03 | Neue Anforderung `DC-FA-TRK-001` (Modul `tracked`, opt-in): Getrackt-Status auflösbarer Referenz-Ziele — jedes auflösbare, **existierende** Link-/Bild-Ziel muss im **git-Index getrackt** sein, sonst `target-untracked` (die Referenz wäre auf jedem frischen Klon `target-missing` — Umgebungs-Drift zwischen Arbeitsbäumen, am Entstehungsort gefangen statt erst in der CI des nächsten Checkouts). Wahrheit ist der **Index**, nicht die `.gitignore`-Syntax (kein zweiter Regel-Interpreter; frisch gestagte Dateien gelten als getrackt — WIP-tauglich). Liest `.git` über den **VCS-Port** (dritte Nutzung: `vcs` Range-Diff, `commits` Messages, `tracked` **Index** — ohne Range), reine-Go/ohne Netz, lokal/lesend/deterministisch (`DC-QA-02`/`DC-QA-03` wie bei `DC-FA-VCS-001` formuliert). Kein Doppelbefund (nur existierende Ziele; `target-missing` bleibt `links`, Prinzip von `DC-FA-PIN-001`), Ventil `tracked.exempt-targets`, strikt opt-in/fail-closed (aktiv ohne lesbares `.git` ⇒ Exit 2)/diagnose-only/default-aus byte-identisch. 16. Regelmodul; Bereichskürzel `TRK` in §3, `tracked` in `DC-FA-CLI-002` + Glossar, Algorithmus-Sektion `DC-FA-TRK-001.a` + Grund-Code `target-untracked` + Schema-Key (`tracked.exempt-targets`) in der Spezifikation. Zugleich **`DC-FA-CLI-010`-Erweiterung** (9→10 Targets): `--print-mk` trägt ein `doc-tracked`-Target. Anlass: Auftraggeber-Frage 2026-07-03 („Was passiert, wenn ein Dokument ein gitignoriertes Dokument referenziert?") + Demo-Beleg (Erzeuger-Checkout grün, frischer Klon `target-missing`); heutige Ventile (CI-Netz, gitignore+`scan.ignore`-Doppel nach [`MR-017`](../harness/conventions.md#mr-017--lokale-baseline-lese-form-cache-aus-dem-selbst-scan-ausgenommen)-Muster, Vendoring nach [`MR-019`](../harness/conventions.md#mr-019--regelwerk-lese-form-committet-statt-gecacht-nachtrag-zu-mr-017)-Muster) fangen die Falle erst spät oder nur je Einzelfall | — |
| 0.36.0 | 2026-07-01 | Neue Anforderung `DC-FA-PLAN-001` (Modul `planning`, opt-in): maschinelle Durchsetzung der Planning-Lifecycle-Invariante — die Roadmap trägt den Ruhe-Marker (`planning.marker`, „Keine aktive Welle") in ihrem `planning.heading`-Abschnitt (`## Aktuelle Welle`) genau dann, wenn kein `slice-*` (`planning.slice-glob`) im Verzeichnis liegt (`hasActive == hasSlices`), sonst `planning-drift`. **Hermetisch** (nur Roadmap-Datei + Verzeichnis-Listing, **kein** git, **kein** Netz, read-only) — normales Modul wie `codepaths`, `DC-QA-02`/`DC-QA-03` unberührt; fail-closed bei fehlender kanonischer Überschrift bzw. Roadmap-Datei (Heading-Guard), strikt opt-in, diagnose-only, default-aus byte-identisch. 15. Regelmodul; Bereichskürzel `PLAN` in §3, `planning` als Modul in `DC-FA-CLI-002` + Glossar, Algorithmus-Sektion `DC-FA-PLAN-001.a` + Grund-Code `planning-drift` + Schema-Keys (`planning.roadmap`/`marker`/`heading`/`slice-glob`) in der Spezifikation. Anlass: Auftraggeber — `tools/planning-consistency.sh` mechanisieren (letzter Kandidat des `tools/*.sh`-Audits, [`MR-007`](../harness/conventions.md#mr-007--auflösung-von-mr-003-doc-check-als-dogfooding)-Klasse „verteilen statt kopieren"); bewusst nachrangig (die „Keine aktive Welle"-Konvention ist harness-layout-spezifisch, kleinerer Verteilungswert) — im Gegensatz zu `vcs`/`commits` **ohne** git/VCS-Port, rein hermetisch. `make planning-check` dogfoodet das Modul. Zugleich **`DC-FA-CLI-010`-Erweiterung** (8→9 Targets): `--print-mk` trägt ein `doc-planning`-Target; `--print-config`/`--suggest-config` führen `planning` | — |
| 0.35.0 | 2026-07-01 | Neue Anforderung `DC-FA-COMMITS-001` (Modul `commits`, opt-in): maschinelle Durchsetzung der Traceability-Regel — jede geprüfte Commit-Message muss eine Kennung nach `commits.id-patterns` (`ADR-`/`MR-`/`DC-`/`slice-`) auf einer Inhalts-Zeile tragen, sonst `commit-untraceable`. Liest die Commit-**Messages** über **denselben VCS-Port** wie `DC-FA-VCS-001` (reine-Go-git, **ohne git-Binary** → distroless bleibt, **ohne Netz**), erweitert um Message-Lesen; zwei Quellen für dieselbe Prüfung: `--range <base>..<head>` (CI/Push, Nicht-Merge-Commits) und `--commit-msg <datei\|->` (commit-msg-Hook, einzelne Pending-Message). Uniforme `#`-/scissors-Bereinigung (Kennung auf Inhalts-Zeile), Betreff-Ausnahme `commits.exempt-pattern` (Selbstkonfig `^(Merge \|Revert )`). Strikt opt-in (nie Default, wie `external`/`vcs`), fail-closed ohne `.git`/Range/Message, diagnose-only; erweiterter Eingabe-Scope, aber lokal/lesend/deterministisch — `DC-QA-02`/`DC-QA-03` unberührt. 14. Regelmodul; Bereichskürzel `COMMITS` in §3, `commits` als Modul in `DC-FA-CLI-002` + Glossar, Algorithmus-Sektion `DC-FA-COMMITS-001.a` + Grund-Code `commit-untraceable` + Schema-Keys (`commits.id-patterns`/`exempt-pattern`) in der Spezifikation. Anlass: Auftraggeber — `tools/trace-check.sh` vollständig mechanisieren (Copy-Drift über die Repo-Familie, [`MR-007`](../harness/conventions.md#mr-007--auflösung-von-mr-003-doc-check-als-dogfooding)-Klasse „verteilen statt kopieren"): die verteilbare Modul-Form löst es im Image; d-check dogfoodet das Modul für sein eigenes `make trace-check`-Gate. Das „nächste `adr-check`" — dieselbe VCS-Port-Präzedenz wie `DC-FA-VCS-001`, hier auf Commit-Messages statt Datei-Inhalt. Zugleich **`DC-FA-CLI-010`-Erweiterung** (7→8 Targets): `--print-mk` trägt ein `doc-commits`-Target (`--enable commits` + aus `ValidModules` abgeleitete Fokus-`--disable`-Liste, `--range`) — die **verteilte** Commit-Traceability für Konsumenten ohne Skript-Kopie („verteilen statt kopieren", parallel zu `doc-immutable`); `--print-config`/`--suggest-config` führen `commits` in der Verfügbar-/opt-in-Liste | — |
| 0.34.0 | 2026-06-29 | `DC-FA-CODE-001` (Modul `codepaths`) um `ignore-refs` erweitert: eine Glob-Liste nimmt **bestimmte Ziel-Pfade** von der Existenz-Prüfung aus — **referenz-weit** (egal Datei/Zeile), als Register bewusst entfernter/historischer Artefakte (Tombstones); dritte Ventil-Achse neben dem zeilenweisen `d-check:ignore` und dem datei-weiten `exempt-paths`. Bewusster Akt mit Gate (ohne Eintrag bleibt `codepath-missing`), Default-leer byte-identisch. Schema-Key `codepaths.ignore-refs` + §DC-FA-CODE-001.a-Schritt in der Spezifikation. Anlass: die Frozen-Doc-Refactoring-Falle — immutable ADRs zitieren Code-Pfade, die bei Refactoring/Löschung dangeln, aber nicht editierbar sind; gelöst und zugleich das nur „pfad-stabil behaltene" `tools/adr-immutable-check.sh` entfernt; begleitende ADR (Supersedes die „Skript-behalten"-Teilentscheidung der VCS-ADR) | — |
| 0.33.0 | 2026-06-29 | Neue Anforderung `DC-FA-VCS-001` (Modul `vcs`, opt-in): git-historienbasierte Immutabilität des Core über eine Commit-Range — `core(BASE)` ≟ `core(HEAD)`, geliefert über `--range <base>..<head>` (CI/Push) oder `--staged` (pre-commit). Liest das read-only `.git` über einen eigenen **VCS-Port** (reine-Go-git, **ohne git-Binary** → distroless bleibt, **ohne Netz**); erweiterter Eingabe-Scope (git + Range statt nur Markdown-Baum), aber lokal/lesend/deterministisch — `DC-QA-02`/`DC-QA-03` unberührt. Geprüft wird jede in der Range geänderte, der Klasse (`vcs.paths`) entsprechende Datei mit immutabler BASE (`vcs.immutable-when`): Körper-Drift, unzulässiger Status-Übergang (`vcs.head-allow`) oder Löschung/Umbenennung → `core-drift-vcs`. Strikt opt-in (nie Default, wie `external`), fail-closed bei fehlendem `.git`/Range, diagnose-only. **Die volle git-Garantie, die `DC-FA-IMM-001` (hermetischer Pin) bewusst der späteren VCS-Stufe überließ** — beide koexistieren als Defense-in-Depth. 13. Regelmodul; Bereichskürzel `VCS` in §3, `vcs` als Modul in `DC-FA-CLI-002` + Glossar, Algorithmus-Sektion `DC-FA-VCS-001.a` + Grund-Code `core-drift-vcs` + Schema-Keys (`vcs.paths`/`immutable-when`/`exclude-sections`/`status-line`/`head-allow`) in der Spezifikation. Anlass: Auftraggeber — `adr-immutable-check.sh` vollständig mechanisieren (Copy-Drift über die Repo-Familie, [`MR-007`](../harness/conventions.md#mr-007--auflösung-von-mr-003-doc-check-als-dogfooding)-Klasse): die verteilbare git-Form löst es im Image; d-check dogfooded das Modul für die eigenen Accepted-ADRs. Zugleich **DC-FA-CLI-010-Erweiterung** (6→7 Targets): `--print-mk` trägt ein `doc-immutable`-Target (`--enable vcs` + aus dem Modulsatz abgeleitete Fokus-`--disable`-Liste, RANGE/STAGED) — die **verteilte** git-Garantie für Konsumenten ohne Skript-Kopie („verteilen statt kopieren"); `model.ValidModules` dafür exportiert. Außerdem **Config-Surface-Bereinigung**: `--print-config` (`DC-FA-CLI-005`) führt jetzt **alle** Module (die zuvor fehlenden `pins`/`immutable` + `vcs` ergänzt) und `--suggest-config ai-harness` (`DC-FA-CLI-006`) nennt die situativen opt-in-Module vollständig (`versions`/`pins`/`immutable`/`vcs` nachgezogen) — die „Verfügbar"-Liste war eine Harness-Ehrlichkeits-Lücke über drei Slices hinweg | — |
| 0.32.0 | 2026-06-28 | Neue Anforderung `DC-FA-IMM-001` (Modul `immutable`, opt-in): Immutabilitäts-Pin gegen Core-Drift — eine Datei mit Inline-Marker `<!-- immutable: sha256:… -->` wird gegen den whitespace-normalisierten **Core** (Datei ohne die Marker-Zeile und ohne die per `immutable.exclude-sections` benannten Abschnitte) gehasht; Abweichung → `core-drift`. Hermetische, im read-only-Arbeitsbaum entscheidbare Immutabilitäts-Prüfung (kein git; die git-historienbasierte Diff-Form bleibt Out-of-Scope bzw. spätere opt-in-Stufe, in begleitender ADR festgehalten). Opt-in pro Datei, default-off byte-identisch (`DC-QA-02`), diagnose-only. 12. Regelmodul; Bereichskürzel `IMM` in §3, `immutable` als Modul in `DC-FA-CLI-002` + Glossar, Algorithmus-Sektion `DC-FA-IMM-001.a` + Grund-Code `core-drift` + Schema-Key (`immutable.exclude-sections`) in der Spezifikation. Anlass: Auftraggeber — das ADR-Immutable-Gate war nur ein Skript (Copy-Drift über die Repo-Familie, [`MR-007`](../harness/conventions.md#mr-007--auflösung-von-mr-003-doc-check-als-dogfooding)-Klasse „verteilen statt kopieren"); die verteilbare Pin-Form löst das hermetisch, die volle git-Garantie bleibt einem späteren VCS-Adapter vorbehalten | — |
| 0.31.0 | 2026-06-28 | Neue Anforderung `DC-FA-MTX-003` (Modul `matrix`): **Token-basierte** Referenz-Richtung + Provenance-Marker + Grandfathering. Eine Klasse kann ein `token`-Regex tragen → `matrix` fängt verbotene Referenzen auch als bare ID-Token im Körper (nicht nur als Link), `matrix-forbidden` in Token-Form. Provenance-Marker `<!-- d-check:status-provenance -->` auf der Zeile nimmt eine verbotene Token-Referenz aus (deklarierte Provenance/Verifikations-Zeiger) — `matrix`' **erster** Zeilen-Marker, kehrt die „nur strukturelle Ausnahmen"-Haltung von `DC-FA-MTX-001` bewusst um (benannt/semantisch, nicht generisches Muting); Ehrlichkeit bleibt Reviewer. Neues `matrix.exempt-paths` grandfathered immutable `Accepted`-ADRs (Regelwerk §Referenz-Richtung). Default-aus byte-identisch (`DC-QA-02`). §DC-FA-MTX-001.a-Schritt + Schema-Keys (`matrix.classes[].token`, `matrix.exempt-paths`) in der Spezifikation. Anlass: Auftraggeber — d-check mechanisiert die Referenz-Richtung, die das adoptierte Regelwerk bewusst dem Reviewer überließ (wie schon [`MR-006`](../harness/conventions.md#mr-006--referenzrichtung-spec-straten-verweisen-nie-abwärts-auf-adrs)/`matrix`); der Marker macht die Provenance-vs-Entscheidungsgrundlage-Unterscheidung grep-bar | — |
| 0.30.0 | 2026-06-28 | Neue Anforderung `DC-FA-MTX-002` (Modul `matrix`): Verweisrichtung **innerhalb** einer geordneten Dokumentklasse — eine Klasse kann `order` (Pfad-Globs, autoritativste Schicht zuerst; Rang = erster Treffer) plus `direction: no-downward` tragen; ein klasseninterner Abwärtsverweis (höherrangig → niederrangig, auch über mehrere Stufen) ⇒ neuer Grund-Code `matrix-downward`. Additiv zu den Klassen-Paar-Regeln (`DC-FA-MTX-001`); generalisiert die Spec-Straten-Schichtung auf viele Dateien je Schicht (Globs statt Einzeldateien-Listing). Fail-closed: `order`/`direction` nur zusammen, unbekannter `direction`-Wert ⇒ Config-Fehler; rangfreie Mitglieder nehmen nicht teil; Default beide leer ⇒ byte-identisch (`DC-QA-02`). Algorithmus-Schritt in `DC-FA-MTX-001.a`, Grund-Code `matrix-downward` + Schema-Keys (`matrix.classes[].order`/`.direction`) in der Spezifikation. Anlass: Auftraggeber — die alternative Einzelklassen-Aufzählung war als Richtung nicht erkennbar und verschattete (First-Match) tote Regeln; zugleich Konsumenten-Bedarf d-migrate (23 Spec-Dateien ⇒ Glob-Schichten statt 23-Zeilen-Listing) | — |
| 0.29.0 | 2026-06-24 | Neue Anforderung `DC-FA-PIN-001` (Modul `pins`, opt-in): Content-Pin gegen inhaltlichen Drift — ein Link mit Inline-Marker `<!-- dpin: sha256:… -->` (bindet an den unmittelbar vorausgehenden Link derselben Zeile, sonst inert) wird gegen den whitespace-normalisierten **rohen** Ziel-Span (ganze Datei oder Heading-Section, inkl. Fenced-Code) gehasst; Mismatch → `link-stale`. Nur auflösbare Links (struktureller Befund bleibt `DC-FA-LINK-001`/`DC-FA-ANCH-001`, kein Doppelbefund, auch pins-only); opt-in pro Link, default-off byte-identisch (`DC-QA-02`), diagnose-only (`--bless` spätere CR). Bereichskürzel `PIN` in §3, `pins` als Modul in `DC-FA-CLI-002` + Glossar, Algorithmus-Sektion `DC-FA-PIN-001.a` + Grund-Code `link-stale` in der Spezifikation. Anlass: Auftraggeber-Idee 2 (stale citation) + Spike (Drift real, Rauschen ~0 bei Normalisierung) | — |
| 0.28.0 | 2026-06-24 | Neue Anforderung `DC-FA-VER-001` (Modul `versions`, opt-in): Versions-Pin-Konsistenz — alle Pins (`versions.pin-pattern`) müssen die aktuelle Version aus `versions.current-from` (Default `version.md#aktuell`) tragen, sonst `version-stale`; liest dafür Pins **auch in Fenced-Code** (gescopte Fence-Ausnahme), Ventile `exempt-paths`/`d-check:ignore` für historische Pins; opt-in/default-off (ohne Block byte-identisch, `DC-QA-02`), diagnose-only (Auto-Bump-`--repair` als Folge-CR an `DC-FA-CLI-008`). Bereichskürzel `VER` in §3, `versions` als gültiges Modul in `DC-FA-CLI-002` + Glossar, Algorithmus-Sektion `DC-FA-VER-001.a`, Grund-Code `version-stale` und Config-Schema (`versions.pin-pattern`/`current-from`/`exempt-paths`) in der Spezifikation ergänzt. Anlass: Auftraggeber-Idee „nicht vergessen, die Version zu bumpen" + Spike (Meta-Gate-Skript wegen Copy-Drift über die Repo-Familie verworfen) | — |
| 0.27.0 | 2026-06-23 | Change Request (Auftraggeber): `DC-FA-CLI-010` (`--print-mk`-Fragment) um drei Targets + eine Variable erweitert — `doc-doctor` (`--doctor`), `doc-repair` (`--repair`, Recipe-Echo unterdrückt für `git apply`-reine stdout) und `doc-help` (namespaced, listet die `doc-*`-Targets via `##`-Annotationen; **kein** `help` wegen Konsumenten-Kollision) sowie `DCHECK_DIGEST` (Digest-Override per `ifeq`, sticht den Tag). Alle Targets `##`-annotiert (greift das `help` des Konsumenten auf). Read-only/deterministisch unverändert. Anlass: Auftraggeber-Wunsch nach `doc-doctor`/`doc-repair`/Self-Doc/Digest-Komfort | — |
| 0.26.0 | 2026-06-23 | Schärfung `DC-FA-CLI-006` (Auftraggeber): das opt-in-Modul `diagrams` zur Out-of-Scope-Liste der **nicht** auto-aktivierten situativen Module ergänzt (`external`/`spans`/`hostpaths`/`diagrams`); die `--suggest-config ai-harness[-init]`-Ausgabe nennt diese situativen Module stattdessen in einem **Kommentar mit Verweis auf `--print-config`** (Auffindbarkeit ohne Aktivieren eines inerten Moduls — `diagrams` braucht repo-spezifische `patterns`/`defined-in`, lässt sich nicht ableiten). Read-only/advisory unverändert. Anlass: Nutzer-Frage (wird `diagrams` in `--suggest-config ai-harness` berücksichtigt?) | — |
| 0.25.0 | 2026-06-23 | Change Request (Auftraggeber): neue Anforderung `DC-FA-DIAG-001` — opt-in Modul `diagrams` öffnet gezielt benannte Diagramm-Fences (Default `mermaid`) und prüft die darin gefundenen Kennungen auf **Existenz** in ihrer `defined-in`-Quelle (Befund `diagram-id-undefined`); reine Token-Extraktion ohne Mermaid-Parser, read-only/netzlos (`DC-QA-03`), deterministisch (`DC-QA-02`), Default aus (byte-identisch). Link-Policy gilt in Fences nicht (keine Markdown-Links möglich) → Existenz statt Linkpflicht. Bereich `DIAG` in der Schema-Konvention deklariert; Modul-Liste in `DC-FA-CLI-002` ergänzt. Anlass: belief-agent-Architektur — `ARC-NN`/`LH-*`-Kennungen in `mermaid`-Diagrammen entgehen heute allen Modulen, weil Fences opak sind | — |
| 0.24.0 | 2026-06-23 | Change Request (Auftraggeber): neue Anforderung `DC-FA-CLI-011` — opt-in `--trace --require-complete` bindet die Waisen-Markierung an den Exit-Code (≥1 Requirements-Waise ⇒ Exit 1, sonst 0); Default-`--trace` bleibt advisory (Exit 0). Mit-Erweiterung `DC-FA-CLI-010`: das `--print-mk`-Fragment trägt zusätzlich `doc-trace` (advisory RTM) und `doc-complete` (Vollständigkeits-Gate) plus eine `TRACE_FLAGS`-Variable. Read-only (`DC-QA-03`), deterministisch (`DC-QA-02`), kein Dokument geschrieben. Anlass: Konsumenten (a-check-Bootstrap) sollen die Vollständigkeits-Invariante als Makefile-Gate binden, ohne die `completeness-check.sh`-Parsing-Logik zu kopieren | — |
| 0.23.0 | 2026-06-22 | Change Request (Auftraggeber): `DC-FA-CODE-001` um das Datei-Ventil `exempt-paths` (Glob-Liste, Syntax wie `scan.ignore`) erweitert — nimmt **ganze Dateien** von der `codepaths`-Prüfung aus, datei-weit und unabhängig von `roots`; dasselbe Ventil wie `DC-FA-ID-001`, komplementär zum zeilenweisen `d-check:ignore`-Marker. Abwärtskompatibel (`DC-QA-02`): ohne gesetztes `exempt-paths` byte-identisch. Anlass: ein Nebenbefund — Review-Reports unter `docs/reviews/` zitieren naturgemäß `Datei:Zeile`/Pfade und lösten `codepath-missing` aus (`ids` exemptet `docs/reviews/**` längst; `codepaths` zieht nach) | — |
| 0.22.0 | 2026-06-21 | Change Request (Auftraggeber): neue Anforderung `DC-FA-CLI-010` — Option `--print-mk` gibt ein include-bares `d-check.mk` (überschreibbare `DCHECK_IMAGE`-Variable mit version-gepinntem Image + `doc-check`-Target) auf stdout aus; read-only (`DC-QA-03`), deterministisch (`DC-QA-02`), kein Dokument geschrieben. Konsumenten `include`-n statt Recipe/Skript zu kopieren; der Image-Ref ist die ins Binary eingebettete Release-Version (Digest via `DCHECK_IMAGE`-Override — Henne-Ei: das Binary kennt seinen eigenen Digest nicht). Anlass: a-check-Bootstrap 2026-06-20 — `d-check.mk` wurde handgepflegt; `--print-mk` verlagert den Pin nach d-check | — |
| 0.21.0 | 2026-06-21 | Change Request (Auftraggeber): neue Anforderung `DC-FA-CLI-009` — Option `--trace` gibt eine **Requirements Traceability Matrix** (Anforderung → referenzierende ADRs/Slices, Waisen-Markierung) auf stdout aus (Default Markdown-Tabelle, optional `--trace --json`/`--yaml` über den format-neutralen Reporter); read-only (`DC-QA-03`), deterministisch (`DC-QA-02`), kein Dokument erzeugt; **Doku-Domäne** (Lastenheft/ADR/Planning), kein Code/keine Go-Toolchain (arch-check bewusst ausgeklammert). Anlass: RTM als d-check-Modus statt separatem Skript (Nutzer-Entscheid 2026-06-20, Prototyp-Beleg) | — |
| 0.20.0 | 2026-06-21 | Change Request (Auftraggeber): `DC-FA-CLI-006` um einen **Anforderungs-Präfix-Parameter** erweitert — `--suggest-config ai-harness[-init]` backt nicht mehr fix d-checks `DC-` ein: `--id-prefix <PREFIX>` setzt es explizit, der Modus `ai-harness` leitet es aus dem Lastenheft ab (eindeutige FA-/QA-Kennung; mehrere verschiedene ⇒ Nutzungsfehler), ohne Angabe/Ableitung erscheint ein markierter Platzhalter `<PREFIX>` + TODO statt eines stillen `DC-`. **Breaking** ggü. 0.18.1 (`ai-harness-init` ohne Präfix lieferte zuvor `DC-`); Begründung in eigener ADR. Anlass: a-check-Bootstrap 2026-06-20 — das Init-Template emittierte d-checks Eigen-Präfix in ein Fremd-Repo | — |
| 0.19.0 | 2026-06-19 | Change Request (Auftraggeber): `DC-FA-CLI-004` um das Ausgabeformat **YAML** (`--yaml`) erweitert — gleiche Struktur wie `--json` (`findings`/`summary`/`exitCode`), volle Parität inkl. `--doctor --yaml` (mit `reasonText`/`fixCandidate`); `--json`+`--yaml` und `--repair`+`--yaml` sind Nutzungsfehler (Exit 2). Serialisierung im report-Adapter braucht `gopkg.in/yaml.v3` dort — die Modul-Import-Regeln werden dafür per Folge-ADR erweitert. Anlass: YAML als lesbareres maschinenlesbares Format neben JSON | — |
| 0.18.1 | 2026-06-19 | Schärfung `DC-FA-CLI-006` (Auftraggeber, vor Release): die ai-harness-Vorlage in **zwei explizite Modi** aufgeteilt (Henne-Ei — nicht aus der Repo-Existenz ableitbar) — `ai-harness-init` (Voll-Kanon, alle Blöcke aktiv; Zielbild für ein leeres/frisches Repo, läuft nach Struktur-Anlage) und `ai-harness` (repo-bewusst, fehlende Blöcke auskommentiert; läuft sofort gegen ein bestehendes Repo). Anlass: der einzelne hybride Modus kommentierte in einem leeren Repo alles aus und taugte nicht als Bootstrap-Vorlage | — |
| 0.18.0 | 2026-06-19 | Change Request (Auftraggeber): `DC-FA-CLI-006` um die reservierte Quelle `ai-harness` erweitert — `--suggest-config ai-harness` schlägt ein an die adoptierte ai-harness-course-Konvention angelehntes `.d-check.yml` vor (kanonische `ids`-Muster, `matrix`-Klassen samt Referenzrichtung, Standard-Modulset, Scan-Scope). Hybrid: strukturelle Konventionen immer, konkrete Pfade repo-bewusst (nur existierende roots; fehlende Artefakte auskommentiert mit Hinweis). Read-only/advisory, deterministisch (`DC-QA-02`); liefert — als Ausnahme zur reinen Quellen-Ableitung — `matrix`-Regeln/`link-policy`/`exempt-paths` aus der bekannten Konvention. Anlass: Adoptions-Start für Harness-Repos ohne manuelles Quellen-Auflisten | — |
| 0.17.1 | 2026-06-19 | Change Request (Auftraggeber): Out-of-Scope von `DC-FA-CLI-008` präzisiert — reparierbar sind nur `id-unlinked` (konservativ) und `target-missing` als eindeutiger Datei-Move (breit; Markdown, im Scan-Bestand eindeutiger Basisname); alle übrigen Befundarten bleiben Befund unter `DC-FA-CLI-007`. VCS-/git-historienbasierte Move-/Rename-Erkennung explizit ausgeschlossen (erweiterte die Eingabe über den gescannten read-only-Baum hinaus, `DC-QA-02`; wäre ein eigenes opt-in-Modul analog `external`). Klarstellung des bestehenden Vertrags — keine Verhaltens-/Akzeptanzkriterien-Änderung; Begründung in eigener ADR festgehalten | — |
| 0.17.0 | 2026-06-18 | Change Request (Auftraggeber): `--doctor` wird mit `--json` kombinierbar — Schärfung `DC-FA-CLI-007` (maschinenlesbare Diagnose: `findings` je Eintrag um `reasonText` und `fixCandidate` erweitert, Gruppierung über das `file`-Feld) und `DC-FA-CLI-004` (Kombinierbarkeit `--doctor`+`--json` definiert statt verboten; `--repair`+`--json` und `--doctor`+`--repair` bleiben Nutzungsfehler). Dieselbe Grund-Klartext-/Fix-Kandidaten-Ableitung, drittes Rendering neben Prosa und Patch. Anlass: Auftraggeber-Wunsch nach maschinenlesbarer Diagnose | — |
| 0.16.0 | 2026-06-18 | Change Request (Auftraggeber): neue Anforderung `DC-FA-CLI-008` (Option `--repair`: unified diff auf stdout, `git apply`-kompatibel, read-only; konservative Stufe als Default mit eindeutig ableitbaren Fixes — v1 v. a. `id-unlinked` → Definitions-Link —, breite Best-Guess-Stufe opt-in, Kennzeichnung review-pflichtiger Hunks auf stderr, damit der Patch `git apply`-rein bleibt). Baut auf den Ausgabe-Modi aus 0.15.0 auf; deterministisch (`DC-QA-02`), read-only-Kernvertrag (`DC-QA-03`); In-place-Schreiben bleibt Out-of-Scope (wäre eigene Anforderung + ADR) | — |
| 0.15.0 | 2026-06-18 | Change Request (Auftraggeber): neue Anforderung `DC-FA-CLI-007` (Option `--doctor`: erklärende, nach Datei/Regel gruppierte Diagnose mit Fix-Kandidaten; read-only, stdout-only, deterministisch `DC-QA-02`/`DC-QA-03`). Mit-Schärfung `DC-FA-CLI-003` (die Ausgabe-Modi folgen den Codes 0/1/2, Ausgabe auf stdout unabhängig vom Code) und `DC-FA-CLI-004` (die Modi `--doctor`/`--repair` ersetzen das Default-stdout-Format; untereinander und mit `--json` nicht kombinierbar → Nutzungsfehler exit 2; JSON-Varianten out of scope). Anlass: Machbarkeitsfrage des Auftraggebers (2026-06-18) — beratende Diagnose/Reparatur ohne Bruch der Seiteneffektfreiheit | — |
| 0.14.0 | 2026-06-17 | Change Request (Auftraggeber): `DC-FA-MTX-001` — opt-in `allow-supersede-lineage` (+ `supersede-fields`) nimmt die Supersede-Lineage-Kante X → Y von der Status-Prüfung aus: ein ablösendes Dokument darf auf das von ihm abgelöste (inaktive) Dokument verweisen, ohne `matrix-inactive` zu erzeugen, sofern X über ein deklariertes Feld die Ablösung von Y benennt (Match über Linktext bzw. Zielpfad der Referenz). Carve-out beschränkt auf die deklarierte Lineage-Kante; `matrix-forbidden` (Klassen-Regeln) unberührt. Abwärtskompatibel (`DC-QA-02`): Default aus ⇒ Befundsatz byte-identisch. Marker-Politik (B2 der CR): `matrix` bleibt bewusst ohne Zeilen-Opt-out-Marker `d-check:ignore` (legitime Lineage strukturell ausgenommen, nicht stummgeschaltet). Anlass: reproduzierter Fremd-Repo-Befund (`grid-gym`, v0.10.0) — normative ADR→ADR-Lineage (`Aenderungstyp: Supersedes …`) als `matrix-inactive` gemeldet, brach `make docs-check` | — |
| 0.13.0 | 2026-06-16 | Change Request (Auftraggeber): `DC-FA-ID-001` — Geltungsbereich der beiden Ventile `exempt-paths` und `d-check:ignore` auf **nackte Fließtext-Vorkommen** erweitert. Bisher griffen sie nur auf die `always`-Inline-Code-Vorkommen; eine nackte Kennung in einer `exempt-paths`-Datei (bzw. auf einer `d-check:ignore`-Zeile) wurde weiterhin als `id-unlinked` gemeldet. Neu: beide Ventile sind ein Ganzdatei- bzw. Ganzzeilen-Carve-out für alle Vorkommen des Musters, unabhängig von der `link-policy`. Abwärtskompatibel (`DC-QA-02`): Configs ohne gesetzte Ventile bleiben byte-identisch; Wirkung nur in Richtung *weniger* Befunde in explizit ausgenommenen Dateien/Zeilen. Anlass: reproduzierter Fremd-Repo-Befund (`ai-harness-init`, v0.8.0/v0.9.0) — nacktes `MR-004` in `docs/reviews/_t.md` trotz `exempt-paths: ["docs/reviews/**"]` gemeldet <!-- d-check:ignore (Kennung und Pfad sind der reproduzierte Fremd-Befund, keine Verweise) --> | — |
| 0.12.0 | 2026-06-15 | Change Request (Auftraggeber): `DC-FA-ANCH-001` erweitert — Inline-HTML-Anker innerhalb von Markdown zählen zur gültigen Anker-Menge (`id` an beliebigem Element, `name` an `<a>`; GitHub-Parität, wörtlicher Vergleich). Hebt die bisherige HTML-Anker-Out-of-Scope-Zeile auf; Abgrenzung zu §5 (HTML als Dateiformat bleibt out-of-scope) explizit. Gilt mittelbar auch für `codepaths` (geteiltes Anker-Verfahren). Anlass: Falsch-Befunde `anchor-missing` auf manuell gesetzte HTML-Anker in der Doku | — |
| 0.11.0 | 2026-06-13 | Schärfung `DC-FA-CLI-001` (Auftraggeber): neues Akzeptanzkriterium für `--help` — die Hilfe nennt die Synopsis `d-check [optionen] [pfad]`, beschreibt das Pfad-Argument (Scan-Wurzel, Default cwd) und verweist für das Config-Format auf `--print-config` (kein Format-Duplikat). Anlass: die nackte `flag`-Default-Usage verschwieg das Pfad-Argument | — |
| 0.10.0 | 2026-06-13 | Change Request (Auftraggeber): neue Anforderung `DC-FA-CLI-006` — Option `--suggest-config` leitet die `ids`-Config aus benannten Autoritäts-Dokumenten ab (definierte Kennungen → Muster + target, Round-Trip-Garantie; opt-in-Module nach Signal; Ausgabe-only, read-only). Dazu Schärfung von `DC-FA-ID-001`: das Muster-Ableitungs-Out-of-Scope gilt für die **Prüfung**; ein advisory Scaffold-Modus darf aus benannten Autoritäts-Quellen ableiten. Anlass: Adoptions-Reibung — neue Repos brauchen einen treffsicheren Config-Start statt eines rein statischen Gerüsts | — |
| 0.9.0 | 2026-06-13 | Change Request (Auftraggeber): neue Anforderung `DC-FA-CLI-005` — Option `--print-config` gibt ein statisches, kommentiertes `.d-check.yml`-Startgerüst auf stdout aus (kein Repo-Zugriff, kein Schreiben — read-only-Vertrag bleibt; Umleiten via `> .d-check.yml` macht der Aufrufer). Anlass: Adoptions-Reibung in neuen Repos ohne Config; macht zugleich die verfügbaren Optionen sichtbar. Ableitung aus Repo-Inhalt bewusst nicht Teil (späterer eigener Modus) | — |
| 0.8.0 | 2026-06-13 | Change Request (Auftraggeber): `DC-FA-ID-001` um konfigurierbare `link-policy: prose\|always` (je Muster) erweitert — `always` macht auch Inline-Code-Vorkommen linkpflichtig, Default `prose` (opt-in, abwärtskompatibel). Zwei Ventile: `exempt-paths` (Glob-Liste je Muster) und der Zeilen-Marker `d-check:ignore`, dessen Geltungsbereich von `codepaths`-only auf `ids` erweitert wird (illustrative Beispiel-IDs). Anlass: der `ids`-Sensor maß bislang nicht das Ziel „gut verlinkt" — ein Code-Span konnte stillschweigend einen fehlenden Link verbergen (Ausgangsbefund `DC-QA-03`). Kalibrierung über die drei `ids`-Repos (d-check 155, u-boot 9, b-trace 2) bestimmte die Ventil-Form | — |
| 0.7.2 | 2026-06-12 | Review zum Change Request `DC-FA-HOST-001` (Kalibrierungs-Befund): tmp aus der Default-Präfixliste gestrichen — der Kalibrierungslauf zeigte überwiegend legitime Laufzeit-Doku (Log-/Output-Pfade) statt Maschinen-Layout-Leaks; wer tmp prüfen will, konfiguriert es | — |
| 0.7.1 | 2026-06-12 | Review zum Change Request `DC-FA-SPAN-001` (Kalibrierungs-Befund): Bildreferenzen als Linktext (`[![…](…)](…)` — Badge-Muster, z. B. Shields in vendorten Paket-READMEs) sind legales Markdown und kein `span-nested-link`-Treffer | — |
| 0.7.0 | 2026-06-12 | Change Request (Erst-Bedarfsträger grid-gym): neue Anforderung `DC-FA-CONF-002` — optionaler modul-lokaler Scan-Scope `<modul>.scope` (`roots`/`ignore`), ersetzt für genau dieses Modul den globalen Scope; additiv und abwärtskompatibel, Constraints spiegeln `scan.*`. Anlass (gemessen, v0.2.0): `ids`-Aktivierung in grid-gym liefert global 2776 Befunde (Masse: Retro-Verlinkung historischer done-Planning-Docs = Umschreiben des Audit-Trails) vs. 312 echte, fixbare Befunde im kuratierten Scope `spec/` + `docs/user/` — der Linkpflicht-Nutzen ist heute nur um den Preis des globalen Sweeps oder des Verzichts auf breite `links`/`anchors`-Abdeckung zu haben | — |
| 0.6.0 | 2026-06-12 | Change Request (Auftraggeber): neue Anforderung `DC-FA-HOST-001` — Modul `hostpaths` meldet host-lokale absolute Pfade in Prosa und Inline-Code (opt-in; Unix-Präfixliste konfigurierbar, Windows-/UNC-Muster fest; Fences ausgenommen, kein Opt-out-Marker). Anlass: der bess-ems-Rest-Sensor generalisiert (dort als eigenes Tool gebaut) plus die 8 Host-Pfad-Links aus dem d-migrate-Vergleichslauf und die eigene 0.2.2-Hygiene-Korrektur — dieselbe Leak-Klasse dreimal unabhängig. Bereich `HOST` deklariert; Modul-Listen in `DC-FA-CLI-002` und Glossar ergänzt | — |
| 0.5.0 | 2026-06-12 | Change Request (Auftraggeber): neue Anforderung `DC-FA-SPAN-001` — Modul `spans` meldet ungeschlossene Code-Spans und verschachtelte Link-Artefakte (opt-in, konservative Erkennung: alleinstehende Backticks bleiben befundfrei; kein Opt-out-Marker). Anlass: die `DC-QA-04`-Vergleichsläufe — ~100 u-boot-Artefakte sowie Fälle in grid-gym und bess-ems wurden nur indirekt als `id-unlinked`-Folgefehler sichtbar; ein direkter Sensor meldet die Ursache statt der Symptome. Bereich `SPAN` in der Schema-Konvention deklariert; Modul-Listen in `DC-FA-CLI-002` und Glossar ergänzt | — |
| 0.4.0 | 2026-06-12 | Change Request (Auftraggeber): Inventur-Nachtrag zu `DC-QA-04` — dreizehntes Alt-Tool-Vorkommen entdeckt (`check_markdown_links.py` in bess-ems, eigenständige Python-Linie, entstanden 2026-05-24 und damit vor der Inventur vom 2026-06-10 übersehen); Anforderungs-Text, Einleitung, Stakeholder-Tabelle und Glossar von zwölf auf dreizehn fortgeschrieben. Messmethode (drei Familien-Piloten) unverändert | — |
| 0.3.1 | 2026-06-11 | Review R1 zum Change Request: `DC-FA-CODE-001` präzisiert — Wert-Normalisierung (Anführungszeichen, schließende Satzzeichen) und Anker-Prüfung bei Markdown-Zielen (`DC-QA-04`-Parität zur JS-Familie); `DC-FA-LINK-001`-Inline-Code-Aussage auf Modul-Bezug eingegrenzt | — |
| 0.3.0 | 2026-06-11 | Change Request (Auftraggeber): neue Anforderung `DC-FA-CODE-001` — Modul `codepaths` prüft explizite Pfade in Inline-Code (opt-in, konservative Erkennung, Zeilen-Opt-out `d-check:ignore` nur für dieses Modul). Anlass: `DC-QA-04`-Vergleichslauf gegen die JS-Familie (`docs-check.js`) zeigte die Prüfklasse als Konsolidierungs-Lücke. Bereich `CODE` in der Schema-Konvention deklariert; Modul-Listen in `DC-FA-CLI-002` und Glossar ergänzt | — |
| 0.2.3 | 2026-06-11 | Redaktionell: „(folgt)" in der `DC-QA-01`-Messmethode entfernt — die Benchmark-Definition existiert in der Spezifikation; keine inhaltliche Änderung | — |
| 0.2.2 | 2026-06-10 | Redaktionell: absolute Workspace-Pfade entfernt („Schwester-Repositories des Entwicklungs-Workspace" statt konkreter Pfade); keine inhaltliche Änderung | — |
| 0.2.1 | 2026-06-10 | Redaktionell: Beispiel-Kennungen in DC-FA-ID-001/DC-FA-MTX-001/Glossar auf fiktive Nummern (`ADR-0042`, `ADR-0099`) umgestellt — Kollision mit real entstandenen/zukünftigen eigenen ADRs vermeiden; keine inhaltliche Änderung | — | <!-- d-check:ignore (Beispiel-ID, fiktiv) -->
| 0.2.0 | 2026-06-10 | Review-Runde R1: Modul-Schnitt `links`/`anchors` präzisiert (Fragment-Zuständigkeit, fehlende Zieldatei), Slug-Duplikat-Reihenfolge, Symlink-Vorrang, RFC-3986-Dekodierung vor Escape-Prüfung, Redirect-Regel `external`, Muster-Präzedenz `ids`, Status-Default `matrix`, Scan-Wurzel- und Config-Vollvalidierung, Out-of-Scope Reference-Style-Links, Image-Default-Befehl | — |
| 0.1.0 | 2026-06-10 | Initiale Fassung (Konsolidierung von 12 Quell-Tools, Modul-Schnitt, Docker-Distribution) | — |
