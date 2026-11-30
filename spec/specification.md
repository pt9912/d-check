# Spezifikation — d-check

**Bezug zum Lastenheft:** Diese Spezifikation präzisiert die in
[`lastenheft.md`](lastenheft.md) formulierten Anforderungen
(`DC-*`-IDs). Bei Konflikt gewinnt das Lastenheft.

**Rolle:** Technik-Stratum — fortschreibbar ohne Change Request; eine ADR darf
sie schärfen, das Lastenheft nicht. Regeln: Baseline-Regelwerk v7.0.0,
modul-03-spec.md §Ziel-Form: Spezifikation.

---

## 1. Algorithmen und Datenflüsse

### DC-FA-CLI-001.a — Ablauf eines Prüflaufs

**Eingabe:** Scan-Wurzel (Argument oder cwd), CLI-Optionen, optionale
`.d-check.yml`. **Ausgabe:** Befundliste + Exit-Code. **Schritte:**

1. Konfiguration laden und vollständig validieren; jeder Fehler →
   Exit 2, keine Prüfung
   ([`DC-FA-CONF-001`](lastenheft.md#dc-fa-conf-001--konfigurationsdatei)).
2. Effektive Module bestimmen (siehe
   [DC-FA-CLI-002.a](#dc-fa-cli-002a--modul-auflösung)).
3. Markdown-Dateien gemäß
   [`DC-FA-SCAN-001`](lastenheft.md#dc-fa-scan-001--datei-auswahl-und-ignorier-regeln)
   ermitteln (deterministische Reihenfolge: Pfade bytewise sortiert).
4. Pro Datei: Vorverarbeitung (Fences, Inline-Code), Extraktion von
   Links/Headings/Kennungen; aktive Module erzeugen Befunde.
5. Befunde sammeln, deduplizieren (identisches Tupel aus Datei, Zeile,
   Regel, Ziel, Grund), sortieren
   ([DC-QA-02.a](#dc-qa-02a--determinismus-und-sortierung)), ausgeben.
6. Exit-Code gemäß
   [`DC-FA-CLI-003`](lastenheft.md#dc-fa-cli-003--exit-codes).

**Fehlermodi:** nicht lesbare Datei oder Scan-Wurzel → Umgebungsfehler,
Exit 2 (kein Teilergebnis als Erfolg). Eine **gänzlich leere**
Scan-Wurzel (keinerlei Einträge) ist ebenfalls ein Umgebungsfehler —
Exit 2 mit Mount-Hinweis
([`DC-FA-DIST-001`](lastenheft.md#dc-fa-dist-001--docker-image)
Negative); eine Wurzel ohne Markdown-Dateien, aber mit Inhalt, liefert
„0 Datei(en) geprüft" und Exit 0
([`DC-FA-CLI-001`](lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel)
Boundary). CLI-Optionen dürfen vor oder nach dem Pfad-Argument stehen
(Container-Aufrufmuster: ENTRYPOINT setzt `/repo`, Optionen werden
angehängt); ein wertnehmendes Flag ohne Wert ist ein Nutzungsfehler
(Exit 2), Nutzungsfehler tragen den Präfix `d-check: error:`, und
`-h`/`--help` zeigt die Nutzung auf stderr und endet mit Exit 0. Die
Usage-Ausgabe führt (in dieser Reihenfolge) eine Kurzbeschreibung, die
Synopsis `d-check [optionen] [pfad]`, eine Zeile zum Pfad-Argument
(Scan-Wurzel, Default: aktuelles Verzeichnis), die Flag-Liste
(`flag.PrintDefaults`), einen Konfigurations-Hinweis, der auf
[`DC-FA-CLI-005`](lastenheft.md#dc-fa-cli-005--konfigurations-gerüst-ausgeben)
(`--print-config`) und
[`DC-FA-CLI-006`](lastenheft.md#dc-fa-cli-006--konfigurations-vorschlag-aus-autoritäts-dokumenten)
(`--suggest-config`) verweist — das Config-Format wird nicht dupliziert —,
dann **beide URLs des Benutzerhandbuchs** auf dem Hauptzweig, ohne
Versionsangabe: die gerenderte GitHub-Seite (`.../blob/main/...`), dann die
rohe `raw.githubusercontent.com`-Form mit eigener Beschriftung für
Werkzeuge/Agenten, und danach den netzlosen Weg `d-check --manual <begriff>`
([`DC-FA-CLI-013`](lastenheft.md#dc-fa-cli-013--handbuch-und-spezifikation-aus-dem-werkzeug-lesen)).
Symlinks werden beim Scan weder verfolgt noch als Dateien gewertet — der
Baum-Walk kennt nur Verzeichnisse und reguläre Dateien. Das gilt für **beide**
Formen: ein Verzeichnis-Symlink wird nicht betreten, und eine nur über einen
Datei-Symlink erreichbare Markdown-Datei ist **keine** Kandidatin, in keinem
Modul (Symlink-Ablehnung,
[`DC-FA-LINK-002`](lastenheft.md#dc-fa-link-002--symlink-ablehnung)).

**`--version`**
([`DC-FA-CLI-001`](lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel)),
Reihenfolge:

1. `-h`/`--help` geht vor: Der Parser bricht dort mit der Hilfe ab. Exit 2
   bleibt, was er davor findet (etwa eine unbekannte Option links davon oder ein
   wertnehmendes Flag ohne Wert).
2. Exit 2 ohne Versions-Zeile bleiben allein die Fehler, die schon das Lesen
   der Optionen erkennt: unbekannte oder falsch geschriebene Option, Option
   ohne Wert, ungültiger Wert eines Schalters (etwa `--json=ja`), zweites
   Pfad-Argument, leeres `--config`, leerer `--manual`-Begriff, jede
   unzulässige Options-Kombination.
3. Sonst gewinnt `--version` vor `--manual`, `--print-config`, `--print-mk`,
   `--suggest-config`, `--trace`, `--commit-msg` und dem Prüflauf: eine Zeile
   `d-check <version>` auf stdout, stderr leer, Exit 0 — ohne Scan-Wurzel,
   Konfiguration, git oder Netz. Was erst danach auffiele (etwa unbekannter
   Modulname, fehlende `--config`-Datei oder Quelle, ungültiges
   `--id-prefix`), wird nicht geprüft.

### DC-FA-CLI-002.a — Modul-Auflösung

Effektive Module = (`modules` aus Config, sonst `DEFAULT_MODULES`)
∪ `--enable`-Angaben ∖ `--disable`-Angaben. CLI-Angaben werden nach
der Config angewandt (CLI-Präzedenz). Unbekannte Modulnamen sind
Nutzungsfehler (Exit 2) mit Auflistung der gültigen Namen.

### DC-FA-CLI-005.a — Konfigurations-Gerüst

`--print-config` ist ein Kurzschluss-Modus wie `-h`: Nach dem
Optionen-Parsing — **vor** Scan-Wurzel-Öffnung, Config-Laden und
Prüflauf — wird ein statisches, in das Binary eingebettetes
`.d-check.yml`-Gerüst unverändert auf stdout geschrieben, Exit-Code 0.
Es findet **kein** Zugriff auf das geprüfte Repository statt (weder
Lesen noch Schreiben — die Seiteneffektfreiheit aus
[`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)
ist hier trivial, da nicht einmal gelesen wird). Da das Gerüst eine
Konstante ist, ist die Ausgabe deterministisch
([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)). Das Gerüst ist
gültiges YAML, das der eigene Konfigurations-Parser fehlerfrei
dekodiert ([`DC-FA-CONF-001`](lastenheft.md#dc-fa-conf-001--konfigurationsdatei));
es führt die aktiven Default-Einstellungen und die übrigen Module mit
ihren Optionen als kommentierte Beispiele (`ids.link-policy`,
`exempt-paths`, `<modul>.scope` u. a.). Trifft `--print-config` mit
weiteren Optionen oder einem Pfad-Argument zusammen, gewinnt der
Kurzschluss (die übrigen Angaben bleiben wirkungslos) — ausgenommen
`--version`, `-h`/`--help` und die Fehler aus Punkt 2 zu `--version` in
[DC-FA-CLI-001.a](#dc-fa-cli-001a--ablauf-eines-prüflaufs).

### DC-FA-CLI-006.a — Konfigurations-Vorschlag

`--suggest-config <quelle>[,<quelle>…]` ist ein **Lese**-Modus, der ein
Gerüst statt Befunde ausgibt. Schreibzugriff entsteht nie
([`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
Schritte (deterministisch, alle Mengen bytewise sortiert —
[`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)):

1. **Quellen auflösen:** jede `<quelle>` (Datei oder Verzeichnis,
   relativ zur Repo-Wurzel, kein Repo-Escape — sonst Exit 2). Eine nicht
   existierende Quelle ist ein Nutzungsfehler (Exit 2).
2. **Kennungen extrahieren:** je Quelle alle Markdown-Dateien lesen; aus
   jeder ATX-Heading-Zeile das **führende** Token nehmen, das der
   allgemeinen Kennungs-Gestalt entspricht
   (`[A-Z][A-Z0-9]*(?:-[A-Z0-9]+)*-\d+[A-Za-z]?`). Ergebnis je Quelle:
   die sortierte Menge der dort *definierten* Kennungen (kein
   Fließtext-Mining).
3. **Muster ableiten (je Quelle):** jede Kennung in Präfix + `-\d+` +
   optionalen Buchstaben zerlegen; die distinkten Präfixe ergeben
   `(?:<präfix₁>|<präfix₂>|…)-\d+` (mit `[A-Za-z]?`, falls eine Kennung
   einen Suffix-Buchstaben trug). **Round-Trip-Invariante:** der
   abgeleitete `regex` matcht jede Quell-Kennung (Best-Guess-Verengung
   ist Sache des Menschen — die Quell-Kennungen werden als Kommentar
   mitgegeben). `target` = die Quelle.
4. **Opt-in-Module nach Signal:** die opt-in-Module (`codepaths`,
   `spans`, `hostpaths`) probeweise über das Repo laufen lassen; jene
   mit ≥1 Befund werden als Vorschlag vermerkt (die Default-Module
   `links`/`anchors` immer aktiv).
5. **Scan-Scope** konservativ vorschlagen (Default-Wurzeln).
6. Das zusammengesetzte, kommentierte Gerüst auf stdout schreiben,
   Exit 0; es dekodiert über den eigenen Parser
   ([`DC-FA-CONF-001`](lastenheft.md#dc-fa-conf-001--konfigurationsdatei)).

**Reservierte Quellen `ai-harness` / `ai-harness-init`.** Beide sind statt
eines Pfads **reservierte Schlüsselwörter**: Schritt 1 löst sie nicht als
Quelle auf (ein fehlendes Verzeichnis dieses Namens ist **kein** Fehler),
stattdessen wird ein an die ai-harness-course-Konvention (Baseline
**v1.3.0**) angelehntes Gerüst erzeugt. Kombinierbar mit echten Quellen
(`<token>,<quelle>,…`); deren Muster (Schritte 2–4) werden unter
`ids.patterns` angehängt. Read-only, deterministisch (feste Block- und
Pfad-Reihenfolge, keine Map-Iteration für die Ausgabe). Das fixe Modulset ist
`links`, `anchors`, `ids`, `matrix`, `codepaths`, `spans`, `hostpaths` (kein
Probelauf), dazu ein **repo-bewusster `planning`-Block** (Modul + `roadmap:`-Block
aktiv, wenn `docs/plan/planning/in-progress/roadmap.md` existiert bzw. im
Voll-Kanon, sonst auskommentiert). Aufnahme-Kriterium (K1–K4) und geschlossene
Aktiv-Menge: [`DC-FA-CLI-006`](lastenheft.md#dc-fa-cli-006--konfigurations-vorschlag-aus-autoritäts-dokumenten);
die situativen Range-Module `vcs`/`commits` werden über
[`--print-mk`](lastenheft.md#dc-fa-cli-010--makefile-fragment-ausgeben) verteilt,
nicht ins statische `modules` gelegt.
`CO-\d{3}` (Carveouts) hat kein festes Definitions-`target` und bleibt in
beiden Modi auskommentiert. **Zwei Modi** (Henne-Ei — nicht aus der
Repo-Existenz ableitbar, daher explizit gewählt):

1. **`ai-harness-init` (Voll-Kanon):** alle Blöcke **aktiv**, ohne
   Existenzprüfung — `scan.roots: [spec, docs, harness]`, sämtliche
   ids-Muster und matrix-Klassen/-Regeln aktiv. Zielbild für ein
   leeres/frisches Repo; der erste Lauf erfordert die angelegte Struktur
   (sonst Exit 2 wegen fehlender Scan-Wurzel / fehlendem ids-`target`).
2. **`ai-harness` (repo-bewusst):** nur Blöcke, deren Pfad/Target im
   gescannten Baum existiert, sind aktiv (`scan.roots` nur vorhandene);
   fehlende werden **auskommentiert mit Hinweis** ausgegeben
   (Existenz-Prüfung nur über den gescannten Baum — kein git, kein Netz).

Sind beide Tokens zugleich angegeben, gewinnt `ai-harness-init` (Voll-Kanon).

**Anforderungs-Präfix.** Nur das Anforderungs-`ids`-Muster trägt ein
projektspezifisches Präfix (`<PREFIX>`); `ADR-`/`MR-`/`slice`/Carveout sind
konventions-fest. Quelle des Präfix: die Option `--id-prefix <PREFIX>`
(explizit, gewinnt immer); im Modus `ai-harness` ohne Option das
**eindeutige** Projekt-Präfix der FA-/QA-/RB-Kennungs-Headings in
`spec/lastenheft.md` (mehrere verschiedene ⇒ Nutzungsfehler — auch dann, wenn
das zweite Präfix nur über eine `-RB-`-Überschrift auftritt). Ohne Option
**und** ohne Ableitung (insbesondere `ai-harness-init` fürs leere Repo)
bleibt der markierte Platzhalter `<PREFIX>` mit `# TODO`-Hinweis stehen —
**kein** stiller `DC-`.

**Die Randbedingungs-Reihe `RB`** (`<PREFIX>-RB-<NN>`) trägt dieselbe
Präfix-Ableitung wie `FA`/`QA`. Das Anforderungs-`ids`-Muster selbst nimmt
`RB` in seine Alternation **nur dann** auf, wenn derselbe Ableitungs-Durchlauf
(Modus `ai-harness`, kein `--id-prefix`) mindestens eine `-RB-`-Überschrift in
`spec/lastenheft.md` gesehen hat — anders als `FA`/`QA`, die die Alternation
unabhängig vom tatsächlichen Bestand immer tragen (feste Konvention). Der
Unterschied ist bewusst: Ohne diese Bedingung wechselte das Muster für **jedes**
Repo (auch `FA`/`QA`-only), sobald `d-check` diese Fähigkeit einmal kennt —
die zugesagte Byte-Gleichheit unten wäre unerreichbar. **Benannte Grenze:**
Die Bedingung prüft **nur** den `ai-harness`-Ableitungs-Durchlauf; ein Repo,
das `--id-prefix` explizit setzt oder den Voll-Kanon `ai-harness-init` nutzt,
liest `spec/lastenheft.md` dafür nicht — `RB` bleibt dort außen vor, selbst
wenn das Repo `-RB-`-Kennungen führt (derselbe Konsument kann das
Anforderungs-Muster in diesen beiden Fällen ohnehin nur über die generische
Quellen-Ableitung oder von Hand erweitern). Die Erweiterung wirkt zudem nur
auf die **Prüfungs**-Musterableitung, **nicht** auf die Requirements
Traceability Matrix
([`DC-FA-CLI-009`](lastenheft.md#dc-fa-cli-009--requirements-traceability-matrix)):
ob eine Randbedingung dort als Anforderung zählt, bleibt eine
Konsumenten-Entscheidung über dessen eigene `id-pattern`-Konfiguration. Ohne
eine `-RB-`-Überschrift im gescannten `spec/lastenheft.md` ist die erzeugte
Ausgabe **byte-gleich** zum Stand ohne diese Erweiterung.

Kanonische Vorlage (Spiegel der Repo-Konvention; `ai-harness-init` gibt sie
vollständig aktiv aus, `ai-harness` nur die im Baum vorhandenen Teile):

```yaml
scan:
  roots: [spec, docs, harness]     # nur vorhandene
modules: [links, anchors, ids, matrix, codepaths, spans, hostpaths, planning]
# Weitere opt-in-Module sind situativ und hier nicht vorab aktiviert:
# external, diagrams, versions, pins, immutable, tracked, targets — Voll-Schema: d-check --print-config.
# vcs/commits brauchen eine Commit-Range und werden als Makefile-Target verteilt: d-check --print-mk.
ids:
  scope:
    roots: [spec, docs/user]       # Linkpflicht nicht über den ganzen Audit-Trail
  patterns:
    - regex: 'ADR-\d{4}'
      target: docs/plan/adr/
      link-policy: always
      exempt-paths: [CHANGELOG.md, "docs/reviews/**"]
    - regex: 'MR-\d{3}'
      target: harness/conventions.md
      link-policy: always
      exempt-paths: [CHANGELOG.md, "docs/reviews/**"]
    # <PREFIX>: via --id-prefix bzw. im ai-harness-Modus aus dem Lastenheft
    # abgeleitet; ohne beides bleibt der Platzhalter + TODO stehen. Diese
    # Vorlage zeigt den ai-harness-init-Fall (kein Ableitungs-Durchlauf,
    # daher nie |RB); im ai-harness-Modus haengt |RB am Fund einer
    # -RB--Ueberschrift (s. o.).
    - regex: '<PREFIX>-(FA-[A-Z]+|QA)-\d+'
      target: spec/lastenheft.md
      link-policy: always
      exempt-paths: [CHANGELOG.md, "docs/reviews/**"]
    - regex: 'slice-\d{3}'
      target: docs/plan/planning/
      link-policy: always
      exempt-paths: [CHANGELOG.md, "docs/reviews/**"]
matrix:
  classes:
    - name: spec-straten
      paths: [spec/lastenheft.md, spec/specification.md, spec/architecture.md]
      order: [spec/lastenheft.md, spec/specification.md, spec/architecture.md]  # autoritativste zuerst
      direction: no-downward  # klasseninterner Abwärtsverweis ⇒ matrix-downward
    - {name: adr, paths: ["docs/plan/adr/[0-9]*.md"]}
    - {name: slice, paths: ["docs/plan/planning/**/slice-*.md"]}
  rules:
    - {from: spec-straten, to: adr, allow: false}
    - {from: spec-straten, to: slice, allow: false}
  status:
    forbidden: [superseded, deprecated]
  exclude-sections: [Historie, "7. Historie", "8. Historie", Geschichte]
planning:
  roadmap: docs/plan/planning/in-progress/roadmap.md
codepaths:
  exempt-paths: [CHANGELOG.md, "docs/reviews/**"]
  # ignore-refs: ["tools/altes-skript.sh"]  # Ziel-Pfade entfernter Artefakte (referenz-weit; leer starten, DC-FA-CODE-001)
```

Der aktive (nicht auskommentierte) Teil dekodiert über den eigenen Parser
([`DC-FA-CONF-001`](lastenheft.md#dc-fa-conf-001--konfigurationsdatei)).

### DC-FA-CLI-007.a — Diagnose-Modus

`--doctor` ist ein **Lese**-Modus, der statt der knappen Befund-Zeilen
([`DC-FA-CLI-004`](lastenheft.md#dc-fa-cli-004--ausgabeformate)) eine
erklärende, nach Datei gruppierte Diagnose ausgibt; Schreibzugriff
entsteht nie
([`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
Mit zusätzlichem `--json` wird dieselbe Diagnose **maschinenlesbar**
gerendert (Schritt 7) — ein drittes Rendering desselben Modells neben
Prosa und Patch; nur `--repair`+`--json` und `--doctor`+`--repair`
bleiben Nutzungsfehler (Exit 2). Schritte
(deterministisch — [`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus):
es wird nur über die stabil sortierte Befundliste und die geordneten
ids-Muster iteriert, keine Map-Reihenfolge):

1. **Prüflauf** wie im Default (Module nach Konfiguration/CLI; gleiche
   Befundmenge und Exit-Code-Logik 0/1/2 wie
   [`DC-FA-CLI-003`](lastenheft.md#dc-fa-cli-003--exit-codes)).
2. **Gruppieren** der Befunde nach Datei (in der bestehenden
   Sortierreihenfolge Datei → Zeile → Regel → Ziel → Grund).
3. **Klartext je Befund:** der Grund-Code wird über ein festes Mapping
   in einen Klartext übersetzt — für jeden Grund-Code aus
   [§4](#4-grund--und-fehler-codes) genau ein Eintrag, abgesichert durch
   eine Vollständigkeits-Prüfung gegen die Reason-Konstanten. Ausgegeben
   werden Zeile, Klartext, Regelmodul und Stelle (Ziel).
4. **Erläuterung** (nur wo gesetzt): das Befund-Feld `message`
   ([`SPEC-001`](#spec-001--befund)) wird als eigene `Hinweis:`-Zeile unter
   `Stelle:` ausgegeben. Sie kommt aus dem Modul oder — bei `structure` — aus
   dem verfassten `hint`; in beiden Fällen ist sie **geschrieben** und damit
   die Gegengröße zum **abgeleiteten** Fix-Kandidaten in Schritt 5. Tab und
   Zeilenumbruch werden zu einem Leerzeichen, damit die Diagnose-Zeile eine
   Zeile bleibt.
   Version ausschließlich für `id-unlinked` — die nackte Kennung wird als
   Markdown-Link auf das in der passenden ids-Regel deklarierte
   Definitions-`target` vorgeschlagen (relativ zum Verzeichnis der
   Befund-Datei, Datei-Ebene; den genauen Anker setzt der Mensch). Der
   Kandidat wird **nicht angewendet**; er ist zugleich die
   wiederverwendbare Eingabe des Patch-Modus (`--repair`, folgt). Best-
   Guess-Fälle (`target-missing`, `span-*` …) liefern hier bewusst keinen
   Kandidaten.
6. Bei **null Befunden** weist die Diagnose das aus (kein Kandidat). Die
   Diagnose geht auf stdout, die Zusammenfassung (geprüfte Dateien,
   Befundzahl) auf stderr — analog zum Default-Reporter.
7. **JSON-Rendering** (`--doctor --json`): statt der Prosa wird ein
   JSON-Dokument wie die [JSON-Ausgabe](#spec-002--json-ausgabe---json) auf stdout
   geschrieben, dessen `findings` je Eintrag zusätzlich `reasonText`
   (der Grund-Klartext aus Schritt 3) und `fixCandidate` tragen — das
   Objekt `{original, replacement, note}` aus Schritt 5 oder explizit
   `null`, wo kein eindeutiger Kandidat existiert (nicht weggelassen,
   sonst verschwindet die Aussage „kein eindeutiger Fix"). Die
   Datei-Gruppierung trägt das bereits vorhandene `file`-Feld (keine
   Prosa-Einrückung); `summary`/`exitCode` wie die JSON-Ausgabe. stdout
   enthält nur das JSON-Dokument (Felder in fester Reihenfolge, keine
   Map-Iteration — [`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)).

### DC-FA-CLI-008.a — Reparatur-Patch

`--repair` ist ein **Lese**-Modus, der statt der Befund-Zeilen einen
**unified diff** auf stdout ausgibt (`git apply`-kompatibel); das Werkzeug
schreibt nie
([`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
Zwei Stufen über Flags: **konservativ** (Default, `--repair`) und **breit**
(opt-in, `--repair-broad`, impliziert `--repair`); `--repair` ist mit
`--json` und `--doctor` nicht kombinierbar (Nutzungsfehler, Exit 2).
Schritte (deterministisch,
[`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus) — Befunde stabil
sortiert, Ausgabe nach Datei/Zeile):

1. **Prüflauf** wie im Default; Exit-Code-Logik 0/1/2 wie
   [`DC-FA-CLI-003`](lastenheft.md#dc-fa-cli-003--exit-codes). Der Patch
   erscheint auf stdout unabhängig vom Code.
2. **Edits ableiten** je Befund:
   - **konservativ** (beide Stufen): nur EINDEUTIGE Fixes — in dieser
     Version `id-unlinked` → Markdown-Link auf das ids-Definitions-`target`
     ([`DC-FA-CLI-007.a`](#dc-fa-cli-007a--diagnose-modus), gemeinsame
     Ableitung), angewandt **nur auf nackte Prosa-Vorkommen**: das
     Vorkommen wird im vorverarbeiteten Zeilentext (Inline-Code
     positionserhaltend geleert) gesucht — Vorkommen innerhalb von
     Inline-Code oder bereits in einem Link bleiben unangetastet (kein
     zerrissener Span). Mehrere nackte Vorkommen derselben Kennung auf
     einer Zeile werden alle ersetzt.
   - **breit** (`--repair-broad`): zusätzlich **Best-Guess** — in dieser
     Version `target-missing` → die im Scan-Bestand EINDEUTIG mit gleichem
     Basisnamen vorkommende Datei (relativ zur Befund-Datei). Mehrdeutige
     oder fehlende Treffer liefern keinen Edit. Best-Guess-Edits sind
     **review-pflichtig**.
3. **Hunks rendern:** je geänderte Zeile ein Null-Kontext-Hunk
   (`@@ -L,1 +L,1 @@`) unter `--- a/<datei>` / `+++ b/<datei>`; der Patch
   ist gegen den unveränderten Baum sauber anwendbar. Die
   review-pflichtig-Markierung der breiten Stufe geht auf **stderr** (wie
   Diagnose/Zusammenfassung) — damit bleibt der stdout-Patch
   `git apply`-rein. Befunde ohne Edit in der gewählten Stufe bleiben
   unangetastet und erscheinen unter
   [`DC-FA-CLI-007`](lastenheft.md#dc-fa-cli-007--diagnose-modus).

### DC-FA-CLI-009.a — Requirements Traceability Matrix

`--trace` ([`DC-FA-CLI-009`](lastenheft.md#dc-fa-cli-009--requirements-traceability-matrix))
ist ein **Lese**-Modus; Schreibzugriff entsteht nie
([`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
Ableitung (deterministisch,
[`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus); feste Sortierung, keine
Map-Iteration in der Ausgabe):

1. **Anforderungen** aus `trace.requirements.source` (Default
   `spec/lastenheft.md`; bei einer Liste von Einträgen aus der Vereinigung
   aller) gemäß
   [§`DC-FA-REQ-001.a`](specification.md#dc-fa-req-001a--anforderungsquellen-headings-und-tabellen):
   `trace.requirements.format` wählt Heading- oder Tabellenextraktion; beide
   liefern Kennung, Titel und Modalitäts-Eingabetext. Die Kennung muss als
   Ganz-Token/-Zelle auf `trace.requirements.id-pattern` passen (Default
   `<PREFIX>-FA-<BEREICH>-NNN` bzw. `<PREFIX>-QA-NN`, präfix-agnostisch).
2. **Referenzen** aus `trace.adrs.dir` (Default `docs/plan/adr/`; Owner-Kennung
   über den Basisnamen `trace.adrs.file-pattern`, Default `NNNN-…md` → Capture 1,
   Präfix `trace.adrs.id-prefix` Default `ADR-` → `ADR-NNNN`) und
   `trace.slices.dir` (Default `docs/plan/planning/`; Owner-Kennung
   `trace.slices.file-pattern`; Default: Ziffern-Fall `slice-NNN-…md` → `slice-NNN`, sonst
   Namens-Fall `slice-<name>.md` (nur `[a-z0-9-]`) → Basisname ohne `.md`; der Namens-Fall zählt keine Dateien
   unter einem Pfadsegment `observations` unterhalb von `trace.slices.dir`; Präfix
   `trace.slices.id-prefix` Default leer → `slice-NNN`): je Datei alle Vorkommen
   einer Anforderungs-Kennung (`trace.requirements.id-pattern`) sammeln; Dateien,
   deren Basisname das `file-pattern` **nicht** matcht (z. B. `README.md`),
   übersprungen.
3. **Zeile je Anforderung**: ID, Titel, sortierte ADR-/Slice-Kennungen,
   **Waise** = keine referenzierende Slice-Kennung. Default-Rendering
   Markdown-Tabelle; `--json`/`--yaml` serialisieren dieselbe Struktur
   (`requirements[]`, `total`, `orphans`).

**Config-Auflösung (opt-in `trace`-Block, [`DC-FA-CLI-009`](lastenheft.md#dc-fa-cli-009--requirements-traceability-matrix)).**
Jedes `trace`-Feld ist optional; ein abwesender/leerer Wert fällt auf den
Default oben zurück. **Kein `trace`-Block ⇒ RTM byte-identisch**
([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)) zur Fassung ohne diese
Erweiterung. **Fail-closed** (Config-Zeit, vor jedem Scan, Exit 2 mit
erklärender Meldung): jede gesetzte `id-pattern`/`file-pattern` muss ein
gültiges Regex sein, und jede gesetzte `file-pattern` muss **mindestens eine
Capture-Gruppe** tragen (sonst wäre die Owner-Kennung undefiniert). Die
konfigurierten Quellen gelten unverändert auch für
`--require-complete` ([`DC-FA-CLI-011`](lastenheft.md#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code),
gleicher RTM-Lauf).

Fehlende Quellen: Ohne nichtleer explizite `requirements.source` liefert eine
fehlende Default-Quelle weiterhin eine leere Matrix, **kein** Fehler. Eine
nichtleer explizite Anforderungsquelle oder `format: table` aktiviert dagegen
den fail-closed Quellenvertrag aus [§`DC-FA-REQ-001.a`](specification.md#dc-fa-req-001a--anforderungsquellen-headings-und-tabellen).
Fehlende `adrs.dir`/`slices.dir` liefern weiterhin nur keine Referenzen. Nur mit
`--doctor`/`--repair` ist `--trace` ein Nutzungsfehler (Exit 2).

### DC-FA-REQ-001.a — Anforderungsquellen (Headings und Tabellen)

Der Requirements-Extraktor wird vor Schritt 2 der RTM ausgeführt und liefert
eine nach Kennung sortierte Menge `{id, title, modalityText}`. Danach ist der
Ablauf formatunabhängig.

1. **Format-Auflösung.** Leer/abwesend oder `headings` wählt den bestehenden
   ATX-Heading-Pfad. `table` wählt den Pipe-Tabellen-Pfad. Jeder andere Wert ist
   config-zeitig Exit 2. Ein `table`-Block ist bei `format: table` Pflicht und
   bei `headings`/leer verboten (kein inert akzeptierter Block).
2. **Heading-Pfad.** Außerhalb von Fenced-Code zählt eine ATX-Überschrift nur,
   wenn `id-pattern` ihr erstes Token als Ganzes matcht
   (`FindString(tok) == tok`); Titel = Heading-Klartext ohne Kennung/Trenner,
   `modalityText` = Body bis zur nächsten gleich-/höherrangigen Überschrift.
3. **Tabellen-Lexik.** Außerhalb von Fenced-Code beginnt eine Tabelle mit einer
   Headerzeile und der unmittelbar folgenden Trennzeile. Jede Trennzelle matcht
   `^:?-+:?$` — **ein** Bindestrich genügt (GFM); führende/abschließende Pipes
   sind optional. Ein `\|` und eine
   Pipe in einem auf derselben Zeile korrekt geschlossenen Backtick-Code-Span
   teilen keine Zelle. Zellen werden getrimmt; `\|` wird danach zu `|`.
   Mehrzeilige Zellen/Fences innerhalb einer Zelle, HTML-Tabellen und
   Block-Markdown sind keine Tabelle dieses Extraktors.
4. **Header-Bindung.** `table.id-column` und genau eine von
   `table.text-column` (ein Name) oder `table.text-columns` (nichtleere,
   duplikatfreie Liste alternativer Namen) sind Pflicht;
   `table.modality-column` ist optional. Vergleich gegen die
   normalisierte Headerzelle ist exakt und case-sensitiv. Eine relevante
   Tabelle muss ID, Modalität (wenn gesetzt) und **genau einen** der
   Text-Header je genau einmal tragen; fehlt eine Rolle über alle Tabellen,
   kommt ein Header doppelt oder kommen zwei Text-Alternativen in derselben
   Tabelle vor ⇒ Exit 2. Zusätzlich muss **jede** in `text-columns`
   deklarierte Alternative über die gesamte Quelle mindestens einmal gebunden
   werden; ein unbenutzter Name ist ein Tippfehler-/Teilmenge-Guard und Exit 2.
   Mehrere relevante Tabellen werden in Quellreihenfolge zusammengeführt.
5. **Datenzeilen und Tabellengrenze.** Eine Zeile gehört bis zur ersten
   Leer-/Nicht-Tabellenzeile zur Tabelle. **Grenze am relevanten Header:** bildet
   eine Zeile mit ihrer Folgezeile einen gültigen Header + Trennzeile (Schritt 3)
   **und** bindet ihr Header eine konfigurierte Rolle (Schritt 4), ist sie der
   Header einer **neuen** Tabelle und beendet die laufende — auch bei passender
   Zellenzahl; die neue Tabelle wird ab dieser Zeile erneut erkannt. Ein Header
   **ohne** gebundene Rolle beendet die laufende Tabelle nicht (er wird als
   Datenzeile gelesen). Damit wird jede relevante Tabelle erkannt und kann nicht
   still in einer vorangehenden Tabelle verschwinden. Jede sonstige Datenzeile
   muss dieselbe Zellenzahl wie der Header tragen; sonst Exit 2. **Ausnahme
   (Direktiven-Toleranz):** eine Datenzeile mit **genau einer** überzähligen Zelle,
   die ganz aus einem HTML-Kommentar besteht (`<!-- … -->` hinter der letzten
   Pipe), wird auf Header-Breite gelesen — GFM-nachsichtig für Body-Zeilen; die
   eigene Direktiven-Konvention `<!-- d-check:ignore … -->` in einer Tabellenzeile
   bricht den Reader damit nicht mehr ab. Zwei überzählige Zellen oder eine
   überzählige Nicht-Kommentar-Zelle bleiben Exit 2. Nur wenn die
   getrimmte ID-Zelle als Ganzes auf `id-pattern` passt, definiert sie eine
   Anforderung; andere Datenzeilen werden ignoriert. Titel = Inhalt der in dieser
   Tabelle gebundenen Textspalte. `modalityText` = Inhalt von `modality-column`,
   wenn gesetzt, sonst Inhalt derselben Textspalte.
6. **Duplikate und Nullmenge.** `table.duplicate-ids` ist `error` (Default),
   `first` oder `last`. Bei `first` bleibt die erste Definition, bei `last`
   überschreibt die spätere Titel und `modalityText`; die ID-Reihenfolge bleibt
   wegen der abschließenden Sortierung unabhängig davon deterministisch. Jeder
   andere Wert ist config-zeitig Exit 2. `strictSource = (nichtleerer, expliziter
   requirements.source) ∨ (format == table)`. Bei `strictSource` gilt:
   fehlende/unlesbare Quelle, doppelte erkannte ID unter Politik `error` oder null erkannte
   Anforderungen ⇒ Exit 2. Die Nullmengenmeldung nennt Quelle und Format.
   Ohne `strictSource` behält der Heading-Pfad die alte Semantik: fehlende
   Default-Quelle/null Treffer ⇒ leere RTM; doppelte ID ⇒ erster Treffer
   gewinnt. `source: ""` gilt wie abwesend und aktiviert `strictSource` nicht.
7. **Modalität.** Bei aktivem `trace.requirements.modality` klassifiziert der
   bestehende Matcher aus [§`DC-FA-MOD-001.a`](specification.md#dc-fa-mod-001a--modalitäts-klassifikation-tracerequirementsmodality)
   `modalityText`; Keywords, Normalisierung, `unknown` und `require-levels`
   bleiben unverändert. Ohne aktive Modalität wird der Text nicht ausgewertet.
8. **Liste von Quellen.** `trace.requirements` ist ein Objekt (bisherige Form)
   **oder** eine Sequenz solcher Objekte; jede andere YAML-Form ist
   config-zeitig Exit 2, ebenso eine leere Sequenz. Das Objekt verhält sich
   wie eine Liste mit einem Eintrag, jedoch ohne Index in den Meldungen und
   mit byte-identischer Ausgabe. Jeder Eintrag durchläuft die Schritte 1 bis 7
   **für sich**: eigenes `source`, `id-pattern`, `format`, `table`,
   `modality`; `strictSource` wird je Eintrag gebildet. Dieselbe `source` in
   mehreren Einträgen wird je Eintrag neu gelesen. Die Meldungen der Schritte
   1 bis 7 nennen in der Listen-Form zusätzlich den 0-basierten Index des
   Eintrags. Die Einträge werden in Listenreihenfolge abgearbeitet;
   `table.duplicate-ids` wirkt nur innerhalb eines Eintrags.

   **Vereinigung.** Nach dem Extrahieren **aller** Einträge wird geprüft, ob
   eine Kennung in mehr als einem Eintrag vorkommt; das ist Exit 2 mit
   Kennung und den Indizes beider Einträge (bei Überlappung der `id-pattern`
   zusätzlich mit dem Hinweis darauf). Die Menge ist die Vereinigung; ihre
   Reihenfolge ist die der Einträge, innerhalb eines Eintrags die
   Kennungs-Sortierung (keine globale Neusortierung). `modality` wirkt je
   Eintrag auf dessen Anforderungen; ein Eintrag ohne `modality` klassifiziert
   nicht, und `require-levels` eines Eintrags gatet nur seine Anforderungen.
   Hat **kein** Eintrag `modality`, gaten wie bisher alle Waisen.

   **Muster der Referenzseite.** Der Referenzscan (Schritt 2 der RTM), die
   Range-Validierung von `trace.coverage[].ranges` und `cross-consistency`
   erkennen eine Kennung, wenn sie als **Ganz-Token** auf das `id-pattern`
   **mindestens eines** Eintrags passt; ein Treffer zählt für die Kennung, nicht
   für den Eintrag. Eine Kennung, die zu keinem Eintrag gehört, wird wie bisher
   verworfen.

**Fehlerpräzedenz:** striktes YAML/Format-/Block-Schema (bei einer Liste:
alle Einträge in Listenreihenfolge) → je Eintrag Quelle lesen →
Tabellenstruktur/Header → Duplicate-ID → Nullmenge → Duplikat über Einträge →
Referenz-/Coverage-Scans. Der erste Fehler beendet den Lauf vor dem
Reporter; `--trace` und `--trace --require-complete` liefern Exit 2 und
keine RTM.

### DC-FA-XREF-001.a — Kreuzverweis-Konsistenz (`cross-consistency`)

Der opt-in `trace.cross-consistency`-Abgleich
([`DC-FA-XREF-001`](lastenheft.md#dc-fa-xref-001--kreuzverweis-konsistenz-zweier-traceability-sichten-tracecross-consistency-opt-in))
läuft nach der RTM-Verrechnung (Schritt 2 von
[§`DC-FA-CLI-009.a`](specification.md#dc-fa-cli-009a--requirements-traceability-matrix))
und ändert die RTM selbst nicht. Verrechnung (deterministisch,
[`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)):

1. **Aktivierung.** Nur bei vorhandenem `trace.cross-consistency`. `forward` und
   `backward` sind beide Pflicht; fehlt einer, ist die Config Exit 2. Ohne Block
   bleibt die RTM byte-identisch.
2. **Vorwärts-Menge `F`.** Aus `forward.file`, auf `forward.sections` /
   `forward.exclude-sections` gespannt (Span-Semantik wie
   [§`DC-FA-COV-001.a`](specification.md#dc-fa-cov-001a--kuratierte-coverage-quellen-tracecoverage)),
   wird jede relevante Tabelle über den header-gebundenen Reader
   ([§`DC-FA-REQ-001.a`](specification.md#dc-fa-req-001a--anforderungsquellen-headings-und-tabellen))
   gelesen: `req-column` liefert über `forward.req-pattern` die Anforderungs-IDs
   (bei `ranges: true` range-/enum-expandiert), `design-column` die
   Design-Artefakt-IDs über alle `design-pattern`-Treffer der Zelle.
   **Scope-Trennung:** `forward.req-pattern` fällt per Default auf
   `requirements.id-pattern` zurück, ist aber **eigenständig** — welche
   Anforderungen der Abgleich vergleicht, entscheidet allein das Muster, nicht die
   RTM-Mitgliedschaft. Eine ID, die das Muster trifft, aber keine RTM-Zeile hat,
   wird verglichen; eine RTM-Anforderung, die das Muster nicht trifft, nicht. Ergebnis: je Anforderung `R` die Menge
   `F(R)` der genannten Design-Artefakte.
3. **Rückwärts-Menge `B`.** Aus `backward.file`, auf `backward.sections` gespannt,
   zählt jede Tabelle mit einem `edge-column`-Header. Die Artefakt-ID ist der erste
   Treffer von `forward.design-pattern` in der **ersten Spalte**
   (`artifact-id-column: first`; alternativ ein Header-Name), da der ID-Spalten-
   Header über die Tabellen variiert; die `edge-column`-Zelle liefert die
   Anforderungs-IDs (`req-pattern`, bei `ranges: true` expandiert). Invertiert: je
   so genannter Anforderung `R` wird die Artefakt-ID in `B(R)` aufgenommen.
   **Vorbedingung:** Vorwärts- (`design-column`) und Rückwärts-Artefakt-IDs werden
   bewusst mit **demselben** `forward.design-pattern` extrahiert und liegen damit im
   selben Namensraum — sonst wäre der Mengen-Diff (Schritt 6) inhärent leer/voll und
   bedeutungslos; die Vakuitäts-Prüfung (Schritt 5) fängt genau diesen Fall.
4. **Ausschluss.** Anforderungs-IDs, die auf `exclude-req` (RE2) passen, werden vor
   dem Diff aus den Schlüsselmengen von `F` und `B` entfernt (Ableitungssprünge in
   Mittelschichten).
5. **Vakuitäts-Prüfung** — **nach** dem Ausschluss (Schritt 4) gemessen, denn
   maßgeblich ist, was am Ende tatsächlich verglichen wird: ein `exclude-req`, das
   alle Anforderungen verschluckt, schaltet das Gate ebenso still ab wie ein
   fehlgreifendes Muster (das Ventil ist selbst eine kuratierte, drift-fähige
   Kante). Ein Abgleich, aus dem **keine Kante** fällt, ist kein
   bestandener Abgleich: die Muster greifen dann am Inhalt vorbei, und ein
   `0 Differenz(en)`/Exit 0 behauptete eine nie geprüfte Konsistenz. **Exit 2**,
   wenn (a) `F` **und** `B` leer sind — der typische Anlass ist ein
   `design-pattern`, das kompiliert, aber am Artefakt-Namensraum vorbeigreift und
   damit **beide** Sichten leerräumt (es ist geteilt, Schritt 3) — oder (b) `B`
   leer ist **und** `mode: superset` gilt, weil dann allein `B \ F` gatet und
   konstruktionsbedingt nie ein Befund entstehen kann. **Nicht** vakuum ist eine
   **einseitig** leere Sicht mit nicht-leerer Gegenseite: der Diff (Schritt 6)
   läuft über `keys(F) ∪ keys(B)` und ist dafür wohldefiniert — eine noch
   unrestrukturierte Vorwärts-Sicht bei gepflegten Rück-Kanten meldet jede
   Rück-Kante als `B \ F` und ist der erwartete Bootstrap-Zustand, kein Fehler.
6. **Diff.** Für jede Anforderung `R ∈ keys(F) ∪ keys(B)`: `F(R) \ B(R)` und
   `B(R) \ F(R)`. `mode: equal` meldet beide Richtungen, `mode: superset` nur
   `B(R) \ F(R)`. Jede Differenz ist ein Befund mit Quell-`Datei:Zeile`,
   Anforderungs-ID, fehlender/überzähliger Artefaktmenge und Richtungslabel;
   Befunde werden nach `(R, Artefakt-ID, Richtung)` deterministisch sortiert.
7. **Gatung.** Der Abgleich ist advisory: `--trace` bleibt Exit 0. Nur das globale
   `--require-complete`
   ([`DC-FA-CLI-011`](lastenheft.md#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code))
   wertet die Befunde als Gate (Exit 1 bei ≥1 Differenz).

**Fehlerpräzedenz:** Config-Schema (Pflichtblöcke, `mode`, kompilierende
`design-pattern`/`req-pattern`/`exclude-req`) → Quellen lesen (fehlende
`forward.file`/`backward.file` ⇒ Exit 2,
[`DC-FA-CLI-003`](lastenheft.md#dc-fa-cli-003--exit-codes)) → Abschnitts-Spannung
(konfigurierter Sektionsname ohne Heading-Treffer ⇒ Exit 2) → Header-Bindung
(`req-column`/`design-column`/`edge-column` sowie `artifact-id-column`, wenn ≠
`first`, je genau einmal) → Range-Expansion (ungültige Range ⇒ Exit 2) →
Ausschluss (Schritt 4) → Vakuität (Schritt 5) → Diff (Schritt 6). Jede Stufe läuft
**über beide Sichten**, bevor die nächste beginnt (sonst verdeckte ein
Vorwärts-Fehler einen früherstufigen Rückwärts-Fehler); der erste Fehler beendet
den Lauf vor dem Reporter.

### DC-FA-COV-001.a — Kuratierte Coverage-Quellen (`trace.coverage`)

Die opt-in Liste `trace.coverage`
([`DC-FA-COV-001`](lastenheft.md#dc-fa-cov-001--kuratierte-coverage-quellen-der-rtm-tracecoverage-opt-in))
erweitert die RTM-Verrechnung (Schritt 2 von
[§`DC-FA-CLI-009.a`](specification.md#dc-fa-cli-009a--requirements-traceability-matrix))
um eine dritte Referenzklasse. Verrechnung (deterministisch,
[`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)):

1. **Je Quelle** (`{files, label, ranges, sections, exclude-sections}`) je Datei
   in `files`: den Datei-Inhalt **abschnitts-filtern** — ein Sektionsname ist der
   **volle Heading-Klartext** (exakter Vergleich wie `matrix.exclude-sections`,
   z. B. `"27.1 Anforderung zu Design"`, **nicht** die Kurzform `"27.1"`):
   - `sections` gesetzt ⇒ **nur** die Zeilen der gelisteten Abschnitte behalten
     (Span wie `matrix.exclude-sections`: Überschrift bis zur nächsten
     gleich-/höherrangigen); leer ⇒ ganze Datei;
   - `exclude-sections` ⇒ die Zeilen der gelisteten Abschnitte **entfernen**
     (dieselbe Span-Mechanik, `excludedRanges`). Reihenfolge: erst Whitelist, dann
     Blacklist. So ergibt `sections: ["27.1 Anforderung zu Design"]` +
     `exclude-sections: ["27.1.1 Anforderungen ohne Design-Artefakt"]` genau
     „§27.1 ohne §27.1.1".
   - **Fail-closed:** ein konfigurierter Sektionsname (in `sections` **oder**
     `exclude-sections`), der über alle `files` der Quelle **keine** Überschrift
     trifft ⇒ **Exit 2** (Tippfehler-/Kurzform-Guard — sonst blankt eine
     Whitelist ohne Treffer still die ganze Datei bzw. greift eine Blacklist
     nicht, und Anforderungen würden falsch (un)gedeckt).
2. **ID-Extraktion** aus dem gefilterten Text: alle exakten
   `requirements.id-pattern`-Treffer; bei `ranges: true` zusätzlich die
   **Range-/Enum-Expansion** (Schritt 3).
3. **Range-Parser** (isolierte, deterministische Funktion, parametrisiert über
   `id-pattern`): für jede `id-pattern`-Fundstelle prüfen, ob unmittelbar — oder
   **genau ein** Markdown-Link-Suffix `](…)` später (**link-transparent**, siehe
   unten) —
   - `..<Ziffern>` folgt (`<FAM>-AAA..BBB`): Familie = Fundstelle ohne
     Trailing-`-<Ziffern>`, Start `AAA` = diese Trailing-Ziffern (Breite `W`),
     Ende `BBB` = die Folge-Ziffern; expandiere `<FAM>-<i>` für `i ∈ [AAA, BBB]`,
     **`W`-breit null-aufgefüllt**; `AAA>BBB` oder `len(BBB)≠W` ⇒ **Exit 2**;
   - `/<Ziffern>`-Folgen folgen (`<FAM>-AAA/BBB/CCC`): je `<FAM>-<Ziffern>`;
   jede expandierte ID wird gegen `id-pattern` geprüft und bei Nicht-Treffer
   **verworfen**.
   **Komma-Kurzform ⇒ Exit 2.** Folgt der Fundstelle — **oder der von ihr
   ausgehenden zugesagten Notation** (`..BBB`/`/BBB`, nachdem diese konsumiert ist)
   — nach der Link-Transparenz ein Komma und **unmittelbar darauf Ziffern**
   (`<FAM>-AAA, BBB`; ebenso `<FAM>-AAA..CCC, DDD` und `<FAM>-AAA/CCC, DDD`), ist
   das eine Aufzählungs-**Gestalt** ohne zugesagte Notation: **Exit 2** mit Hinweis
   auf `/` und `..`. Weder still verschlucken (die Kurzform verschwände und erzeugte
   eine falsche Waise) noch expandieren (`GG-QA-001, 007 Sekunden` wäre eine
   geratene Absicht) — dieselbe Logik wie bei `AAA>BBB`: die Gestalt triggert, der
   Inhalt ist ungültig. Die Prüfung greift **an jeder der drei Positionen**
   (hinter der nackten Kennung, hinter einer Range, hinter einem Enum) auf dem
   nach der Notation verbleibenden Rest. Ein Komma vor einer **vollständigen**
   Kennung (`<FAM>-AAA, <FAM>-BBB`, auch `<FAM>-AAA..CCC, <FAM>-DDD`) ist **keine**
   Kurzform und unberührt; beide Kennungen werden regulär gefunden.

   **Link-Transparenz.** Steht die Kennung unter Linkpflicht
   ([`DC-FA-ID-001`](lastenheft.md#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids)),
   trägt sie ein Link-Suffix, und die Fortsetzung folgt der Fundstelle nicht mehr
   unmittelbar: `` [`GG-UI-001`](…)..009 ``. Der Parser überspringt daher hinter
   der Fundstelle **höchstens einmal** ein unmittelbar anschließendes Suffix der
   Form `` `](…) `` (optionales schließendes Code-Span-Backtick, `]`, geklammertes
   Ziel) und prüft **dahinter** wieder **unmittelbar** auf `..`/`/`. Ohne diese
   Regel bräche die unqualifizierte Range-Zusage des Lastenhefts genau dort, wo
   d-checks eigene Linkpflicht greift.
   **Nicht** übersprungen werden — bewusst, weil jede weitere Toleranz die
   Autor-Absicht rät statt sie zu lesen: Whitespace, Emphasis, ein zweites
   Link-Suffix, beliebiger Text zwischen `)` und der Fortsetzung. Die ID selbst
   darf im Code-Span des Linktexts stehen (das leistet bereits die
   `id-pattern`-Suche).
4. **Zuordnung**: jede abgedeckte Anforderungs-Kennung erhält das `label` der
   Quelle in ihrer **Coverage**-Menge (dedupliziert, sortiert; mehrere Quellen ⇒
   mehrere Labels).
5. **Waise-Neubestimmung** ([`DC-FA-CLI-011`](lastenheft.md#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code)):
   `orphan = (keine Slice-Referenz) ∧ (keine Coverage-Referenz)`. ADR-Referenzen
   zählen wie bisher **nicht** zur Waisen-Freiheit.

**Rendering/Config-Auflösung.** Ist ≥1 `trace.coverage`-Quelle konfiguriert,
trägt die Markdown-RTM eine zusätzliche **Coverage**-Spalte **vor** der
`Status`-Spalte (`… | Slices | Coverage | Status |`; Labels, sonst „—");
`--json`/`--yaml` tragen je Anforderung ein `coverage`-Feld (`omitempty` — leer
⇒ entfällt). Die Spalten-Entscheidung hängt an einem expliziten Aktiv-Flag der
Matrix (≥1 Quelle konfiguriert), nicht am Zeilen-Inhalt. **Kein `trace.coverage`
⇒ kein Flag, keine Spalte, kein Feld ⇒ RTM byte-identisch.** **Fail-closed**
(Config-/Lauf-Zeit, Exit 2): leere `files`-Liste, ein `files`-Pfad außerhalb der
Repo-Wurzel (führendes `/` oder `..`) oder eine **fehlende** `files`-Datei
(anders als `adrs.dir`/`slices.dir`, wo Fehlen = Skip — `files` sind **explizit
benannt**), leeres `label`, ein Sektionsname ohne Heading-Treffer, oder eine
ungültige Range (`AAA>BBB`/Breite). `trace.coverage` führt **kein** eigenes Regex
(nutzt `requirements.id-pattern`, bereits config-zeitig geprüft). Read-only
([`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)) —
nur Markdown-Lesen der benannten `files` im gemounteten Baum, kein neuer
Eingabe-Scope darüber hinaus.

### DC-FA-MOD-001.a — Modalitäts-Klassifikation (`trace.requirements.modality`)

Der opt-in Block `trace.requirements.modality`
([`DC-FA-MOD-001`](lastenheft.md#dc-fa-mod-001--modalitäts-klassifikation-der-anforderungen-tracerequirementsmodality-opt-in))
weist jeder RTM-Anforderung eine **Stufe** zu. Ableitung (deterministisch,
[`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)):

0. **Aktiv-Prädikat.** `modality` gilt als aktiv, sobald der **Schlüssel
   vorhanden** ist — auch als leere Map `modality: {}` (dann greifen die
   Defaults). **Nicht** an `len(levels)>0` hängen (sonst wäre `modality: {}`
   fälschlich inaktiv). Fehlt der Schlüssel ⇒ inaktiv, byte-identisch.
1. **Keyword-Menge.** `modality.levels` (Map Stufe→Keywords); leer ⇒ die
   **kanonische Built-in-Default-Menge** (fix, reproduzierbar):
   - `must`:   `MUSS`, `MUESSEN`, `MÜSSEN`, `DARF NICHT`, `DÜRFEN NICHT`, `MUST`, `SHALL`, `MUST NOT`, `SHALL NOT`
   - `should`: `SOLLTE`, `SOLLTEN`, `SOLLTE NICHT`, `SOLLTEN NICHT`, `SHOULD`, `SHOULD NOT`
   - `may`:    `KANN`, `KÖNNEN`, `MUSS NICHT`, `MÜSSEN NICHT`, `MAY`, `OPTIONAL`

   Config-zeitig **fail-closed** (Exit 2): leerer Stufen-Name; leeres Keyword;
   der reservierte Stufen-Name **`unknown`** in `levels` (kollidiert mit dem
   Kein-Treffer-Sentinel); **dasselbe Keyword in mehr als einer Stufe** (sonst
   hinge die gewinnende Stufe an der Map-Iteration ⇒ Nondeterminismus, verletzt
   [`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)).
2. **Body-Abschnitt + Normalisierung.** Je Anforderung der Text von ihrer
   Heading-Zeile bis zur nächsten gleich-/höherrangigen Überschrift (Span-Mechanik
   wie `matrix.exclude-sections`/`SelectSections`), dann **normalisiert**:
   Markdown-Emphasis (`*`/`` ` ``) entfernt (wie `StripHeadingLinks` bei Headings)
   und **Whitespace-Folgen inkl. Zeilenumbrüchen zu je einem Leerzeichen**
   zusammengezogen. Ohne diese Normalisierung matchte eine umbrochene/emphasierte
   Phrase `**MUSS** NICHT` bzw. `MUSS\nNICHT` **nicht** und fiele still auf `MUSS`
   (must) statt `may` zurück.
3. **Erster/längster Treffer.** Über den normalisierten Abschnitt wird die
   **früheste Position** gesucht, an der **irgendein** Keyword matcht; bei
   mehreren Keywords an **derselben** Position gewinnt die **längste** Phrase
   (`DARF NICHT` vor `DARF`; `MUSS NICHT` [may] vor `MUSS` [must]). Matching
   **case-insensitiv** und **wortgrenzen-genau** — implementiert als
   `(?i)\bKEYWORD\b` mit regex-gequotetem Keyword. **Caveat:** RE2-`\b` ist
   **ASCII**-basiert; die Default-Keywords haben ausschließlich ASCII-Ränder
   (`MÜSSEN`/`KÖNNEN`/`DÜRFEN NICHT` beginnen/enden ASCII) und sind sicher; ein
   **konfiguriertes** Keyword mit führendem/schließendem Umlaut träfe wegen der
   ASCII-`\b` nicht — dann Wortgrenze weglassen bzw. das Keyword anders fassen.
   Die Stufe des gewinnenden Keywords ist die Modalität; **kein** Treffer ⇒
   `unknown`.
4. **Rendering.** Bei aktivem `modality` trägt die Markdown-RTM eine **Modality**-
   Spalte (Stufe, sonst „—") **vor** `Status` (nach `Coverage`; Voll-Ordnung
   `Anforderung|Titel|ADRs|Slices|[Coverage]|[Modality]|Status`); `--json`/`--yaml`
   ein `modality`-Feld (`omitempty`). Ohne `modality`: keine Spalte, kein Feld ⇒
   byte-identisch.
5. **Gating** ([`DC-FA-CLI-011`](lastenheft.md#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code)):
   `--require-complete` zählt eine Waise (¬slice ∧ ¬coverage) nur dann als
   gatend (Exit 1), wenn ihre Stufe in `modality.require-levels` liegt (Default
   `[must]`; `unknown` gatet nur, wenn explizit gelistet). Ohne `modality` gaten
   **alle** Waisen (byte-identisch). Die **Status**-Spalte bleibt für jede Waise
   „WAISE" (die Modalität steht in ihrer eigenen Spalte); die stderr-Zeile von
   `--require-complete` nennt die **gatende** Zahl (`N gatende von M Waisen`),
   nicht nur die Gesamtzahl. Fail-closed: ein `require-levels`-Eintrag, der weder
   deklarierte Stufe noch `unknown` ist ⇒ Exit 2.

Read-only ([`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)) —
nur Body-Lesen im gemounteten Baum. **Fail-open-Grenze** (bewusst): eine
Anforderung mit **unaufgeführtem** Modal-Verb fällt auf `unknown` (advisory bei
Default-`require-levels`) — sichtbar in der Spalte, per `require-levels: [must, unknown]`
strikt gatbar.

### DC-FA-CLI-010.a — Makefile-Fragment

`--print-mk` ([`DC-FA-CLI-010`](lastenheft.md#dc-fa-cli-010--makefile-fragment-ausgeben))
ist ein **Lese**-Modus wie `--print-config`: kein Repo-Zugriff, keine Datei
geschrieben ([`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit));
Kurzschluss vor der Wurzel-Auflösung. Ausgabe (deterministisch,
[`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus) — hängt nur an der
eingebetteten Version):

1. Kommentar-Kopf: Einbindung via `include`, Hinweis zum Digest-Pin via
   `DCHECK_IMAGE` bzw. bequemer `DCHECK_DIGEST`, und **beide URLs des
   Benutzerhandbuchs** auf dem Hauptzweig (gerenderte GitHub-Seite, dann die
   rohe `raw.githubusercontent.com`-Form mit eigener Beschriftung) — das
   Fragment reist in ein fremdes Repo, und der Kopf ist der einzige Ort, an
   dem die Zeiger dorthin mitfahren.
2. `DCHECK_IMAGE ?= ghcr.io/pt9912/d-check:v<version>` — `<version>` ist die
   beim Tag-Build via `-ldflags -X …/cli.version=<tag>` eingebettete
   Release-Version (Default `0.0.0-dev` für lokale/Gate-Builds).
3. `DCHECK_DIGEST ?=` plus ein `ifeq`-Block: ein gesetzter `DCHECK_DIGEST` (ein
   `@sha256:`-Digest) leitet `DCHECK_REF` auf `…/d-check@$(DCHECK_DIGEST)` um und
   **sticht** so den Tag von `DCHECK_IMAGE`; sonst `DCHECK_REF := $(DCHECK_IMAGE)`.
4. `TRACE_FLAGS ?=` — überschreibbare Flag-Variable für die RTM-Targets.
5. Vierzehn `.PHONY`-Targets, jeweils mit `##`-Annotation (die das `help` des
   Konsumenten aufgreift) und **TAB**-eingerücktem
   `docker run --rm --network none -v "$(CURDIR):/repo:ro" $(DCHECK_REF) …`:
   - `doc-check` (Befund-Gate, ohne Zusatz-Flag),
   - `doc-trace` (`--trace $(TRACE_FLAGS)`, advisory RTM,
     [`DC-FA-CLI-009`](lastenheft.md#dc-fa-cli-009--requirements-traceability-matrix)),
   - `doc-complete` (`--trace --require-complete $(TRACE_FLAGS)`,
     [`DC-FA-CLI-011`](lastenheft.md#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code)),
   - `doc-doctor` (`--doctor`,
     [`DC-FA-CLI-007`](lastenheft.md#dc-fa-cli-007--diagnose-modus)),
   - `doc-repair` (`--repair`,
     [`DC-FA-CLI-008`](lastenheft.md#dc-fa-cli-008--reparatur-patch)) — das Recipe ist
     mit `@` **echo-unterdrückt**, damit stdout ein `git apply`-reiner Patch bleibt
     (sonst verunreinigte die von `make` auf stdout gedruckte Recipe-Zeile den Patch),
   - `doc-immutable` (`--enable vcs` + auf `vcs` fokussierte `--disable`-Liste,
     [`DC-FA-VCS-001`](lastenheft.md#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in));
     `$(if $(STAGED),--staged,--range $(RANGE))` — die Range liefert der Konsument
     aus seinem CI, `STAGED=1` für einen lokalen pre-commit-Lauf. Die `--disable`-
     Liste wird aus dem Modulsatz (`ValidModules` ohne `vcs`) **abgeleitet**, nicht
     dupliziert, damit das Target nur `vcs` läuft (sonst über-feuerten die
     Doc-Module des Konsumenten auf Nicht-ADR-Befunde). Die **verteilte** git-Form
     der Immutabilität — kein kopiertes Skript (der Antrieb hinter dem Modul `vcs`),
   - `doc-commits` (`--enable commits` + auf `commits` fokussierte `--disable`-Liste,
     [`DC-FA-COMMITS-001`](lastenheft.md#dc-fa-commits-001--traceability-kennung-in-commit-messages-über-eine-commit-range-modul-commits-opt-in));
     `--range $(RANGE)` — der Konsument liefert die Range aus seinem CI. Die
     `--disable`-Liste wird analog zu `doc-immutable` aus dem Modulsatz
     (`ValidModules` ohne `commits`) **abgeleitet**, damit das Target nur `commits`
     läuft. Die **verteilte** Commit-Traceability — kein kopiertes Skript (der
     Antrieb hinter dem Modul `commits`, dieselbe Linie wie `doc-immutable`),
   - `doc-planning` (`--enable planning` + auf `planning` fokussierte `--disable`-Liste,
     [`DC-FA-PLAN-001`](lastenheft.md#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in));
     **kein** `--range`/`--staged` (hermetisch — nur der Arbeitsbaum). Die
     `--disable`-Liste analog aus `ValidModules` ohne `planning` abgeleitet; verteilt
     die Planning-Lifecycle-Konsistenz an Konsumenten mit demselben Roadmap-Layout,
   - `doc-tracked` (`--enable tracked` + auf `tracked` fokussierte `--disable`-Liste,
     [`DC-FA-TRK-001`](lastenheft.md#dc-fa-trk-001--getrackt-status-auflösbarer-referenz-ziele-modul-tracked-opt-in));
     **kein** `--range`/`--staged` (der Index-Stand des gemounteten Arbeitsbaums —
     das `.git` liegt im read-only-Mount). Die `--disable`-Liste analog aus
     `ValidModules` ohne `tracked` abgeleitet; verteilt den
     Getrackt-Status-Check an Konsumenten ohne Skript-Kopie,
   - `doc-targets` (`--enable targets` + auf `targets` fokussierte `--disable`-Liste,
     [`DC-FA-TGT-001`](lastenheft.md#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in));
     **kein** `--range`/`--staged` (hermetisch — nur der Arbeitsbaum: Makefile +
     Doku-Tabellen). Die `--disable`-Liste analog aus `ValidModules` ohne `targets`
     abgeleitet; verteilt die Deklarations-Konsistenz-Prüfung an Konsumenten ohne
     Skript-Kopie,
   - `doc-structure` (`--enable structure` + auf `structure` fokussierte `--disable`-Liste,
     [`DC-FA-STRUCT-001`](lastenheft.md#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in));
     **kein** `--range`/`--staged` (hermetisch — nur der Arbeitsbaum: die Dokumente
     selbst). Die `--disable`-Liste analog aus `ValidModules` ohne `structure`
     abgeleitet; verteilt die Prüfung der Struktur-Invarianten an Konsumenten ohne
     Skript-Kopie,
   - `doc-usage` (`--help`,
     [`DC-FA-CLI-001`](lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel)) — das
     Target exponiert einen **Modus**, kein Regelmodul, und trägt deshalb keine
     `--enable`/`--disable`-Wahl — darin steht es neben `doc-check`,
     `doc-trace`, `doc-complete`, `doc-doctor`, `doc-repair`, `doc-manual` und `doc-help`
     (gezählt am erzeugten Fragment: sechs der vierzehn tragen eine
     Fokus-Liste, acht nicht). Das Recipe ist
     mit `@` **echo-unterdrückt** (wie `doc-repair`/`doc-help`): die Hilfe ist
     die Nutzlast, nicht ein Befund. **Sie erscheint auf `stderr`** — der
     Hilfe-Pfad setzt die Ausgabe des Flag-Satzes dorthin, bevor er sie
     schreibt; eine Umleitung von stdout fängt nichts. Der Mount bleibt, obwohl
     `--help` ihn nicht braucht (Kurzschluss vor der Wurzel-Auflösung): die
     Form ist für alle Targets dieselbe zugesagt,
   - `doc-manual` (`--manual "$(MANUAL)"`,
     [`DC-FA-CLI-013`](lastenheft.md#dc-fa-cli-013--handbuch-und-spezifikation-aus-dem-werkzeug-lesen))
     — wie `doc-usage` ein **Modus**-Target ohne `--enable`/`--disable`-Wahl. Der
     Begriff kommt aus der Variablen `MANUAL`, die das Fragment **nicht**
     vorbelegt: ein leeres `MANUAL` reicht einen leeren Begriff durch, den das
     Werkzeug mit Exit 2 beantwortet (`make` meldet den Fehler des Rezepts). Das
     Recipe ist mit `@` **echo-unterdrückt**, weil die Abschnitte auf **stdout**
     die Nutzlast sind — eine Umleitung `make doc-manual MANUAL=planning > datei`
     fängt genau sie. Der Begriff steht in Anführungszeichen, ein Begriff mit
     Leerzeichen bleibt einer; ein `"`, `$` oder Backtick im Begriff gehört dem
     Shell-Quoting von `make` und ist nicht zugesagt. Der Mount bleibt aus
     demselben Grund wie bei `doc-usage`,
   - `doc-help` (listet die `doc-*`-Targets via `grep … $(MAKEFILE_LIST) | sed`
     über die `##`-Annotationen; **namespaced** statt `help`, um die
     Namens-Kollision mit dem Konsumenten-Makefile zu vermeiden).

Der eigene Image-**Digest** wird NICHT eingebettet (er hasht das Binary
selbst — Henne-Ei); der Konsument pinnt per `DCHECK_IMAGE`- bzw.
`DCHECK_DIGEST`-Override.

### DC-FA-CLI-011.a — Vollständigkeits-Prüfung (`--require-complete`)

`--require-complete`
([`DC-FA-CLI-011`](lastenheft.md#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code))
ist ein **Modifikator von `--trace`**, kein eigener Modus: der RTM-Lauf
([`DC-FA-CLI-009`](lastenheft.md#dc-fa-cli-009--requirements-traceability-matrix))
und seine Ausgabe (Markdown bzw. `--json`/`--yaml`) bleiben **byte-identisch**
([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)); allein der Exit-Code
ändert sich:

1. `matrix.orphans > 0` ⇒ **Exit 1** (Befund-Code,
   [`DC-FA-CLI-003`](lastenheft.md#dc-fa-cli-003--exit-codes)); zusätzlich eine
   deterministische Zähl-Zeile auf **stderr** (die RTM bleibt auf stdout rein).
2. `matrix.orphans == 0` ⇒ Exit 0.
3. `--require-complete` ohne `--trace` ⇒ Nutzungsfehler (Exit 2), behandelt in
   der Kombinations-Prüfung vor jedem Repo-Zugriff.

Der Default-`--trace` ohne dieses Flag bleibt **advisory** (Exit 0 auch bei
Waisen) — die Durchsetzung ist strikt opt-in und ändert den
[`DC-FA-CLI-009`](lastenheft.md#dc-fa-cli-009--requirements-traceability-matrix)-Vertrag
nicht.

### DC-FA-CLI-012.a — Konfigurations-Pfad (`--config`)

`--config <datei>`
([`DC-FA-CLI-012`](lastenheft.md#dc-fa-cli-012--konfigurations-pfad-überschreiben))
verschiebt **ausschließlich die Herkunft** der Konfiguration; Format, Validierung
und Fehlerverhalten sind die von
[`DC-FA-CONF-001`](lastenheft.md#dc-fa-conf-001--konfigurationsdatei). Der Ablauf
setzt vor Schritt „Konfiguration laden" von
[`DC-FA-CLI-001.a`](#dc-fa-cli-001a--ablauf-eines-prüflaufs) an:

1. **Auflösen.** Ohne `--config` bleibt die Quelle der konventionelle Dateiname in
   der Scan-Wurzel; die Auflösung ist unverändert und der Befundsatz
   byte-identisch ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)). Mit
   `--config` wird der Wert **relativ zur Scan-Wurzel** aufgelöst (ein absoluter
   Pfad wird auf die Wurzel bezogen geprüft).
2. **Wurzel-Constraint (fail-closed).** Liegt der aufgelöste Pfad — nach
   Auflösung von `..`-Segmenten — **außerhalb** der Scan-Wurzel, ⇒ **Exit 2**.
   Begründung: der Lauf ist auf den read-only-Mount beschränkt; eine Datei
   außerhalb wäre im Container ohnehin unerreichbar, und ein stiller Fehlschlag
   dort wäre ein Silent-Grün. Dieselbe Constraint wie bei `scan.roots` und
   `planning.roadmap`.
3. **Existenz (fail-closed).** Existiert die Datei nicht oder ist sie unlesbar ⇒
   **Exit 2** mit Hinweis auf stderr. Es gibt **keinen** Rückfall — weder auf die
   Defaults noch auf eine vorhandene konventionelle Datei. Ein vertipptes Profil
   darf nicht unbemerkt einen anderen Prüfumfang fahren.
4. **Ersetzen, nicht ergänzen.** Die angegebene Datei ist die **einzige** Quelle:
   eine konventionelle Datei in der Scan-Wurzel wird nicht gelesen und nicht
   zusammengeführt. Es gibt keine Vererbung über Verzeichnisebenen
   ([`DC-FA-CONF-001`](lastenheft.md#dc-fa-conf-001--konfigurationsdatei)
   §Out-of-Scope bleibt gültig).
5. **Validierung unverändert.** Der Inhalt durchläuft dieselbe strikte
   Schema-/Inhalts-Validierung; jeder Konfigurationsfehler ⇒ Exit 2 mit
   Zeilenangabe. Module, Defaults und Grund-Codes verhalten sich identisch — der
   Schalter ist eine **Herkunfts**-, keine Semantik-Änderung.
6. **Provenance in Befunden.** Wo ein Befund heute die Konfigurationsdatei als
   Herkunft benennt, benennt er die **tatsächlich geladene** Datei — nicht den
   konventionellen Namen (sonst zeigte die Meldung auf eine Datei, die der Lauf
   nie gelesen hat).

### DC-FA-CLI-013.a — Handbuch und Spezifikation ausgeben (`--manual`)

`--manual <begriff>`
([`DC-FA-CLI-013`](lastenheft.md#dc-fa-cli-013--handbuch-und-spezifikation-aus-dem-werkzeug-lesen))
ist ein repo-freier Modus wie `--print-config`: er liest weder Konfiguration
noch Scan-Wurzel und öffnet keine Netzverbindung.

1. **Prüfen.** Ein leerer oder nur aus Weißraum bestehender Begriff ⇒ **Exit 2**.
   `--manual` zusammen mit `--json`, `--yaml`, `--doctor`, `--repair`,
   `--repair-broad`, `--trace`, `--require-complete`, `--print-config`,
   `--print-mk`, `--suggest-config`, `--commit-msg`, `--range` oder `--staged`
   ⇒ **Exit 2**. Der Begriff wird getrimmt.
2. **Dokumente.** Das Benutzerhandbuch (`docs/user/benutzerhandbuch.md`), dann
   die Spezifikation (`spec/specification.md`) — in dieser Reihenfolge, in der
   Fassung, die beim Build eingebettet wurde.
3. **Treffer.** Je Dokument die echten ATX-Überschriften außerhalb von
   Fenced-Code-Blöcken — dieselbe Erkennung wie bei den Abschnitten des Moduls
   `structure` ([`DC-FA-STRUCT-001.a`](#dc-fa-struct-001a--struktur-invarianten-innerhalb-eines-dokuments-structure)) —,
   deren Text ohne die führende `#`-Folge den Begriff enthält; verglichen wird
   nach Umwandlung beider Seiten in Kleinbuchstaben.
4. **Abschnitt.** Ein Treffer reicht von seiner Überschrift bis vor die nächste
   echte Überschrift gleicher oder höherer Ebene außerhalb von Fenced-Code, sonst
   bis zum Dokumentende. Ein Treffer, der in einem bereits ausgegebenen
   Abschnitt liegt, wird nicht noch einmal ausgegeben.
5. **Ausgabe.** Je Abschnitt eine Kopfzeile `==> <pfad>:<zeile>` (die Zeile der
   Überschrift, 1-basiert), dann der Abschnitt unverändert, ohne Leerzeilen an
   seinem Ende; zwischen zwei Abschnitten eine Leerzeile. Exit 0.
6. **Kein Treffer.** Keine Ausgabe auf stdout, ein Hinweis auf stderr, der die
   Titel beider Dokumente als Begriff für das ganze Dokument nennt, **Exit 2**.

**Grenze:** Gesucht wird nur in Überschriften, nicht im Abschnittstext; ein
Begriff, den nur der Fließtext nennt, findet nichts. Die Dokumente sind die des
Build-Stands, nicht die des geprüften Repos.

### DC-FA-REF-001.a — Geteiltes Referenz-Ventil (`ignore-refs`)

Anwendbar in `links`
([DC-FA-LINK-001.a](#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion)),
`anchors` ([DC-FA-ANCH-001.a](#dc-fa-anch-001a--github-slug-algorithmus)) und
`codepaths` ([DC-FA-CODE-001.a](#dc-fa-code-001a--pfade-in-inline-code)). Betrachtet
werden je Referenz die **Quelldatei** `S` (Wurzel-relativ) und der im jeweiligen
Modul **aufgelöste** Ziel-Pfad `T` (der Befund-`target`; Fragmente sind bereits
abgetrennt).

**Match-Prädikat.** Die Referenz wird vom Ventil **ignoriert**, wenn **mindestens
ein** `ignore-refs`-Eintrag `E` erfüllt:

```text
(E.in fehlt  ∨  match(E.in, S))  ∧  match(E.refs, T)  ∧  ¬match(E.keep, T)
```

— der Quell-Skopus trifft (oder ist offen), ein `refs`-Glob trifft das aufgelöste
Ziel, und **kein** `keep`-Glob **desselben Eintrags** trifft es. `keep` gewinnt
innerhalb seines Eintrags **unbedingt und reihenfolge-unabhängig** (kein
gitignore-Last-Match). Alle Globs matchen wie `scan.ignore` (`matchGlob`,
segmentweises `**`), gegen den **aufgelösten** Pfad bzw. die Quelldatei. Mehrere
Einträge wirken additiv (Union der Ignorier-Prädikate).

**Wirkung.** Ignoriert → das Modul überspringt für dieses Ziel die **Existenz**-, die
**Repo-Escape**- und (bei Markdown-Zielen) die **Anker**-Prüfung (kein
`target-missing`/`codepath-missing`/`repo-escape`/`anchor-missing`) — dieselbe
Unterdrückung, die das modul-lokale `codepaths.ignore-refs` bisher leistete, jetzt
geteilt. Die **Symlink-Ablehnung**
([`DC-FA-LINK-002`](lastenheft.md#dc-fa-link-002--symlink-ablehnung), Vorrang, greift
nur an existierenden Symlink-Zielen) bleibt unberührt; andere Module ebenso. Ein
Eintrag mit leerer/fehlender `refs`-Liste ist inert. Ohne jeden `ignore-refs`-Eintrag
ist der Befundsatz byte-identisch
([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)).

**Alias `codepaths.ignore-refs`.** Die modul-lokale Liste wird wie ein
`ignore-refs`-Eintrag ohne `in`/`keep` behandelt, dessen `refs` die Liste ist,
angewandt **nur** in `codepaths` — die Fassung vor dieser Anforderung
([DC-FA-CODE-001.a](#dc-fa-code-001a--pfade-in-inline-code)) bleibt damit
byte-identisch. Top-Level-`ignore-refs` und Alias wirken additiv.

**Achsen-Präzedenz.** `scan.ignore` (Quell-Achse) entfernt ganze Dateien **vor** jeder
Modul-Prüfung; deren Referenzen erreichen das Ventil nie. Der Zeilen-Marker
`d-check:ignore` (hier `codepaths`, Schritt 1 — honoriert wird er außerdem von
`ids`, `versions` und `diagrams`) wirkt **vor** der Pfad-Erkennung.
`ignore-refs` (Ziel-Achse) wirkt **bei der Auflösung** des Ziels. Die drei Achsen sind
orthogonal; keine überschreibt eine andere.

**Wo der Marker gilt — und wo er nur erwähnt ist.** Die Frage *„ist diese Zeile
eine Direktive"* ist eine Prosa-Frage und bekommt dieselbe geteilte Antwort wie
jede andere: **fence-bewusst und inline-code-gestrippt**
([DC-FA-LINK-001.a](#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion)
Schritt 2). Der Marker in Backticks ist damit eine **Erwähnung** — sonst nähme
eine Zeile, die das Ventil beschreibt, sich selbst aus der Prüfung.

Das gilt für die zwei Konsumenten, deren Eingabe **Prosa** ist: `codepaths` und
`ids`. Für `versions` und `diagrams` bleibt die Erkennung **roh**, und das ist
eine benannte Skopierung, kein Rest: `versions` liest **alle** Zeilen
einschließlich Fenced-Code ([DC-FA-VER-001.a](#dc-fa-ver-001a--versions-pin-konsistenz-versions)),
`diagrams` die Zeilen **innerhalb** eines Fence
([DC-FA-DIAG-001.a](#dc-fa-diag-001a--kennungs-konsistenz-in-diagramm-fences-diagrams)).
Dort ist ein Backtick literaler Inhalt — es gibt kein Inline-Code, das zu
strippen wäre, und damit keine geteilte Antwort zu übernehmen.

---

### DC-FA-LINK-001.a — Markdown-Vorverarbeitung und Link-Extraktion

1. **Fences:** Zeilen, deren erste Nicht-Leerzeichen-Folge mit
   ` ``` ` oder `~~~` beginnt, schalten den Fence-Zustand um;
   Zeilen im Fence-Zustand werden von allen Modulen ignoriert.
   **Infozeilen-Regel (CommonMark):** eine ` ``` `-Zeile, deren Rest
   einen **Backtick** enthält, ist **kein** Fence-Öffner, sondern
   Fließtext — sie schaltet nichts um. Ohne die Regel öffnet ein Satz
   **über** einen Fence (```` ```yaml-Fence (`datei.md`) — … ````) einen
   Fence-Zustand, der bis zum nächsten Öffner oder zum Dateiende reicht,
   und blendet **alle** Module für diesen Bereich: Befunde verschwinden
   lautlos (Exit 1 ⇒ Exit 0). Für `~~~`-Öffner gilt die Regel **nicht**
   (CommonMark erlaubt dort Backticks in der Infozeile).
2. **Inline-Code:** Backtick-Spans werden durch Leerzeichen gleicher
   Länge ersetzt (positionserhaltend — angrenzender Text kann nicht
   zu Schein-Vorkommen verschmelzen); die öffnende Backtick-Folge
   bestimmt die schließende (Mehrfach-Backticks). Die Erkennung ist
   **absatzweise** (CommonMark): ein Span darf Zeilenumbrüche
   enthalten; Absatzgrenzen sind Leerzeilen und Fences, eine im
   Absatz ungeschlossene Backtick-Folge ist literal. Damit invertiert
   ein über den Zeilenumbruch gebrochener Span nicht die
   Backtick-Parität der Folgezeile.
3. **Extraktion:** Inline-Links `[text](ziel)` und Bilder
   `![alt](ziel)` per Klammer-balancierter Suche; mehrere Links pro
   Zeile werden alle erfasst. Ziele in `<…>` werden entquotet; ein
   Titel-Suffix (` "…"`) wird abgetrennt. Die Extraktion ist
   **zeilenbasiert**, mit einem **auf eine Zeile begrenzten Lookahead** für
   die **eine** gemeinsame Extraktion (`ExtractLinks`, `[]Line`-Signatur,
   sechs Konsumenten: `links`, `links.resolve-from`, `anchors`, `matrix`,
   `external`, `tracked`): trägt eine Zieladresse unmittelbar hinter `](`
   **einen einzigen** Zeilenumbruch (optionale Whitespace davor/danach),
   wird sie erkannt, indem die **Adress-Klammer** — und **nur** sie — um
   die unmittelbare Folgezeile im selben Absatz verlängert werden darf
   (Absatzgrenzen sind Leerzeilen und Fences). Die **Linktext-Klammer**
   `[…]` bleibt dagegen **strikt auf ihre Zeile beschränkt**, unabhängig vom
   Absatz-Kontext: sonst verschmölze ein unbalanciertes `[` in gewöhnlicher
   Prosa mit einer späteren, unabhängigen `](…)`-Sequenz derselben
   Absatz-Zeilenfolge zu einem erfundenen Link. Ein gefundener Link/ein
   Bild wird der Zeile zugeordnet, auf der er **öffnet** (`[`/`![`) —
   unverändert für einzeilige Treffer, neu maßgeblich für den
   Zeilenumbruch-Fall. Bilder **teilen** den Parser und werden
   **mitgezogen** (keine eigene Zusage, nur Konsequenz derselben
   Erkennung). **Zwei benannte Grenzen bleiben stehen:** ein
   Zeilenumbruch **im Linktext** oder **zwischen Adresse und Titel**
   (`](ziel` ⏎ `"titel")`) wird **nicht** erkannt — durch die
   zeilenlokale Linktext-Klammer strukturell ausgeschlossen, nicht nur
   ungemessen; und die **zweite** Extraktions-Form (`ExtractLinkSpans`,
   String-Signatur, vier Konsumenten: `ids`, `pins`, `--repair`,
   `planning`-Beobachtungs-Zitate) bleibt **strikt zeilenbasiert** — sie
   erhält nie mehr als eine Zeile und kann die neue Form strukturell nicht
   sehen, unabhängig vom Absatz-Kontext. Ein Fix-Kandidat für die neue Form
   entsteht deshalb nicht (`--repair` schreibt auf Byte-Spannen **einer**
   Zeile).

   **Referenz-Definitionen (`[label]: ziel "titel"`):** zusätzlich zu
   Inline-Links erkennt dieselbe gemeinsame Extraktion (`ExtractLinks`) eine
   Link-Referenz-Definition — bis zu drei führende Leerzeichen, `[label]:`,
   Whitespace, Zieladresse und optionaler Titel-Suffix **auf derselben
   Zeile** — unabhängig davon, ob das Label an anderer Stelle verwendet wird
   (die Verwendung wird nicht aufgelöst). Der Fund wird der
   Definitions-Zeile zugeordnet; die Zieladresse selbst wird wie bei einem
   Inline-Link normalisiert (Schritt 4), ihre Abgrenzung vom optionalen
   Titel ist aber **strenger**: das Ziel-Token darf **keinen** eingebetteten
   Whitespace tragen (bare oder `<…>`-umschlossen), und **danach** darf nur
   noch optionaler Whitespace oder ein korrekt delimitierter Titel (`"…"`,
   `'…'` oder `(…)`) bis zum Zeilenende folgen — sonst bleibt die **ganze**
   Zeile unerkannt. Ohne diese Prüfung würde eine gewöhnliche Prosazeile wie
   `[TERM]: First In, First Out` fälschlich als Definition mit erfundenem
   Ziel „First" gelesen. **Drei weitere benannte Grenzen:** eine Definition
   trägt **kein** Blockquote- oder
   Listen-Präfix vor der öffnenden Klammer (nur die drei Leerzeichen der
   CommonMark-Einrückungsgrenze); ihr Label kennt **keine**
   Backslash-Escapes — ein `\]` **vor** dem eigentlichen Label-Ende lässt
   die **ganze** Zeile unerkannt (die verankerte Erkennungs-Regex kann nicht
   an anderer Stelle neu ansetzen); und Ziel oder Titel **hinter einem
   Zeilenumbruch** werden nicht erkannt — die Definition ist strukturell
   einzeilig. Für das
   Modul `anchors` gilt eine Ausnahme: es überspringt eine Definition
   vollständig (kein Fragment-Anteil geprüft) — die übrigen fünf
   Konsumenten (`links`, `links.resolve-from`, `matrix`, `external`,
   `tracked`) behandeln sie wie jeden anderen `LinkRef`.
4. **Ziel-Normalisierung:** Prozent-Dekodierung (RFC 3986, vollständig)
   → Auflösung relativ zum Verzeichnis der enthaltenden Datei →
   lexikalische Normalisierung. Die Repo-Escape-Prüfung erfolgt **nach**
   der Dekodierung ([`DC-FA-LINK-001`](lastenheft.md#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links)). Ziele mit führendem `/` werden
   relativ zur Repo-Wurzel interpretiert (Schärfung über das
   Lastenheft-Minimum „relative Ziele" hinaus).
5. **Symlink-Prüfung** ([`DC-FA-LINK-002`](lastenheft.md#dc-fa-link-002--symlink-ablehnung)):
   alle Komponenten des lexikalisch aufgelösten Zielpfads, die
   innerhalb der Repo-Wurzel liegen, werden per Lstat geprüft
   (außerhalb liegende Komponenten sind nicht prüfbar — dort greift
   `repo-escape`). Ist eine Komponente oder das Ziel selbst ein
   Symlink ⇒ Befund `symlink`, unabhängig vom Symlink-Ziel; Vorrang
   vor `repo-escape`, genau ein Befund pro Linkziel.

6. **Ortsfeste Verweise (`links.resolve-from`, opt-in).** Je konfigurierter
   **Gruppe** (wandernde Verzeichnisse `dirs`, optional ortsfeste `fixed-dirs`):
   für jede gescannte Datei, deren Verzeichnis in `dirs` liegt, wird jedes
   relative Ziel (dieselbe Extraktion und Dekodierung wie Schritte 3–4)
   zusätzlich von **jedem** Ort der Gruppe (`dirs` ∪ `fixed-dirs`) aufgelöst.
   **Vorbedingung ist der saubere Ist-Ort:** löst das Ziel schon am Ist-Ort
   nicht auf (oder meldet dort `repo-escape`/`symlink`), melden die Schritte
   4/5 — dieser Schritt schweigt, sonst trüge dieselbe Referenz zwei Befunde.
   Die Klasse dieses Schritts ist „am Ist-Ort grün“; geprüft werden die
   **übrigen** Orte. Löst das Ziel von mindestens einem Ort **nicht** auf ein
   existierendes Ziel auf, **oder** lösen zwei Orte auf **verschiedene** Ziele
   ⇒ Grund-Code `link-position-dependent`, ein Befund je Referenz an ihrer
   Zeile; die Meldung nennt den ersten nicht auflösenden Ort (Orte in
   Config-Reihenfolge) bzw. die divergierenden Ziele (sortiert). Quellen sind
   nur Dateien **unmittelbar** in einem `dirs`-Verzeichnis — Unterverzeichnisse
   wandern nicht als Einheit mit und sind ausgenommen. Dateien in `fixed-dirs`
   sind **keine** Quellen (ihre Verweise prüft nur Schritt 4). **Mindestens ein
   `dirs`-Ort jeder Gruppe muss im Baum existieren** — existiert keiner, zeigt
   die Gruppe sicher ins Leere (Tippfehler im Stamm-Pfad); ebenso ist ein Ort,
   der als **Datei** existiert, sicher falsch. Beides meldet einmal je Lauf
   über denselben Grund-Code mit dem Ort als Ziel (fail-closed). Ein
   **einzelner** fehlender Ort meldet bewusst **nicht**: git überträgt leere
   Verzeichnisse nicht — ein legitim geleertes Lifecycle-Verzeichnis fehlt auf
   jedem frischen Klon und wäre von einem Tippfehler nicht unterscheidbar
   (benannte Grenze).
   Das Ventil `ignore-refs` gilt wie in Schritt 4 (ein dort ausgenommenes Ziel
   wird auch hier übersprungen); Anker-Fragmente bleiben außen vor. **Die
   Gruppen-Orte müssen im wirksamen Scan-Bereich liegen** (`scan.roots` bzw.
   `links.scope`): eine Datei, die der Scanner nie liest, ist still keine
   Quelle — die Prüfung läuft je gescannter Datei, und diese Kopplung ist
   benannt, nicht geprüft. Ohne den Block entfällt der Schritt und der
   Befundsatz ist byte-identisch. **Exit 2** am Config-Rand bei: leerem `dirs` (< 2 Orte —
   eine Gruppe aus einem Ort prüft nichts), einem Verzeichnis absolut oder mit
   `..`-Segment, oder einem Ort, der in **mehreren** Gruppen als `dirs`-Mitglied
   auftritt (die Zuordnung einer Quelle wäre mehrdeutig).

Vor `target-missing`/`repo-escape` greift das geteilte Referenz-Ventil
([DC-FA-REF-001.a](#dc-fa-ref-001a--geteiltes-referenz-ventil-ignore-refs)): ein
aufgelöstes Ziel, das ein `ignore-refs`-Eintrag ignoriert, wird übersprungen; die
Symlink-Prüfung bleibt.

### DC-FA-ANCH-001.a — GitHub-Slug-Algorithmus

**Eingabe:** Heading-Text (ATX, `#`–`######`). **Schritte:**

1. Markdown-Inline-Auszeichnung entfernen: Code-Span-Backticks,
   Emphasis-Sterne (`*`), Links → Linktext; literale Unterstriche
   bleiben erhalten (GitHub-Verhalten, Schritt 3 erlaubt `_`).
2. Unicode-Kleinschreibung.
3. Alle Zeichen entfernen, die nicht Unicode-Buchstabe, Ziffer,
   Leerzeichen, `-` oder `_` sind (Umlaute bleiben erhalten).
4. Leerzeichen → `-` (jedes einzeln; Mehrfach-Leerzeichen ergeben
   Mehrfach-Bindestriche).
5. Duplikate: das erste Vorkommen erhält den Basis-Slug, weitere in
   Dokumentreihenfolge die Suffixe `-1`, `-2`, ….

Setext-Headings (`===`/`---`-Unterstreichung) werden in 0.x nicht
unterstützt (die Quell-Tools verwendeten ausschließlich ATX);
Fortschreibung dieser Datei genügt, falls Bedarf entsteht. Existiert
die Zieldatei eines `ziel.md#anker`-Links nicht, schweigt `anchors`
(Befund kommt von `links`,
[`DC-FA-ANCH-001`](lastenheft.md#dc-fa-anch-001--heading-anker-validierung-modul-anchors)).
Das geteilte Referenz-Ventil
([DC-FA-REF-001.a](#dc-fa-ref-001a--geteiltes-referenz-ventil-ignore-refs)) überspringt
die Anker-Prüfung eines Ziels, das ein `ignore-refs`-Eintrag ignoriert.

### DC-FA-ANCH-001.b — Inline-HTML-Anker

Zur **gültigen Anker-Menge** einer Datei zählen — zusätzlich zu den
Heading-Slugs aus
[DC-FA-ANCH-001.a](#dc-fa-anch-001a--github-slug-algorithmus) — ihre
Inline-HTML-Anker. **Eingabe:** Dateiinhalt. **Erkannt** werden,
zeilenbasiert und außerhalb von Fenced-Code-Blöcken **und
Inline-Code-Spans** (GitHub rendert HTML in Code-Auszeichnung nicht als
Sprungziel — es bleibt literaler Text; gleiche Code-Behandlung wie die
Heading-Extraktion):

1. der Wert eines `id`-Attributs an einem beliebigen HTML-Element;
2. der Wert eines `name`-Attributs an einem `<a>`-Element — der Tag-Name
   wird exakt verglichen (`a` mit Wortgrenze, kein Präfix-Treffer auf
   `<area>`, `<abbr>` o. ä.).

Attributwerte stehen in doppelten oder einfachen Anführungszeichen.
HTML-Anker werden **wörtlich** in die Anker-Menge aufgenommen (kein
Slug, keine Kleinschreibung — HTML-Fragment-Auflösung ist
case-sensitiv). Der Fragment-Vergleich (nach RFC-3986-Dekodierung)
trifft, wenn das Fragment einem Heading-Slug **oder** einem
Inline-HTML-Anker der Zieldatei entspricht. Über Zeilengrenzen
verteilte Tags werden nicht erkannt (konservativ). Eine zu groß
geratene Anker-Menge führt nur dazu, dass das Modul schweigt (nie ein
Falsch-Befund); die permissive Richtung ist daher bewusst und mit dem
Schweige-Charakter des Moduls konsistent.

### DC-FA-ID-001.a — Kennungs-Prüfung

Pro Zeile (außerhalb Fence/Inline-Code) werden die konfigurierten
Muster in Deklarationsreihenfolge gematcht; das erste passende Muster
gewinnt pro Vorkommen (auch bei überlappenden Treffern: ein von einem
früheren Muster beanspruchter Textbereich wird von späteren Mustern
nicht erneut gematcht). Ein Vorkommen gilt als verlinkt, wenn es
innerhalb des Linktexts eines Markdown-Links (keine Bildreferenz)
liegt. Vorkommen innerhalb der Link-Syntax außerhalb des Linktexts
(Ziel-Klammer) sowie innerhalb von Bildreferenzen (Alt-Text und Ziel)
sind kein Fließtext und damit linkpflichtfrei. Ebenfalls
linkpflichtfrei sind ATX-Heading-Zeilen (Headings sind Struktur-,
kein Fließtext — Definitions- und Schärfungs-Headings tragen ihre
Kennung nackt) sowie alle Vorkommen innerhalb des deklarierten
`target` des matchenden Musters (Definitions-Ort: die Target-Datei
selbst bzw. alle Dateien unterhalb eines Target-Verzeichnisses — eine
Definition muss nicht auf sich selbst verlinken). Ebenso
linkpflichtfrei ist ein nacktes Vorkommen, dessen Datei ein Glob aus
`ids.patterns[].exempt-paths` matcht oder dessen Zeile den Marker
`d-check:ignore` trägt — die beiden unten unter *Link-Politik*
beschriebenen Ventile sind ein Ganzdatei- bzw. Ganzzeilen-Carve-out und
wirken auf nackte Fließtext-Vorkommen genau wie auf
Inline-Code-Vorkommen (unabhängig von der `link-policy`). Alle übrigen
Vorkommen erzeugen den Befund `id-unlinked`. Da die Extraktion zeilenbasiert
ist ([§DC-FA-LINK-001.a](#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion)
Schritt 3), gilt eine Kennung in mehrzeiligem Linktext als nackt —
linkpflichtige Kennungen gehören in einzeilige Links. Das deklarierte
`ids.patterns[].target` (Datei oder Verzeichnis, relativ zur
Repo-Wurzel) muss existieren und innerhalb der Repo-Wurzel liegen —
Verletzung ist ein Konfigurationsfehler (Exit 2, [§2](#spec-005--d-checkyml)).

**Link-Politik (`ids.patterns[].link-policy`).** Default `prose` = das
oben beschriebene Verhalten (Inline-Code-Vorkommen sind frei, weil die
Vorverarbeitung sie leert). Bei `always` wird das Muster **zusätzlich**
gegen die Werte der Inline-Code-Spans der rohen Prosa-Zeilen geprüft —
dieselbe fence-aware Span-Erkennung wie
[§DC-FA-CODE-001.a](#dc-fa-code-001a--pfade-in-inline-code) Schritt 2.
Ein Inline-Code-Vorkommen ist linkpflichtfrei genau dann, wenn eine der
Bedingungen gilt: (1) der Code-Span ist der Linktext eines Markdown-Links
(`` [`…`](ziel) ``); (2) das Vorkommen liegt im `target` des Musters;
(3) die geprüfte Datei matcht ein Glob aus `ids.patterns[].exempt-paths`;
(4) die Zeile trägt den Marker `d-check:ignore` **in einem HTML-Kommentar** — erkannt auf dem
**gestrippten** Text wie bei [DC-FA-CODE-001.a](#dc-fa-code-001a--pfade-in-inline-code)
Schritt 1, in Backticks also eine **Erwähnung**; ab
dieser Anforderung wirkt er auf `codepaths` **und** `ids`; (5) es ist
eine ATX-Heading-Zeile. Alle übrigen Inline-Code-Vorkommen erzeugen
`id-unlinked` (kein neuer Grund-Code). Die Ventile (3) `exempt-paths`
und (4) `d-check:ignore` sind dieselben wie im Prosa-Basisalgorithmus
oben — sie nehmen Datei bzw. Zeile vollständig aus, für nackte wie für
Inline-Code-Vorkommen. Muster-Präzedenz bleibt unverändert; der Wechsel
`prose`→`always` lässt den Prosa-Befundsatz unverändert und ist rein
additiv (ein Muster mit `always` findet eine Obermenge seiner
`prose`-Befunde).
`exempt-paths` nutzt Glob-Syntax relativ zur Repo-Wurzel wie
`scan.ignore`; die Glob-Auswertung ist reihenfolgestabil
([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)).

### DC-FA-MTX-001.a — Klassen- und Status-Auflösung

1. **Klassenzuordnung:** Glob-Muster der `classes` in
   Deklarationsreihenfolge; die erste passende Klasse gilt. Dateien
   ohne Klasse nehmen nicht an der Matrix-Prüfung teil.
2. **Status-Extraktion** in fester Reihenfolge: (1) erste Zeile, die
   mit `**Status:**` beginnt; (2) sonst erste nicht-leere Textzeile
   unter einem `Status`-Heading (beliebige Ebene, Heading-Vergleich
   case-insensitiv). Sind beide Formen vorhanden, zählt die
   `**Status:**`-Zeile. Beide Formen lesen nur Zeilen außerhalb von
   Fenced-Code-Blöcken (Fence-Inhalt ist kein Statuswert); Status wird
   nur aus Markdown-Zieldateien extrahiert, andere Ziele gelten als
   aktiv. Der Wert wird case-insensitiv als Präfix-Match
   gegen `status.forbidden` verglichen (so matcht
   `Superseded by ADR-0007` den Wert `superseded`). Ohne Status-Feld <!-- d-check:ignore (Beispiel-Statuswert, fiktiv) -->
   gilt das Dokument als aktiv. Regel- und Status-Prüfung sind
   unabhängig: ein Link kann `matrix-forbidden` **und**
   `matrix-inactive` zugleich erzeugen (zwei verschiedene
   Verletzungen, zwei Befunde).
3. **Sektions-Ausnahme:** Links innerhalb von Sektionen, deren
   Heading-Text (getrimmt, ohne Markdown-Auszeichnung, case-sensitiv)
   in `exclude-sections` steht (z. B. „Historie"),
   werden von `matrix` nicht geprüft (Provenance-Ausnahme gemäß
   [`DC-FA-MTX-001`](lastenheft.md#dc-fa-mtx-001--referenzmatrix-zwischen-dokumentklassen-modul-matrix)
   Out-of-Scope).
4. **Supersede-Lineage-Ausnahme** (`allow-supersede-lineage`, Default
   `false`): Ist das Flag gesetzt, wird vor dem Emittieren eines
   `matrix-inactive`-Befundes geprüft, ob die Kante eine deklarierte
   Ablösung ist. Aus der Quelldatei werden einmalig die Werte aller
   Felder aus `supersede-fields` gewonnen; eine Feld-Zeile hat die Form
   `**Feld:** Wert` oder `Feld: Wert` (Feldname case-insensitiv, nur
   Zeilen außerhalb von Fenced-Code). Die Kante X → Y ist ausgenommen,
   wenn ein solcher Feldwert — nach Normalisierung (Kleinschreibung,
   Whitespace auf einzelne Leerzeichen kollabiert) — den Linktext der
   Referenz (falls nicht leer) oder den aufgelösten Zielpfad (relativ
   zur Repo-Wurzel, dessen Basename oder Basename ohne Endung) als
   Teilzeichenkette enthält. Die Ausnahme wirkt ausschließlich auf
   `matrix-inactive`; die Klassen-Regelprüfung (`matrix-forbidden`,
   Schritt 1) bleibt unberührt, und nur die deklarierte Lineage-Kante
   ist betroffen — andere Quellen ohne passendes Feld melden Y weiter
   als inaktiv. Ohne gesetztes Flag wird `supersede-fields` nicht
   konsultiert; der Befundsatz ist byte-identisch
   ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)). `matrix`
   trägt **keinen** `d-check:ignore`-Marker — anders als `codepaths`, `ids`,
   `versions` und `diagrams`, die ihn honorieren
   ([§DC-FA-CODE-001.a](#dc-fa-code-001a--pfade-in-inline-code) Schritt 1 gilt
   nur für jene vier). Die Menge ist eine **benannte Liste**, kein ableitbares
   Kriterium: `matrix` konfiguriert mit `classes[].token` ebenfalls ein eigenes
   Muster und meldet ebenfalls auf Zeilen, ebenso `structure` und `citations`.
5. **Klasseninterne Verweisrichtung**
   ([`DC-FA-MTX-002`](lastenheft.md#dc-fa-mtx-002--verweisrichtung-innerhalb-einer-geordneten-dokumentklasse-modul-matrix)):
   Trägt die in Schritt 1 zugeordnete Quell-Klasse ein nicht-leeres `order`
   (Liste von Pfad-Globs) und `direction: no-downward`, wird — zusätzlich zur
   Klassen-Regelprüfung — geprüft, ob die Zieldatei **derselben** Klasse
   angehört. Ist das so, ist der **Rang** je Datei der Index des ersten
   `order`-Globs, den sie matcht (First-Match wie die Klassenzuordnung; eine
   Datei ohne Treffer ist rangfrei). Haben Quelle und Ziel je einen Rang und
   ist der Quell-Rang **kleiner** als der Ziel-Rang (Verweis von der
   autoritativeren auf die weniger autoritative Schicht, auch über mehrere
   Stufen), entsteht ein `matrix-downward`-Befund (Datei, Zeile, Ziel; die
   Meldung nennt beide Ränge). Rangfreie Dateien und klassenübergreifende
   Referenzen lösen kein `matrix-downward` aus; die Prüfung ist unabhängig von
   `matrix-forbidden`/`matrix-inactive`. Fehlkonfiguration ist fail-closed
   (Config-Adapter, Exit 2): unbekannter `direction`-Wert, `direction` ohne
   `order`, `order` ohne `direction`. Ohne beide Felder ist der Befundsatz
   byte-identisch ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)).
6. **Token-Referenzen und Grandfathering**
   ([`DC-FA-MTX-003`](lastenheft.md#dc-fa-mtx-003--token-basierte-referenz-richtung-mit-provenance-marker-modul-matrix)):
   Trägt eine Klasse ein `token`-Regex, scannt `matrix` zusätzlich zu den Links
   den **Prosa-Körper** (außerhalb Fenced-Code, außerhalb `exclude-sections` und
   ohne Markdown-Link-Spans — die deckt die Link-Prüfung ab) nach `token`
   *anderer* Klassen. Ein Treffer der Klasse B im Dokument der Klasse A ist eine
   Token-Referenz A → B; eine verbotene Kante (`rules`) erzeugt `matrix-forbidden`
   (Token-Form; Datei, Zeile, Token; Meldung nennt beide Klassen) — **es sei
   denn**, auf derselben **rohen** Zeile steht der Provenance-Marker
   `<!-- d-check:status-provenance -->` (Match unabhängig vom Kommentar-Whitespace),
   der die verbotene Token-Referenz als deklarierte Provenance ausnimmt. Token in
   Markdown-Links und in Fenced-Code zählen nicht. Eine Datei, die ein
   `exempt-paths`-Glob matcht, wird von `matrix` **ganz** übersprungen
   (Grandfathering immutabler Dokumente). Fehlkonfiguration ist fail-closed
   (Config-Adapter, Exit 2): `token` kompiliert nicht oder matcht den Leerstring.
   Ohne `token`/`exempt-paths` ist der Befundsatz byte-identisch
   ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)).
7. **Instanz-Identitäts-Ausnahme** (`rules[].allow-if-same-id`, Default
   `false`): Trägt die verbotene Regel, gegen die ein Token-Fund aus Schritt 6
   geprüft wird, `allow-if-same-id: true`, wird vor dem Emittieren des
   `matrix-forbidden`-Befundes (Token-Form) eine Instanz-Korrelation versucht.
   Das `token`-Regex der **Ziel**-Klasse muss dafür bereits **genau eine**
   Capture-Gruppe tragen (Config-Adapter validiert dies fail-closed, siehe
   unten) — ihr Wert am Fund ist die **Ziel-ID**. Zusätzlich wird dasselbe
   `token`-Regex der **Quell**-Klasse — ebenfalls mit genau einer
   Capture-Gruppe — **einmalig gegen den repo-wurzel-relativen Pfad der
   Quelldatei** ausgewertet (erster Treffer, First-Match wie die
   Klassenzuordnung); liefert das eine Capture-Gruppe, ist ihr Wert die
   **Quell-ID**. Stimmen Quell-ID und Ziel-ID — nach Trim, case-sensitiv wie
   alle übrigen `matrix`-Vergleiche — überein, wird der Fund ausgenommen; sonst
   bleibt er `matrix-forbidden`. Matcht der Quell-Pfad das eigene `token`-Regex
   der Quell-Klasse **nicht** (keine Quell-ID ermittelbar), gilt dieselbe
   Nicht-Ausnahme — die Regel bleibt für diese Quelldatei streng, unabhängig
   vom Ziel-Fund. Die Ausnahme wirkt **ausschließlich** auf die Token-Form von
   `matrix-forbidden` (Schritt 6); die Link-Form (Schritt 1) und
   `matrix-inactive` (Schritt 2/4) sind unberührt — eine Regel mit
   `allow-if-same-id: true` ändert an ihrer Link-Prüfung nichts.
   **Fehlkonfiguration ist fail-closed** (Config-Adapter, Exit 2, Regel und
   fehlende Klasse benannt): `allow-if-same-id: true` auf einer Regel, deren
   `from`- oder `to`-Klasse kein `token` trägt, dessen Regex nicht kompiliert,
   den Leerstring matcht oder nicht **genau eine** Capture-Gruppe hat — eine
   Instanz-Ausnahme, die strukturell nie greifen könnte, lädt nicht still.
   Ohne `allow-if-same-id` ist der Befundsatz byte-identisch
   ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)).

### DC-FA-EXT-001.a — Externe Erreichbarkeit

HEAD-Request; bei HTTP 405/501 Fallback auf GET (Body verworfen).
Das Timeout gilt **pro Request** — im Fallback-Fall (HEAD → GET)
können bis zu zwei Requests anfallen. Der Schema-Vergleich
(`http:`/`https:`) ist case-insensitiv (RFC 3986). Der Fragment-Teil
wird vor Prüfung und Dedupe entfernt (Fragmente werden nie
übertragen); der Befund nennt das Original-Linkziel.
Redirects bis `REDIRECT_MAX` Stationen gefolgt. Pro URL genau eine
Prüfung pro Lauf (Dedupe — der Befund erscheint an jedem Vorkommen),
begrenzte Parallelität (`EXTERNAL_PARALLEL`). Ergebnis-Auswertung:
Status < 400 → kein Befund; ≥ 400 → `external-status`; Timeout →
`external-timeout`; Redirect-Kette > `REDIRECT_MAX` →
`external-redirects`; Transportfehler (DNS-/Verbindungsfehler) →
`external-status` (Status 0, Grund in der Meldung).

### DC-FA-CODE-001.a — Pfade in Inline-Code

Arbeitet auf den **rohen Prosa-Zeilen** (fence-aware) — die übrige
Vorverarbeitung entfernt Inline-Code gerade.

**Datei-Ventil (vorab):** Dateien, deren Pfad ein Glob aus
`codepaths.exempt-paths` matcht (Syntax wie `scan.ignore`, relativ zur
Repo-Wurzel), werden **ganz** übersprungen — datei-weit, unabhängig von
`codepaths.roots`; dasselbe Ventil wie
[DC-FA-ID-001.a](#dc-fa-id-001a--kennungs-prüfung), komplementär zum
zeilenweisen `d-check:ignore` (Schritt 1). Ohne gesetztes `exempt-paths`
byte-identisch.

**Referenz-Ventil (`ignore-refs`):** `codepaths` honoriert das **geteilte
Referenz-Ventil** [DC-FA-REF-001.a](#dc-fa-ref-001a--geteiltes-referenz-ventil-ignore-refs):
ein in Schritt 5 aufgelöster Ziel-Pfad, den ein `ignore-refs`-Eintrag ignoriert
(Quell-Skopus `in` ∧ `refs` ∧ ¬`keep`), wird **nicht** existenz-, escape-, anker- oder
ortsfestigkeits-geprüft (kein `target-missing`, `codepath-missing`,
`repo-escape`, `anchor-missing` oder `link-position-dependent`) —
**referenz-weit**, unabhängig von Datei und Zeile (anders als das datei-weite
`exempt-paths` und das zeilenweise `d-check:ignore`). Es unterdrückt nur die Prüfung
*dieses* Pfads, keine anderen Befunde. Die modul-lokale Liste `codepaths.ignore-refs`
bleibt als **Alias** gültig (wie ein Eintrag ohne `in`/`keep`, skopiert auf
`codepaths`) — byte-identisch zur bisherigen Fassung. Ohne jeden Eintrag
byte-identisch.

**Schritte:**

1. Zeilen mit dem Marker `d-check:ignore` werden übersprungen. Erkannt wird er
   auf dem **gestrippten** Text (fence-bewusst und inline-code-frei,
   §Achsen-Präzedenz): in Backticks ist er eine **Erwähnung**. Der
   Marker steht nach `<!--`, ohne dass ein `>` dazwischen liegt (Begründung
   in der Klammer empfohlen): die Form folgt der Kommentar-Lexik der Eingabe,
   und für dieses Modul ist die Eingabe Markdown-Prosa. **Zwei Grenzen:**
   geprüft wird **zeilenweise** — ein Marker, dessen Kommentar auf einer
   früheren Zeile öffnet, gilt **nicht** (Falsch-Rot, die laute Richtung); und
   gefordert ist nur der **Öffner**, nicht der Abschluss — ein nie geschlossener
   Kommentar wirkt. Ein `>` vor dem Marker im Kommentar lässt ihn **nicht**
   gelten. Der Marker wirkt ausschließlich auf
   dieses Modul. ATX-Heading-Zeilen werden ebenso
   übersprungen: Titel sind keine Prosa-Referenzen (gleiche Ausnahme
   wie [DC-FA-ID-001.a](#dc-fa-id-001a--kennungs-prüfung); ein Marker
   im Heading würde zudem dessen Anker-Slug verändern).
2. Pro Zeile alle Inline-Code-Spans extrahieren (CommonMark,
   Multi-Backtick-fähig — dieselbe Span-Erkennung wie das
   positionserhaltende Stripping der übrigen Module). Spans, die der
   Linktext eines Markdown-Links sind (`` [`…`](ziel) ``), sind
   ausgenommen — deren Ziel prüft das Modul `links`, der Text ist
   Beschriftung.
3. Span-Wert normalisieren (iterativ bis stabil): Whitespace trimmen,
   umschließende einfache/doppelte Anführungszeichen und schließende Satzzeichen
   (`.,;:`) entfernen. **Zeilen-Suffix:** ohne `check-lines` wird — wie bisher — nur
   ein einzelnes `:<zahl>` abgetrennt; ein Bereich `:<von>-<bis>` bleibt dabei
   **unberührt** (byte-identisch zum heutigen Verhalten). Bei aktivem `check-lines`
   werden `:<von>` **und** `:<von>-<bis>` als Zeilen-Referenz erkannt, vom Pfad
   abgetrennt und der Bereich (`<von>`, `<bis>`; ohne `-` ist `<bis> = <von>`) für
   Schritt 6 **gemerkt**.
4. Konservative Pfad-Erkennung — **kein** Pfad ist ein Wert, der leer
   ist, Whitespace oder Platzhalter-/Glob-Zeichen (`{}<>|*?=`)
   enthält, Ellipsen/Pfeile (`…`, `->`, `→`) enthält, mit `//` oder
   `#` beginnt oder ein externes Schema trägt. **Pfad** ist, was mit
   `./` oder `../` beginnt (Datei-relativ) oder mit einem der
   konfigurierten Präfixe aus `codepaths.roots` (Wurzel-relativ;
   Vergleich gegen `präfix/`).
5. Auflösung wie im Modul `links` (inkl. RFC-3986-Dekodierung):
   Fragment abtrennen; ignoriert das geteilte Referenz-Ventil (`ignore-refs`
   inkl. Alias `codepaths.ignore-refs`) den aufgelösten Pfad, wird er übersprungen
   (kein Befund, s. o. Referenz-Ventil); sonst: Escape → `repo-escape`; fehlendes
   Ziel → `codepath-missing`. Trägt der Wert ein Fragment und ist das Ziel
   eine Markdown-Datei, wird der Anker gegen die gültige Anker-Menge
   der Zieldatei geprüft (Heading-Slugs und Inline-HTML-Anker; Verfahren
   und Cache wie
   [DC-FA-ANCH-001.a](#dc-fa-anch-001a--github-slug-algorithmus) /
   [DC-FA-ANCH-001.b](#dc-fa-anch-001b--inline-html-anker);
   Treffer fehlt → `anchor-missing`). Nicht lesbare Ziele: das Modul
   schweigt zum Anker (Existenz wurde bereits geprüft).
6. **Zeilen-Check (nur bei `check-lines`):** trägt der Wert einen in
   Schritt 3 gemerkten Zeilen-Bereich und existiert das aufgelöste,
   nicht-ignorierte Ziel (Schritt 5 lieferte keinen `codepath-missing`),
   wird der Bereich geprüft: `von < 1` oder `von > bis` ⇒ `citation-inverted-range`
   (die Zeilennummern sind 1-basiert); sonst
   hat die Zieldatei weniger als `bis` Zeilen ⇒ `citation-out-of-range`. Ohne
   `check-lines` entfällt der Schritt (byte-identisch); ein fehlendes Ziel
   bleibt `codepath-missing` (der Zeilen-Check setzt Existenz voraus, nicht
   umgekehrt). Der Wert ohne Zeilen-Bereich ist unverändert.

### DC-FA-CITE-001.a — Verbatim-Zitat-Verifikation (`citations`)

Das Modul `citations` prüft **nur** per Direktive ausgezeichnete Zitate — kein
Prosa- oder Voll-Scan. Die Frage **„ist diese Zeile eine Direktive"** bekommt die
geteilte Prosa-Antwort wie jedes andere prosa-lesende Modul: fence-bewusst **und**
inline-code-gestrippt
([DC-FA-LINK-001.a](#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion)
Schritt 2). Der **Zitattext** dagegen wird **roh** gelesen — dort sind die Bytes
der Gegenstand des Vergleichs, nicht ihre Prosa-Rolle.

**Die Ziel-Seite liegt außerhalb dieser Zusagen** (§3.8): Schritt 3 liest die
Quell-Spanne **roh und typunabhängig** — kein Fence-Bewusstsein, kein Strippen —,
und die Zieldatei muss weder Markdown sein noch in der Scan-Menge liegen.
`scan.ignore` und `citations.scope` skopieren die **prüfende** Datei, nicht das
Ziel; eine ausgeschlossene Datei kann also weiterhin **zitiert** werden.

**Schritte:**

1. Zeilen mit dem Marker `<!-- d-check:cite <pfad>:<von>-<bis> -->` finden
   (HTML-Kommentar; `<pfad>` Datei-/Wurzel-relativ wie in
   [DC-FA-CODE-001.a](#dc-fa-code-001a--pfade-in-inline-code), `<von>`/`<bis>`
   **1-basierte** Zeilennummern, `<bis>` optional = `<von>`). Fehlt die Direktive,
   prüft das Modul nichts. **Suche und Parse laufen auf demselben gestrippten
   Text:** eine in Inline-Code geschriebene Direktiv-Syntax ist eine
   **Erwähnung**, keine Direktive — und trägt eine Zeile beides, gilt die freie.
   Der `<pfad>` beginnt mit einem **Nicht-Whitespace**-Zeichen; steht er in
   Backticks, macht das Strippen ihn zum fehlenden Pfad. Ein **malformter** Span
   (nicht-numerisch, fehlend) ⇒ **fail-closed** (Exit 2).

   **Drei Grenzen des Strippens, benannt.** (a) Es wirkt **absatzweit**: eine
   freie, unverklammerte Direktive wird verschluckt, wenn eine Code-Spanne
   desselben Absatzes sie umschließt. (b) Es kann eine Direktive auch
   **erzeugen** — eine Code-Spanne zwischen Kommentar-Öffner und Marker
   verschwindet. (c) Die **Ventil**-Direktive `d-check:ignore` wird davon
   **nicht** berührt: sie wird weiterhin auf der rohen Zeile erkannt
   ([DC-FA-CODE-001.a](#dc-fa-code-001a--pfade-in-inline-code)) und wirkt auch
   aus einer Backtick-Spanne heraus.

2. Der **Zitattext** ist das der Direktive folgende Zitat. **Leerzeilen trennen
   nicht** — gesucht wird der nächste nicht-leere Kandidat, auch über mehrere
   Leerzeilen hinweg. **Ein Fenced-Block dagegen trennt in beiden Zweigen**: er
   ist eine Absatzgrenze
   ([DC-FA-LINK-001.a](#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion)
   Schritt 2), und liegt einer zwischen Direktive und Kandidat, folgt der
   Direktive **kein** Zitat — der fail-closed-Fall unten greift. Ist die **nächste nicht-leere Zeile** ein
   `>`-Blockquote, gilt dieser Block (zusammenhängende `>`-Zeilen, jeweils nach
   Abtrennen von `> ` bzw. `>` ohne Leerzeichen; eine Leer-, eine Nicht-`>`-Zeile
   **oder ein Fenced-Block** beendet ihn). Andernfalls der **nächste
   inline-Zitat-Span im selben Absatz** nach der Direktive — er darf Prosa vor
   sich haben und über mehrere Zeilen laufen, begrenzt durch ein
   Anführungs-Paar: `„` öffnet + `"` schließt, oder das erste `"` öffnet + das
   nächste `"` schließt. Findet sich weder ein `>`-Block (als nächste nicht-leere
   Zeile) noch ein schließendes Anführungspaar im Absatz ⇒ **fail-closed**
   (Exit 2) — die Direktive ist unbrauchbar (Autoren-Fehler, kein Schweigen).
3. Auflösung von `<pfad>` wie im Modul `links`; verlässt das Ziel die Wurzel ⇒ Befund
   `repo-escape` (Exit 1, dieselbe Sicherheits-Prüfung wie `codepaths`/`links`).
   Danach die **Zitat-Fäule** (Befund, **nicht** fail-closed — kohärent zum
   Zeilen-Check aus [DC-FA-CODE-001.a](#dc-fa-code-001a--pfade-in-inline-code)
   Schritt 6): `von < 1` oder `von > bis` ⇒ `citation-inverted-range` (die Zeilennummern
   sind 1-basiert); sonst fehlt die Zieldatei oder
   hat sie weniger als `bis` Zeilen ⇒ `citation-out-of-range` (kein Vergleich, da die
   Spanne nicht existiert).
4. **Normalisierung.** Quell-Spanne (Zeilen `von`–`bis` verbunden) und Zitattext
   werden je **whitespace-normalisiert**: jeder Lauf aus Leerzeichen/Tab/Zeilenumbruch
   wird zu **einem** Leerzeichen, führend/schließend getrimmt. Sonst **keine**
   Normalisierung (Markdown-Auszeichnung, Satzzeichen, Groß-/Kleinschreibung bleiben).
   **Mindestlänge:** ist der normalisierte Zitattext kürzer als **16 Zeichen**, wird
   er **nicht** geprüft (kein Befund) — ein sehr kurzer Teilstring träfe zufällig
   (schwache Diskriminierung); dokumentierter Trade-off, keine Falsch-Rot-Gefahr.
5. **Teilstring-Vergleich.** Ist der normalisierte Zitattext ein **zusammenhängender
   Teilstring** der normalisierten Quell-Spanne ⇒ kein Befund; sonst `citation-mismatch`
   (Datei = prüfende Datei, Zeile = Direktiven-Zeile, `target` = `<pfad>:<von>-<bis>`).
   So bleibt der Vergleich **zeichengenau auf dem Inhalt**, tolerant nur gegenüber
   Umbruch/Whitespace — ein inline, re-wrapped, mitten in der Zeile beginnendes/endendes
   Zitat besteht; jede echte Wort-Abweichung bricht den Teilstring.

Hermetisch (nur Datei-Lesen über den Filesystem-Port, kein git/Netz —
[`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit));
strikt opt-in, ohne aktives `citations`-Modul byte-identisch
([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)).

### DC-FA-SPAN-001.a — Span-Artefakt-Erkennung

1. **`span-unclosed`:** absatzweise, mit derselben Absatz-Semantik
   wie die Vorverarbeitung
   ([§DC-FA-LINK-001.a](#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion)
   Schritt 2: Grenzen sind Leerzeile und Fence). Im Absatz werden
   Backtick-Folgen von links nach rechts gepaart (die öffnende Folge
   bestimmt die gleich lange schließende; eine ungeschlossene Folge
   ist literal, die Suche läuft dahinter weiter). Für jede
   ungeschlossene Folge, auf die **unmittelbar ein
   Nicht-Whitespace-Zeichen** folgt (kein Leerzeichen/Tab, kein
   Zeilenumbruch, kein Absatz-Ende), entsteht ein Befund an der
   Zeile der Folge; das gemeldete Ziel ist die Backtick-Folge samt
   der unmittelbar folgenden Nicht-Whitespace-Zeichen, gekappt auf
   30 Zeichen. Ungeschlossene Folgen mit Whitespace dahinter sind
   beabsichtigt literal — kein Befund (konservative Erkennung,
   [`DC-FA-SPAN-001`](lastenheft.md#dc-fa-span-001--markdown-span-artefakte-modul-spans-opt-in)).
2. **`span-nested-link`:** auf den vorverarbeiteten Zeilen (Fences
   entfernt, Code-Spans geleert) wird jedes Vorkommen des Musters
   „Linktext-Schließung mit Ziel, unmittelbar gefolgt von einer
   weiteren Linktext-Schließung mit Ziel-Öffnung" gemeldet —
   lexikalisch: `](` … `)` direkt gefolgt von `](`. Benachbarte
   eigenständige Links sind kein Treffer (zwischen ihnen steht die
   öffnende Linktext-Klammer), und **Bildreferenzen als Linktext**
   (`[![…](…)](…)` — das Badge-Muster) sind legales Markdown und
   ebenfalls kein Treffer (Kalibrierungs-Befund: vendorte
   Paket-READMEs mit Shields-Badges). Das gemeldete Ziel ist der
   Treffer, gekappt auf 40 Zeichen.

3. **`fence-unclosed`:** dateiweit, **nicht** absatzweise. Jede Zeile
   wird — mit derselben Trimmung wie die Vorverarbeitung (Space und Tab,
   **nicht** unicode-weit) — durch **beide** Schluss-Lesarten geführt,
   die das Produkt kennt:
   - **naiv:** jede Fence-Zeile (`FenceToggle`) kippt den Zustand. Das
     ist die Lesart der Vorverarbeitung
     ([§DC-FA-LINK-001.a](#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion)
     Schritt 1) und damit aller Module, die auf ihr aufsetzen.
   - **streng:** geschlossen wird nur zeichen- und längenabgeglichen
     (gleiches Fence-Zeichen, mindestens gleiche Länge, dahinter nur
     Whitespace); jede andere Fence-Zeile innerhalb eines offenen Blocks
     ist Inhalt. Das ist die Lesart des Tabellen-Lesers aus
     [§DC-FA-REQ-001.a](#dc-fa-req-001a--anforderungsquellen-headings-und-tabellen).

   Steht **mindestens eine** der beiden am Dateiende noch innerhalb eines
   Blocks, entsteht **ein** Befund — denn genau dann überspringt mindestens
   ein Modul den Rest der Datei. Ist die strenge Lesart offen, steht der
   Befund an **ihrer** Öffnungszeile, sonst an der zuletzt öffnend
   gewerteten. Beides ist eine **Fundstelle**: welche Öffnung fehlt, ist
   grundsätzlich nicht entscheidbar — gleich lange Öffner sind
   ununterscheidbar, und auch die strenge Lesart zeigt daneben, wenn eine
   längere Fence-Zeile eine kürzere Öffnung geschlossen hat und erst eine
   spätere Öffnung offen bleibt. Das gemeldete Ziel ist diese Zeile, links
   wie rechts getrimmt (Space, Tab und das CR einer CRLF-Zeile) und auf
   30 **Runen** gekappt.

   **Bewusst nicht gelöst:** die Paarung selbst. Welche der beiden
   Lesarten die richtige ist, bleibt offen — die Vorverarbeitung nach
   [§DC-FA-LINK-001.a](#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion)
   Schritt 1 ändert sich **nicht**. Gemeldet wird der **Zustand**: dass
   eine Lesart offen endet, unabhängig davon, welche recht hat.
   Genau **ein** Befund je Datei.

Die drei Prüfungen kennen keinen Opt-out-Marker; das Modul akzeptiert
den generischen Schlüssel `spans.scope`
([§DC-FA-CONF-002.a](#dc-fa-conf-002a--effektiver-scan-scope-pro-modul)),
weitere Konfiguration existiert nicht.

### DC-FA-HOST-001.a — Host-Pfad-Erkennung

1. **Geltungsbereich:** rohe Prosa-Zeilen außerhalb von
   Fenced-Code-Blöcken, **einschließlich Inline-Code** (dort leben
   die Leaks typischerweise — bewusste Abweichung von den
   Strip-Konsumenten; Beispiel-Inhalte gehören in Fences,
   [`DC-FA-HOST-001`](lastenheft.md#dc-fa-host-001--host-lokale-absolute-pfade-modul-hostpaths-opt-in)).
2. **Muster** (jeweils mit Wortgrenzen-Vorbedingung — dem Treffer
   darf kein Buchstabe, keine Ziffer und keines der Zeichen
   Unterstrich, Punkt, Doppelpunkt, Schrägstrich oder Bindestrich
   unmittelbar vorausgehen; URL-Pfade hinter Schemata sind damit
   ausgenommen):
   - **Unix:** Schrägstrich + Präfix-Verzeichnisname + Schrägstrich
     + Restpfad (Zeichen bis Whitespace bzw. `<`, `>`, `)`, `]`,
     Anführungszeichen oder Backtick — Inline-Code-Delimiter gehören
     nicht zum Pfad). Die Präfixliste ist konfigurierbar
     (`hostpaths.prefixes`, **ersetzt** den Default); Default-Namen:
     Development, home, Users, Volumes, mnt, media (tmp bewusst
     nicht — Lastenheft 0.7.2). Ein Unix-Treffer, dessen Pfad
     **innerhalb** eines Home-relativen Treffers derselben Zeile beginnt,
     entfällt — der Pfad wird genau einmal und in voller Form gemeldet;
     jeder andere Unix-Treffer bleibt, auch hinter einer Tilde
     (Strikethrough, am Wort klebend).
   - **Home-relativ:** Tilde + Schrägstrich + erstes Zeichen, das
     weder Punkt noch Schrägstrich noch ein Restpfad-Endzeichen ist,
     + Restpfad (Endzeichen wie Unix). Ein Punkt-Segment
     (Werkzeug-Konvention), die nackte Tilde mit Schrägstrich und die
     Tilde mit Benutzername treffen damit nicht. Vorbedingung wie Unix,
     zusätzlich keine Tilde davor — eine Strikethrough-Tilde ist kein
     Home-Verweis.
   - **Variablen-Home** (nur mit `hostpaths.variables`): `$NAME` oder
     `${NAME}` mit einem Namen aus der Liste, optional ein schließendes
     Anführungszeichen, Schrägstrich + erstes Zeichen, das weder Punkt noch
     Schrägstrich noch ein Restpfad-Endzeichen ist, + Restpfad (Endzeichen wie
     Unix). Dieselbe Punkt-Segment-Regel wie bei der Tilde; ein Name, der länger
     ist als der gelistete (`$HOMEDIR/…`), eine Ausdrucks-Form (`${HOME:-/tmp}/…`),
     ein Zeichen zwischen `}` und `/` und die nackte Variable treffen nicht.
     Vorbedingung wie Home-relativ, zusätzlich weder `$` noch Backslash davor
     (kein `$$HOME`, keine maskierte Variable). Gemeldet wird der Pfad mit der
     Variablen, wie geschrieben, ohne das schließende Anführungszeichen. Ein
     Treffer, der innerhalb eines anderen beginnt, entfällt — der früher beginnende
     gewinnt (Variable in Tilde, Tilde in Variable, Variable und Unix in
     beiden Richtungen); ein Fund hinter einer gelisteten Variablen meldet damit
     unter dem Variablen-Pfad, nicht unter dem Unix-Teil (ein Bestands-Glob auf
     den Unix-Teil trifft dann nicht mehr).
   - **Windows-Laufwerk:** Buchstabe + Doppelpunkt + Backslash +
     Restpfad (Vorbedingung hier: kein Wortzeichen davor).
   - **UNC:** doppelter Backslash + Servername + Backslash +
     Restpfad (Vorbedingung wie Windows-Laufwerk; der Servername
     beginnt mit einem alphanumerischen Zeichen — Regex-Beispiele
     wie escapte Punkt-Folgen matchen damit nicht).
3. **Normalisierung:** schließende Satzzeichen (`.`, `,`, `;`, `:`)
   werden vom gemeldeten Pfad abgetrennt (wie
   `codepaths`-Normalisierung).
4. **Ziel-Ventil:** trifft ein `hostpaths.exempt-targets`-Glob
   (`matchGlob`, segmentweise wie `scan.ignore`) den normalisierten
   Pfad eines Unix-, Home-relativen oder Variablen-Funds, entfällt der Befund. Ein
   Glob, das weder mit `/` noch mit `~` noch mit einer in `hostpaths.variables`
   genannten Variablen (`$NAME/`, `${NAME}/`) beginnt, träfe keinen gemeldeten
   Pfad und ist ein Konfigurationsfehler (Exit 2).
   Windows- und UNC-Funde prüft das Ventil nicht — der Backslash ist im
   Glob das Escape-Zeichen, eine eigene Lexik wäre nötig. Ohne den
   Schlüssel ist der Befundsatz byte-identisch
   ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)).
5. **Befund:** `hostpath-forbidden` mit Datei, Zeile und dem
   normalisierten Pfad; kein Zeilen-Marker, das Modul akzeptiert den
   generischen Schlüssel `hostpaths.scope`
   ([§DC-FA-CONF-002.a](#dc-fa-conf-002a--effektiver-scan-scope-pro-modul)).

**Bekannte Grenze:** ein Repo-Wurzel-relatives Linkziel, dessen
erstes Segment zufällig ein Präfix-Name ist (etwa ein Verzeichnis
`home/` im Repo), wird gemeldet — Ausweg ist die konfigurierbare
Präfixliste oder das Ziel-Ventil; konservativer Default vor
Vollständigkeit. Ebenso: ein Home-relativer Pfad, dessen erstes Segment
nur zufällig kein Punkt-Segment ist, aber eine host-unabhängige
Konvention meint, wird gemeldet — Ausweg ist das Ziel-Ventil. Und:
Markdown-Hervorhebung am Pfadrand (Strikethrough, Stern) gehört zum
gemeldeten Pfad, weil die Endzeichen sie nicht abtrennen; ein exaktes
Ventil-Glob trifft einen solchen Pfad nicht, ein Glob mit `**` am Ende
schon. Ein Unterstrich direkt vor der Tilde sperrt die Erkennung (Wortzeichen).

### DC-FA-CONF-002.a — Effektiver Scan-Scope pro Modul

1. **Auflösung:** Für jedes aktive Modul gilt der globale Scan-Scope
   (`scan.roots`/`scan.ignore`), außer das Modul deklariert
   `<modul>.scope` — dann **ersetzt** dieser den globalen Scope für
   genau dieses Modul (eigener Discover-Lauf; ein Modul-Scope kann
   Dateien umfassen, die der globale Scan nicht enthält). Innerhalb
   von `scope` ist `roots` Pflicht (fehlend = Konfigurationsfehler,
   Exit 2 — keine stille Vererbung), `ignore` ist optional. Es gelten
   unverändert die Scan-Regeln aus
   [`DC-FA-SCAN-001`](lastenheft.md#dc-fa-scan-001--datei-auswahl-und-ignorier-regeln):
   deklarierte Wurzeln müssen existieren und innerhalb der Repo-Wurzel
   liegen (Exit 2), `"."` steht für die gesamte Repo-Wurzel,
   Ignorier-Muster prunen den Verzeichnis-Abstieg, die `SKIP_DIRS`
   gelten immer, eine explizit leere `roots`-Liste prüft nichts.
2. **Lauf:** Geprüft wird die **Vereinigungsmenge** aller effektiven
   Modul-Scopes in deterministischer Reihenfolge (Pfade bytewise
   sortiert); jede Datei wird genau einmal gelesen und vorverarbeitet,
   jedes Modul prüft nur Dateien seines effektiven Scopes. Die
   Zusammenfassung („N Datei(en) geprüft") und das `files`-Feld der
   JSON-Ausgabe zählen die Vereinigungsmenge. Die Befund-Sortierung
   bleibt global ([DC-QA-02.a](#dc-qa-02a--determinismus-und-sortierung)).
3. **Abwärtskompatibilität:** Ohne `scope`-Schlüssel ist das Verhalten
   byte-identisch zum Lauf vor dieser Anforderung (ein globaler
   Discover-Lauf, alle aktiven Module auf allen Dateien).

### DC-QA-01.a — Benchmark

**Fixture** (deterministisch generiert): 1.000 Markdown-Dateien unter
`docs/`, je ein H1- und zehn H2-Headings; pro Abschnitt ein
Datei-Querverweis auf die zyklisch nächste Datei und ein Anker-Link
auf deren gleichnamigen Abschnitt, plus Fülltext; Gesamtgröße ≤ 20 MB.
**Messprotokoll:** Default-Module (`links`, `anchors`) ohne
Konfigurationsdatei, Runtime-Container mit read-only-Mount, ohne
Netz und auf **2 vCPU begrenzt** (`--cpus 2` — die
Hardware-Normierung aus
[`DC-QA-01`](lastenheft.md#dc-qa-01--performance)), N ≥ 3 Läufe
(ungerade); der **Median** zählt (inklusive Container-Start).
**Pass-Kriterium:** Median < 5 s
([`DC-QA-01`](lastenheft.md#dc-qa-01--performance)).

### DC-QA-02.a — Determinismus und Sortierung

Befunde werden nach vollständiger Sammlung stabil sortiert:
(1) Datei-Pfad bytewise aufsteigend, (2) Zeile aufsteigend,
(3) Regelmodul-Name, (4) Ziel, (5) Grund-Code. Interne Parallelität
ist erlaubt, darf aber die Ausgabe nicht beeinflussen. Das Modul
`external` ist von der Byte-Identitäts-Garantie ausgenommen, soweit
Server-Antworten variieren (Netz-Nichtdeterminismus); Sortierung gilt
auch dort.

### DC-FA-DIAG-001.a — Kennungs-Konsistenz in Diagramm-Fences (`diagrams`)

Das Modul `diagrams`
([`DC-FA-DIAG-001`](lastenheft.md#dc-fa-diag-001--kennungs-konsistenz-in-diagramm-fences-modul-diagrams-opt-in))
ist opt-in und arbeitet **gegenläufig** zur Vorverarbeitung
([§DC-FA-LINK-001.a](#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion)),
die Fences für alle übrigen Module entfernt:

1. **Fence-Öffnung.** Ein eigener Fence-Automat sammelt die Roh-Zeilen
   (1-basiert) innerhalb von Fenced-Blöcken, deren Info-String (erstes Token der
   Öffner-Zeile nach den Fence-Zeichen, kleingeschrieben) in `diagrams.fences`
   steht (Default `mermaid`). Alle übrigen Fences und der Prosa-Text bleiben außen
   vor; die gemeinsame Vorverarbeitung der anderen Module bleibt unverändert
   (keine `spans`-Interaktion).
2. **Token-Extraktion.** Je Muster (`diagrams.patterns`, Gestalt wie
   `ids.patterns`; Deklarationsreihenfolge = Präzedenz, überlappende Vorkommen
   gehören dem früheren Muster) werden die Kennungs-Token der Fence-Zeile per
   Regex gefunden. **Kein** Mermaid-/Grammatik-Parsing.
3. **Existenz-Auflösung.** Eine Kennung gilt als **definiert**, wenn sie in der
   `defined-in`-Datei des Musters als Token derselben Regex **außerhalb von
   Fences** vorkommt (die Quelle wird dafür mit entfernten Fences gelesen —
   Heading wie Tabelle/Fließtext zählen, bewusst nicht heading-zentriert wie
   `ids`). Token ohne Definition ⇒ Grund-Code `diagram-id-undefined` (Datei, Zeile
   im Fence, Kennung). Die Token-Menge je (`defined-in`, Regex) wird gecacht
   (einmaliges Lesen).
4. **Validierung beim Lauf-Start.** Jede `defined-in`-Quelle muss existieren,
   innerhalb der Repo-Wurzel liegen und eine **Datei** sein (sonst Exit 2 ohne
   Prüfung). Das Verzeichnis ist hier — anders als bei einem `ids`-Target —
   **kein** zulässiger Wert: das Modul liest die Quelle, ein Verzeichnis
   lieferte die leere Definitionsmenge und damit jede Kennung als undefiniert.
   Die Gültigkeit der `exempt-paths`-Globs prüft dagegen der **Config-Rand**
   (Decode-Zeit, segmentweise wie die Laufzeit matcht; leerer Eintrag ⇒ Exit
   2). **Link-Policy gilt nicht** (in Fences kein Markdown-Link
   möglich). Ohne `diagrams`-Block ist der Befundsatz byte-identisch
   ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)).
5. **Ventile.** Wie `ids`/`codepaths`/`versions`: die Glob-Liste `diagrams.exempt-paths`
   (datei-weit, Syntax wie `scan.ignore`) und der Zeilen-Marker
   `d-check:ignore`. Zwei Eigenheiten folgen aus dem Fence und sind
   **festgelegt, nicht abgeleitet**:
   - Der Marker ist ein **Token**, kein HTML-Kommentar. Das Modul sucht die
     Zeichenfolge auf der Roh-Zeile; in einem `mermaid`-Fence versteckt ihn
     die Diagramm-Sprache (`%% d-check:ignore`), nicht Markdown. Eine
     Kommentar-Lexik je Fence-Sprache wäre ein Grammatik-Parser und
     widerspräche Schritt 2.
   - Er wirkt an **zwei Orten**: auf einer Diagramm-Zeile für **diese** Zeile,
     auf der **Öffnungszeile** des Fence für den **ganzen** Block. Ohne den
     zweiten Ort wäre die intuitive Platzierung still wirkungslos. Die
     Öffnungszeile selbst wird nie auf Kennungen geprüft (Schritt 1); der
     Marker dort ist ausschließlich Ventil. Die **schließende** Fence-Zeile
     ist **kein** Ventil-Ort — dort bleibt der Marker folgenlos.
   - Beide Ventile wirken **scan-seitig**. Die Definitionsmenge aus Schritt 3
     kennt sie nicht: eine im `defined-in` als illustrativ markierte Kennung
     definiert weiter. Die Ventile unterdrücken Befunde, sie ändern nicht die
     Wahrheit über die Definitionsmenge.

### DC-FA-VER-001.a — Versions-Pin-Konsistenz (`versions`)

Das Modul `versions`
([`DC-FA-VER-001`](lastenheft.md#dc-fa-ver-001--versions-pin-konsistenz-modul-versions-opt-in))
ist opt-in und arbeitet — wie `diagrams` — **gegenläufig** zur Vorverarbeitung
([§DC-FA-LINK-001.a](#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion)),
die Fences für alle übrigen Module entfernt.

Die Konfiguration beschreibt **eine Liste von Paaren** aus Pin-Muster,
Versions-Quelle und Ausnahmen (`versions.patterns`). Die Kurzform — die drei
Schlüssel direkt unter `versions` — **ist** die einelementige Liste und wird am
Config-Rand in sie übersetzt; der Kern kennt nur die Liste, es gibt genau einen
Auswertungspfad. Sind **beide** Schreibweisen gesetzt ⇒ **Exit 2** ohne Prüfung
(die Zusammenführung wäre nicht ablesbar, nicht unmöglich — und eine
Voreinstellung, die man raten muss, ist keine). Gesetzt heißt **anwesend**,
nicht „mit Wert": `pin-pattern: ""`, `exempt-paths: []` und `patterns: []`
zählen als gesetzt. **Grenze:** ein Schlüssel ohne Wert (`patterns:` ohne
Liste) ist im YAML von einem fehlenden Schlüssel nicht unterscheidbar und
zählt als fehlend. Ist die Liste **leer**, trägt
ein Paar kein `pin-pattern` oder löst die Quelle eines Paares nicht auf ⇒
ebenfalls **Exit 2**; ein unvollständiges Paar schaltet nicht still die
übrigen scharf. Die Schritte 1 bis 4 gelten **je Paar**:

1. **Aktuelle Version auflösen (`current-from`).** Default `version.md#aktuell`:
   Datei links vom `#`, Anker rechts. Der adressierte Span ist die
   Heading-Section des Ankers (Heading bis zur nächsten gleich-/höherrangigen
   Überschrift; bei einem HTML-Anker ab dessen Zeile) bzw. die ganze Datei ohne
   Anker. **Welcher Anker das ist, entscheidet die Anker-Antwort aus
   [DC-FA-ANCH-001.a](#dc-fa-anch-001a--github-slug-algorithmus) und
   [DC-FA-ANCH-001.b](#dc-fa-anch-001b--inline-html-anker) — vollständig:**
   Heading-Slug **einschließlich Duplikat-Suffix** (`-1`, `-2`, …), das Fragment
   **prozent-dekodiert**, Inline-HTML-Anker nur außerhalb von Fenced- und
   Inline-Code, und der Vergleich **wörtlich** (case-sensitiv). Ein Anker in
   einem Code-Beispiel löst nicht auf; sonst gäbe derselbe Lauf zwei Antworten
   auf dieselbe Frage. Der adressierte **Span** bleibt davon unberührt und wird
   roh gelesen (Schritt 2). Aus dem Span wird das **erste** Vorkommen eines Versions-Teilmusters
   `v?\d+\.\d+\.\d+` als *erwartete* Version extrahiert. Existiert die Datei
   nicht, löst der Anker nicht auf, oder trägt der Span keine erkennbare Version
   ⇒ **Exit 2** ohne Prüfung (fail-closed, analog zur Target-Validierung von
   `ids`/`diagrams`), keine stille Grün-Meldung.
2. **Fence-Öffnung + Pin-Scan.** Ein eigener Fence-Automat liefert **alle**
   Roh-Zeilen (1-basiert) — Prosa **und** Fenced-Code (Versions-Pins leben in
   Kommando-Beispielen); die gemeinsame Vorverarbeitung der anderen Module bleibt
   unverändert (keine `spans`-Interaktion). Je Zeile werden die Vorkommen des
   `pin-pattern` **des jeweiligen Paares** per Regex gesucht (Beispiel
   `ghcr\.io/[^\s:]+:(v?\d+\.\d+\.\d+)`); die Version steht in Capture-Gruppe 1,
   fehlt eine Gruppe, zählt der ganze Treffer.
3. **Vergleich.** Weicht die im Pin gefundene Version von der erwarteten ab ⇒
   Grund-Code `version-stale` (Datei, Zeile, `target` = gefundener Pin-Wert;
   `message` nennt erwartet vs. gefunden). Gleichheit ⇒ kein Befund.
   **Eine Befund-Adresse, alle Erwartungen:** je Zeile entsteht höchstens ein
   Befund pro gefundenem Pin-Wert. Die Befund-Adresse
   ([`SPEC-001`](#spec-001--befund) ohne `message`) unterscheidet zwei Befunde
   an derselben Stelle nicht, und die geteilte Nachrunde
   ([§DC-QA-02.a](#dc-qa-02a--determinismus-und-sortierung)) verwürfe den zweiten
   samt seiner Erwartung. Treffen mehrere Paare denselben Wert, nennt die
   `message` deshalb **jede** Erwartung mit ihrer Quelle, in
   **Deklarationsreihenfolge** der Paare; dasselbe Paar trägt höchstens eine
   bei, auch bei mehreren Treffern auf der Zeile. Die **Ausgabe**-Reihenfolge
   ist die der geteilten Sortierung, nicht die Deklarationsreihenfolge.
   **Wortlaut:** bei genau einem Paar nennt jede Meldung — Befund wie
   fail-closed-Abbruch — den Kurzform-Schlüssel `versions.current-from` wie
   bisher; ab zwei Paaren `versions.patterns[i].current-from`. So bleibt der
   Befundsatz bestehender Konfigurationen byte-identisch
   ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)).
4. **Ventile.** Wie `ids`/`codepaths`: die Glob-Liste `exempt-paths`
   (datei-weit — historische Pins in Planning-`done/`-Slices, `CHANGELOG.md`,
   Lastenheft-Historie) und der Zeilen-Marker `d-check:ignore` nehmen Vorkommen
   aus (nackt wie in Code, in Fence wie außerhalb). Die `current-from`-Datei ist
   von der Pin-Prüfung **selbst ausgenommen** (ihr Verlauf listet bewusst alle
   Versionen). **Beide Datei-Ventile sind paar-lokal:** `exempt-paths` gilt für
   das Paar, das sie deklariert, und die Selbst-Ausnahme nur für die Reihe der
   betroffenen Quell-Datei — sonst machte jede neue Quelle zugleich ein neues
   blindes Feld auf. Der **Zeilen**-Marker ist dagegen zeilen-weit und nimmt
   die Zeile allen Paaren aus (er sagt „diese Zeile nicht", nicht „diese Reihe
   nicht").
5. **Read-only/Determinismus.** Ohne `versions`-Block ist der Befundsatz
   byte-identisch ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)); es wird
   nichts geschrieben ([`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
   `version-stale` ist diagnose-only — kein `--repair`-Hunk in dieser Version.

### DC-FA-PIN-001.a — Content-Pin gegen inhaltlichen Drift (`pins`)

Das Modul `pins`
([`DC-FA-PIN-001`](lastenheft.md#dc-fa-pin-001--content-pin-gegen-inhaltlichen-drift-modul-pins-opt-in))
ist opt-in und liest den **Ziel-Span gegenläufig** zur Vorverarbeitung
([§DC-FA-LINK-001.a](#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion)),
die Fences sonst entfernt:

1. **Marker-Erkennung + Bindung.** Je vorverarbeiteter Zeile werden
   **Nicht-Bild-Links** (`ExtractLinkSpans` ohne Bilder — ein Content-Pin
   adressiert Text-Zitate, kein Bild) und `<!-- dpin: sha256:<hex> -->`-Marker
   gesucht. Die „nur Whitespace dazwischen"-Bindung wird auf der **rohen** Zeile
   geprüft (die Vorverarbeitung leert Inline-Code zu Leerzeichen). Ein
   Marker bindet an den Link, dessen schließendes `)` ihm **unmittelbar**
   vorausgeht (nur Whitespace dazwischen, gleiche Zeile); bei mehreren
   Links/Markern je Zeile gilt die nächste-vorausgehende-Bindung. Ein Marker ohne
   unmittelbar vorausgehenden Link ist **inert**. Nur gebundene Links werden
   geprüft (opt-in pro Link).
2. **Ziel-Span bestimmen.** Linkziel `datei` bzw. `datei#anker` (relativ zur
   prüfenden Datei, repo-intern). Ohne Anker (oder leerem Anker `datei#`): ganze
   Ziel-Datei. Mit Anker: die
   Heading-Section (Heading mit passendem Slug bis zur nächsten gleich-/
   höherrangigen Überschrift; HTML-Anker ab dessen Zeile). **Welcher Anker das
   ist, entscheidet dieselbe vollständige Anker-Antwort wie bei `versions`**
   (Duplikat-Suffix, Prozent-Dekodierung, nur außerhalb von Fenced-/Inline-Code,
   wörtlicher Vergleich —
   [DC-FA-ANCH-001.b](#dc-fa-anch-001b--inline-html-anker)); der **gehashte
   Span** bleibt der rohe, einschließlich Fenced-Code — das ist die gescopte
   Ausnahme dieses Moduls und keine Lexik-Abweichung. Lässt sich Datei/Anker
   nicht auflösen oder liegt das Ziel außerhalb der **Repo-Wurzel** (repo-escape)
   ⇒ **kein** `pins`-Befund (struktureller Befund bleibt `links`/`anchors`; auch im
   pins-only-Lauf kein Ersatz-Befund, kein Doppelbefund). Ein repo-internes Ziel
   wird **unabhängig vom `pins`-Scope** gehasht (s. Punkt 5).
3. **Normalisierung + Hash.** Der Span wird **roh** gelesen (inkl. Fenced-Code —
   anders als die übrige Vorverarbeitung), dann normalisiert: alle
   Whitespace-Folgen (inkl. Zeilenumbrüche) zu **einem** Leerzeichen kollabiert,
   Rand-Whitespace getrimmt. SHA-256 über das Ergebnis (hex).
4. **Vergleich.** Hash ≠ Pin-Wert ⇒ Grund-Code `link-stale` (Datei, Zeile des
   Links, `target` = Linkziel; `message` nennt erwartet vs. errechnet, gekürzt).
   Gleichheit ⇒ kein Befund. **Diagnose-only**: kein `--repair`-Hunk (Re-Pinnen
   ist menschliche Annahme der Drift).
5. **Scope/Determinismus.** `pins` respektiert den Modul-Scope
   ([§DC-FA-CONF-002.a](#dc-fa-conf-002a--effektiver-scan-scope-pro-modul)) wie
   jedes Modul: **nur die gepinnten Quell-Dateien** folgen dem effektiven Scope.
   Die **Ziel-Datei** wird davon unabhängig zum Hashen gelesen — sie muss nur
   repo-intern und auflösbar sein (der Scope begrenzt nicht, *welche* Ziele
   gehasht werden). Ohne `pins` ist der
   Befundsatz byte-identisch ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus));
   nichts wird geschrieben
   ([`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).

### DC-FA-IMM-001.a — Immutabilitäts-Pin gegen Core-Drift (`immutable`)

Das Modul `immutable`
([`DC-FA-IMM-001`](lastenheft.md#dc-fa-imm-001--immutabilitäts-pin-gegen-core-drift-modul-immutable-opt-in))
ist opt-in und prüft den **Core** einer Datei gegen einen im Dokument
hinterlegten Pin — **ohne git**, rein im gescannten Arbeitsbaum (die
git-historienbasierte `core(BASE)`-vs-`core(HEAD)`-Form bleibt Out-of-Scope, in
begleitender ADR festgehalten):

1. **Marker-Erkennung.** Eine Datei trägt höchstens **einen** wirksamen Pin: den
   **ersten** `<!-- immutable: sha256:<hex> -->` (case-insensitiver Hex). Die
   Erkennung läuft auf der **vorverarbeiteten** Datei
   ([§DC-FA-LINK-001.a](#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion)) —
   ein Marker in Fenced- oder Inline-Code (z. B. ein Syntax-Beispiel in der Doku)
   ist **kein** Pin. Ohne Marker wird die Datei nicht geprüft (opt-in pro Datei);
   weitere Marker nach dem ersten sind inert.
2. **Core bestimmen.** Der Core ist der **rohe** Datei-Inhalt ohne (a) die
   **Marker-Zeile** selbst (sonst Selbstbezug — der Marker trägt den Hash des
   Core) und (b) die Abschnitte, deren getrimmter Heading-Text (ohne
   Markdown-Auszeichnung) ein Eintrag aus `immutable.exclude-sections` ist
   (Heading-Zeile bis zur nächsten gleich-/höherrangigen Überschrift bzw. EOF —
   dieselbe Section-Abgrenzung wie `matrix.exclude-sections`). Der verbleibende
   Inhalt wird **roh** behandelt (inkl. Fenced-Code — eine Änderung an einem
   Code-Beispiel im Core ist eine Core-Änderung, wie bei `pins`).
3. **Normalisierung + Hash.** Wie
   [§DC-FA-PIN-001.a Schritt 3](#dc-fa-pin-001a--content-pin-gegen-inhaltlichen-drift-pins):
   alle Whitespace-Folgen (inkl. Zeilenumbrüche) zu **einem** Leerzeichen
   kollabiert, Rand-Whitespace getrimmt, SHA-256 über das Ergebnis (hex).
4. **Vergleich.** Hash ≠ Pin-Wert ⇒ Grund-Code `core-drift` (Datei, Zeile des
   Markers, `target` = `sha256:<gekürzter-Pin>`; `message` nennt erwartet vs.
   errechnet, gekürzt). Gleichheit ⇒ kein Befund. **Diagnose-only**: kein
   `--repair`-Hunk (Neu-Pinnen ist menschliche Annahme der Änderung).
5. **Scope/Determinismus.** `immutable` respektiert den Modul-Scope
   ([§DC-FA-CONF-002.a](#dc-fa-conf-002a--effektiver-scan-scope-pro-modul)) wie
   jedes Modul; nur Dateien **mit** Marker im effektiven Scope werden geprüft.
   **Kein git**, kein Netz — die Prüfung liest nur die gescannte Datei selbst
   ([`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
   Ohne `immutable` ist der Befundsatz byte-identisch
   ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)).

### DC-FA-VCS-001.a — Git-Diff-Immutabilität über eine Commit-Range (`vcs`)

Das Modul `vcs`
([`DC-FA-VCS-001`](lastenheft.md#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in))
ist opt-in und vergleicht den **Core** einer immutablen Datei über zwei git-Stände
(`core(BASE)` vs. `core(HEAD)`). Es liest dazu das read-only `.git` über einen
**VCS-Port** (reine-Go-git, **ohne** git-Binary, **ohne** Netz) — die Eingabe ist
gegenüber den hermetischen Modulen um git-Historie + Range **erweitert**, bleibt
aber lokal, lesend und deterministisch. Es ist die git-historienbasierte Hälfte
der Immutabilität, deren hermetische Pin-Hälfte
[§DC-FA-IMM-001.a](#dc-fa-imm-001a--immutabilitäts-pin-gegen-core-drift-immutable)
abdeckt:

1. **Range/Modus (vom CLI geliefert).**
   - `--range <base>..<head>`: zwei Commit-Refs. Der `..`-Separator ist Pflicht —
     ohne ihn ist `base == head`, beide Tree-Stände identisch und der Lauf still
     grün; das ist ein **fail-closed** Nutzungsfehler (Exit 2). Eine leere oder
     nicht auflösbare Basis (nur Nullen, oder kein `^{commit}`) → Fehler (Exit 2).
   - `--staged`: BASE = `HEAD`, HEAD = der staged Index. Existiert kein `HEAD`
     (erster Commit), ist nichts zu schützen (kein Befund).
   - Fehlt das `.git` oder ist es unlesbar → Fehler (Exit 2). **fail-closed.**
2. **Geschützte Kandidaten.** Die Klasse `vcs.paths` (Glob, `matchGlob` wie
   `scan.ignore`) wird **direkt gegen beide Tree-Stände aufgelöst**, statt
   einem Diff zu vertrauen (slice-220 <!-- d-check:status-provenance -->): der VCS-Port enumeriert **jeden**
   Datei-Pfad (regulär/ausführbar/symlink) an BASE und an HEAD (bzw. am
   staged Index) über einen vollständigen Durchlauf beider Bäume — nicht nur
   die laut einem Diff „geänderten" Pfade. Ein Unterbaum, dessen Objekt nicht
   lesbar ist, bricht diesen Schritt **fail-closed** ab (Exit 2,
   Umgebungsfehler), statt ihn stillschweigend zu überspringen — ein Tree-
   Walker, der einen nicht ladbaren Unterbaum als stilles Ende der
   Aufzählung liest (statt als Fehler), verschluckt eine Löschung darunter
   spurlos. Ein Eintrag **ohne** Datei-Inhalt (Verzeichnis, Gitlink)
   trägt keinen Blob und wird beim Durchlaufen übersprungen — das ist kein
   unlesbares Objekt, sondern der Normalfall; im Index nimmt die Enumeration
   dieselben drei Arten wie der Baum. Ersetzt ein Gitlink eine immutable Datei an
   ihrem Pfad, fehlt der Pfad in der HEAD-Menge: das Modul meldet
   `core-drift-vcs` (gelöscht oder umbenannt), mit `--range` wie mit `--staged`.

   Aus beiden vollständigen Pfad-Mengen wird über `vcs.paths` gefiltert und
   dann die Mengen-**Differenz** gebildet: ein Pfad in **beiden** gefilterten
   Mengen → Core-Vergleich (Schritt 4/5); ein Pfad **nur** in der BASE-Menge
   → Pfad-Stabilitäts-Prüfung (Löschung/Umbenennung); ein Pfad **nur** in der
   HEAD-Menge → frei (eine neue Datei ist noch nicht immutabel — wie eine
   frisch reifende ADR).

   **Eine Umbenennung ist damit strukturell Löschung(alt) + Hinzufügung(neu)
   — nicht die Zusage einer (ab-/an-)geschalteten Rename-Erkennung.** Weil
   beide Mengen unabhängig voneinander direkt aus dem jeweiligen Tree gelesen
   werden, gibt es keinen Zwischenschritt, der eine Umbenennung als **eine**
   Änderung erkennen und die Pfad-Stabilitäts-Prüfung dadurch **umgehen**
   könnte: der alte Pfad fehlt in der HEAD-Menge, der neue fehlt in der
   BASE-Menge, unabhängig vom Inhalt. Das gilt auch mit `vcs.follow-renames`:
   dessen Abbildung der Umbenennungen (unten) wirkt nur auf Link-Ziele in
   Schritt 4, nicht auf diese Mengen. Der Preis aus der Vorgänger-Fassung
   bleibt bestehen — der Schritt misst keine Inhalts-Ähnlichkeit
   (Out-of-Scope der Anforderung); das war nie eine Eigenschaft einer
   Rename-Erkennung, sondern der fehlenden Ähnlichkeits-Analyse selbst.

   **Dass eine Kandidaten-Menge vollständig ist, prüft dieser Schritt VOR
   der Klassifikation, nicht danach.** Eine frühere Fassung ließ eine
   Hinzufügung zusätzlich den BASE-Stand nachlesen, um *nicht vorhanden* von
   *nicht lesbar* zu trennen — diese Sonderbehandlung entfällt: Ein nicht
   lesbarer Unterbaum an BASE lässt bereits die Enumeration selbst
   fehlschlagen (s. o.), bevor irgendein Pfad als Added/Deleted/Modified
   eingeordnet wird.

   **„Nicht lesbar" heißt seit slice-226 <!-- d-check:status-provenance -->
   nicht mehr „unter einem anderen Namen als erwartet".** Der VCS-Port löst
   einen Pack, dessen Datei nicht unter dem git-kanonischen Präfix `pack-`
   liegt (z. B. `loose-<hash>.pack`, wie `git maintenance
   run --task=loose-objects` es schreibt), zusätzlich unter seinem
   kanonischen Namen auf, sofern die Datei einen gültigen SHA1/SHA256-Hash
   als Namens-Suffix trägt **und** eine passende Index-Datei existiert — ohne
   das gelesene Repository zu verändern. Ein Pack ohne ein solches Suffix
   oder ohne passenden Index bleibt unsichtbar, und die Enumeration bricht
   fail-closed ab, wenn er die einzige Quelle eines benötigten Objekts ist —
   dieselbe Zusage wie zuvor, nur nicht mehr an einen einzigen Dateinamen
   gebunden.

   **Umbenennungen der Range (nur mit `vcs.follow-renames`).** Der VCS-Port
   liefert dann zusätzlich eine Abbildung Quelle → Ende; ohne den Schlüssel
   wird sie nicht gerufen, und nichts von dem, was sie liest, wird gelesen. Die
   Abbildung entscheidet Kette und Mehrdeutigkeit, das Gleichsetzen der
   Link-Ziele leistet Schritt 4.
   - *Commit-Menge.* Jeder Commit, der von HEAD aus erreichbar ist und von BASE
     aus nicht — BASE und ihre Vorfahren sind ausgeschlossen, dieselbe Menge,
     deren Nicht-Merge-Commits
     §[`DC-FA-COMMITS-001.a`](#dc-fa-commits-001a--traceability-kennung-in-commit-messages-über-eine-commit-range-commits)
     liest. Ein **Schritt** ist ein Commit mit genau einem Eltern-Commit,
     gelesen gegen diesen; ein Merge-Commit ist kein Schritt, ein Commit ohne
     Eltern-Commit trägt keine Umbenennung bei (vor ihm existiert kein Pfad).
     Mit `--staged` ist der einzige Schritt der HEAD-Baum gegen den Index; ohne
     HEAD (erster Commit) ist die Abbildung leer.
   - *Basis kein Vorfahr.* Ist BASE kein Vorfahr von HEAD, ist die Abbildung
     leer: das Modul urteilt wie ohne den Schlüssel — kein Exit 2 aus diesem
     Grund, keine Kette ab der Merge-Basis.
   - *Eine Umbenennung in einem Schritt.* Teil haben die drei Arten, die die
     Enumeration oben als Datei zählt — reguläre Datei, ausführbare Datei,
     Symlink —, und zwar auch im Index, dessen Enumeration dieselben drei Arten
     nimmt wie der Baum;
     ein Verzeichnis und ein Gitlink nehmen nicht teil. Zwei Einträge sind
     **gleich** bei gleicher Blob-Kennung und gleicher Art (Datei oder
     Symlink); das Ausführbar-Bit zählt nicht. Verglichen wird die Kennung aus
     Baum oder Index, kein Blob wird gelesen. Ein Pfad A, der im Eltern-Baum
     liegt und im Baum des Commits fehlt, und ein Pfad B, der im Baum des
     Commits liegt und im Eltern-Baum fehlt, sind die Umbenennung A → B, wenn
     ihre Einträge gleich sind und kein weiterer verschwundener oder neuer Pfad
     dieses Schritts einen gleichen Eintrag trägt; sonst ist keiner dieser Pfade
     umbenannt. Die Umbenennungs-Erkennung der git-Bibliothek wird nicht
     benutzt; Gleichheit und Mehrdeutigkeit entscheidet allein diese Regel.
   - *Kette entlang der Abstammung.* Eine Umbenennung Y → Z setzt X → Y nur
     fort, wenn der Commit von X → Y ein Vorfahr des Commits von Y → Z ist.
     Je Quelle zählen alle Abstammungslinien der Range, und ein Merge setzt die
     Linien seiner Seiten fort. Eine Linie, auf der der Pfad nicht liegt oder
     in jedem Schritt bestehen bleibt (auch mit geändertem Inhalt), ist
     unberührt und trägt nichts bei. Löschen und Neuanlegen im selben Schritt
     ist kein Verschwinden, sondern eine Inhaltsänderung an Ort und Stelle.
     Eine Linie, die den Pfad umbenennt, trägt ihr Ende bei. Quelle einer
     Umbenennung ist nur ein Pfad, der in BASE existiert; ein Pfad, den eine
     Kette nur durchläuft, ist weder Quelle noch Ende. Verschwindet der Pfad,
     auf dem eine Linie steht, in einem Schritt, ohne umbenannt zu werden,
     endet sie ohne Ende („gelöscht“): die Quelle hat keine Umbenennung, auch
     wenn ein späterer Schritt den Pfad neu anlegt, und auch auf der Seite
     eines Merges, die ihn nicht umbenennt. Führen alle beitragenden Linien zu
     genau einem Ende, endet keine mit „gelöscht“ und existiert das Ende in HEAD
     (bzw. im Index), gilt Quelle → Ende; zwei verschiedene Enden, eine Linie
     mit „gelöscht“ neben einer mit Ende oder ein Ende, das in HEAD fehlt,
     ergeben für die Quelle keine Umbenennung. Das Ergebnis hängt nicht von der
     Reihenfolge ab, in der Commits oder Einträge aufgezählt werden; eine
     Aufzählung nach Commit-Kennung, wie sie das Modul `commits` liest, ist
     nicht topologisch.
   - *Gelesen und fail-closed.* Gelesen werden jeder Commit der Menge, der Baum
     jedes Schritts und seines Eltern-Commits — auch eines Eltern-Commits vor
     BASE, wo eine Merge-Seite vor BASE abzweigt — und jeder Teilbaum, der sich
     zwischen einem Schritt und seinem Eltern-Commit unterscheidet; ein
     Teilbaum mit gleicher Kennung auf beiden Seiten muss nicht gelesen werden
     (gleicher Inhalt, keine Umbenennung darin). Ein Objekt, das dafür nötig
     ist und nicht lesbar ist, bricht den Lauf ab (Exit 2, Umgebungsfehler),
     auch wenn BASE und HEAD lesbar sind — dieselbe Politik wie die
     Enumeration oben, auf die Schritte übertragen. Gelesen wird über die
     Scan-Menge und `vcs.paths` hinaus: eine Umbenennung irgendwo im Repo
     zählt, und dort gilt die Zusage für Inhalts-Gleichheit, nicht für
     „derselbe Gegenstand“.
3. **Immutabilitäts-Bedingung.** Geprüft wird nur, wenn die **BASE**-Version die
   Bedingung `vcs.immutable-when` erfüllt (Zeilen-Regex, erstes Vorkommen
   **außerhalb** von Fenced-Code — eine Datei, die ihren eigenen Kopf als
   Beispiel zeigt, wird dadurch nicht immutabel; dieselbe Zeilen-Menge gilt für
   die Kopf-Status-Zeile aus Schritt 4 und für `matrix.statusOf` — z. B.
   `^\*\*Status:\*\* Accepted`). Trägt BASE die Bedingung nicht (z. B.
   `Proposed`), ist die Datei frei (auch ihre `Proposed → Accepted`-Reifung — das
   automatische Grandfathering des abgelösten Skripts).
4. **Core bestimmen.** Wie
   [§DC-FA-IMM-001.a Schritt 2](#dc-fa-imm-001a--immutabilitäts-pin-gegen-core-drift-immutable):
   roher Inhalt ohne die `vcs.exclude-sections`-Abschnitte (Section-Abgrenzung wie
   `matrix.exclude-sections`); zusätzlich wird die **Kopf**-Status-Zeile
   (`vcs.status-line`, erstes Vorkommen **vor** der ersten `## `-H2) entfernt —
   eine gleichlautende Zeile im Körper (nach der ersten H2) **bleibt** Teil des
   Core (sonst rutschte ein Edit an ihr durch). Anders als `immutable` gibt es
   **keine** Marker-Zeile (der „Pin" ist hier der BASE-Commit selbst, kein im
   Dokument hinterlegter Hash). Normalisierung + SHA-256 wie
   [§DC-FA-PIN-001.a Schritt 3](#dc-fa-pin-001a--content-pin-gegen-inhaltlichen-drift-pins).
   Mit `vcs.ignore-link-targets` oder `vcs.follow-renames` wird vorher das Ziel
   jedes Links **normiert**, der auflöst — gegen die Vereinigung der Pfad-Bäume
   von BASE und HEAD, durch **eine** Funktion des aufgelösten Pfads, auf beiden
   Seiten gleich angewandt, sodass ein unveränderter Link auf eine gelöschte
   oder umbenannte Datei gleich bleibt (gleicher Rohtext ergibt gleichen Core).
   Ein relatives Ziel löst auf, wenn es auf eine Datei oder ein Verzeichnis
   dieses Baums zeigt. Nicht auf löst ein reiner Anker, ein absolutes Ziel
   (`/…`), ein externes (`://`), eines mit Query (`?`), eines außerhalb des
   Repos und eines, das in keinem der beiden Bäume liegt (Inhaltstext, ein
   fehlendes Ziel) — es bleibt roh. Die normierte Form:
   - nur `vcs.ignore-link-targets`: Marke (das Zeichen NUL), Dateiname und
     Anker (`[R](../user/releasing.md#prep)` → `[R](` + Marke +
     `releasing.md#prep)`);
   - nur `vcs.follow-renames`: ein teilnehmendes Ziel wird zu doppelter Marke
     (zweimal das Zeichen NUL), repo-relativem Pfad des Endes und Anker; jedes
     andere bleibt roh;
   - beide: ein teilnehmendes Ziel wie mit `vcs.follow-renames` allein, jedes
     andere wie mit `vcs.ignore-link-targets` allein. Die beiden Formen tragen
     verschiedene Marken und gleichen sich nie: ein teilnehmendes Ziel gleicht
     nur einem teilnehmenden mit demselben Ende.

   Teilnahme: Eine Umbenennung Quelle → Ende der Abbildung aus Schritt 2 nimmt
   nur teil, wenn ihr Ende in HEAD existiert, in BASE nicht existiert und Ende
   keiner zweiten Quelle ist; dann nehmen Quelle und Ende teil und gelten beide
   als das Ende. Jeder andere Pfad nimmt nicht teil. Nicht teil nehmen damit
   eine Umbenennung, deren Ende in BASE lag (Tausch zweier Namen; ein Name, den
   die Range freimacht und neu belegt), und eine, deren Ende auch Ende einer
   zweiten Quelle ist (zwei Quellen auf ein Ende): keiner ihrer Pfade nimmt
   **über sie** teil. Ist ein Pfad aus BASE Ende einer solchen Umbenennung und
   zugleich Quelle einer teilnehmenden, nimmt er als deren Quelle teil
   (Rotation: A → X, danach C → A — A gilt als X, C nimmt nicht teil). Ein
   Pfad, dessen Kette mit „gelöscht“ endet, ist keine Quelle; legt ein
   späterer Schritt ihn neu an, nimmt er nicht teil und wird mit beiden
   Schlüsseln wie mit `vcs.ignore-link-targets` allein normiert — er gleicht
   keinem teilnehmenden Ziel. Ein Verzeichnis nimmt nie teil — ein Link auf
   ein umbenanntes
   Verzeichnis bleibt, wie er ohne `vcs.follow-renames` wäre; ein Link auf eine
   Datei darin folgt deren eigener Umbenennung. Ohne `vcs.ignore-link-targets`
   ergibt `vcs.follow-renames` deshalb keinen **Befund**, den es ohne ihn nicht
   gibt. Rot ohne Befund kann ein Lauf mit dem Schlüssel trotzdem werden: ein
   unlesbares Objekt, das allein der Schlüssel liest (Schritt 2, auch der Baum
   eines Eltern-Commits vor BASE), ist Exit 2, und ohne den Schlüssel liest der
   Lauf es nicht.
   Trägt eine der beiden Fassungen das Zeichen NUL, wird mit keinem der beiden
   Schlüssel normiert — ein Ziel, das nur wie eine normierte Form aussieht,
   gleicht ihr so nie. Ein **reiner Pfad-Nachzug** einer umgezogenen Datei
   ergibt so denselben Core — mit `vcs.ignore-link-targets` allein bei gleichem
   Dateinamen, mit `vcs.follow-renames` bei einer teilnehmenden Umbenennung.
   Ein Nachzug auf eine Datei mit anderem Namen, den keine teilnehmende
   Umbenennung trägt, eine Anker-Änderung und jede Änderung am Linktext, an der
   übrigen Zeile, am Titel oder an der Zahl der Links bleiben Drift. Mit beiden
   Schlüsseln entfällt ein Befund, den `vcs.ignore-link-targets` allein meldet,
   nur dort, wo beide Ziele an einer Umbenennung teilnehmen und dasselbe Ende
   haben. Ein Nachzug, bei dem nur eines der beiden Ziele teilnimmt oder beide
   verschiedene Enden haben, ist Drift — auch bei gleichem Dateinamen, auch wenn
   die Umbenennung nur das Verzeichnis wechselt. Die Grenze „gleicher Name,
   andere Datei“ bleibt nur zwischen zwei Zielen, von denen keines teilnimmt. Was ein
   Link ist, liest die Link-Erkennung von
   [§DC-FA-LINK-001.a](#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion)
   — dieselbe Vorverarbeitung (Fenced-Code entfällt, Code-Spans werden
   absatzweise geleert) und dieselbe Abgrenzung von Inline-Link, Bild und
   Referenz-Definition. Filter engen das ein, jeder nur in Richtung Drift.
   **Ganze Zeilen** bleiben unverändert: eingerückter Code (mindestens vier
   Spalten, Tab bis zum nächsten Vielfachen von vier, auch fünf Leerzeichen
   oder ein Tab hinter einer Listenmarke), jede Zitatzeile (`>`), Fenced-Code
   nach einem strengen Automaten (Öffner mit höchstens drei Leerzeichen Einzug,
   Schließer aus demselben Zeichen in mindestens derselben Zahl) und
   HTML-Blöcke (bis zum Endmarker ihres Typs — `</pre>` u. a., `-->`, `?>`,
   `]]>`, `>` — sonst bis zur Leerzeile). **Kein Link** ist ein Treffer mit
   escapter Linktext-Klammer, mit einem Zielausdruck, der nicht aus einem Ziel
   (`<…>` oder ohne Leerraum) und einem optionalen Titel besteht, dessen
   öffnende Klammer in einem Code-Span der Zeile liegt oder dessen Linktext
   einen Link enthält (ein Bild darf er enthalten); auf einer Definitionszeile
   zählt nur ihr Ziel, und eine Fußnote (`[^…]:`) ist keine. **Grenze:** Ohne
   `vcs.follow-renames` prüft das Werkzeug, dass das neue Ziel in BASE oder HEAD
   existiert und denselben Namen trägt, nicht, dass es dieselbe Datei ist. Mit
   ihm gilt ein anderer Name als dieselbe Datei, wenn das Ziel an einer
   Umbenennung teilnimmt (oben): die Zusage ist Pfad-Identität entlang der
   Historie, je Schritt an Inhalts-Gleichheit erkannt, nicht Inhalts-Identität
   des Ziels — eine Umschrift der umbenannten Datei in einem späteren Commit
   bleibt unbemerkt, wie bei einem unveränderten Link. Für zwei Ziele, die an
   keiner Umbenennung teilnehmen — ohne `vcs.follow-renames` also für jedes —,
   geht mit `vcs.ignore-link-targets` ein Nachzug auf eine gleichnamige
   Datei, die nur noch in BASE existiert, durch (den toten Link meldet das
   Modul `links`). Ein Pfad-Nachzug eines auflösenden Ziels in Code, der hinter
   einer Listenmarke beginnt (Fence, HTML-Block, eingerückter Code), wird
   normiert. Fail-safe bleibt ein Nachzug Drift, wo die Erkennung oder ein
   Filter den Link nicht durchlässt: Ziel auf der Folgezeile, Umbenennung beim
   Umzug, an der das Ziel nicht teilnimmt (ohne
   `vcs.follow-renames` jede), Link in einem Zitat oder einem eingerückten
   Listen-Folgeabsatz, eine Absatzzeile, die mit Inline-HTML beginnt (sie gilt
   als HTML-Block), ein
   Link, den ein zeilenweise falsch gepaarter Code-Span verdeckt, eine
   Referenz-Definition auf einer Zeile mit CRLF-Ende.
5. **Vergleich.**
   - `core(BASE)` ≠ `core(HEAD)` ⇒ Grund-Code `core-drift-vcs` (Körper geändert).
   - HEAD-Status-Zeile (erstes Vorkommen) erfüllt `vcs.head-allow` **nicht** ⇒
     `core-drift-vcs` (unzulässiger Status-Übergang einer immutablen Datei).
   - D/R einer immutablen BASE ⇒ `core-drift-vcs` (Pfad stabil; `message` nennt
     Löschung bzw. das Umbenennungs-Ziel).
   Befund: Datei, Zeile (die `status-line` bzw. 1), `target` = der geprüfte Pfad,
   `message` = Klartext der Verletzung. **Diagnose-only**: kein `--repair`-Hunk.
6. **Determinismus/Read-only.** Identische git-Historie + identische Range ⇒
   identischer, stabil sortierter Befundsatz
   ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)). Der Port liest `.git`
   **nur lesend**, ohne Netz und ohne Schreiben ins Repository
   ([`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit));
   die Determinismus-/Read-only-Zusage gilt also auch hier, lediglich der
   **Eingabe-Scope** ist um `.git` + Range erweitert (darum strikt opt-in und
   fail-closed ohne `.git`). Ohne `vcs` ist der Befundsatz byte-identisch.

### DC-FA-VCS-002.a — Leere Commit-Range (`vcs`)

Eine aufgelöste Range mit **null Commits** ist im Modul `vcs` ein **laut zu
meldender** Zustand (Exit ≠ 0, benannte Meldung):
[`DC-FA-VCS-002`](lastenheft.md#dc-fa-vcs-002--leere-commit-range-im-modul-vcs-ist-laut-zu-melden-opt-in).
Leer ist die Range, wenn die Spitze von der Basis aus erreichbar ist,
inklusive Basis = Spitze (`rev-list --count base..head` = 0) — typisch im
shallow-Klon, in dem `HEAD..HEAD` auflöst, aber nichts zählt. Das Modul
unterscheidet „geprüft, nichts gefunden" von „nichts wurde geprüft";
letzteres bricht fail-closed ab, statt still grün zu färben. Die Prüfung
läuft **vor** dem Tree-Vergleich (der Adapter löst beide Refs zu Commits
auf, bevor die Pfad-Mengen gelesen werden); `--staged` vergleicht den Index
gegen `HEAD` und löst den Range-Check nicht aus.

**Grenze — der Vorfahren-Walk braucht die volle Historie:** die Erreichbar-
keits-Prüfung wandert die Vorfahren der Basis; ein shallow-Klon mit Tiefe
≥ 2 bricht darum auch bei **nicht-leerer** Range mit `Range-Basis-Vorfahren
nicht lesbar` (fail-closed — vor der Einführung dieser Prüfung genügten die
Endpunkt-Commits). Abhilfe ist ausschließlich `fetch-depth: 0`.

### DC-FA-COMMITS-001.a — Traceability-Kennung in Commit-Messages über eine Commit-Range (`commits`)

Das Modul `commits`
([`DC-FA-COMMITS-001`](lastenheft.md#dc-fa-commits-001--traceability-kennung-in-commit-messages-über-eine-commit-range-modul-commits-opt-in))
ist opt-in und prüft, dass jede geprüfte Commit-Message eine Traceability-Kennung
trägt. Es liest die Commit-**Messages** über **denselben VCS-Port** wie
[§DC-FA-VCS-001.a](#dc-fa-vcs-001a--git-diff-immutabilität-über-eine-commit-range-vcs)
(reine-Go-git, **ohne** git-Binary, **ohne** Netz), erweitert um eine
Message-Lese-Operation. Es ist die Portierung des abgelösten Traceability-Skripts:

1. **Quelle/Modus (vom CLI geliefert).**
   - `--range <base>..<head>`: die **commits-eigene** Range-Semantik — der
     `..`-Separator ist Pflicht (ohne ihn `base == head`, still
     grün ⇒ **fail-closed** Exit 2), leere/nicht auflösbare Basis ⇒ Exit 2, fehlendes
     oder unlesbares `.git` ⇒ Exit 2. Der Port liefert die **Nicht-Merge**-Commit-
     Messages der Range (`git rev-list --no-merges`-Parität) in deterministischer
     Reihenfolge (nach Commit-SHA; die Befunde sortiert der Kern ohnehin,
     [`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)).
     Eine **gültige** Range mit 0 Commits ist kein Fehler (nichts zu prüfen ⇒ Exit 0)
     — das ist der commits-Vertrag, der von `vcs` bewusst **nicht** geteilt
     wird: dort ist der Leerfall laut ([§DC-FA-VCS-002.a](#dc-fa-vcs-002a--leere-commit-range-vcs)).
   - `--commit-msg <datei>`: **Kurzschluss-Modus** (wie `--print-config`/`--trace`;
     nach dem Optionen-Parsing, **ohne** Repo-Scan und **ohne** VCS-Port) — liest
     **eine** Message aus der Datei (`-` = stdin) und prüft nur sie. Nicht lesbare
     Datei/stdin ⇒ Exit 2. Bei leeren `commits.id-patterns` ist nichts zu prüfen ⇒
     **fail-closed** Exit 2 (Misskonfiguration, kein stilles Grün). Dieser Modus
     dient dem lokalen `commit-msg`-Hook (die Pending-Message existiert noch nicht
     als Commit, ist also über keine Range erreichbar).
2. **Message-Bereinigung.** Jede Message wird **uniform** wie git-`strip` bereinigt:
   alles ab der ersten scissors-Zeile (`^#.*>8`, verbose-Diff) entfällt, danach alle
   `#`-Kommentarzeilen (Annahme `core.commentChar='#'`, Default). Range- und
   Message-Quelle wenden **dieselbe** Bereinigung an — gleiche Bewertung, keine
   Divergenz je git-Cleanup-Modus (`-m`=whitespace behält `#`, Editor=strip entfernt
   `#`); eine Kennung muss auf einer **Inhalts**-Zeile stehen, nicht in einem
   Kommentar.
3. **Ausnahme.** Trägt der **Betreff** (erste Zeile der bereinigten Message) einen
   Match auf `commits.exempt-pattern` (Zeilen-Regex), ist die Message frei
   (Selbstkonfiguration `^(Merge |Revert )` — Merge-/Revert-Commits). Leeres
   `exempt-pattern` ⇒ keine Ausnahme. (Merge-Commits sind zudem schon aus der
   Range-Aufzählung ausgenommen; die Betreff-Ausnahme deckt Revert und den
   Message-Modus.)
4. **Kennungs-Prüfung.** Die bereinigte Message muss auf **irgendeiner** Zeile
   mindestens ein `commits.id-patterns`-Muster matchen (ODER über alle Regexe). Kein
   Match ⇒ Grund-Code `commit-untraceable`. Befund: `file` = `target` =
   Commit-Kurz-SHA (Range) bzw. `pending` (Message-Modus) — der „Ort" ist der Commit
   (parallel zu `vcs`, wo `file` == `target`), `line` = 1, `message` = der Betreff.
   **Diagnose-only**: kein `--repair`-Hunk (die Korrektur ist ein neuer Commit / ein
   menschliches `--amend`).
5. **Determinismus/Read-only.** Identische Historie + identische Range ⇒ identischer,
   stabil sortierter Befundsatz
   ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)); der Port liest `.git` **nur
   lesend**, netzlos, ohne Schreiben ins Repository
   ([`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
   Der Eingabe-Scope ist um `.git` + Range (bzw. die Message-Datei) erweitert — darum
   strikt opt-in und fail-closed. Ohne `commits` ist der Befundsatz byte-identisch.

### DC-FA-PLAN-001.a — Planning-Lifecycle-Konsistenz (`planning`)

Das Modul `planning`
([`DC-FA-PLAN-001`](lastenheft.md#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in))
ist opt-in und prüft die Roadmap-↔-in-progress-Invariante **hermetisch** (nur der
read-only-Arbeitsbaum, **kein** git, **kein** Netz). Es ist ein **Post-Pass**, der
nicht den Markdown-Baum scannt, sondern **eine** deklarierte Roadmap-Datei plus das
Listing ihres Verzeichnisses prüft:

1. **Inert/Config.** Leere `planning.roadmap` ⇒ Modul inert (kein Befund). Sonst
   wird die Datei `planning.roadmap` (Wurzel-relativ, innerhalb der Repo-Wurzel)
   gelesen; ihr Verzeichnis ist das **Slice-Verzeichnis**.
2. **hasSlices.** Das Verzeichnis-Listing wird nach Dateien gefiltert, deren
   Basisname `planning.slice-glob` (Default `slice-*.md`, per `path.Match`) matcht;
   ≥1 Treffer ⇒ `hasSlices`.
3. **Heading-Guard (fail-closed).** Fehlt die kanonische Überschrift
   `planning.heading` (Default `## Aktuelle Welle`) **exakt** als eigene (getrimmte)
   Zeile, **oder kommt sie mehrfach vor** (Aktiv-Status mehrdeutig — welcher Block
   gilt?), ist der Aktiv-Status nicht bestimmbar ⇒ `planning-drift` (kein stilles
   Grün — sonst gälte still „aktiv“ bzw. gälte nur der erste Block). Fehlende/unlesbare
   `planning.roadmap` ⇒ `planning-drift`. **Gezählt wird nur außerhalb von
   Fenced-Code** ([DC-FA-LINK-001.a](#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion)
   Schritt 1): eine Roadmap, die ihren eigenen Abschnitt in einem Beispiel-Block
   zeigt, gilt sonst als mehrdeutig und meldet ein Falsch-Rot.
4. **hasActive.** Zeilen **innerhalb** eines Fenced-Blocks zählen auch hier nicht:
   sie beenden den Block nicht und tragen keinen Marker — eine Raute-Zeile in einem
   Beispiel-Block beendete den Aktiv-Block sonst vorzeitig und verlöre den
   Ruhe-Marker dahinter. Der Aktiv-Status-Block reicht von der `planning.heading`-Zeile bis
   zur nächsten Überschrift **gleicher oder höherer Ordnung** — bestimmt über
   dieselbe Abschnitts-Mechanik wie die Closure-Fähigkeit desselben Moduls, nicht
   über einen rohen `## `-Präfix-Vergleich: eine eingerückte oder tab-getrennte
   H2 ist eine Überschrift, und eine H1 beendet einen H2-Abschnitt ebenfalls
   (exklusive). Trägt er den `planning.marker` (Default „Keine
   aktive Welle", literaler Teilstring), ist die Welle **ruhend** (`hasActive` =
   false); sonst **aktiv**. Der Marker wird **nur** in diesem Block gesucht (ein
   erklärender Verweis anderswo verfälscht den Status nicht).
5. **Vergleich.** `hasActive ≠ hasSlices` ⇒ Grund-Code `planning-drift`. Befund:
   `file` = `planning.roadmap`, `line` = Zeile der `planning.heading` (bzw. 1),
   `target` = das Slice-Verzeichnis, `message` = Klartext der Drift-Richtung (Slice
   vorhanden + Ruhe-Marker; kein Slice + aktive Welle; oder Heading/Datei fehlt).
   **Diagnose-only** (kein `--repair`-Hunk).
6. **Determinismus/Read-only.** Identischer Arbeitsbaum ⇒ identischer Befund
   ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)); nur lesend, netzlos, ohne
   Schreiben ([`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
   Ohne `planning` ist der Befundsatz byte-identisch.

**Wellen-Invariante** (dritte Fähigkeit desselben Moduls, opt-in **innerhalb**
des opt-in Moduls). Sie prüft dieselbe Invariante eine Ebene höher und liest
dazu **denselben** Aktiv-Status wie Schritt 4 — sie bestimmt ihn nicht neu:

- **W1. Inert/Config.** Leere `planning.waves.dir` ⇒ Fähigkeit inert: **kein**
  Wellendokument wird geöffnet, der Befundsatz ist byte-identisch. **Exit 2**
  (Config-Fehler, vor dem Lauf) bei: `dir`/`done-dir` absolut oder mit
  `..`-Segment; **explizit** leerem oder ungültigem `glob`/`results-glob`;
  **explizit** leerem `next-heading`/`closed-heading` (ein abwesender Schlüssel
  liefert den Konventions-Default — die Unterscheidung ist Teil der Zusage,
  sonst wäre die Null-Aussage unerreichbar prüfbar); einem `glob`, der mit
  einem **Platzhalter beginnt** (die Wellen-Kennung braucht ein literales
  Präfix), und einem `results-glob`, der **nicht** mit dem Kennungs-Präfix des
  `glob` beginnt — sonst laufen Datei-Zuordnung und Zeilen-Erkennung
  auseinander; einem `mode` außerhalb `one`/`many` — **einschließlich** des
  explizit leeren Strings (dieselbe Zeiger-Disziplin). `done-dir` ohne
  Wert ⇒ `<dir>/done`; `mode` ohne Wert ⇒ `one`.
- **W2. Wellen-Mengen.** Aus dem Listing von `dir` (nicht rekursiv) die
  **flachen** Wellendokumente: Basisnamen nach `glob` (Default `welle-*.md`)
  **abzüglich** `results-glob` (Default `welle-*-results.md`) — die
  Ergebnisnotiz ist kein Plan-Dokument. Aus dem Listing von `done-dir` die
  **Ergebnisnotizen** nach `results-glob`. Die Kennung ist das **literale
  Glob-Präfix plus die unmittelbar folgende Ziffernfolge** (beim Default
  `welle-<n>`); zwei Dateien mit derselben Kennung zählen als **eine** Welle.
  **Ein unlesbares `dir` oder `done-dir` ist fail-closed** ⇒ `wave-drift` mit
  dem Verzeichnis als Ziel — im Ruhe-Zustand wäre die leere Menge konsistent,
  und ein Tippfehler im Pfad schaltete die Fähigkeit sonst dauerhaft und
  wortlos ab (dieselbe Disziplin wie `closure.dir`, C2). Eine unlesbare
  Roadmap meldet bereits die Aktiv-Status-Prüfung (fail-closed); die
  Wellen-Fähigkeit schweigt dann — kein Doppelbefund.
- **W3. Wellen-Prädikat nach `mode`.** Unter **`one`** (Default):
  `hasActive` aus Schritt 4 (dieselbe Größe, dieselbe Quelle),
  `hasActive` ⇔ **genau eine** Wellen-Kennung unter den flachen
  Wellendokumenten (Kennungs-Menge aus W2 — zwei Dateien derselben Kennung
  sind ein Element). Sonst ⇒ `wave-drift`,
  Befund an der `planning.heading`-Zeile, `target` = `dir`; die Meldung
  nennt beide Richtungen (Roadmap nennt eine Welle ohne Dokument /
  Dokument liegt, aber die Roadmap trägt den Ruhe-Marker) und bei mehr als
  einer Kennung deren Zahl. Unter **`many`**: aus den **Prosa-Zeilen**
  des `planning.heading`-Blocks (außerhalb von Fenced-Code, dieselbe
  Block-Grenze wie Schritt 4) wird die **Kennungs-Menge** gelesen —
  Kennung wie in W2 (literales Glob-Präfix plus Ziffernfolge),
  Mehrfachnennung zählt einmal, die Form der Zeile (Liste, Tabelle,
  Absatz) ist gleichgültig. Diese Menge muss der Kennungs-Menge der
  flachen Wellendokumente gleichen; je Differenz-Element **ein**
  `wave-drift`, Befund an der `planning.heading`-Zeile, `target` = die
  betroffene **Kennung** (die Meldung nennt die Richtung: Zeiger ohne
  Dokument / Dokument ohne Zeiger). Der Ruhe-Marker geht **nicht** ein,
  `hasActive` wird für W3 nicht gelesen — die Marker-Aussage liegt
  vollständig bei der Slice-Invariante (Schritt 5).
- **W4. Register-Tabellen.** In der Roadmap werden die Abschnitte
  `next-heading` (Default `## Nächste Wellen`) und `closed-heading` (Default
  `## Abgeschlossene Wellen`) gelesen. Tabellenzeilen sind Zeilen, die
  **außerhalb** von Fenced-Code mit `|` beginnen (dieselbe Lexik wie
  [`DC-FA-TGT-001.a`](#dc-fa-tgt-001a--deklarations-konsistenz-doku-und-build-targets-targets)),
  ohne Kopf- und Trennzeile. Gelesen wird die **erste Spalte**; enthält sie
  keine Kennung (Präfix + Ziffernfolge), wird die Zeile **übersprungen** (eine
  geplante Welle trägt einen Namen, noch keine Kennung — und die
  Trigger-Spalte darf andere Wellen nennen). **Fehlt eine der beiden
  Register-Überschriften, ist das fail-closed** ⇒ `wave-drift` mit der
  **fehlenden Überschrift als Ziel** — die Aktivierung der Fähigkeit ist die
  Behauptung, dass die Roadmap beide Register führt; sonst schaltete ein
  Tippfehler in der Überschrift die Register-Aussagen wortlos ab (dieselbe
  Disziplin wie der Heading-Guard aus Schritt 3). Die Ziele der drei
  `wave-drift`-Bedeutungen sind bewusst verschieden (Verzeichnis · fehlende
  Überschrift), damit die Befund-Deduplikation über (Datei, Zeile, Regel, Ziel,
  Grund) nie zwei Reparaturen zu einem Befund zusammenfallen lässt.
- **W5. Die drei Register-Aussagen.** (a) Eine Kennung in der Vorschau, zu der
  eine Datei existiert (flach **oder** im Ruheort) ⇒ `wave-preview-exists`,
  Befund an der Zeile. (b) Eine Kennung im Abschluss-Register **ohne**
  Ergebnisnotiz ⇒ `wave-results-missing`, Befund an der Zeile. (c) Eine
  Ergebnisnotiz **ohne** Kennung im Abschluss-Register ⇒ `wave-unregistered`,
  Befund an der `closed-heading`-Zeile mit der Notiz als `target`. Alle drei
  sind unabhängig und können nebeneinander melden; die Grund-Codes sind
  getrennt, weil (a) und (b) dieselbe Zeile treffen können und die
  Deduplikation über (Datei, Zeile, Regel, Ziel, Grund) sie sonst
  zusammenfallen ließe. Das `target` der Gegenrichtung ist die
  **Ergebnisnotiz** (Datei-Pfad, Ventil-Parität wie in den übrigen Modulen).

**Closure-Note-Struktur** (zweite Fähigkeit desselben Moduls, opt-in **innerhalb**
des opt-in Moduls). Sie läuft unabhängig von den Schritten 1–5 — die
Aktiv-Status-Prüfung bleibt unberührt, auch wenn die Closure-Prüfung Befunde
liefert (und umgekehrt):

- **C1. Inert/Config.** Leere `planning.closure.dir` ⇒ Fähigkeit inert: **keine**
  Slice-Datei wird geöffnet, der Befundsatz ist byte-identisch zum Stand ohne die
  Fähigkeit. **Exit 2** (Config-Fehler, vor dem Lauf) bei: `dir` absolut oder mit
  `..`-Segment; nicht kompilierendes `heading-pattern`; explizit gesetztes
  `min-sentences` < 1; leerer (oder nur aus Whitespace bestehender)
  `boilerplate`-Eintrag; nicht kompilierendes `skip-pattern`; `skip-allows-empty` ohne
  `skip-pattern` (halbe Aktivierung). Ein **abwesendes** `min-sentences` ist kein Fehler,
  sondern der Default — die Unterscheidung „nicht gesetzt" vs. „auf 0 gesetzt"
  ist Teil der Zusage, sonst wäre die Null-Schwelle unerreichbar prüfbar.
- **C2. Kandidaten.** Das Listing von `planning.closure.dir` wird nach Dateien
  gefiltert, deren Basisname `planning.closure.glob` matcht — ein **eigener**
  Filter dieser Fähigkeit. Ist er nicht gesetzt, gilt `planning.slice-glob`
  (Default als **Verweis**, nicht als kopiertes Literal: solange niemand die
  Mengen trennt, gibt es genau ein zu pflegendes Muster, und der Befundsatz ist
  byte-identisch zum Stand ohne den Schlüssel). Ist er **explizit** leer oder
  kein gültiges `path.Match`-Muster ⇒ Exit 2; ein Rückfall auf den Default wäre
  ein stilles Übergehen einer gesetzten Aussage. Ein YAML-`null` (`glob:` ohne
  Wert) gilt als **abwesend**, nicht als leer — wie bei `min-sentences`.
  Die beiden Filter sind getrennt, weil die beiden Fähigkeiten verschiedene
  Grundmengen haben: Schritt 2 zählt, was **noch in Arbeit** ist, C2 prüft, was
  **abgeschlossen** ist — Letzteres kann auch Wellen- oder Etappen-Dokumente
  umfassen. Ein gemeinsames Muster koppelt beide so, dass ein Weiten der einen
  Menge die andere verbiegt (im Grenzfall matcht die Roadmap-Datei selbst und
  der Ruhe-Marker ist dauerhaft falsch-rot).
  Mit `planning.closure.recursive` steigt das Listing in jedes Unterverzeichnis
  ab (die `SKIP_DIRS` ausgenommen); der Filter bleibt der **Basisname**, und ein
  Verzeichnis ist dann Abstieg, nicht Kandidat. Ohne den Schlüssel ist ein
  Verzeichnis ein Eintrag wie jeder andere — trifft sein Name den Filter, ist es
  Kandidat und meldet sich als unlesbar. Danach zieht `planning.closure.skip-pattern`
  die Kandidaten ab, deren **rohen Inhalt** es trifft (etwa einen archivierten
  Stub an seinem Marker); eine unlesbare Datei bleibt Kandidatin und meldet sich
  in C3 fail-closed. **Zwei Grenzen:** Ein Symlink auf ein Verzeichnis wird
  nicht verfolgt (Lstat-Sicht, wie in `structure`). Und das Muster sieht den
  ganzen rohen Text — ein Volltext, der den Marker in einem Codeblock oder Zitat
  wiedergibt, fällt **still** aus der Prüfung; das Muster gehört deshalb so eng
  gefasst, dass es nur die Form des Stubs trifft.
  Fehlt das gesetzte Verzeichnis oder ist es unlesbar ⇒ `closure-note-missing`
  mit `file` = `planning.closure.dir` (fail-closed, kein stilles Grün); unter
  `recursive` gilt das für jedes Unterverzeichnis, die Meldung nennt seinen Pfad.
  **Ebenso fail-closed: null Kandidaten.** `planning.closure.dir` zu setzen
  **ist** die Behauptung, dass dort Closure-Notizen liegen; findet der Lauf
  keine, stimmt die Behauptung nicht mehr (typischer Auslöser: der Bestand
  wandert in Unterordner) und das Gate liefe fortan leer und grün — dieselbe
  Nullmengen-Logik wie bei den Anforderungsquellen der RTM
  ([`DC-FA-REQ-001`](lastenheft.md#dc-fa-req-001--anforderungsquellen-als-headings-oder-tabellen)).
  Ein Repo ohne abgeschlossene Slices setzt den Schlüssel schlicht noch nicht.
  Die Nullmenge zählt **nach** dem Abzug durch `skip-pattern` und über die
  **gesamte** Kandidatenmenge — ein Unterverzeichnis ohne Kandidaten ist kein
  Befund; die Meldung nennt dann das Muster. **Deklarierte Ausnahme:** Ist
  `planning.closure.skip-allows-empty: true` gesetzt, ist eine Menge, aus der
  `skip-pattern` mindestens eine Datei genommen hat und keine übrig lässt, **kein**
  Befund — der Ruhezustand eines Repos, dessen Slices alle archiviert sind;
  ohne den Schlüssel gilt die Nullmengen-Regel auch hier.
  Fail-closed bleibt das Verzeichnis ohne eine einzige passende Datei.
  Die Kandidaten werden in stabiler Namens-Reihenfolge geprüft — die Sortierung
  liegt im Kern, nicht beim Dateisystem.
- **C3. Abschnitt bestimmen.** Je Kandidat wird die **erste** Zeile gesucht, die
  (a) **außerhalb** eines Fenced-Code-Blocks liegt — eine `#`-Zeile in einem
  Beispielblock ist keine Überschrift —, (b) eine **echte ATX-Überschrift** nach
  derselben Lexik ist wie in
  [`DC-FA-ANCH-001.a`](#dc-fa-anch-001a--github-slug-algorithmus) (`#`-Folge der
  Länge 1–6, gefolgt von Whitespace; `#1 war ein Thema` ist damit Fließtext,
  **keine** H1), und (c) deren getrimmte Fassung auf
  `planning.closure.heading-pattern` passt. Kein Treffer ⇒
  `closure-note-missing` (`line` = 1). **Mehr als ein Treffer ⇒
  `closure-note-ambiguous`** (`line` = Zeile des **zweiten**) und Abbruch für
  diese Datei: ohne eindeutigen Abschnitt sagt eine Satzzahl nichts, und ein
  zweiter, stehengebliebener Abschnitt ist der typische Rest einer Vorlage.
  Dieselbe Härte trägt der Aktiv-Status-Guard (Schritt 3) längst; die Asymmetrie
  war ein Versäumnis. Sonst reicht der Abschnitt von der Zeile
  **nach** der Überschrift bis zur nächsten **echten** Überschrift gleicher oder
  höherer Ebene bzw. bis zum Dateiende. Die Ebene ist die Länge der `#`-Folge.
  Dass beide Grenzen dieselbe Heading-Lexik nutzen, ist konstitutiv: eine
  eigene `#`-Heuristik beendete den Abschnitt an Fließtext-Zeilen und
  verstünde alles dahinter als „nicht Teil der Notiz" — ein stilles Grün.
- **C4. Bereinigen und messen.** Der Abschnitt wird **einmal** bereinigt, und
  alle folgenden Bedingungen lesen **diesen einen** Text: Fenced-Code-Blöcke
  entfallen, Inline-Code-Spans werden positionserhaltend geleert — dieselbe
  Vorverarbeitung wie im übrigen Scanner
  ([`DC-FA-LINK-001.a`](#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion)
  Schritte 1–2). Inline-Code ist **Code, kein Fließtext**; er trägt weder Sätze
  noch Floskeln.

  Im bereinigten Text werden die Satzende-Zeichen `.`, `!`, `?` gezählt — aber
  nur, wenn ihnen **Whitespace oder das Zeilenende** folgt. Ohne diese
  Einschränkung zählte jeder Punkt einer Versionsnummer und jeder in einem
  Link-Pfad mit; gemessen am eigenen Bestand sind das mehr als die Hälfte aller
  Vorkommen. Zahl < `min-sentences` ⇒ `closure-note-thin`.

  Anschließend wird **derselbe** bereinigte Text **case-insensitiv** gegen jede
  `planning.closure.boilerplate`-Phrase geprüft — an **Wortgrenzen**: unmittelbar
  vor und hinter dem Treffer darf kein Wortzeichen (`0-9A-Za-z_`) stehen,
  Zeilenanfang und -ende zählen als Grenze. Ein Treffer ⇒
  `closure-note-boilerplate` (der **erste** Treffer benennt die Meldung).

  Als Wortzeichen gilt die **ASCII**-Menge; Umlaute, Anführungszeichen und
  Bindestriche sind damit Grenzen. Für die gelebten Formen ist das richtig
  (`„Ok“`, `Ok.`, `Ok—`), und eine Unicode-Buchstaben-Prüfung wäre eine
  eigene Semantik ohne gemessenen Anlass.

  **Die gemeinsame Bereinigung wirkt in zwei Richtungen.** Sie **verschärft** die
  Zählung und **lockert** zugleich die Floskel-Prüfung: eine Phrase in Backticks
  wird nicht mehr gefunden. Das ist beabsichtigt — eine *zitierte* Floskel ist
  keine benutzte — und ausdrücklich entschieden, statt zwei getrennte bereinigte
  Texte zu führen.
- **C4b. Platzhalter** (nur bei `planning.closure.placeholder: true`; sonst
  entfällt der Schritt vollständig und der Befundsatz ist byte-identisch). Auf dem
  Abschnitts-Text aus C4 werden zusätzlich die **Inline-Code-Spans geleert**
  (positionserhaltend, gleiche Paarungsregel wie
  [§DC-FA-LINK-001.a](#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion)
  Schritt 2). Auf dem Ergebnis wird der **erste** Treffer gesucht:
  eine öffnende Winkelklammer, der **kein** Wortzeichen und **kein** Schrägstrich
  vorausgeht (Zeilenanfang zählt), deren erstes inneres Zeichen **nicht**
  Whitespace, `!` oder `/` ist und deren Inneres **kein Whitespace enthält** (ein
  Feldname, kein Satz), bis zur nächsten schließenden Klammer **derselben
  Zeile**. Drei **Nachfilter** verwerfen einen Treffer — sie sind Code, nicht Teil
  des Musters, weil sie in ein Muster gepresst unlesbar und unprüfbar würden:
  - das Innere enthält `://` oder `@` (Autolink, Adresse);
  - das Innere bis zum ersten `/`, kleingeschrieben, ist ein bekannter
    HTML-Tag-Name;
  - das konsumierte Vorzeichen ist eine öffnende runde Klammer — dann ist es ein
    Markdown-Linkziel (`](<ziel>)`), nicht eine Vorlage.

  Bleibt ein Treffer übrig ⇒ **ein** Befund `closure-note-placeholder` je
  Kandidat, an der **Zeile des Treffers**; der Treffer selbst steht in der
  `message` (auf 40 Runen gekappt), `target` bleibt wie bei allen
  Closure-Befunden das Verzeichnis (C5). Mehrere Platzhalter derselben Notiz sind dieselbe Reparatur.
  Gearbeitet wird auf dem **einmal** bereinigten Text aus C4; eine eigene,
  engere Sicht führt dieser Schritt nicht. Konsumierte Vorzeichen zweier benachbarter
  Platzhalter können sich überlappen; für den Vertrag ist das folgenlos, weil nur
  der erste Treffer gemeldet wird.
  Die Vorlage des Konsumenten nutzt Lookbehind und Lookahead und ist damit in RE2
  **nicht** ausdrückbar; beide sind feste Zeichen-Prüfungen und hier durch
  **Konsumieren** des Vorzeichens bzw. eine Zeichenklasse ersetzt — eine
  Portierung mit eigener Testlast, keine Übernahme.

- **C5. Befund-Form.** `file` = die Slice-Datei (bzw. das Verzeichnis bei C2),
  `rule` = `planning`, `target` = `planning.closure.dir`, `message` = Klartext
  der verletzten Bedingung (fehlender Abschnitt · Ist-/Soll-Satzzahl ·
  getroffene Floskel · getroffener Platzhalter).
  `line` = Zeile der Abschnitts-Überschrift (bzw. 1) — **außer** bei C4b: dort
  die Zeile des **Treffers**, weil dort die Reparatur liegt und der Abschnitt
  mehrzeilig ist.
  **Diagnose-only** (kein `--repair`-Hunk): eine Closure-Notiz schreibt der Autor.
  Ein Kandidat kann `closure-note-thin`, `closure-note-boilerplate` und
  `closure-note-placeholder` **nebeneinander** tragen (verschiedene
  Bedingungen), aber `closure-note-missing` schließt alle drei aus — ohne
  Abschnitt gibt es nichts zu messen.

Die Fähigkeit prüft **Struktur**, nicht Bedeutung: ob eine formal ausreichende
Notiz inhaltlich trägt, ist semantisch und ausdrücklich nicht zugesagt
([`DC-FA-PLAN-001`](lastenheft.md#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in)
§Out-of-Scope).

### DC-FA-STRUCT-001.a — Struktur-Invarianten innerhalb eines Dokuments (`structure`)

Das opt-in Modul `structure`
([`DC-FA-STRUCT-001`](lastenheft.md#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in))
prüft **hermetisch** je Regel eine Dokumentklasse. Es ist ein **Post-Pass** wie
`planning`: es scannt nicht den Markdown-Baum, sondern die von den Regel-Globs
getroffenen Dateien.

1. **Inert/Config.** Leere Regel-Liste ⇒ Modul inert (kein Befund, keine Datei
   geöffnet). **Exit 2** vor dem Lauf bei: Regel ohne `files`; ungültiges Glob in
   `files`/`exempt-paths`; weder `section` noch `section-pattern` gesetzt **oder**
   beide; `sections` weder `one` noch `each`; nicht kompilierendes
   `section-pattern`/`forbid-pattern`/`require-pattern`/`tasks-ignore-pattern`/`exempt-section-pattern`/`skip-pattern`;
   ein `tasks-ignore-pattern` **ohne** `max-tasks` oder ein `skip-allows-empty`
   **ohne** `skip-pattern` (halbe Aktivierung wie
   `table.order-column` ohne `table.order`); **explizit** gesetztes
   `min-sentences` < 1, `max-tasks` < 0 oder `max-lines` < 1; leerer Eintrag in `require-all`;
   **explizit leerer** `hint` oder einer aus lauter Whitespace; ein `hint` mit
   **Tab oder Zeilenumbruch** (das Ausgabeformat ist tab-getrennt und einzeilig);
   `table.order` außerhalb `asc`/`desc`; **explizit** gesetztes
   `table.order-column` < 1; `table.order-column` ohne `table.order`; ein
   `table` **ohne** `order` und ohne `column`-Eintrag; ein `table.column[].name`
   aus lauter Weißraum; derselbe `name` **zweimal** in einer Liste; ein Eintrag
   **ohne** jede der beiden Grenzen; **explizit** gesetztes
   `cell-max-chars`/`cell-min-chars` < 1; `cell-min-chars` > `cell-max-chars`.
   Ein **abwesender** Zahlen-Schlüssel ist kein Fehler, sondern „Bedingung
   aus" — die Unterscheidung „nicht gesetzt" vs. „auf 0 gesetzt" ist Teil der
   Zusage, sonst wäre die Null-Schwelle unerreichbar prüfbar.
   **Ebenfalls Exit 2, mit dem neuen Ort in der Meldung:** die fünf flachen
   Vorgänger-Schlüssel `table-order`, `table-column`, `cell-max-column`,
   `cell-max-chars` und `cell-min-chars` **auf Regel-Ebene**. Sie still zu
   ignorieren wäre der schlimmste Ausgang — die Zusage stünde in der
   Konfiguration und wirkte nicht.
2. **Kandidaten.** Die `files`-Globs werden gegen **Wurzel-relative Pfade über
   den gesamten Baum** ausgewertet — **unabhängig** von `scan.roots`/`scan.ignore`
   (die `SKIP_DIRS` gelten weiterhin). Eine Regel benennt ihre Dateien selbst;
   `structure` kennt deshalb **kein** `<modul>.scope`. Kandidaten sind **nur
   Markdown-Dateien** (Endungs-Menge des Scanners) und **keine Symlinks** (§1) —
   eine nur über einen Symlink erreichbare Datei prüft auch dieses Modul nicht.
   Abgezogen wird `exempt-paths`, danach `skip-pattern`: ein RE2 gegen den
   **rohen Datei-Inhalt** — eine Datei, auf die es passt, ist keine Kandidatin
   (etwa ein archivierter Stub, an seinem Marker erkannt). Eine **unlesbare**
   Datei bleibt Kandidatin und meldet `section-missing` auf sich (fail-closed), statt dass
   die Ausnahme sie still verschluckt; leer ist die Abwesenheit. **Grenze:** das
   Muster sieht den ganzen rohen Text, auch Codeblöcke und Zitate — eine Datei,
   die den Marker nur zitiert, fällt still aus der Prüfung. Die verbleibenden Dateien werden stabil sortiert geprüft
   ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)).
   **Null Kandidaten ⇒ `section-missing`** (`file` = der Glob, `line` = 1,
   `target` = die **Regel-Identität** aus `files` und Abschnitts-Selektor, damit
   zwei leer laufende Regeln über derselben Dateimenge nicht unter der
   Befund-Deduplikation zusammenfallen; identische Identität ⇒ Exit 2) —
   **auch dann, wenn erst `exempt-paths` oder `skip-pattern` die Menge geleert
   hat** (die Meldung
   nennt dann die Abzüge): sonst schaltete ein Ventil die Regel still ab
   (dieselbe Nullmengen-Logik wie bei den Anforderungsquellen der RTM).
   **Deklarierte Ausnahme:** Trägt die Regel `skip-allows-empty: true`, ist eine
   Menge, aus der `skip-pattern` mindestens eine Datei genommen hat und
   keine übrig lässt, **kein** Befund — der Ruhezustand eines Repos, dessen
   Dokumente alle archiviert sind. Ist schon der **Dateibaum** nicht lesbar, meldet
   **jede** Regel `section-missing` mit ihrer Identität (fail-closed) — ein
   leerer Befundsatz wäre von „alle Regeln erfüllt" nicht zu unterscheiden.
3. **Abschnitte finden.** Gesucht werden alle Zeilen, die (a) **außerhalb** eines
   Fenced-Code-Blocks liegen, (b) **echte ATX-Überschriften** nach der Lexik aus
   [`DC-FA-ANCH-001.a`](#dc-fa-anch-001a--github-slug-algorithmus) sind und
   (c) passen: bei `section` ist der Vergleichsgegenstand die **getrimmte
   Überschriften-Zeile einschließlich der `#`-Folge**, exakt; bei
   `section-pattern` dieselbe Zeile gegen RE2.
   **Abschnitts-Ausnahme, vor der Kardinalität.** Ist `exempt-section-pattern`
   gesetzt, werden die Treffer abgezogen, deren **rohe** (getrimmte)
   Überschriften-Zeile das Muster matcht — **dieselbe** Zeichenkette wie in (c),
   damit ein analog zu `section-pattern` geschriebenes Muster nicht still
   danebengreift. Bleiben **null** Treffer übrig ⇒ `section-missing`
   (`line` = 1), und die Meldung nennt `exempt-section-pattern` samt der Zahl
   der abgezogenen: dieselbe Nullmengen-Härte wie bei `exempt-paths` in
   Schritt 2, eine Granularitätsstufe tiefer. Dieser Befund trägt die
   **modul-eigene** Meldung auch dann, wenn die Regel einen `hint` führt: er
   gehört zur Klasse *„die Regel hat nicht gemessen"*, die vom verfassten
   Hinweis ausgenommen ist.
   **Ist `exempt-expect-count` gesetzt, tritt an die Stelle dieser Härte eine
   Zählung:** weicht die Zahl der tatsächlich abgezogenen Abschnitte von der
   deklarierten ab — in **beide** Richtungen und **unabhängig** davon, ob eine
   Restmenge bleibt —, entsteht `section-exempt-mismatch` (`line` = 1);
   stimmt sie, entsteht **kein** Befund, auch bei geleerter Menge. Dieser
   Befund ist **nicht** von `hint` ausgenommen: die Regel hat gemessen und
   eine Deklaration widerlegt. Der Abzug läuft **vor**
   Schritt 4, weil er die **Grundmenge** erklärt — was ausgenommen ist, kann
   `sections: one` nicht mehrdeutig machen. Ein **gesetztes**
   `exempt-section-pattern` geht in die **Regel-Identität** ein (`… :: ohne
   <muster>`): zwei Regeln über denselben Selektor, von denen eine einen
   Bestand ausnimmt, sind verschiedene Zusagen; ein **leeres** geht nicht ein,
   sonst änderte sich das `target` jeder Bestandsregel.
4. **Kardinalität** — `sections` entscheidet, wie viele Treffer erwartet werden:
   - **`one`** (Default): 0 ⇒ `section-missing` (`line` = 1); > 1 ⇒
     `section-ambiguous` (`line` = **zweiter** Treffer) und **Abbruch für diese
     Datei**, keine Bedingungs-Prüfung. Der Abbruch gilt der **Datei innerhalb
     dieser Regel** — andere Regeln und andere Dateien bleiben unberührt.
   - **`each`**: 0 ⇒ `section-missing` (`line` = 1); sonst wird **jeder** Treffer
     einzeln nach Schritt 5–6 geprüft. Mehrfachtreffer sind kein Befund.
5. **Bereinigen.** Je Abschnitt (Zeile **nach** der Überschrift bis zur nächsten
   echten Überschrift gleicher oder höherer Ebene bzw. Dateiende) werden die
   Fenced-Code-Blöcke entfernt **und die Inline-Code-Spans geleert** — dieselbe
   Vorverarbeitung wie im übrigen Scanner
   ([`DC-FA-LINK-001.a`](#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion)
   Schritte 1–2) und dieselbe wie beim Preset-Partner
   ([`DC-FA-PLAN-001.a`](#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning)
   Schritt C4). Alle Bedingungen arbeiten auf **diesem** Text — mit **vier**
   benannten Ausnahmen. **Drei lesen die rohen Abschnitts-Zeilen:** die
   Chronologie-Bedingung (`table.order`, Schritt 6), weil die Bereinigung
   Inline-Code leert und reale Schlüsselspalten genau dort stehen; die
   Zellenlängen-Bedingung (`table.column`, Schritt 6) aus demselben Grund; und
   die Bedingung über offene Task-Items (`max-open-tasks`, Schritt 6), weil die
   Inline-Code-Paarung **absatzweise** ist und ein einzelner überzähliger
   Backtick den Rest des Absatzes unsichtbar machte — für eine Zusage, die eine
   Closure-Vorbedingung trägt, ist das kein tragbarer Preis. **Die vierte**
   liest einen anderen Text: die Überschriften-Bedingung (`headings-match`,
   Schritt 6) die Überschriften selbst. Die Folge gehört
   dazugesagt: ein `forbid-pattern`, das auf ein Wort in Backticks zielt, trifft
   **nicht** — Inline-Code ist Code, kein Fließtext.
6. **Bedingungen prüfen**, jede optional, jede mit **eigenem** Grund-Code, damit
   zwei Verletzungen desselben Abschnitts nicht unter der Befund-Deduplikation
   (Datei, Zeile, Regel, Ziel, Grund) zusammenfallen:

   | Bedingung | erfüllt, wenn | sonst |
   |---|---|---|
   | `non-empty` | der bereinigte Text mindestens ein Nicht-Whitespace-Zeichen trägt | `section-empty` |
   | `min-sentences` | die Zahl der Satzende-Zeichen (`.`, `!`, `?`) ≥ Schwelle ist — gezählt wird nur, was **vor Whitespace oder Zeilenende** steht, wie beim Preset-Partner | `section-thin` |
   | `max-lines` | die Zahl der Zeilenumbrüche im **bereinigten** Abschnittstext ≤ Schwelle ist — **dieselbe Grundmenge wie `min-sentences`**: `SectionProse` entfernt Fenced-Code-Zeilen vollständig, sie zählen also nicht mit | `section-lines-exceeded` |
   | `max-tasks` | die Zahl der **Task-Items** ≤ Schwelle ist — abzüglich der von `tasks-ignore-pattern` getroffenen | `section-oversized` |
   | `max-open-tasks` | die Zahl der **offenen** Task-Items ≤ Schwelle ist — gezählt auf den **rohen** Abschnitts-Zeilen (nicht auf dem bereinigten Text) über dieselbe Task-Item-Lexik wie `max-tasks`, verengt auf die leere Box | `section-tasks-open` **je Item über der Schwelle, auf seiner Zeile**; die ersten `max-open-tasks` in Dokument-Reihenfolge melden nicht |
   | `open-tasks-require-marker` | **nur** wirksam, wenn `max-open-tasks` bereits Überschuss-Items meldet (sonst greift die Bedingung nicht — der Normalfall bleibt unberührt): die geforderte Marke (`hasMarker`-Form wie bei `require-all`) ist im durchsuchten Text vorhanden — **ohne** `open-tasks-require-marker-section` der bereinigte Text **desselben** Abschnitts, **mit** ihr die Vereinigung aller Abschnitte, deren rohe Überschriften-Zeile matcht (RE2, samt `#`-Folge, wie `section-pattern`) — dann entfallen **alle** `section-tasks-open`-Einzelbefunde dieses Abschnitts | fehlt sie (oder trifft `open-tasks-require-marker-section` keinen Abschnitt) ⇒ **ein** `section-open-tasks-marker-missing` **statt** der Einzelbefunde, `line` = Überschriftszeile |
   | `forbid-pattern` | das Muster **nicht** matcht | `section-forbidden` |
   | `require-pattern` | das Muster matcht | `section-pattern-missing` |
   | `require-all` | **jede** Marke vorhanden ist | `section-marker-missing` |
   | `table.order` | jede zusammenhängende Tabelle des Abschnitts in der Schlüsselspalte nicht-strikt monoton ist **und** mindestens eine Datenzeile existiert | `section-unordered` |
   | — (dieselbe Bedingung) | jede Schlüsselzelle typisierbar ist und den Typ ihres typisierbaren **Vorgängers** fortführt (Paar-Lesart; nach jedem Befund setzt der Vergleich neu auf) | `section-cell-untyped` |
   | `headings-match` | **jede** Überschrift der Ebene `headings-level` **innerhalb** des Abschnitts matcht das Muster (geprüft wird ihr **Text**) | `section-heading-mismatch` je verletzender Überschrift, `line` = ihre Zeile |
   | `table.column[].name` | **jede** Zelle der über ihren **Kopfzeilen-Namen** benannten Spalte höchstens `cell-max-chars` **Zeichen** trägt | `section-cell-oversized` je zu langer Zelle, `line` = ihre Zeile |
   | — (dieselbe Bedingung) | **jede** dieser Zellen mindestens `cell-min-chars` Zeichen trägt — die leere eingeschlossen | `section-cell-undersized` je zu kurzer Zelle, `line` = ihre Zeile |
   | — (dieselbe Bedingung) | die benannte Spalte adressierbar ist: mindestens eine Tabelle des Abschnitts trägt den Namen **genau einmal** in der Kopfzeile, und jede Datenzeile reicht bis zu ihr | `section-column-missing` |

   **Überschriften-Bedingung** (`headings-match`): sie ist neben `table.order`
   die **zweite**, die nicht auf dem bereinigten Abschnitts-Text arbeitet —
   sie liest die Überschriften selbst, mit **derselben** Erkennung, die den
   Abschnitt findet (Schritt 3): ATX, beliebig viel führender Weißraum,
   Leerzeichen **oder** Tab als Trenner, außerhalb von Fenced-Code. Geprüft
   wird der **Überschriften-Text** (ohne `#`-Folge, getrimmt) — nicht die rohe
   Zeile, damit das Muster die Ebene nicht mitkodieren muss; die Ebene ist
   `headings-level` (Default: Ebene des Abschnitts + 1). Der Bereich sind die
   Zeilen **zwischen** der Abschnitts-Überschrift und dem Abschnitts-Ende
   (Schritt 5). Je verletzender Überschrift **ein** Befund auf **ihrer** Zeile
   — die übrigen Bedingungen melden am Abschnittskopf, weil ihre Aussage dem
   Abschnitt gilt; diese gilt einer Überschrift. **Grenzen:** trägt der
   Abschnitt keine Überschrift der geprüften Ebene, entsteht kein Befund (die
   Aussage ist vacuously wahr); ein `headings-level` **flacher** als der
   Abschnitt kann in ihm nicht vorkommen, weil der Abschnitt dort endet.

   **Task-Item** ist eine Zeile, die — nach optionalem Whitespace — mit einem
   Listen-Marker (`-`, `*`, `+` oder `<ziffern>.`), Whitespace und `[ ]` bzw.
   `[x]`/`[X]` beginnt.
   **Task-Item-Ausnahme** (`tasks-ignore-pattern`): getroffene Items zählen
   **nicht** mit. Der Vergleichsgegenstand ist der **getrimmte Item-Text hinter
   dem Marker** — nicht die Zeile: gegen die Zeile bezeichnete `^` immer den
   Listen-Marker, und die **verankerte** Muster-Form wäre unschreibbar. Das ist
   die bewusste Asymmetrie zu `exempt-section-pattern`, das die **rohe**
   Überschriften-Zeile sieht; dort gibt es mit `section-pattern` einen
   Bezugspunkt, hier gibt es keinen. Gelesen wird der **bereinigte** Text aus
   Schritt 5 — die Folge gehört dazugesagt: ein Muster, das auf einen Ausdruck
   in **Backticks** zielt, trifft Leerzeichen. Ist der Schlüssel gesetzt, nennt
   die `section-oversized`-Meldung die Zahl der ignorierten Items — **auch bei
   null**, weil ein Muster ohne Treffer eine Zusage ist, die nicht wirkt; ohne
   den Schlüssel bleibt die Meldung **unverändert**. Die Sichtbarkeit hat
   **zwei** Grenzen: sie greift, **solange die Regel meldet** (wer so breit
   ignoriert, dass die Schwelle nie fällt, sieht nichts), und ein **`hint`**
   derselben Regel **ersetzt** die Meldung samt der Zahl — er gewinnt gegen
   jede modul-eigene Meldung einer verletzten Bedingung.
   **Marke `M` vorhanden** heißt: eine Zeile beginnt — nach optionalem
   Listen-Marker und Whitespace — mit einem **hervorgehobenen Textlauf**
   (`**…**`), dessen Inhalt mit `M` anfängt und dort **endet oder mit einem
   nicht-alphanumerischen Zeichen weitergeht**. Alphanumerisch heißt hier
   **unicode-weit** (Buchstabe oder Ziffer beliebiger Schrift): in
   `- **Ergebnisüberblick:**` setzt das `ü` den Textlauf fort, die Marke
   `Ergebnis` ist damit **nicht** erfüllt.
   Das ist bewusst ein **anderer** Wort-Begriff als bei der Floskel-Prüfung des
   Preset-Partners ([`DC-FA-PLAN-001.a`](#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning)
   Schritt C4, ASCII einschließlich `_`): die Floskel vergleicht eine
   **konfigurierte Phrase** in Fließtext, die Marke einen **Feldnamen** in einer
   Auszeichnung — ein Umlaut setzt hier ein Wort fort, dort beendet er eines,
   und ein Unterstrich umgekehrt. Damit gelten `- **M:**`,
   `**M:**` und `- **M (Zusatz):**` als Treffer, `M` im Fließtext nicht.
   `forbid-pattern`/`require-pattern` matchen gegen den **gesamten** bereinigten
   Abschnitts-Text; `^`/`$` binden dort an Text-, nicht an Zeilen-Grenzen (wer
   Zeilen meint, schreibt `(?m)`).

   **Chronologie-Monotonie (`table.order`)** — die eine Bedingung, die die
   **rohen** Abschnitts-Zeilen liest (benannte Ausnahme aus Schritt 5):
   - **Datenzeilen bestimmen:** Tabellenzeilen sind die Zeilen des Abschnitts,
     die die geteilte Tabellenzeilen-Lexik bejaht (führendes `|` **außerhalb**
     von Fenced-Code — dieselbe Antwort wie bei den Modulen `targets` und
     `planning`); die GFM-**Trennzeile** und die **Kopfzeile** unmittelbar davor
     deklarieren keine Daten. **Zusammenhängende** Folgen von Tabellenzeilen
     bilden je eine Tabelle; jede Tabelle wird für sich geprüft.
   - **Schlüssel typisieren:** je Datenzeile die Zelle `table.order-column`
     (1-basiert; Zellen = Split der rohen Zeile an `|` nach Trim der
     Rand-Pipes). Getypt wird der **erste** Treffer zweier Muster in der rohen
     Zelle: ISO-Datum (`JJJJ-MM-TT`) oder Punkt-Version (optionales `v`,
     mindestens zwei numerische Segmente; Vergleich segmentweise numerisch, bei
     gleichem Präfix ist die kürzere Segmentfolge kleiner; ein Segment
     außerhalb des Zahlbereichs ist **nicht typisierbar** — Befund statt
     stillem Kleinst-Vergleich). Kein Treffer, zu wenige Zellen oder ein
     anderer Typ als beim typisierbaren Vorgänger ⇒ `section-cell-untyped` an
     dieser Zeile; der Vergleichs-Anker wird nach **jedem** Befund
     zurückgesetzt und setzt beim nächsten typisierbaren Nachbar-Paar wieder
     auf — die gesunde Folge-Zeile hinter einer Misch-Zelle meldet **nicht**.
   - **Ordnung prüfen:** benachbarte typisierbare Datenzeilen derselben Tabelle
     müssen **nicht-strikt** monoton in Richtung `table.order` liegen (`asc`:
     Schlüssel ≥ Vorgänger; `desc`: ≤). Jede brechende Zeile ⇒
     `section-unordered` an ihrer Zeile. **Null Datenzeilen im Abschnitt** ⇒
     `section-unordered` als Leerlauf-Befund an der Abschnitts-Überschrift —
     die Bedingung zu setzen ist die Behauptung, dass hier eine chronologische
     Tabelle steht (dieselbe Doppel-Rolle wie `section-missing` beim
     Kandidaten-Leerlauf in Schritt 2).

   **Zellenlänge (`table.column`)** — die **zweite**
   Bedingung auf den rohen Abschnitts-Zeilen, und die einzige, die ihre Spalte
   über einen **Namen** statt über eine Position adressiert:
   - **Je Eintrag ein Lauf.** `table.column` ist eine **Liste**; jeder Eintrag
     ist eine eigene Zusage über **eine** Spalte und wird unabhängig
     ausgewertet, in Listen-Reihenfolge. Das Befund-Ziel trägt die Spalte
     (`… :: Spalte <name>`) — ohne diesen Zusatz fielen zwei Befunde derselben
     Zeile mit demselben Grund-Code unter die Deduplikation zusammen.
   - **Spalte binden, je Tabelle.** Die Datenzeilen-Bestimmung ist dieselbe wie
     bei `table.order` (geteilte Tabellenzeilen-Lexik, Kopf-/Trennzeile
     deklarieren keine Daten, zusammenhängende Folgen sind je eine Tabelle).
     Für jede Tabelle wird der `name` des Eintrags gegen die **getrimmten Zellen der
     Kopfzeile** verglichen: **genau ein** Treffer bindet die Spaltenposition;
     **kein** Treffer macht die Tabelle für diese Bedingung irrelevant (kein
     Befund — eine Nebentabelle im selben Abschnitt schaltet die Messung nicht
     ab); **mehr als einer** ⇒ `section-column-missing` auf der **Kopfzeile**,
     denn welche der beiden Spalten gemeint ist, sagt die Konfiguration nicht.
     Eine Tabelle **ohne** Kopf-/Trennzeile bindet nichts.
   - **Messen.** Je Datenzeile einer bindenden Tabelle: die Zelle an der
     gebundenen Position, **getrimmt**, gezählt in **Zeichen** (Unicode-Runen,
     nicht Bytes). Weniger als `cell-min-chars` ⇒ `section-cell-undersized`,
     mehr als `cell-max-chars` ⇒ `section-cell-oversized`, jeweils an
     **dieser** Zeile — dort ist die Reparatur. Die Untergrenze wird **zuerst**
     geprüft; beide zugleich sind am Config-Rand ausgeschlossen. Eine
     Datenzeile mit **zu wenigen Zellen** ⇒ `section-column-missing` an dieser
     Zeile: Befund statt stillem Übersprung, sonst schaltete eine kaputte Zeile
     die Messung wortlos ab.
   - **Eine Obergrenze allein lässt die leere Zelle durch** — 0 Zeichen liegen
     unter jeder Schwelle. Wer zusagt, dass eine Spalte *gefüllt* ist, sagt das
     mit `cell-min-chars`; die beiden Grenzen tragen **eigene** Grund-Codes,
     weil die Reparatur eine andere ist (ausfüllen statt kürzen).
   - **Zelle ist, was der Leser sieht.** Die Zerlegung ist die **geteilte**
     Zell-Antwort des Produkts: escape- und backtick-bewusst — `\|` ist ein
     Zeichen der Zelle und **kein** Zelltrenner, und es zählt als **eines**.
     Diese Antwort teilt sich die Bedingung mit `table.order`, `planning.waves`
     und den header-gebundenen Tabellen-Lesern
     ([`DC-FA-REQ-001`](lastenheft.md#dc-fa-req-001--anforderungsquellen-als-headings-oder-tabellen)).
   - **Leerlauf.** Bindet **keine** Tabelle des Abschnitts die Spalte ⇒
     `section-column-missing` an der Abschnitts-Überschrift. Die Bedingung zu
     setzen **ist** die Behauptung, dass es diese Spalte gibt — dieselbe
     Doppel-Rolle wie beim Chronologie-Leerlauf.
   - **Grenze, benannt statt zugesagt:** gemessen wird die Zelle, **wie sie
     dasteht** — Markdown-Syntax eingeschlossen. Eine Zelle, die aus einem
     einzigen langen Link besteht, ist lang, auch wenn ihr sichtbarer Text kurz
     ist; wer eine Link-Spalte begrenzen will, misst etwas anderes, als er
     meint.

   **Offene Task-Items (`max-open-tasks`)** — die **dritte** Bedingung auf den
   rohen Abschnitts-Zeilen, und die einzige, die dort gegen die
   Inline-Code-Bereinigung entscheidet:
   - **Warum roh.** Die Bereinigung paart Inline-Code **absatzweise**; ein
     einzelner überzähliger Backtick macht damit den Rest des Absatzes
     unsichtbar. Für Prosa ist dieser Preis richtig (Schritt 1); für eine
     Zusage, die eine Closure-Vorbedingung trägt, ist er es nicht.
   - **Lexik aus dem Modul.** Erkannt wird über dieselbe Task-Item-Antwort, die
     `max-tasks` zählt — alle vier Listen-Marker, führender Whitespace, Space
     **oder** Tab als Trenner —, verengt auf die **leere** Box. Es gibt **kein**
     zweites Muster: die Box liest sich aus dem Treffer des ersten, sonst
     driftete ein wörtliches Präfix beim ersten Zusatz still auseinander.
   - **Fence bleibt außen vor.** Die Zeilen-Auswahl ist die geteilte
     fence-bewusste (Schritt 1) — ein Dokument, das **über** Task-Items
     schreibt, illustriert sie im Fenced-Block.
   - **Ein Befund je Item, auf seiner Zeile.** Die ersten `max-open-tasks`
     offenen Items in **Dokument-Reihenfolge** sind erlaubt und melden nicht;
     gemeldet wird der Überhang. Sonst meldete eine Verletzung auch die
     erlaubten Items, und keiner der Befunde wäre die Reparaturstelle.
   - **Abschnittsgrenze.** Gezählt wird bis zur nächsten Überschrift derselben
     oder höherer Ebene, nicht dateiweit. **Folge bei `sections: each` über
     einen Selektor, der mehrere Ebenen trifft:** die Abschnitte
     **überlappen** — ein Item unter einer tieferen Überschrift zählt für
     **beide**, und der Befund des äußeren Abschnitts kann damit auf einer
     Zeile liegen, deren eigener Abschnitt die Schwelle einhält. Das gilt für
     jede Bedingung dieses Moduls gleich und ist eine Eigenschaft der
     Selektor-Wahl, keine dieser Bedingung.
   - **Grenze, benannt statt zugesagt:** eine **einzeilige** Inline-Code-Spanne
     meldet **nicht** — das Muster ist zeilen-verankert, und der Backtick steht
     vor dem Listen-Marker; eine **mehrzeilige** zählt mit. Ein Task-Item im
     Blockquote (`> - [ ]`) und eine Box mit Tabulator (`- [\t]`) zählen für
     **keine** der beiden Bedingungen — Eigenschaft der geteilten Lexik.
   - **Die stille Grenze: ein vergessener Schluss-Fence blendet alles Folgende
     aus.** Die Zeilen-Auswahl aus Schritt 1 gilt bis Dateiende, wenn kein
     Schluss kommt; ein offenes Item dahinter wird nicht mehr gesehen, und die
     Bedingung meldet grün, ohne geprüft zu haben. **Die rohe Lesung behebt das
     nicht** — sie löst den Inline-Code-Ausfall, nicht den Fence-Ausfall. Den
     Fall meldet `fence-unclosed`
     ([`DC-FA-SPAN-001`](lastenheft.md#dc-fa-span-001--markdown-span-artefakte-modul-spans-opt-in)),
     also ein **anderes** Modul; wer diese Bedingung als Vorbedingung eines
     Übergangs führt, fährt beide im selben Profil.
7. **Befund-Form.** `file` = die geprüfte Datei (bzw. der Glob in Schritt 2),
   `rule` = `structure`, `target` = die **Regel-Identität** (`files`-Glob und
   Abschnitts-Selektor), `line` = Zeile der Abschnitts-Überschrift (bzw. 1) —
   **außer** bei den Bedingungen, deren Aussage einer einzelnen Zeile gilt:
   `table.order`, `headings-match`, `table.column` und `max-open-tasks` melden
   auf **der Zeile, an der repariert wird** (brechende Datenzeile, Überschrift,
   zu lange Zelle bzw. Kopfzeile, offenes Task-Item). Die ersten drei fallen bei
   ihrem **Leerlauf** auf die Abschnitts-Überschrift zurück; `max-open-tasks`
   hat **keinen** Leerlauf-Fall — null offene Items sind die Erfüllung der
   Bedingung, keine Behauptung über den Abschnitt.
   Die Identität im `target` ist konstitutiv: die Deduplikation vergleicht
   (Datei, Zeile, Regel, Ziel, Grund), und ohne sie verlöre man je Datei den
   Befund der zweiten Regel. **Diagnose-only** (kein `--repair`-Hunk).
8. **Determinismus/Read-only.** Identischer Arbeitsbaum ⇒ identischer, stabil
   sortierter Befundsatz; nur lesend, netzlos
   ([`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
   Ohne aktives `structure` ist der Befundsatz byte-identisch.

**Die Closure-Note-Struktur ist ein Preset dieser Schritte im Modus `one`.** Die
Schritte C3–C5 von
[`DC-FA-PLAN-001.a`](#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning)
sind dieselbe Mechanik mit fester Bedingungs-Auswahl und eigenen Grund-Codes;
beide teilen Abschnitts-Findung, Kardinalitäts-Behandlung, Bereinigung und
Zählung. Eine Änderung an einer der beiden Stellen ohne die andere ist ein
Spezifikations-Bug; ein Akzeptanzkriterium beider Anforderungen hält sie
zusammen.

### DC-FA-TRK-001.a — Getrackt-Status auflösbarer Referenz-Ziele (`tracked`)

Opt-in-Prüfung **je gescannter Quell-Datei** ([`DC-FA-TRK-001`](lastenheft.md#dc-fa-trk-001--getrackt-status-auflösbarer-referenz-ziele-modul-tracked-opt-in)):
prüft die **Datei-Ebene** der aufgelösten repo-internen Link-/Bild-Ziele
gegen den **git-Index** — dieselbe Auflösungs-**Mechanik** wie
[`DC-FA-LINK-001`](lastenheft.md#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links),
aber **unabhängig** von der Aktivierung des Moduls `links` (ein fokussierter
`--enable tracked`-Lauf prüft vollständig). Die dritte Nutzung des VCS-Ports
(`vcs`: Range-Diff, `commits`: Commit-Messages, `tracked`: Index), diesmal
**ohne** Range/`--staged`; die Index-Menge wird **einmal je Lauf** geladen.

1. **Aktivierung/fail-closed.** Nur bei explizit aktiviertem `tracked`. Aktiv,
   aber kein lesbares `.git` unter der Repo-Wurzel ⇒ **Exit 2** mit
   stderr-Hinweis (kein stilles Grün). Ohne aktives `tracked` ist der Befundsatz
   byte-identisch und `.git` wird nicht gelesen.
2. **Index-Menge.** Der VCS-Port liefert die Menge der **getrackten Pfade**
   (git-Index des Arbeitsbaums; eine gestagte, noch nie committete Datei ist
   enthalten — der Index ist die Wahrheit, keine `.gitignore`-Interpretation).
3. **Kandidaten.** Alle **erfolgreich aufgelösten, existierenden**
   repo-internen **Datei**-Ziele der gescannten Quell-Dateien (Fragment/Anker
   wird verworfen; Bild-Ziele eingeschlossen). **Kein** Kandidat sind:
   Verzeichnis-Ziele (der Index führt nur Dateien), Symlink-Referenzen (Ziel
   ist oder durchläuft einen Symlink — kategorisch
   [`DC-FA-LINK-002`](lastenheft.md#dc-fa-link-002--symlink-ablehnung)-Domäne;
   der Index führt den realen Pfad, nicht den Alias) und nicht existierende
   Ziele — deren Befund bleibt `target-missing`
   ([`DC-FA-LINK-001`](lastenheft.md#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links),
   **kein Doppelbefund** — Prinzip von
   [`DC-FA-PIN-001`](lastenheft.md#dc-fa-pin-001--content-pin-gegen-inhaltlichen-drift-modul-pins-opt-in)).
   Der Modul-Scope ([`DC-FA-CONF-002`](lastenheft.md#dc-fa-conf-002--modul-lokaler-scan-scope))
   gilt für die **Quell**-Dateien wie bei jedem Modul.
4. **Ventil.** Matcht der aufgelöste Zielpfad ein `tracked.exempt-targets`-Glob
   (`matchGlob`, wie `scan.ignore`), wird die Referenz übersprungen —
   **referenz-weit** (analog `codepaths.ignore-refs`), für absichtlich
   untrackte Ziele. Jedes Glob wird config-zeitig **segmentweise** validiert
   (ungültig/leer ⇒ Exit 2 — kein still wirkungsloses Ventil).
5. **Vergleich.** Ziel existiert ∧ Pfad ∉ Index ⇒ Grund-Code `target-untracked`.
   Befund: `file`/`line` = Quell-Datei/Link-Zeile, `target` = der **aufgelöste**
   Zielpfad (dieselbe Form, die das Ventil matcht — nicht die rohe
   Link-Schreibweise), `message` benennt, dass das Ziel auf einem frischen Klon fehlt
   (untracked/gitignoriert). **Diagnose-only** (kein `--repair`-Hunk; `git add`
   bzw. Committen ist eine menschliche Entscheidung). Pro Referenz maximal ein
   Befund; mehrere Referenzen auf dasselbe untrackte Ziel melden je Referenz
   (Zeilen-genau, wie `target-missing`).
6. **Determinismus/Read-only.** Identischer Arbeitsbaum + identischer Index ⇒
   identischer Befundsatz ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus));
   `.git` wird ausschließlich gelesen, kein Netz, kein Schreiben
   ([`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)
   in der `vcs`-Lesart: erweiterte, aber lokale/lesende Eingabe).

### DC-FA-TGT-001.a — Deklarations-Konsistenz Doku und Build-Targets (`targets`)

Das Modul `targets`
([`DC-FA-TGT-001`](lastenheft.md#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in))
ist opt-in und prüft **hermetisch** (Filesystem-Port `ReadFile`, **kein** git,
**kein Ausführen** des Makefile, **kein** Netz), ob die in der Doku als
` `make X` ` behaupteten Build-Targets und die real definierten Makefile-Regeln
übereinstimmen. Wie `planning` ein **Post-Pass**, der nicht den Markdown-Baum
scannt, sondern **deklarierte** Dateien liest:

1. **Inert/Config/fail-closed.** Leeres `targets.makefiles` ⇒ Richtungen 1 und 2 inert
   (keine Regelmenge; Schritt 5a läuft unabhängig davon). Sonst wird jede konfigurierte Datei
   (Wurzel-relativ, innerhalb der Repo-Wurzel) gelesen; eine fehlende/unlesbare
   konfigurierte Datei ⇒ **Exit 2** mit stderr-Hinweis (kein stilles Grün).
   **Richtung 1** (Schritt 4) läuft nur bei nicht-leerem `targets.doc-tables`,
   **Richtung 2** (Schritt 5) nur bei nicht-leerem `targets.authority` — die
   beiden Richtungen sind voneinander unabhängig.
1a. **Makefile-Quellen auflösen.** Ein `targets.makefiles`-Eintrag ohne
   Glob-Zeichen (`*`, `?`, `[`) ist ein wörtlicher Pfad. Ein Eintrag mit
   Glob-Zeichen ist ein Muster. Sein **festes Verzeichnis-Präfix** sind die
   führenden Segmente ohne Glob-Zeichen, ohne das letzte Segment (leer ⇒
   Repo-Wurzel). Gesucht wird nur, wenn **jede** Komponente des Präfixes
   einzeln ein echtes Verzeichnis ist (`Kind` je Komponente); ist eine davon
   ein Symlink, eine Datei oder fehlt sie, gibt es keine Treffer. Ab dem
   Präfix wird rekursiv gewandert: ein Unterverzeichnis mit SKIP_DIRS-Namen
   wird nicht betreten (auch wenn das Muster den Namen nennt — im Präfix
   selbst gilt das nicht), ein Symlink-Verzeichnis ebenso wenig. Eine Datei
   trifft, wenn `matchGlob` (segmentweise, `**` für beliebig viele Segmente,
   wie `scan.ignore`) ihren Pfad akzeptiert; ein **Symlink**, den das Muster
   trifft, ist **Exit 2** mit dem Hinweis, ihn wörtlich einzutragen. Die
   Treffer eines Musters werden lexikographisch sortiert; die aufgelöste
   Liste folgt der Konfigurations-Reihenfolge, eine Datei steht nur bei
   ihrer **ersten** Nennung — verglichen über den bereinigten Pfad
   (`path.Clean`), gelesen und gemeldet in der Form der ersten Nennung. Ein
   Muster **ohne Treffer** ⇒ **Exit 2** mit stderr-Hinweis auf das Muster;
   ein Lesefehler beim Prüfen des Präfixes oder beim Wandern ⇒ Exit 2 mit
   seiner Ursache. Die Auflösung ist unabhängig von `scan.roots`/`scan.ignore`.
2. **Makefile-Regelmenge.** Aus jeder aufgelösten Makefile-Datei (Schritt 1a) werden die
   Regelnamen extrahiert: eine Zeile, die am **Zeilenanfang** mit einem oder
   mehreren durch Leerzeichen getrennten Namen (`[A-Za-z][A-Za-z0-9_-]*`)
   gefolgt von `:` beginnt, wobei nach dem `:` **kein** `=` folgt (Zuweisungen
   `X :=`/`X ?=` ausgenommen) und kein Name mit `.` beginnt (`.PHONY`/
   `.DEFAULT_GOAL` ausgenommen). Pattern-Rules (`%`), variabel benannte und über
   `include` eingezogene Targets sind **kein** Kandidat — rein statische
   Zeilen-Heuristik, in Parität zum abgelösten `tools/gate-consistency.sh`.
3. **Dokumentierte-Target-Menge (Tabellen-Scoping).** Aus jeder Doku-Datei
   werden ` `make X` `-Tokens (`X` = `[a-z][a-z0-9_-]*`, in Parität zum Skript)
   **ausschließlich aus Tabellenzeilen außerhalb von Fenced-Code** extrahiert
   (ein Beispiel-Block, der eine Ziel-Tabelle zeigt, dokumentiert nichts) — eine Tabellenzeile ist eine
   Zeile, deren **erstes Zeichen** ein Pipe `|` ist (**Spalte 0**, in Parität zu
   `grep -E '^\|'`; **Einrückung zählt nicht**). Prosa-Erwähnungen (z. B.
   „Richtig: ` `make gates` `") zählen **nicht**, sonst entstünden aus
   entfernten, nur in Prosa erwähnten Targets spuriöse `gate-phantom`.
4. **Richtung 1 (Phantom).** Für jede `targets.doc-tables`-Datei: jedes
   dokumentierte ` `make X` `, dessen `X` **nicht** in der Makefile-Regelmenge
   (Schritt 2) ist ⇒ Grund-Code `gate-phantom`. Befund: `file`/`line` =
   Doku-Datei/Tabellenzeile, `target` = `X`, `message` = dokumentiertes Target
   ohne Makefile-Regel.
5. **Richtung 2 (undokumentiert).** `targets.authority` ist ein Pfad oder
   eine Liste wörtlicher Pfade, auch mit Glob-Zeichen. Die String-Form
   dekodiert als String (Null ⇒ leer, Alias aufgelöst); ein leerer Pfad
   bzw. eine leere Liste ⇒ Richtung 2 entfällt. Listenelemente werden je
   Knoten geprüft (der YAML-Decoder verwirft Null-Elemente sonst still): ein
   leeres, Null- oder Nicht-Skalar-Element ⇒ Exit 2 beim Laden, mit Zeile.
   Jede Datei wird gelesen — eine
   fehlende ⇒ Exit 2 —, eine doppelt genannte (gleicher bereinigter Pfad)
   einmal; die dokumentierte Menge ist die **Vereinigung** ihrer
   Tabellen-Targets (Schritt 3). Jede Makefile-Regel `X` (Schritt 2), die
   **nicht** in `targets.exempt-targets` steht und **nicht** in dieser
   Vereinigung enthalten ist ⇒ Grund-Code `gate-undocumented`; ein Target in
   mehreren Autoritäts-Dateien ist für diesen Grund-Code kein Befund (Schritt
   5a prüft das opt-in). Befund: `file`/`line` =
   Makefile/Regelzeile, `target` = `X`, `message` = „Makefile-Regel `X` ohne
   Deklaration in der Autoritäts-Doku `<datei>`" bei **einer** Datei (Wortlaut
   der bisherigen String-Form), „… in einer der Autoritäts-Dokus `<a>, <b>`"
   bei mehreren (Konfigurations-Reihenfolge).
5a. **Disjunktheit (opt-in).** Nur bei `targets.authority-disjoint: true` und
   mindestens zwei verschiedenen Autoritäts-Dateien (bereinigter Pfad; ein
   Symlink-Alias zählt als zweite Datei); **unabhängig** von
   `targets.makefiles` — der Schritt läuft auch, wenn Richtungen 1 und 2
   inert sind. Die Dateien werden in Konfigurations-Reihenfolge gelesen;
   gezählt werden nur **führende** Tabellen-Targets: ein ` `make X` ` in der
   **ersten Zelle** der Tabellenzeile (Zell-Zerlegung wie `structure`,
   escape- und backtick-bewusst). Ein Vorkommen in einer anderen Zelle führt
   kein Target. Die erste führende Nennung bestimmt die Heimat-Datei; jede
   führende Zeile in einer **anderen** Datei ⇒ Grund-Code
   `gate-declared-twice`, Befund: `file`/`line` = diese Datei/Tabellenzeile,
   `target` = `X`, `message` = „Target `X` steht in mehr als einer
   Autoritäts-Doku (zuerst in `<heimat>`)". Führende Zeilen in der
   Heimat-Datei selbst zählen nicht; `targets.exempt-targets` wirkt hier
   nicht. Ohne Schalter entfällt der Schritt.
6. **Diagnose-only / Determinismus / Read-only.** Kein `--repair`-Hunk;
   identischer Arbeitsbaum ⇒ identischer Befundsatz
   ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)), nur lesend, netzlos,
   ohne Schreiben
   ([`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
   Ohne aktives `targets` ist der Befundsatz byte-identisch. Befunde entstehen
   **je Vorkommen** (mehrere Tabellenzeilen bzw. Regelzeilen mit demselben Namen
   ⇒ je ein Befund an seiner Datei:Zeile) — dieselbe **Detektion** wie das
   abgelöste `tools/gate-consistency.sh`, aber ohne dessen `sort -u`-Namens-
   Deduplizierung (fundstellen-präzise statt namens-eindeutig).

### DC-FA-SRC-001.a — Upstream-Content-Drift externer Quellen (`sources`)

Das Modul `sources`
([`DC-FA-SRC-001`](lastenheft.md#dc-fa-src-001--upstream-content-drift-externer-quellen-modul-sources-opt-in-netz))
ist opt-in und — neben `external` — die einzige Netz-Tür
([`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
Es prüft den **Inhalt** einer auf einen `sha256` gepinnten externen Quelle
(Content-Hash), nicht bloße Erreichbarkeit (`external`) und nicht ein
repo-internes Ziel (`pins`). **Post-Pass** nach dem Datei-Scan (wie `external`)
über die eingesammelten Pins:

1. **Aktivierung/Sammeln.** Nur bei explizit aktiviertem `sources`. Beim Scan
   werden zwei Pin-Quellen gesammelt: (a) **Marker**
   `<!-- source-pin: [zip] sha256:<hex> -->` (das optionale Schlüsselwort `zip`
   markiert ein Archiv, parallel zu `unpack: zip`), gebunden an den **unmittelbar
   links** stehenden `http(s)`-Link derselben Zeile — bei mehreren Links den
   nächstgelegenen; ohne vorausgehenden `http(s)`-Link inert. Und (b) die
   **Config**-Einträge `sources[]`. Beide ergeben je einen Pin
   `{url, sha256, unpack ∈ {none, zip}}`. `sources` akzeptiert **keinen**
   `sources.scope` (die Config-Fläche ist eine bare Liste); die Marker-Sammlung
   nutzt den **globalen** Scan-Scope — bewusste Ausnahme zu
   [`DC-FA-CONF-002`](lastenheft.md#dc-fa-conf-002--modul-lokaler-scan-scope)
   (`sources.scope` ⇒ Exit 2, unbekannter Schlüssel).
2. **fail-closed / Skopus.** Eine malformte Direktive (`source-pin` ohne
   `sha256:<hex>`) oder ein ungültiger Config-Eintrag (fehlende `url`/`sha256`,
   `url` nicht `http(s)`, `sha256` nicht genau 64 Hex-Zeichen, unbekanntes
   `unpack`) ⇒ **Exit 2** mit stderr-Hinweis (kein stilles Grün). Der `sha256`
   wird **case-insensitiv** geführt (Pin und errechneter Hash zu Kleinbuchstaben
   normalisiert). Ein **wohlgeformter** `source-pin` an einem repo-internen oder
   Nicht-`http(s)`-Link ist **inert** (kein Befund, kein `sources`-Kandidat —
   repo-interne Ziele sind `pins`/`links`-Domäne, kein Doppelbefund); die
   Direktive ist dort bewusst wirkungslos (mehrdeutig mit `pins`), **nicht**
   fail-closed.
3. **Fetch (begrenzt).** Je Pin wird die `url` über den Netz-Port geholt (GET;
   Timeout/Parallelität wie `external`; Redirects werden wie `external` bis zu
   **fünf** verfolgt, gehasht wird der Inhalt der **finalen** Antwort). Der Body
   wird nur bis zu einer festen Obergrenze gelesen (**≤ 64 MiB**). **Jeder** der
   folgenden Fälle ⇒ Grund-Code `source-unreachable` (Befund: `target` = URL,
   `message` benennt die Ursache), **ohne** Hash-Schritt: Netzfehler,
   HTTP-Status ≥ 400, Timeout, mehr als fünf Redirects, überschrittenes
   Body-Limit **oder** (bei `unpack: zip`) eine 2xx-Antwort, die **kein gültiges
   Zip** ist (Nicht-Zip / HTML-Fehlerseite / abgeschnittenes Archiv).
   „Unerreichbar" umfasst damit jede Lage, in der sich **kein** vergleichbarer
   Inhalt materialisieren lässt — bewusst getrennt von `source-drift` (Inhalt
   da, aber ≠ Pin).
4. **Hash (byte-genaues Content-Manifest).** `unpack: none` (Default): `sha256`
   über die **rohen Antwort-Bytes**, als Kleinbuchstaben-Hex. `unpack: zip`: die
   Antwort wird als Zip gelesen; **nur reguläre Datei-Einträge**
   (Verzeichnis-Einträge — Name endet auf `/` — ausgenommen).
   Zip-Bomben-/Ressourcen-Schutz: die **entpackte Gesamtgröße** ist auf
   **≤ 256 MiB** und die **Eintragszahl** auf **≤ 10 000** begrenzt;
   Überschreitung ⇒ `source-unreachable`. Das kanonische **Content-Manifest**
   ist byte-genau definiert:
   - je Datei-Eintrag eine Zeile `<hex>` + **zwei Leerzeichen** + `<pfad>`, wobei
     `<hex>` der `sha256` des **Eintrags-Inhalts** in Kleinbuchstaben-Hex ist und
     `<pfad>` der **volle Zip-interne Pfad** normalisiert (Backslashes → `/`,
     führendes `./` und `/` entfernt; **kein** Basisname — verschachtelte
     Verzeichnisse bleiben im Pfad, daher keine Basisnamen-Kollision);
   - die Zeilen **aufsteigend nach `<pfad>`** sortiert (byteweise, `LC_ALL=C` —
     **nicht** nach der ganzen Zeile; bei identischem `<pfad>` — Zip erlaubt
     Duplikate — sekundär nach `<hex>`, ein stabiler eindeutiger Tie-Break), je
     mit `\n` terminiert und konkateniert;
   - der Archiv-Hash ist der `sha256` dieser Manifest-Bytes (Kleinbuchstaben-Hex).

   Damit ist der Hash **reihenfolge-invariant** gegen die
   Zip-Eintrags-Reihenfolge und vollständig determiniert
   ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)). Er folgt
   **konzeptionell** dem committet-vendored `SHA256SUMS`-Muster (Per-Datei-Hash-
   Manifest), ist aber durch die Pfad-Sortierung und -Normalisierung
   **eigenständig** kanonisiert — **nicht** byte-identisch zur unsortierten
   `sha256sum <glob>`-Ausgabe.
5. **Vergleich.** Ist-Hash und Pin werden **case-insensitiv** (beide
   Kleinbuchstaben) verglichen. Gleich ⇒ kein Befund. Ungleich ⇒ Grund-Code
   `source-drift`; `message` führt den **vollständigen** Ist-`sha256` in
   Kleinbuchstaben (Re-Pin-Vorlage, schreibweisen-stabil). Befund-`file`/`line`:
   für einen **Marker-Pin** die Marker-Datei und -Zeile; für einen **Config-Pin**
   `file` = die **tatsächlich geladene** Konfigurationsdatei (konventionell
   `.d-check.yml`, unter `--config` die dort genannte —
   [`DC-FA-CLI-012.a`](#dc-fa-cli-012a--konfigurations-pfad---config) Schritt 6)
   und `line` = die Zeile des `url`-Feldes des Eintrags
   (die YAML-Dekodierung führt sie; sonst `1`); `target` = URL. **Diagnose-only**
   (kein `--repair`-Hunk — ein Re-Pin ist eine menschliche Entscheidung).
6. **Determinismus/Read-only.** Identische Antwort-Bytes ⇒ identischer
   Hash/Befund ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)); das
   geprüfte Repository wird nie geschrieben, Netz nur zu den explizit gepinnten
   `url` ([`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)
   — die zweite, wie `external` opt-in netz-öffnende Ausnahme).

Die Grund-Codes `source-drift`/`source-unreachable` landen mit der
Modul-Implementierung in [§4](#4-grund--und-fehler-codes)
(AllReasons-↔-§4-Lockstep).

### DC-FA-WF-001.a — Deklarations-Konsistenz von Workflow-Referenzen (`workflows`)

Verfeinert [`DC-FA-WF-001`](lastenheft.md#dc-fa-wf-001--deklarations-konsistenz-von-workflow-referenzen-modul-workflows-opt-in).
Das Modul ist **hermetisch** (nur Filesystem-Port, kein git, kein Netz) und
**opt-in**.

1. **Inert/Config.** Ohne `workflows.dir` ist das Modul inert: **keine** Datei
   wird geöffnet, der Befundsatz ist byte-identisch
   ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)). **Exit 2** vor dem
   Lauf bei: `workflows.dir` aus lauter Weißraum; ungültiges Glob in
   `workflows.exempt-paths`.
2. **Kandidaten.** Alle Dateien **unmittelbar** in `workflows.dir` mit der
   Endung `.yml` **oder** `.yaml` — beide, weil CI-Systeme beide lesen und ein
   Glob auf nur eine ein stiller Grün-Pfad wäre. Unterverzeichnisse zählen
   nicht (ein Workflow-Verzeichnis ist flach). Abgezogen wird
   `exempt-paths`. Stabil sortiert geprüft. **Null Kandidaten ⇒ Befund**
   `uses-pin-missing` mit `file` = `workflows.dir`, `line` = 1: eine leere
   Prüfmenge ist kein Grün.
3. **Referenzen sammeln.** Aus jeder Kandidaten-Datei wird der YAML-Baum
   geparst; ein Parse-Fehler ⇒ `workflow-unparsable` (`line` = die vom Parser
   gemeldete Zeile, sonst 1) und **Abbruch für diese Datei**. Als Referenz
   gilt jeder `uses:`-Schlüssel — auf Job-Ebene (aufgerufener Workflow) wie auf
   Step-Ebene (Action). Die **Zeile** stammt aus dem Knoten, nicht aus einer
   Textsuche. **Null Referenzen über alle Kandidaten ⇒ Befund** wie in
   Schritt 2 — der Wächter hatte nichts zu prüfen und sagt es.
4. **Fremde Referenz (kein `./`-Präfix).** Geprüft wird die **Form**:
   `<ref>@<40 Hex>` ⇒ sonst `uses-pin-missing`; dahinter ein Kommentar mit
   nicht-leerem Inhalt ⇒ sonst `uses-pin-untagged`. Die **Gültigkeit** des SHA
   ist Netz und ausdrücklich außerhalb. Eine Referenz in ein fremdes
   Repository (`owner/repo/…@ref`) fällt hierunter, auch wenn sie einen
   Workflow bezeichnet: ihr Inhalt liegt nicht vor.
5. **Tag-Konflikt (dateiübergreifend).** Jede fremde, voll gepinnte,
   tag-kommentierte Referenz **aller** Kandidaten-Dateien wird nach ihrem SHA
   gruppiert — die erste Bedingung des Moduls, die nicht je Datei urteilt.
   Führt eine Gruppe **mehr als einen** distinkten Tag-Kommentar-Text
   (Whitespace-normalisiert, ohne führendes `#`), meldet **jede** Zeile der
   Gruppe `uses-pin-tag-conflict`, mit den distinkten Werten (sortiert) in der
   Meldung. Ein identischer Kommentar über beliebig viele Zeilen ist
   Wiederholung, kein Befund. Referenzen ohne Tag-Kommentar gehen nicht ein —
   die tragen bereits `uses-pin-untagged`, und ohne Kommentar gibt es nichts,
   das widersprechen könnte. Die Gruppierung ist über die SHA-Zeichenkette
   sortiert, das Ergebnis damit deterministisch
   ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)).
6. **Lokale Referenz (`./`-Präfix).** Kein Pin-Check — sie löst auf denselben
   Commit auf wie ihr Aufrufer und ist damit stärker gebunden als ein SHA.
   Stattdessen zwei Prüfungen:
   - **Existenz.** Der Pfad wird Wurzel-relativ aufgelöst; existiert keine
     Datei ⇒ `uses-local-missing`, und die Rechte-Prüfung entfällt für diese
     Referenz.
   - **Rechte.** Die Zieldatei wird geparst (Parse-Fehler ⇒
     `workflow-unparsable` an der **Referenz**-Zeile, mit dem Ziel im
     `target`). **Verlangt** das Ziel die Vereinigung der `permissions` seines
     Kopfes und aller seiner Jobs; **führt** der Aufrufer die `permissions` des
     Jobs, in dem die Referenz steht — und **nur** diese: ein Job ohne eigenes
     `permissions:` erbt zwar den Kopf, kann aber an einen aufgerufenen
     Workflow nichts weitergeben, was er nicht selbst deklariert.
7. **Rechte-Vergleich.** Stufen: `none` < `read` < `write`. `read-all` und
   `write-all` setzen **jeden** Scope auf die Stufe; ein leeres Mapping
   verlangt bzw. gewährt nichts. Verlangt das Ziel **irgendeinen** Scope über
   `none` und trägt der aufrufende Job **kein** `permissions:` ⇒
   `uses-local-perms-undeclared` (**eine** Meldung je Referenz, nicht je
   Scope — die Reparatur ist eine). Trägt er eines, wird je gefordertem Scope
   verglichen; ein vom Aufrufer nicht genannter Scope zählt als `none`. Jede
   Unterschreitung ⇒ `uses-local-perms-narrow`, **eine** Meldung je Scope, weil
   jede eine eigene Reparatur ist.
8. **Befund-Ort.** Jeder Befund steht auf der Zeile der **Referenz** — dort ist
   die Reparatur —, außer dem Leerlauf aus Schritt 2/3 und einem Parse-Fehler
   der Kandidaten-Datei selbst. `target` ist bei den lokalen Prüfungen der
   aufgelöste Ziel-Pfad, sonst der `uses:`-Wert.

**Die Grenze dieses Moduls, ausgesprochen** (die Frage aus
(die Frage aus dem Agenten-Briefing §3.8): es **scannt** die Dateien in
`workflows.dir` und **liest** darüber hinaus die Ziele lokaler Referenzen, auch
außerhalb dieses Verzeichnisses. Für sie gilt **dieselbe** Zusage — sie werden
geparst, und ein Parse-Fehler ist ein Befund. Was das Modul **nicht** deckt:
jede weitere Actions-Semantik. Ein grüner Lauf sagt „diese Deklarations-Klasse
liegt nicht vor", nicht „der Workflow läuft".

---

### DC-FA-RVW-001.a — Review-Report-Deckung (`reviews`)

Verfeinert [`DC-FA-RVW-001`](lastenheft.md#dc-fa-rvw-001--review-report-deckung-modul-reviews-opt-in).
Das Modul ist **hermetisch** (nur Filesystem-Port, kein git, kein Netz) und
**opt-in**.

1. **Inert/Config.** Ohne `reviews.done-dir` ist das Modul inert: **keine**
   Datei wird geöffnet, der Befundsatz ist byte-identisch
   ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)). **Exit 2** vor dem
   Lauf bei: `reviews.done-dir` aus lauter Weißraum; `reviews.done-dir`
   gesetzt ohne `reviews.reviews-dir`; ungültiges Glob in
   `reviews.exempt-paths`; **explizit** leeres oder nicht kompilierendes
   `reviews.promise-pattern`; `reviews.match` außerhalb `id`/`name`; nicht
   kompilierendes `reviews.skip-pattern`; `reviews.skip-allows-empty` ohne
   `reviews.skip-pattern` (halbe Aktivierung). Die Meldung nennt den Schlüssel.
2. **Kandidaten.** Alle Dateien in `reviews.done-dir` mit der Endung `.md` und
   dem Namens-Präfix `slice-`. Ohne `reviews.recursive` nur die
   **unmittelbaren** Einträge — ein archivierter Slice-Stub liegt eine Ebene
   tiefer und trägt keine DoD mehr. Mit dem Schlüssel auch die Einträge der
   Unterverzeichnisse (die `SKIP_DIRS` ausgenommen; ein Symlink auf ein
   Verzeichnis wird nicht verfolgt); ein **unlesbares** Unterverzeichnis ist
   ein Befund `review-missing` auf `reviews.done-dir` mit seinem Pfad in der
   Meldung; die übrigen Einträge werden weiter gelesen. Abgezogen werden
   `exempt-paths`, danach die Dateien, deren **roher
   Inhalt** `reviews.skip-pattern` trifft (eine unlesbare Datei bleibt
   Kandidatin). Stabil sortiert geprüft. **Null Kandidaten ⇒ Befund**
   `review-missing` mit `file` = `reviews.done-dir`, `line` = 1: eine leere
   Prüfmenge ist kein Grün. **Deklarierte Ausnahme:** Ist
   `reviews.skip-allows-empty: true` gesetzt, ist eine Menge, aus der
   `skip-pattern` mindestens eine Datei genommen hat und keine übrig lässt,
   **kein** Befund — der Ruhezustand eines Repos, dessen Slices alle archiviert
   sind; ein unlesbares
   `reviews.reviews-dir` meldet dann weiterhin (Schritt 5).
3. **Review-Zusage erkennen.** Der Inhalt jeder Kandidaten-Datei wird
   **roh**, zeilenweise gescannt (dieselbe Lexik-Entscheidung wie bei
   `max-open-tasks`: eine absatzweite Inline-Code-Paarung dürfte die Zusage
   nicht verschlucken). Ein **DoD-Punkt** beginnt mit einer Zeile, die (nach
   optionalem Leerraum) eine der drei CommonMark-Bullet-Formen (`-`, `*`, `+`,
   oder eine nummerierte Form) und eine Task-Box `[ ]`/`[x]`/`[X]` trägt — der
   Haken-Zustand zählt nicht —, und reicht bis ausschließlich zur nächsten
   solchen Zeile, zur nächsten Leerzeile oder zum Dateiende. Er ist eine
   **Zusage**, wenn sein Text auf `reviews.promise-pattern` passt (RE2); ohne
   den Schlüssel gelten die Phrase **„unabhängiger Review"** (Groß-/Kleinschreibung
   am ersten Buchstaben unerheblich) und die Form der Slice-Vorlage **„Review
   durchgeführt"**, diese nur am Anfang eines Punkt-Teils — hinter der Task-Box,
   hinter `;` oder `,`, auch über einen Zeilenumbruch —;
   „Adaptions-Review durchgeführt" oder „kein Review durchgeführt" sind keine
   Zusage. Das Muster sieht den Punkt ab dem Bullet; jeder
   Checkbox-Punkt der Datei zählt, auch einer außerhalb des DoD-Abschnitts oder
   in einem Codeblock. Der **erste** solche Punkt trägt den
   Befund-Ort (seine Checkbox-Zeile); eine Datei ohne jeden solchen Punkt ist
   **kein** Kandidat mit Zusage und erzeugt für sich allein keinen Befund.
4. **Deckung prüfen.** `reviews.reviews-dir` wird **unmittelbar** (nicht
   rekursiv) gelistet. Mit `reviews.match: id` (Default) wird aus dem
   Dateinamen des Kandidaten die `slice-<NNN>`-Kennung gelesen; trägt
   **mindestens ein** Eintrag dieselbe Kennung als Substring seines
   Dateinamens (1:N zulässig, z. B. Datums-Präfix oder `-r1`/`-r2`-Suffixe),
   gilt die Zusage als gedeckt. Trägt der Dateiname des Kandidaten **keine**
   solche Kennung, ist die Zusage ungeprüft und deshalb ein Befund
   `review-missing`, dessen Meldung auf `match: name` verweist. Mit
   `reviews.match: name` deckt ein Eintrag, dessen Dateiname den Basisnamen
   des Kandidaten ohne `.md` enthält und danach ein Zeichen trägt, das weder
   Buchstabe noch Ziffer ist (in jeder Schrift), oder endet — **außer** der
   Dateiname trägt in diesem Sinn auch einen **längeren** Basisnamen, der den
   des Kandidaten enthält. Die Menge der Basisnamen sind alle `slice-*.md`, die
   Schritt 2 in `reviews.done-dir` sieht, **vor** dem Abzug von `exempt-paths`
   und `skip-pattern`: der Report eines archivierten längeren Namens deckt den
   kürzeren nicht. Sonst: Befund
   `review-missing`,
   `file` = die Kandidaten-Datei, `line` = die Zusage-Zeile,
   `target` = `reviews.reviews-dir`.
5. **Nullmenge unter Kandidaten.** Anders als in Schritt 2 (keine
   Kandidaten) löst eine **vorhandene** Kandidatenmenge ohne eine einzige
   gefundene Zusage ohne `reviews.require-promises` **keinen** Befund aus —
   ein junger oder kleiner Bestand ohne jede Zusage ist ein legitimer Zustand.
   Mit dem Schlüssel ist sie ein Befund `review-missing` auf
   `reviews.done-dir`, dessen Meldung das wirksame Muster nennt. Gezählt werden
   nur die Kandidaten, die `skip-pattern` übrig lässt; sind alle übersprungen,
   gilt die Ausnahme aus Schritt 2.
   `reviews.reviews-dir` **unlesbar** (Verzeichnis existiert nicht oder keine
   Leseberechtigung) löst ohne Zusagen denselben Leerlauf-Befund wie Schritt 2
   aus — eine unlesbare Ziel-Menge sähe sonst identisch aus wie „alles
   gedeckt"; mit Zusagen meldet bereits jede Zusage selbst. Neben einem
   unlesbaren Unterverzeichnis (Schritt 2) entfallen beide Leerlauf-Befunde:
   die Menge ist dann unvollständig, und das ist schon gemeldet.

**Die Grenze dieses Moduls, ausgesprochen** (die Frage aus dem
Agenten-Briefing §3.8): es **scannt** `reviews.done-dir` — mit `recursive`
samt Unterverzeichnissen — und die unmittelbaren Einträge von
`reviews.reviews-dir`. Was das Modul **nicht** deckt: die **Qualität** eines
Reports (Selbstauskunft, wie der DoD-Haken selbst); die zeitliche Reihenfolge
von Review- und Closure-Commit. Unter `match: name` deckt ein Report, dessen
Name zwei Basisnamen trägt, von denen einer den anderen enthält, nur den
längeren; ein Slice, dessen längeres Gegenstück nicht in `reviews.done-dir`
liegt (etwa ein Stub unter einem Unterverzeichnis ohne `recursive`), wird vom
Report des längeren weiter gedeckt. `skip-pattern` sieht den ganzen rohen Text —
eine Datei, die den Marker nur zitiert, fällt still aus. Eine unlesbare
Kandidaten-Datei fällt still aus der Zusage-Erkennung.

---

### DC-FA-MENT-001.a — Erwähnungs-Deckung einer Artefakt-Menge (`mentions`)

Verfeinert [`DC-FA-MENT-001`](lastenheft.md#dc-fa-ment-001--erwähnungs-deckung-einer-artefakt-menge-modul-mentions-opt-in).
Das Modul ist **hermetisch** (nur Filesystem-Port, kein git, kein Netz) und
**opt-in**.

1. **Config.** **Exit 2** vor dem Lauf bei: einem `mentions`-Block, der nur
   `artifacts` **oder** nur `documents` trägt; einem Glob aus lauter Weißraum;
   einem ungültigen Glob in einer der beiden Mengen; einem unbekannten Wert in
   `mentions.match` (erlaubt: `path`, `basename`). Ohne Block bleibt die
   Konfiguration leer.
2. **Soll-Menge auflösen.** Der Dateibaum wird ab der Scan-Wurzel rekursiv
   gelaufen, unter derselben Prün-Regel wie die Markdown-Discovery — der festen
   Skip-Liste (`.git/`,
   `node_modules/`, …) **und** `scan.ignore`. **Nicht** eingeschränkt auf
   `scan.roots`: Die Globs **sind** hier der Geltungsbereich, und ein Artefakt
   liegt typisch außerhalb der Doku-Wurzeln. Ein **unlesbares Verzeichnis** ist
   **Exit 2**, kein stilles Überspringen — es verkleinerte sonst die Soll-Menge,
   ohne dass eine Zahl oder ein Befund das zeigte.
   Mitglied ist jede **Datei**, deren '/'-relativer Pfad mindestens eines der
   Globs aus `mentions.artifacts` trifft (dieselbe Glob-Semantik wie
   `scan.ignore`, `**` als Segment eingeschlossen). Verzeichnisse sind **keine**
   Mitglieder. Stabil sortiert, dedupliziert. **Leere Soll-Menge ⇒ Exit 2**,
   mit Nennung der Globs.
3. **Ist-Menge auflösen.** Dasselbe Verfahren über `mentions.documents`.
   **Leere Ist-Menge ⇒ Exit 2** — eine Deckungs-Aussage gegen null Dokumente
   ist keine.
4. **Korpus bilden.** Die Ist-Dokumente werden **einmal** gelesen und als
   Vereinigung gehalten: Die Frage lautet „kommt in **irgendeinem** Dokument
   vor". Ein unlesbares Dokument trägt nichts bei, **zählt aber als Mitglied**
   der Ist-Menge — seine Existenz trägt die Mengen-Aussage, nicht sein Inhalt.
   **Die Vereinigung ist eine Grenze mit Preis:** Zwei voneinander unabhängige
   Invarianten in **einem** Block halten keine von beiden — ein Mitglied gilt
   als erwähnt, sobald es in **irgendeinem** Dokument steht, auch in dem, das
   für ein anderes Paar gedacht war. Ein Block ist **ein** Paar.
5. **Kollidierende Suchbegriffe ⇒ Exit 2.** Je Mitglied wird der Suchbegriff
   gebildet (unter `basename` der Dateiname, sonst der Pfad). Steckt der
   Suchbegriff eines Mitglieds im Suchbegriff eines anderen — als
   eigenständige Nennung nach Schritt 6 —, bricht der Lauf ab und nennt
   **beide** Mitglieder. Grund: Das kürzere könnte **nie** als unerwähnt
   gemeldet werden, ein grüner Lauf über dieser Menge wäre also eine
   Deckungs-Aussage, die nicht gilt. Geprüft werden **benachbarte** Paare der
   sortierten Suchbegriffe; das genügt, weil zwischen zwei Begriffen in
   Präfix-Relation nur Begriffe liegen, die ebenfalls mit dem kürzeren
   beginnen. Gleiche Suchbegriffe (unter `basename` derselbe Dateiname in zwei
   Verzeichnissen) fallen im selben Vergleich an.
6. **Vorkommen prüfen.** Je Mitglied der Soll-Menge wird eine Zeichenkette im
   Korpus gesucht: unter `mentions.match: path` (Default) der '/'-relative
   Pfad, unter `basename` nur der Dateiname. Gesucht wird **wörtlich** im rohen
   Text — ohne Markdown-Lexik, ohne Fence- oder Inline-Code-Ausnahme, aber als
   **eigenständige Nennung**. Die Grenze ist **asymmetrisch** und wird auf
   **Runen** geprüft, nicht auf Bytes: **links** blockiert ein Buchstabe oder
   eine Ziffer (jeder Schrift) sowie `-` und `.`; **rechts** blockiert nur ein
   Buchstabe oder eine Ziffer. Erlaubt bleiben damit `/` links (die
   `../`-relative Verlinkung), `_` beidseitig (Kursivierung), `.` rechts
   (Satz-Schlusspunkt) und `-` rechts (deutsches Kompositum) — alle vier am
   Bestand gemessen. Ohne die Grenze deckte `image-test.md` das Mitglied
   `test.md`; mit einer **weiteren** Grenze fielen die vier Formen durch, und
   unter `path` jede relative Verlinkung. Fehlt das
   Vorkommen: Befund `artifact-unmentioned`, `file` = der Artefakt-Pfad,
   `line` = **1**, `target` = die `mentions.documents`-Globs, komma-getrennt.
7. **`line` ist ein Vertrags-Platzhalter, keine Fundstelle.**
   [`DC-FA-CLI-004`](lastenheft.md#dc-fa-cli-004--ausgabeformate) verlangt für
   jeden Befund `<pfad>:<zeile>`; das Artefakt wird in diesem Modul **nie
   geöffnet**, und die Anforderung sagt keine Zeile zu. Die `1` erfüllt den
   Ausgabevertrag und behauptet nichts.
8. **Bezugsmenge in der Zusammenfassung.** Der Lauf trägt eine
   Zusammenfassungs-Zeile bei: `mentions: <N> von <M> Artefakt(en) erwähnt,
   über <D> Dokument(e)`. Sie erscheint im Default-Modus auf stderr und unter
   `--json`/`--yaml` im Feld `summary.notes` (eine Liste). Damit sagt auch ein
   **befundfreier** Lauf, worüber er nichts gefunden hat. Sie steht
   ausdrücklich **nicht** im `message`-Feld eines Befundes, dessen Wortlaut
   [`DC-FA-CLI-004`](lastenheft.md#dc-fa-cli-004--ausgabeformate) nicht zusagt.

**Nicht Gegenstand:** die Gegenrichtung (ein Dokument nennt ein Artefakt, das
nicht existiert — das decken `links` und `codepaths`); eine Soll-Menge aus
Literalen; die Angemessenheit einer Erwähnung; eine Struktur-Bindung der
Fundstelle; die Zeile, an der die Soll-Menge ein Mitglied führt (ein Glob führt
seine Mitglieder an keiner Zeile).

---

### DC-FA-FILE-001.a — Zeilen- und Byte-Obergrenzen einer ganzen Datei (`file`)

Verfeinert [`DC-FA-FILE-001`](lastenheft.md#dc-fa-file-001--zeilen--und-byte-obergrenzen-einer-ganzen-datei-modul-file-opt-in).
Das Modul ist **hermetisch** (nur Filesystem-Port, kein git, kein Netz) und
**opt-in**. Post-Pass wie `structure`: Kandidaten kommen aus dem Baum, nicht
aus dem gescannten Datei-Satz.

1. **Config.** **Exit 2** je Regel bei: fehlendem `files`; ungültigem Glob in
   `files` oder `exempt-paths`; **beiden** `max-lines` und `max-bytes`
   abwesend (halbe Aktivierung — eine Regel ohne Schwelle prüft nichts);
   einem negativen `max-lines`/`max-bytes`; einem gesetzten, aber leeren oder
   mehrzeiligen `hint`; zwei Regeln mit identischer Identität (dem `files`-Glob).
2. **Kandidaten je Regel.** Der Dateibaum wird **einmal je Lauf** komplett
   gelaufen (die feste Skip-Liste gilt, `scan.roots`/`scan.ignore` **nicht** —
   dieselbe Wahl wie bei `structure`/`mentions`: die Regel-Globs **sind** hier
   der Geltungsbereich), dann je Regel gegen `files` gefiltert und um
   `exempt-paths`-Treffer verkleinert. **Anders als `structure` ist die
   Kandidaten-Menge nicht auf Markdown beschränkt** — jede Datei ist
   Kandidat, weil eine Zeilen-/Byte-Zahl für jede Dateiart existiert. **Keine
   Symlinks** (wie bei `structure`): eine nur über einen Symlink erreichbare
   Datei prüft auch dieses Modul nicht.
3. **Nullmengen-Härte.** Trifft eine Regel nach Schritt 2 keine Datei, meldet
   sie `file-no-match` auf ihrem `files`-Glob (`line` = 1, `target` = die
   Regel-Identität) — eine Regel zu setzen ist die Behauptung, dass sie
   Dateien trifft. Ist der Dateibaum selbst nicht lesbar, gilt dasselbe für
   **jede** Regel (ein Befund je Regel, kein Sammel-Befund).
4. **Je Kandidaten-Datei lesen.** Eine **unlesbare Einzeldatei** ist
   **fail-closed** wie bei `structure`: ein Befund `file-no-match`
   (`line` = 1) statt eines stillen Übersprungs — ein Repo, das genau
   deshalb rot werden soll, weil eine Datei nicht mehr lesbar ist, bliebe
   sonst grün. Dieselbe Klasse *„die Regel hat nicht gemessen"* wie die
   Nullmengen-Härte aus Schritt 3, kein Hint (Schritt 7).
5. **Zeilen zählen.** Zeilenumbrüche (`\n`) im **rohen** Inhalt, plus eine
   weitere, wenn der Inhalt nicht selbst auf einen Zeilenumbruch endet
   (dieselbe Zählung, die `codepaths`/`citations` bereits teilen) — eine
   leere Datei hat 0 Zeilen. Deckungsgleich mit `wc -l`, solange die Datei mit
   einem Zeilenumbruch endet. Ist `max-lines` gesetzt und die Zeilenzahl
   größer, ein Befund `file-lines-exceeded` (`line` = 1).
6. **Bytes zählen.** Die rohe Länge des gelesenen Inhalts — **kein**
   bereinigter Text: Fenced-Code-Blöcke und Inline-Code-Spannen zählen mit
   (anders als jede Bedingung von `structure`), denn `file` prüft die Datei,
   die geladen wird, nicht ihren Fließtext-Anteil. Ist `max-bytes` gesetzt und
   die Byte-Zahl größer, ein Befund `file-bytes-exceeded` (`line` = 1).
7. **Meldungs-Vorrang.** Trägt die Regel einen `hint`, gewinnt er gegen die
   modul-eigene Meldung eines Schwellen-Befunds (`file-lines-exceeded`/
   `file-bytes-exceeded`) — dieselbe Form wie `structure[].hint`. Die beiden
   Befunde ohne Schwellen-Verletzung (`file-no-match` auf dem Glob, unlesbarer
   Dateibaum) tragen **nie** den Hint: dort hat die Regel nicht gemessen, und
   ein verfasster Hinweis auf die gehütete Zusage zeigte auf eine Bedingung,
   die nie geprüft wurde.

**Nicht Gegenstand:** Zeichen-, Wort- oder Token-Zählung; der bereinigte
Abschnittstext (das ist `structure`s Domäne); `--repair`-Kandidaten; eine
Schwelle für eine konkrete Datei dieses oder eines anderen Repos.

---

### DC-FA-MET-001.a — Kennzahl eines Planungsdokuments gegen Messung aus git (`metrics`)

Verfeinert [`DC-FA-MET-001`](lastenheft.md#dc-fa-met-001--kennzahl-eines-planungsdokuments-gegen-messung-aus-git-modul-metrics-opt-in).
Das Modul ist **opt-in** und **nicht hermetisch**: es liest den Dateibaum und über
den VCS-Port `.git`, ohne git-Binary und ohne Netz. Die Prüfungen 1, 2, 4 und 5 sind
reine Arithmetik über dem Plan-Text; nur Prüfung 3 und der Zustand „Messung 0 oder
≥ 1“ brauchen die Messung.

1. **Config.** **Exit 2** vor dem Lauf bei einem `metrics`-Block, dem
   `plans-dir`, `block`, `table.header`, `table.key-column`, `table.class-column`,
   `table.classes`, `surcharge.numerator`, `surcharge.denominator` oder `rounding`
   fehlt; bei einer Zahl, die keine ganze Zahl ≥ 0 ist (`surcharge.denominator` und
   `rounding` ≥ 1); bei einem Feld in `estimate-inputs` ohne Faktor; bei
   `table.key-column` oder `table.class-column`, die nicht im Kopf stehen; bei
   gleichen Zellen im Kopf oder gleichen Feldnamen; bei einer leeren Klassenliste; bei
   einem Pfad in `excluded` mit Glob-Zeichen, `..`, führendem `/` oder Steuerzeichen.
   Ohne Block bleibt die Konfiguration leer.
2. **Plan-Suche.** Geprüft wird jede Datei `slice-*.md` **unmittelbar** in
   `metrics.plans-dir` (nicht rekursiv), nach Namen sortiert; ein solcher Eintrag, der ein
   Symlink ist, ist ein Eingabefehler (ein Plan ist eine Datei, kein Verweis). Ein fehlendes
   Verzeichnis ist **Exit 2**; ein vorhandenes ohne Treffer ist ein grüner Lauf mit dem
   Hinweis „kein Plan“. `plans-dir` wird nicht auf `scan.roots` beschränkt; `scan.ignore`
   und die Skip-Liste gelten für dieses ausdrücklich benannte Verzeichnis nicht.
3. **Block erkennen.** Ein Zaun ist, was der gemeinsame Öffner-Test des Produkts als Zaun
   wertet (drei oder mehr Backticks oder Tilden nach Entfernen von Space und Tab vorn; bei
   Backticks darf der Rest der Zeile keinen Backtick tragen). Ein Block ist ein Zaun, dessen
   Info-String (getrimmt) `metrics.block` ist; der Schluss-Zaun gleicht dem Öffner in Zeichen
   und Mindestlänge (mindestens gleiche Länge, wie beim Tabellen-Leser der RTM). Kein Block ⇒ Zustand *kein Block*. Mehr als ein Block ⇒ Eingabefehler;
   ein Block ohne Schluss-Zaun ⇒ Eingabefehler. Zäune anderer Info-Strings werden
   übersprungen und verbergen ihren Inhalt. **Abweichung vom Programm des Anlass-Repos:**
   dort sind höchstens drei Leerzeichen Einrückung erlaubt; das Produkt erlaubt Space und
   Tab beliebig.
4. **Felder lesen.** Je Zeile `<schluessel>: <wert>`, am ersten `:` getrennt, beide
   Seiten getrimmt; eine Zeile ohne `:` ist ein Eingabefehler, Leerzeilen werden
   ignoriert. `metrics.fields.path` und `metrics.fields.exception` dürfen mehrfach
   stehen, jeder andere Schlüssel höchstens einmal. Zahlenfelder sind ASCII-Ziffern ohne
   führende Null; ein Pfad ist relativ zur Wurzel, ohne Glob-Zeichen, `..`, führenden
   `/` und Steuerzeichen; die Basis besteht aus 7 bis 40 Zeichen `0-9a-f`. Unbekannte
   Schlüssel werden ignoriert (auch ein Protokoll-Eintrag über frühere Marken, den ein
   Repo mitführt). Ein Ausnahme-Eintrag hat die Form `<N> | <Grund>` mit `N`
   als Zahlenfeld; ein Eintrag ohne `|` ist ein Eingabefehler, ein leerer oder
   nur-Leerraum-Grund ist erlaubt (und der Befund aus Schritt 8).
5. **Zustand bestimmen.** *Marke ausstehend*, wenn der Block mindestens einen Pfad und
   alle Felder aus `estimate-inputs` trägt, aber weder Basis noch Schätzung noch Marke;
   *vollständig*, wenn Pfad, Basis, Schätzung und Marke (und alle Eingaben) stehen. Jede
   andere Kombination ist ein Eingabefehler.
6. **Tabelle lesen** (bei jedem Plan mit Block, also bei *Marke ausstehend* und *vollständig*; eine fehlende Tabelle ist ein Eingabefehler, bevor der Zustand entscheidet). Zäune erkennt das Modul
   wie der Tabellen-Leser der RTM: der Öffner-Test des Produkts nach Entfernen von Space und
   Tab vorn, geschlossen durch ein Zeichen gleicher Art und mindestens gleicher Länge;
   Zellen teilt der gemeinsame Zeilen-Teiler (unescapte Pipes außerhalb einzeiliger
   Code-Spans, `\|` als Zeichen, Anfangs- und Schlussstrich optional; ein `|` im Code-Span gehört zur Zelle). Kopf und Datenzeilen beginnen an Spalte 0: Einrückung, ein Zitat-`>` oder eine Liste machen eine Zeile zu keiner Tabellenzeile. Genau
   eine Tabelle außerhalb umzäunter Blöcke, deren Kopf aus genau den Zellen von
   `table.header` besteht (getrimmt, bytegleich): keine ⇒ Eingabefehler, mehr als eine mit
   passendem Kopf ⇒ Eingabefehler; andere Tabellen werden nicht gelesen. Die Trennzeile
   folgt direkt dem Kopf, hat genauso viele Zellen, jede aus `-` mit optionalem `:` an einem
   oder beiden Enden. Datenzeilen sind alle folgenden Zeilen, die der Zeilen-Teiler als
   Tabellenzeile liest; die Tabelle endet an der ersten Zeile, die keine ist. Beginnt die
   Kopfzeile mit einem Anfangsstrich, beginnt auch jede Datenzeile mit einem (eine Zeile ohne
   beendet die Tabelle, wie ein Satz mit einem Strich in der Mitte); ohne Anfangsstrich im Kopf
   gilt jede Zeile mit einem Zelltrenner. Eine Zeile
   mit anderer Zellenzahl als der Kopf (auch eine überzählige HTML-Kommentar-Zelle, die der RTM-Leser toleriert), eine leere oder doppelte Schlüsselzelle, eine Klasse
   außerhalb von `table.classes` (Vergleich bytegleich nach Trimmen) und eine Tabelle ohne
   Datenzeile sind Eingabefehler. Gezählt werden Zeilen je Klasse. `\r` unmittelbar vor
   `\n` gehört nicht zur Zeile. **Abweichung vom Programm des Anlass-Repos:** dort ist der
   Anfangsstrich Pflicht und ein ungeschütztes `|` im Code-Span ein Fehler; das Produkt
   liest beides toleranter, und die Abnahme zeigt, ob ein Plan davon abhängt.
7. **Schätzung und Marke berechnen.** `S = Σ (Klassenfaktor · Zeilen der Klasse) +
   Σ (Faktor · Wert des Feldes)` über `table.classes` und `estimate-inputs`; die
   Marke ist `rounding · ⌈surcharge.numerator · S / surcharge.denominator⌉`,
   ganzzahlig gerechnet, ohne Gleitkomma, mit Überlauf-Prüfung (Überlauf ⇒ Eingabefehler).
   Die Schwellenregel (Prüfung 5) gilt, wenn `surcharge.numerator ·` **Schätzung des Blocks**
   größer als `cut-threshold` ist; im Zustand *Marke ausstehend* rechnet der Hinweis mit `S`.
8. **Prüfungen** (Zustand *vollständig*; ein Eingabefehler beendet den Lauf, Schritt 12):
   (1) Marke des Blocks ≠ `rounding · ⌈numerator · Schätzung des Blocks / denominator⌉`
   ⇒ `metrics-limit-mismatch`; (2) Schätzung des Blocks ≠ `S` aus Schritt 7:
   bei Messung 0 ⇒ `metrics-estimate-mismatch`, bei Messung ≥ 1 ein Hinweis;
   (3) Messung > Marke und kein Ausnahme-Eintrag mit `N` ≥ Messung ⇒ `metrics-over-limit`;
   (4) ein Ausnahme-Eintrag mit leerem Grund ⇒ `metrics-reason-empty` (auch wenn er deckt);
   (5) Schwellenregel erfüllt und `metrics.fields.cut-reason` fehlt oder ist leer ⇒
   `metrics-cut-reason-missing`. Ein Ausnahme-Eintrag bei Messung ≤ Marke ist ein Hinweis.
   Zustand *Marke ausstehend*: ein Hinweis mit `S` und der berechneten Marke. Zustand
   *kein Block*: ein Hinweis.
9. **Messung.** Über den VCS-Port: die Summe aus Einfügungen und Löschungen zwischen
   Basis und `HEAD` über die Pfade des Blocks, mit Rename-Erkennung **aus**, als
   **literale** Pathspecs (ein Verzeichnis rekursiv; dieselbe Datei über zwei Pfade zählt
   einmal), abzüglich der Pfade aus `metrics.excluded`. Ein Pfad trägt 0 bei, wenn er
   keine Änderung hat. Existiert er **weder an der Basis noch an `HEAD`** als Datei oder
   Verzeichnis, erscheint er in einem Hinweis (ein Tippfehler im Pfad liefert sonst still
   0; vor dem ersten Code-Commit trifft der Hinweis auch Pfade, die noch nicht existieren);
   Binärdateien (`-` in `numstat`) und Submodule zählen 0 und erscheinen ebenfalls in einem
   Hinweis; die Grenzen der Gleichheit mit `numstat` nennt die Anforderung;
   nicht eingecheckte Änderungen zählt die Messung nicht. Eine Basis, die nicht
   auflöst oder kein Vorfahr von `HEAD` ist, ein nicht lesbares `HEAD` und ein fehlendes
   `.git` sind **Exit 2** (fail-closed, wie `vcs` und `commits`). Messung 0 gilt als
   „vor dem ersten Code-Commit“, Messung ≥ 1 als „im Code“ — ein Stellvertreter für den
   Zustand des Plans, kein Beleg. Die CLI verlangt `.git`, sobald das Modul aktiv ist, auch
   wenn kein Plan einen vollständigen Block trägt.
10. **Befund.** `file` = der Plan-Pfad, `line` = die Zeile des betroffenen Feldes im Plan
    (bei `metrics-over-limit` die Zeile der Marke; bei `metrics-cut-reason-missing` die
    Zeile der Schätzung, weil das fehlende Feld keine Zeile hat), `target` = der Feldname.
    Befunde zählen für Exit 1; Hinweise tragen den Exit nicht.
11. **Bezugsmenge in der Zusammenfassung.** Der Lauf trägt eine Zeile bei:
    `metrics: <N> Plan/Pläne geprüft, <K> mit Block`. Sie erscheint im Default-Modus auf
    stderr und unter `--json`/`--yaml` in `summary.notes`; die Hinweise stehen ebenfalls
    dort.
12. **Eingabefehler.** Der Lauf bricht beim ersten Eingabefehler ab, in der Reihenfolge der
    Plan-Namen: Exit 2, ein Klartext mit Plan und Ursache auf stderr, **kein** Befund und
    kein Hinweis aus keinem Plan — so verhält sich jeder Fehler eines Moduls, das ein
    Ergebnis und einen Fehler liefert. Ursachen: `plans-dir` fehlt; Block unvollständig,
    ungeschlossen oder doppelt; Zeile ohne `:`; Plan als Symlink; Ausnahme-Eintrag ohne `|`; ungültige Zahl
    oder Überlauf; ungültige Kombination der Felder (Schritt 5); Tabellenfehler (Schritt 6);
    Basis nicht auflösbar oder kein Vorfahr; `HEAD` nicht lesbar; `.git` fehlt. Auch die
    Befunde aller anderen Module entfallen, denn der Lauf liefert nur den Fehler.

**Nicht Gegenstand:** eine Rename-Erkennung nach git-Art; Kopien-Erkennung; andere
Messgrößen als die Zeilen-Summe; mehrere Tabellen; das Schreiben von Block oder Marke; die
Erkennung einer Prosa-Form statt des Blocks; Pläne außerhalb von `plans-dir`.

### DC-FA-PSYNC-001.a — Gleichheit eines Wertes an mehreren Stellen (`pinsync`)

Verfeinert [`DC-FA-PSYNC-001`](lastenheft.md#dc-fa-psync-001--gleichheit-eines-wertes-an-mehreren-stellen-modul-pinsync-opt-in).
Das Modul ist **opt-in** (`--enable pinsync`) und **hermetisch**: es liest Dateien über den
Filesystem-Port, ohne git, ohne Netz, ohne ein Programm auszuführen und ohne zu schreiben.

1. **Config.** **Exit 2** vor dem Lauf, wenn das Modul aktiv ist und `pinsync.pins` leer ist;
   bei einem Pin ohne Namen oder mit einem Namen, den ein anderer Pin schon trägt; bei einem
   Pin mit weniger als zwei Quellen; bei einer Quelle ohne `file` oder ohne `pattern`; bei einem
   `file`, das leer ist, mit `/` beginnt, ein leeres, `.`- oder `..`-Segment hat oder ein Glob-
   oder Steuerzeichen trägt (dieselbe Pfad-Prüfung wie `metrics.excluded`); bei zwei Quellen
   eines Pins mit gleichem `file` **und** gleichem `pattern`; bei einem `pattern`, das RE2 nicht
   übersetzt, oder das nicht genau eine Fanggruppe trägt (die Zahl der Fanggruppen ist die der
   Klammerpaare, die fangen — benannte zählen, nicht fangende `(?:…)` nicht). Ohne Block bleibt
   die Konfiguration leer.
2. **Reihenfolge der Prüfung.** Pins nach Namen (bytegleich aufsteigend), Quellen eines Pins in
   der Reihenfolge der Konfiguration. Die Config-Prüfung (Schritt 1) läuft für **alle** Pins vor
   dem ersten Lesen einer Quelle.
3. **Quelle lesen.** Jedes Segment des Pfades (von der Scan-Wurzel aus, Segment für Segment) wird
   mit `Kind` geprüft: fehlt eines (auch ein Datei-Segment mitten im Pfad, das `Kind` als Fehler meldet), ist das letzte ein Verzeichnis oder ist eines ein Symlink ⇒
   **Exit 2**. Die Datei wird dann als Ganzes gelesen; ein Lesefehler ist **Exit 2**. Die Quelle
   unterliegt weder `scan.roots` noch `scan.ignore` noch der Skip-Liste und braucht keine
   Markdown-Endung. Eine Kodierung wird nicht geprüft; ungültige UTF-8-Folgen werden vom
   Ausdruck wie jedes andere Byte behandelt.
4. **Zeilen.** Der Inhalt wird am Zeilenumbruch `\n` geteilt; ein einzelnes `\r` am Ende einer
   Zeile wird abgeschnitten; ein Inhalt, der mit `\n` endet, hat keine leere Schlusszeile. Die
   Zeilennummern zählen ab 1.
5. **Treffer.** Der Ausdruck läuft gegen jede Zeile einzeln, **nicht verankert**, soweit er sich
   nicht selbst verankert. Es zählt die **erste** Passung der Zeile (die am weitesten links
   beginnende); weitere Vorkommen in derselben Zeile bleiben unbeachtet. Die Zeile **trifft**,
   wenn diese Passung eine nicht leere Fanggruppe hat (eine nicht beteiligte Gruppe gilt als
   leer; passt der Ausdruck nur mit leerer Gruppe, trifft die Zeile nicht). Der Wert der Zeile
   ist der Text der Gruppe.
6. **Ergebnis je Quelle.** Keine treffende Zeile ⇒ Befund `pinsync-no-match` (Zeile 1). Mehr als
   eine ⇒ Befund `pinsync-ambiguous` (Zeile der ersten treffenden; die Meldung nennt alle
   Zeilennummern). Genau eine ⇒ die Quelle hat einen Wert und eine Zeile.
7. **Vergleich.** Über die Quellen eines Pins mit genau einem Treffer, byte-genau. Der Wert der
   **ersten** solchen Quelle in Konfigurations-Reihenfolge ist der Bezug; jede weitere Quelle mit
   abweichendem Wert ⇒ Befund `pinsync-mismatch` an ihrer Zeile. Die Meldung nennt den Pin und
   alle Quellen des Pins mit ihrem Wert (`<file>=<wert>`, bei einer Quelle ohne genau einen Treffer
   `<file>=?`). Hat ein Pin weniger als zwei Quellen mit genau einem Treffer, entfällt der
   Vergleich — es gibt dann keine Quelle, deren Wert ungleich sein könnte; der Befund der
   anderen Quelle steht.
8. **Befund.** `file` = der Pfad der Quelle, `line` wie in Schritt 6 und 7, `target` = der
   Pin-Name. Befunde zählen für Exit 1. Das Modul liefert sie in der Reihenfolge der Schritte 2
   und 6 bis 7; die Ausgabe sortiert wie bei jedem Modul.
9. **Bezugsmenge in der Zusammenfassung.** Der Lauf trägt eine Zeile bei:
   `pinsync: <P> Pin(s) geprüft, <S> Quelle(n) gelesen`, mit `P` der Zahl der Pins und `S`
   der Zahl der gelesenen Quellen. Sie erscheint im Default-Modus auf stderr und unter
   `--json`/`--yaml` in `summary.notes`.
10. **Eingabefehler.** Der Lauf bricht beim ersten Eingabefehler ab: Exit 2, ein Klartext mit
    Pin, Quelle und Ursache auf stderr, **kein** Befund — auch die Befunde aller anderen Module
    entfallen, denn der Lauf liefert nur den Fehler. Ursachen: Schritt 1 und Schritt 3.

**Nicht Gegenstand:** ein mehrzeiliger Ausdruck oder Wert; eine Normalisierung der Werte
(Präfix, Groß-/Kleinschreibung, Versions-Semantik); die Aktualität eines Wertes; das Schreiben
einer Quelle; eine Quelle ohne Datei.

**Grenzen, am Gegenstand gelesen.** Das Modul `targets` liest eine wörtlich eingetragene Datei
über `ReadFile` und folgt einem Symlink dabei still; `pinsync` übernimmt das nicht, weil die
Datei sonst eine Stelle außerhalb des Repos sein dürfte, die kein Scan sieht. Die Pfad-Prüfung
ist die von `metrics.excluded` (`ValidLiteralPath`). `Kind` unterscheidet Symlink, Verzeichnis,
Datei und fehlend und prüft mit `Lstat`.
Zwei Quellen derselben Datei mit verschiedenem, aber gleichwertigem Ausdruck (etwa mit und
ohne angehängtes ` *`) bestehen die Prüfung auf „dieselbe Stelle“ — sie ist syntaktisch, über
Datei und Ausdruck — und vergleichen dieselbe Zeile mit sich selbst: der Lauf ist grün, und
geprüft wurde eine Stelle. Eine Quelle, die eine FIFO, eine Gerätedatei oder ein Socket ist,
meldet `Kind` als Datei (jede Art außer Symlink und Verzeichnis); `ReadFile` öffnet sie
blockierend, der Lauf hängt, statt mit Exit 2 zu enden. Ein ungültiger `pinsync`-Block ist
Exit 2 auch ohne aktives Modul (Schritt 1, am Konfigurations-Rand); sonst bleibt der Block bei
nicht aktivem Modul inert, ohne Lesen und ohne Zeile in den Hinweisen.

### DC-FA-LLEN-001.a — Zeilenlänge in Markdown-Dateien (`linelength`)

Verfeinert [`DC-FA-LLEN-001`](lastenheft.md#dc-fa-llen-001--zeilenlänge-in-markdown-dateien-modul-linelength-opt-in).
Das Modul ist **opt-in** (`--enable linelength`), **scannend** und **hermetisch**: es liest die
Dateien seiner Scan-Menge über den Filesystem-Port, ohne git, ohne Netz und ohne zu schreiben.

1. **Config.** **Exit 2** vor dem Lauf bei: einem `max-chars`, das gesetzt, aber keine ganze
   Zahl oder kleiner als 1 ist; einem `exempt-code-blocks`, `exempt-tables` oder
   `exempt-unbreakable`, das kein Wahrheitswert ist; einem leeren oder in einem Segment
   ungültigen Glob in `exempt-paths` (segmentweise geprüft wie `diagrams.exempt-paths`); einem
   unbekannten Schlüssel im Block; einem `scope` außerhalb der Regeln von
   [§DC-FA-CONF-002.a](#dc-fa-conf-002a--effektiver-scan-scope-pro-modul). Diese Prüfungen laufen
   am Konfigurations-Rand, auch ohne aktives Modul. Ist das Modul aktiv und fehlt `max-chars`,
   ⇒ **Exit 2**. Ohne Block bleibt die Konfiguration leer; ohne aktives Modul bleibt ein gültiger
   Block inert, ohne Messung und ohne Zeile in den Hinweisen.
   Ein eigener Schlüssel des Blocks ohne Wert (YAML-`null`) — `max-chars`, `exempt-code-blocks`,
   `exempt-tables` oder `exempt-unbreakable` — ist gesetzt und ungültig ⇒ **Exit 2**, auch ohne
   aktives Modul; anders als bei `versions`, `planning` und `structure`. `scope` und `exempt-paths`
   ohne Wert gelten wie bei jedem scannenden Modul als abwesend: globale Scan-Menge bzw. keine
   Ausnahme (`scope: {roots: []}` dagegen prüft nach
   [§DC-FA-CONF-002.a](#dc-fa-conf-002a--effektiver-scan-scope-pro-modul) nichts).
2. **Eingabemenge.** Die Dateien des effektiven Scan-Scopes des Moduls
   ([§DC-FA-CONF-002.a](#dc-fa-conf-002a--effektiver-scan-scope-pro-modul)): `linelength.scope`,
   sonst `scan.roots`/`scan.ignore` — nur Einträge der Art Datei mit der Endung `.md`, kein
   Symlink, die feste Skip-Liste gilt. Davon entfällt jede Datei, deren wurzel-relativer Pfad ein
   Glob aus `exempt-paths` trifft (Glob-Auswertung wie `scan.ignore`). Jede Datei wird im Lauf
   einmal gelesen; eine unlesbare Datei ist ein Umgebungsfehler des Laufs, **Exit 2**
   ([§DC-FA-CLI-001.a](#dc-fa-cli-001a--ablauf-eines-prüflaufs)). Eine leere Menge ist kein Fehler:
   das Modul liefert keinen Befund, und Schritt 8 nennt `0` (eine gänzlich leere Scan-Wurzel bleibt
   der Umgebungsfehler aus demselben Abschnitt, Exit 2).
3. **Zeilen.** Der rohe Inhalt wird am Zeilenumbruch `\n` geteilt; endet er mit `\n`, entfällt
   das leere Schlusselement; ein leerer Inhalt hat keine Zeile (kein Element, nicht ein leeres).
   Ein einzelnes `\r` am Zeilenende gehört nicht zur Zeile, auch am
   Ende einer letzten Zeile ohne `\n`; ein `\r` an anderer Stelle ist ein Zeichen. Die
   Zeilennummern zählen ab 1. Die Zahl der Zeilen ist damit die von
   [§DC-FA-FILE-001.a](#dc-fa-file-001a--zeilen--und-byte-obergrenzen-einer-ganzen-datei-file)
   Schritt 5.
4. **Ausnahmen (a) und (b).** Ist `exempt-code-blocks` an, entfällt jede Zeile, die nicht in
   `proseLineSet` liegt: Fenced-Code samt Zäunen nach dem Fence-Automaten von
   [§DC-FA-LINK-001.a](#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion) Schritt 1
   (Umschalten bei jeder Zeile, die nach Space und Tab mit ```` ``` ```` oder `~~~` beginnt,
   ausgenommen eine Backtick-Zeile mit Backtick im Rest). Ist `exempt-tables` an, entfällt jede
   Zeile, auf die die Tabellenzeilen-Frage von `linelength` mit „ja“ antwortet — „ist die Zeile Teil
   einer Tabelle und deshalb nicht umbrechbar“: sie liegt in `proseLineSet`, und die rohe Zeile
   beginnt nach null bis drei Leerzeichen (U+0020) mit `|`. Mit null Leerzeichen ist das die
   Antwort von `tableRowLine`, die `targets`, `planning.waves` und `structure` lesen; die Frage von
   `linelength` schließt sie ein und erweitert sie um die Einrückung, `tableRowLine` selbst bleibt
   unverändert. Beide
   Antworten kommen aus der geteilten Lexik, unabhängig vom jeweils anderen Schalter. Die übrigen
   Zeilen sind die **geprüften** Zeilen.
5. **Länge.** Je geprüfter Zeile die Zahl ihrer Unicode-Codepunkte (dieselbe Zählung wie
   `structure[].table.column[].cell-max-chars`; eine ungültige UTF-8-Folge zählt je Byte als ein
   Codepunkt). Länge ≤ `max-chars` ⇒ befundfrei.
6. **Ausnahme (c).** Ist die Länge größer als `max-chars` und `exempt-unbreakable` an, wird die
   Zeile in **Wörter** zerlegt: längste Folgen von Codepunkten ohne U+0020 und U+0009 — Leerraum
   sind diese zwei, kein anderes Zeichen. Hat mindestens ein Wort mehr als `max-chars`
   Codepunkte, ist die Zeile ausgenommen und zählt in `U` (Schritt 8). Sonst, und immer bei
   `exempt-unbreakable: false`, ⇒ Schritt 7. Einrückung gehört zu keinem Wort. Zerlegt wird die
   ganze Zeile: die Wörter eines Kommentars — eines Marker-Kommentars, den ein Modul verlangt, wie
   jedes anderen — sind Wörter wie alle übrigen und können die Zeile ausnehmen.
7. **Befund.** `line-chars-exceeded` mit `file` = der wurzel-relative Pfad, `line` = die
   Zeilennummer, `target` = `max-chars=<N>` mit der Grenze `N`, `message` = gemessene Länge und
   Grenze. Ein `d-check:ignore`-Marker auf der Zeile wirkt nicht; er ist Teil der Zeile und zählt
   mit. Befunde zählen für Exit 1. Das Modul liefert sie je Datei in Zeilen-Reihenfolge; die
   Ausgabe sortiert nach Pfad, dann Zeile
   ([§DC-QA-02.a](#dc-qa-02a--determinismus-und-sortierung)).
8. **Bezugsmenge in der Zusammenfassung.** Der Lauf trägt eine Zeile bei:
   `linelength: <D> Datei(en), <Z> Zeile(n) geprüft, <U> davon mit einem Wort über der Grenze
   ausgenommen`, mit `D` der Zahl der Dateien nach Schritt 2, `Z` der Zahl der geprüften Zeilen
   nach Schritt 4 und `U` der Zahl der nach Schritt 6 ausgenommenen. Sie erscheint im
   Default-Modus auf stderr und unter `--json`/`--yaml` in `summary.notes`, auch bei `D` = 0.
9. **Eingabefehler.** Exit 2, ein Klartext mit Schlüssel und Ursache auf stderr, **kein** Befund —
   auch die Befunde aller anderen Module entfallen. Ursachen: Schritt 1 und die unlesbare Datei
   aus Schritt 2.

**Nicht Gegenstand:** andere Dateiarten; Anzeigebreite; ein Zeilen-Marker; eine eigene Lesart
von Fenced-Code, Links oder URLs, eine strengere Lesart von Tabellen (Trennzeile verlangt, Zeile
ohne führende Pipe) und eine Erkennung des Listenkontexts für die Einrückung vor `|`; das Umbrechen oder Kürzen einer Zeile; Front-Matter
als eigene Form; mehr als eine Grenze je Lauf.

**Grenzen, am Gegenstand gelesen.** `proseLineSet` baut auf dem Fence-Automaten, der jede
Zaun-Zeile umschaltet, ohne Zeichen und Länge abzugleichen; die strenge Lesart (`FenceCloses`)
benutzt er nicht. Ein Block mit längerem Zaun und einer kürzeren inneren Zaun-Zeile, oder ein
Backtick-Block mit einer `~~~`-Zeile, schließt deshalb früh. `TrimFenceIndent` entfernt **jede**
Einrückung aus Space und Tab: auch ein Zaun mit vier oder mehr Leerzeichen davor schaltet um,
während ein eingerückter Code-Block ohne Zaun kein Fenced-Code ist und gemessen wird. Ein Zaun
hinter `>` schaltet nicht um. Ein nie geschlossener Zaun nimmt den Rest der Datei aus; das meldet
`spans` als `fence-unclosed` ([§DC-FA-SPAN-001.a](#dc-fa-span-001a--span-artefakt-erkennung)
Schritt 3), nicht `linelength`. `tableRowLine` verlangt keine Trennzeile und trimmt nicht; die
Frage von (b) verlangt sie ebenso wenig und lässt davor nur null bis drei Leerzeichen (U+0020) zu:
eine `|`-Zeile ohne Tabelle ist ausgenommen, auch eine Prosa-Zeile, die nach ein bis drei
Leerzeichen mit `|` beginnt, ohne dass eine Tabelle dasteht. Nicht ausgenommen sind eine Zeile mit
vier und mehr Leerzeichen, mit einem Tab oder mit einem geschützten Leerzeichen (U+00A0) vor `|`,
eine zitierte Zeile (`> |`) und eine GFM-Zeile ohne führende Pipe. Die Lexik trägt keinen
Listenkontext: eine Tabelle auf der Zeile der Listenmarke (`- | a | b |`) beginnt nicht mit
Leerzeichen und `|` und wird gemessen, eine Tabelle unter einer Marke von vier Spalten (`10. `) oder
in einer verschachtelten Liste steht mit vier und mehr Leerzeichen davor und wird gemessen. Für
`targets`, `planning.waves` und `structure` bleibt eine eingerückte Zeile keine Tabellenzeile. Mit
(a) aus und (b) an liegt eine `|`-Zeile im Zaun, auch eine eingerückte, nicht in `proseLineSet` und
ist damit keine Tabellenzeile. Gemessen wird die rohe Zeile — Inline-Code wird
nicht geleert, ein Byte-Order-Mark am Dateianfang zählt als Zeichen der ersten Zeile, ein
geschütztes Leerzeichen trennt für (c) keine Wörter. Außer der Konfiguration liest das Modul keine
Datei außerhalb der Eingabemenge aus Schritt 2. Schritt 1 liest den YAML-Typ, nicht den Zahlwert:
`max-chars: 80.0` und `max-chars: "80"` sind keine ganze Zahl ⇒ Exit 2, ein Schalter nimmt nur
`true` oder `false`, und der Klartext nennt bei einer Liste oder Abbildung deren Art. Ein YAML-Alias
steht für den Wert seines Ankers und wird an ihm geprüft: `max-chars: *g` auf eine ganze Zahl ist
gültig, ein Alias auf einen Anker ohne Wert ist ein Schlüssel ohne Wert.

---


## 2. Datenstrukturen und Schemas

### SPEC-001 — Befund

| Feld | Typ | Bedeutung |
|---|---|---|
| `file` | string | Pfad relativ zur Repo-Wurzel, `/`-getrennt |
| `line` | integer ≥ 1 | Zeile des Vorkommens |
| `rule` | string | Regelmodul-Name; gültige Werte siehe [`DC-FA-CLI-002`](lastenheft.md#dc-fa-cli-002--regelmodul-auswahl) |
| `target` | string | geprüftes Ziel (Linkziel, Kennung, URL) |
| `reason` | string | Grund-Code (siehe [§4](#4-grund--und-fehler-codes)) |
| `message` | string | menschenlesbare Erläuterung (nicht stabilitätsgarantiert) |

**Text-Format** (Default, stdout, ein Befund pro Zeile,
[`DC-FA-CLI-004`](lastenheft.md#dc-fa-cli-004--ausgabeformate)):

```
<file>:<line>	<target>	<reason>
<file>:<line>	<target>	<reason>	<message>
```

Die **vierte** Spalte steht **nur**, wenn der Befund eine Erläuterung trägt;
ein Befund ohne `message` ist dreispaltig. Ein Befund bleibt in beiden Fällen
**eine** Zeile: Tab, Zeilenumbruch und Wagenrücklauf einer Erläuterung werden
beim Rendern zu einem Leerzeichen, sonst könnte ein Text aus der Konfiguration
oder aus dem geprüften Material die Feld- und Zeilengrenze verschieben. Die
Zusage aus
[`DC-FA-CLI-004`](lastenheft.md#dc-fa-cli-004--ausgabeformate) gilt unberührt.

Zusammenfassung auf stderr: `d-check: <N> Datei(en) geprüft, <M> Befund(e)`.

### SPEC-002 — JSON-Ausgabe (`--json`)

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "type": "object",
  "required": ["findings", "summary", "exitCode"],
  "properties": {
    "findings": {
      "type": "array",
      "items": {
        "type": "object",
        "required": ["file", "line", "rule", "target", "reason"],
        "properties": {
          "file":    {"type": "string"},
          "line":    {"type": "integer", "minimum": 1},
          "rule":    {"type": "string"},
          "target":  {"type": "string"},
          "reason":  {"type": "string"},
          "message": {"type": "string"}
        }
      }
    },
    "summary": {
      "type": "object",
      "required": ["filesChecked", "findingCount"],
      "properties": {
        "filesChecked": {"type": "integer", "minimum": 0},
        "findingCount": {"type": "integer", "minimum": 0}
      }
    },
    "exitCode": {"type": "integer", "enum": [0, 1]}
  }
}
```

Nutzungs-/Umgebungsfehler (Exit 2) erzeugen **kein** JSON-Dokument,
sondern eine stderr-Meldung (siehe [§4](#4-grund--und-fehler-codes)).

### SPEC-003 — JSON-Diagnose (`--doctor --json`)

Dasselbe Dokument wie die [JSON-Ausgabe](#spec-002--json-ausgabe---json) — gleiche
`summary`/`exitCode` und dieselben Befund-Basisfelder —, aber jeder
`findings`-Eintrag trägt zusätzlich `reasonText` und `fixCandidate`
([`DC-FA-CLI-007`](lastenheft.md#dc-fa-cli-007--diagnose-modus)). Delta
zum `items`-Schema:

```json
{
  "required": ["file", "line", "rule", "target", "reason", "reasonText", "fixCandidate"],
  "properties": {
    "reasonText": {"type": "string"},
    "fixCandidate": {
      "type": ["object", "null"],
      "required": ["original", "replacement", "note"],
      "properties": {
        "original":    {"type": "string"},
        "replacement": {"type": "string"},
        "note":        {"type": "string"}
      }
    }
  }
}
```

`fixCandidate` ist `null` (nicht weggelassen), wo kein eindeutiger
Kandidat existiert — das `null` ist die Aussage „kein eindeutiger Fix".
Das optionale `message`-Feld des Basis-`items`-Schemas der
[JSON-Ausgabe](#spec-002--json-ausgabe---json) (nicht stabilitätsgarantiert) bleibt
unverändert Teil jedes Eintrags und kann zusätzlich erscheinen.

### SPEC-004 — YAML-Ausgabe (`--yaml`)

`--yaml` serialisiert **dasselbe Dokument** wie `--json` (knappe Befunde)
bzw. `--doctor --yaml` dasselbe wie `--doctor --json` (Diagnose mit
`reasonText`/`fixCandidate`) — identische Struktur und Feldnamen
(`findings`/`summary`/`exitCode`, `filesChecked`/`findingCount`, …), nur
als YAML statt JSON. `--json` und `--yaml` schließen sich aus
([`DC-FA-CLI-004`](lastenheft.md#dc-fa-cli-004--ausgabeformate)); ein
fehlender Fix-Kandidat steht auch in YAML explizit als `fixCandidate:
null`. Deterministisch (feste Feld-Reihenfolge, keine Map) wie die
JSON-Ausgabe.

### SPEC-005 — `.d-check.yml`

Unbekannte Schlüssel sind Fehler (striktes Decoding). Eine leere oder
nur kommentierte Datei ist ein YAML-Null-Dokument und wirkt wie keine
Datei (Defaults). Explizit leere Listen ersetzen die Defaults durch
die leere Menge (`scan.roots: []` prüft nichts, `modules: []` lässt
kein Modul laufen — bewusste Setzung, kein Fehler). Kommentiertes
Vollbeispiel:

```yaml
scan:
  roots: [docs, spec]            # ersetzt die Default-Wurzeln; müssen existieren
  ignore: ["docs/archive/**"]    # Glob, relativ zur Repo-Wurzel
modules: [links, anchors, ids]   # ersetzt DEFAULT_MODULES
ids:
  scope:                         # optional: ersetzt den globalen Scan
    roots: [spec, docs/user]     #   nur für dieses Modul (DC-FA-CONF-002)
    ignore: []
  patterns:                      # Reihenfolge = Präzedenz
    - regex: 'ADR-\d{4}'
      target: docs/plan/adr/     # Definition (Datei oder Verzeichnis)
      link-policy: always        # prose (Default) | always: auch Inline-Code linkpflichtig
      exempt-paths: [CHANGELOG.md]  # Globs ohne Linkpflicht (nackt wie Inline-Code)
matrix:
  classes:                       # Reihenfolge = Präzedenz
    - name: contract
      paths: [spec/lastenheft.md]
    - name: adr
      paths: ["docs/plan/adr/[0-9]*.md"]
    - name: slice
      paths: ["docs/plan/planning/**/slice-*.md"]
      token: 'slice-(\d{3})'     # Capture-Gruppe = Instanz-ID
    - name: review
      paths: ["docs/reviews/*.md"]
      token: 'review-slice-(\d{3})'  # Capture-Gruppe = Instanz-ID
  rules:
    - {from: contract, to: adr, allow: false}
    - {from: slice, to: review, allow: false, allow-if-same-id: true}  # eigenes Zitat frei, fremdes verboten
  status:
    forbidden: [superseded, deprecated]
    allow-supersede-lineage: true        # ablösende Datei darf auf ihr abgelöstes Ziel zeigen
    supersede-fields: [Supersedes, Aenderungstyp]   # Felder, aus denen die Ablösung gelesen wird
  exclude-sections: [Historie, Geschichte]
external:
  timeout-seconds: 10
  parallel: 4
codepaths:
  roots: [docs, tools]           # Präfixe für Wurzel-relative Inline-Code-Pfade
  exempt-paths: [CHANGELOG.md, "docs/reviews/**"]   # Dateien ganz ohne codepath-Prüfung (datei-weit)
sources:                         # Netz, opt-in; Upstream-Content-Drift externer Quellen
  - url: https://example.org/regelwerk.md   # Einzeldatei: Hash der Roh-Bytes
    sha256: <64-hex>
  - url: https://example.org/bundle.zip     # Archiv: Hash des Content-Manifests
    sha256: <64-hex>
    unpack: zip
```

Jede Verletzung eines Constraints der folgenden Tabelle führt zu
Exit 2 ohne Prüfung
([`DC-FA-CONF-001`](lastenheft.md#dc-fa-conf-001--konfigurationsdatei)).

| Schlüssel | Typ | Default | Constraint |
|---|---|---|---|
| `links.resolve-from` | list | leer | Gruppen ortsfester Verweise; je Gruppe `dirs` (string[], **wandernde** Geschwister-Verzeichnisse, Wurzel-relativ — deren Dateien sind Quellen; mindestens 2, sonst Exit 2) und optional `fixed-dirs` (string[], ortsfeste Orte: hypothetische Ziele, deren Dateien keine Quellen sind). Ein Verzeichnis darf nur in **einer** Gruppe `dirs`-Mitglied sein (Exit 2). Ohne den Block byte-identisch |
| `scan.roots` | string[] | `DEFAULT_SCAN_ROOTS` | alle hier deklarierten Wurzeln müssen existieren und innerhalb der Repo-Wurzel liegen (Exit 2); nur die Default-Wurzeln (kein `scan.roots` gesetzt) sind optional; `"."` steht für die gesamte Repo-Wurzel (rekursiv; die `SKIP_DIRS` aus [§3](#3-defaults-und-konstanten) gelten immer und sind nicht konfigurierbar) |
| `scan.ignore` | string[] | leer | Glob-Syntax; Muster prunen auch den Verzeichnis-Abstieg — ein vollständig ignorierter Teilbaum (`pfad/**` oder direkt matchendes Muster) wird nicht betreten, unlesbare ignorierte Verzeichnisse sind dadurch kein Laufzeitfehler |
| `ignore-refs` | object[] | leer | Geteiltes Referenz-Ventil ([`DC-FA-REF-001`](lastenheft.md#dc-fa-ref-001--geteiltes-referenz-ventil-ignore-refs-mit-quell-skopus)), honoriert von `links`/`anchors`/`codepaths`; jeder Eintrag `{in?, refs, keep?}`. Ohne Einträge byte-identisch |
| `ignore-refs[].in` | string | — (offen) | optionaler Glob (wie `scan.ignore`) auf die **Quelldatei** (die Datei, in der die Referenz steht); ungesetzt = repo-weit |
| `ignore-refs[].refs` | string[] | leer | Glob-Liste auf den **aufgelösten Ziel-Pfad**; leer/fehlend = Eintrag inert (ignoriert nichts) |
| `ignore-refs[].keep` | string[] | leer | Glob-Liste; Ausnahmen — ein Ziel wird nur ignoriert, wenn `refs` matcht **und** `keep` **nicht** (`keep` gewinnt reihenfolge-unabhängig, kein gitignore-Last-Match) |
| `modules` | string[] | `DEFAULT_MODULES` | nur gültige Modulnamen |
| `<modul>.scope.roots` | string[] | — (globaler Scope) | Pflicht, wenn `scope` gesetzt ist; Constraints wie `scan.roots` (Existenz, kein Repo-Escape, `"."` = Repo-Wurzel, leere Liste = nichts) |
| `<modul>.scope.ignore` | string[] | leer | wie `scan.ignore` (Glob, Abstiegs-Pruning) |
| `hostpaths.prefixes` | string[] | Development, home, Users, Volumes, mnt, media | ersetzt die Default-Liste; Einträge sind nicht-leere Verzeichnisnamen ohne `/` und ohne `~` (Exit 2) |
| `hostpaths.exempt-targets` | string[] | `[]` | Globs über den normalisierten Fund-Pfad (Unix-, Home-relative und Variablen-Funde, nicht Windows/UNC); leeres, ungültiges oder weder mit `/` noch mit `~` noch mit einer in `hostpaths.variables` genannten Variablen (`$NAME/`, `${NAME}/`) beginnendes Glob ⇒ Exit 2 |
| `hostpaths.variables` | string[] | `[]` (aus) | Namen von Shell-Variablen (`[A-Za-z_][A-Za-z0-9_]*`, ohne `$`), deren `$NAME/…`-, `${NAME}/…`- und `"$NAME"/…`-Pfade als Home-Verweis gelten; leer ⇒ kein Variablen-Fund, Befundsatz byte-identisch; leerer oder anders geformter Name ⇒ Exit 2 |
| `ids.patterns[].regex` | string | — | muss kompilieren und darf den Leerstring nicht matchen (Exit 2) |
| `ids.patterns[].target` | string | — | muss existieren und innerhalb der Repo-Wurzel liegen |
| `ids.patterns[].link-policy` | string | `prose` | nur `prose` oder `always` (Exit 2); `always` macht auch Inline-Code-Vorkommen linkpflichtig |
| `ids.patterns[].exempt-paths` | string[] | leer | Glob (wie `scan.ignore`, relativ zur Repo-Wurzel); Dateien ohne Linkpflicht für das Muster — nackte wie Inline-Code-Vorkommen, unabhängig von der `link-policy` |
| `matrix.classes[].name` | string | — | eindeutig |
| `matrix.classes[].paths` | string[] | leer | Glob (Mitgliedschaft). **Leer zulässig:** eine Klasse ohne `paths` ist ein **Token-Ziel** — sie hat keine Mitglieder und dient ausschließlich als **Ziel** einer Token-Referenz ([`DC-FA-MTX-003`](lastenheft.md#dc-fa-mtx-003--token-basierte-referenz-richtung-mit-provenance-marker-modul-matrix)) — ihr Gegenstand ist eine Zeichenkette, kein Dokument. Ohne `paths` **und** ohne `token` ist die Klasse inert |
| `matrix.classes[].order` | string[] | leer | Glob-Liste, autoritativste Schicht zuerst (Rang = Index des ersten Treffers); nur zusammen mit `direction` (Exit 2) |
| `matrix.classes[].direction` | string | leer | nur `no-downward` (Exit 2 bei unbekanntem Wert); verlangt nicht-leeres `order` (Exit 2) — keine still wirkungslose Richtungs-Deklaration |
| `matrix.classes[].token` | string | leer | Regex; erkennt Referenzen auf diese Klasse als **bare ID-Token** im Fließtext ([`DC-FA-MTX-003`](lastenheft.md#dc-fa-mtx-003--token-basierte-referenz-richtung-mit-provenance-marker-modul-matrix)). Muss kompilieren und darf den Leerstring nicht matchen (Exit 2). Ohne `token` nur Link-Erkennung |
| `matrix.rules[]` | {from,to,allow,allow-if-same-id} | — | Klassen müssen deklariert sein |
| `matrix.rules[].allow-if-same-id` | bool | `false` | nimmt eine Token-Form-`matrix-forbidden`-Kante aus, wenn Quell- und Ziel-`token`-Capture-Gruppe übereinstimmen ([`DC-FA-MTX-003`](lastenheft.md#dc-fa-mtx-003--token-basierte-referenz-richtung-mit-provenance-marker-modul-matrix)); verlangt genau eine Capture-Gruppe auf **beiden** beteiligten `token`-Mustern (sonst Exit 2); ohne `true` byte-identisch |
| `matrix.status.forbidden` | string[] | `[superseded, deprecated]` | case-insensitiv |
| `matrix.status.allow-supersede-lineage` | bool | `false` | nimmt die deklarierte Supersede-Lineage-Kante von der Status-Prüfung aus (nur `matrix-inactive`); ohne `true` byte-identisch |
| `matrix.status.supersede-fields` | string[] | leer | Feldnamen (z. B. `Supersedes`, `Aenderungstyp`), aus denen die Ablösung gelesen wird; Einträge nicht leer (Exit 2); nur wirksam bei `allow-supersede-lineage: true` |
| `matrix.exclude-sections` | string[] | leer | Vergleich gegen den getrimmten Heading-Text ohne Markdown-Auszeichnung, case-sensitiv |
| `matrix.exempt-paths` | string[] | leer | Glob (wie `scan.ignore`, relativ zur Repo-Wurzel); Dateien ganz ohne `matrix`-Prüfung — Grandfathering immutabler Dokumente ([`DC-FA-MTX-003`](lastenheft.md#dc-fa-mtx-003--token-basierte-referenz-richtung-mit-provenance-marker-modul-matrix)) |
| `external.timeout-seconds` | integer | 10 | 1–300 |
| `external.parallel` | integer | 4 | 1–16 |
| `sources[].url` | string | — | Pflicht; absolute `http`/`https`-URL (sonst Exit 2) |
| `sources[].sha256` | string | — | Pflicht; genau 64 Hex-Zeichen, **case-insensitiv** verglichen (sonst Exit 2) |
| `sources[].unpack` | string | `none` | nur `none` oder `zip` (Exit 2); `zip` hasht das `LC_ALL=C`-sortierte Content-Manifest statt der Roh-Bytes |
| `codepaths.roots` | string[] | leer | Präfixe relativ zur Repo-Wurzel: nicht leer, nicht absolut, kein `..` (Exit 2); `./`/`../` werden immer erkannt |
| `codepaths.exempt-paths` | string[] | leer | Glob (wie `scan.ignore`, relativ zur Repo-Wurzel); Dateien ganz ohne `codepaths`-Prüfung — datei-weit, unabhängig von `roots` |
| `codepaths.ignore-refs` | string[] | leer | **Alias** des geteilten `ignore-refs` ([`DC-FA-REF-001`](lastenheft.md#dc-fa-ref-001--geteiltes-referenz-ventil-ignore-refs-mit-quell-skopus)), skopiert auf `codepaths` (wie ein Eintrag ohne `in`/`keep`): aufgelöste Ziel-Pfade, die matchen, werden weder existenz-, escape- noch anker-geprüft (kein `codepath-missing`/`repo-escape`/`anchor-missing`) — **referenz-weit**; byte-identisch zur bisherigen Fassung |
| `codepaths.check-lines` | bool | `false` | Zeilen-Referenz eines Inline-Code-Pfads (`datei:<von>-<bis>`) verifizieren: existierendes Ziel mit ≥ `<bis>` Zeilen (sonst `citation-out-of-range`) und `<von> ≤ <bis>` (sonst `citation-inverted-range`). Default aus ⇒ das Suffix wird wie bisher abgetrennt und verworfen (byte-identisch, [`DC-FA-CODE-001.a`](#dc-fa-code-001a--pfade-in-inline-code) Schritt 6) |
| `diagrams.fences` | string[] | `[mermaid]` — **auch bei explizit leerer Liste** (Abweichung von der Präambel: `fences: []` schaltet das Modul nicht ab, sondern lässt den Default gelten) | zu öffnende Fence-Sprachen (Info-String, kleingeschrieben verglichen); leerer **Eintrag** ⇒ Exit 2. **Nur** diese Fences werden geöffnet |
| `diagrams.patterns` | Objekt[] | leer | Kennungs-Muster; leere Liste ⇒ Modul wirkungslos (byte-identisch) |
| `diagrams.patterns[].regex` | string | — | Pflicht; RE2, muss kompilieren und darf den Leerstring nicht matchen (Exit 2). Deklarationsreihenfolge = Präzedenz bei überlappenden Vorkommen |
| `diagrams.patterns[].defined-in` | string | — | Pflicht; **Datei** (kein Verzeichnis — Abgrenzung zu `ids.patterns[].target`), in der die Kennung als Token **außerhalb von Fences** vorkommen muss. Muss existieren, innerhalb der Repo-Wurzel liegen und eine Datei sein (sonst Exit 2 beim Lauf-Start) |
| `diagrams.exempt-paths` | string[] | leer | Glob (wie `scan.ignore`, relativ zur Repo-Wurzel); Dateien ganz ohne `diagrams`-Prüfung — datei-weit. **Segmentweise** validiert (so matcht die Laufzeit); leerer Eintrag oder ungültiges Segment ⇒ Exit 2 |
| `versions.pin-pattern` | string | — | **Kurzform** (= einelementige `versions.patterns`-Liste). Regex; muss kompilieren und darf den Leerstring nicht matchen (Exit 2); die gefundene Version steht in Capture-Gruppe 1, sonst zählt der ganze Treffer |
| `versions.current-from` | string | `version.md#aktuell` | Kurzform. `datei#anker` oder `datei`; die Datei muss existieren und innerhalb der Repo-Wurzel liegen, der adressierte Span muss eine Version (`v?\d+\.\d+\.\d+`) tragen (sonst Exit 2) |
| `versions.exempt-paths` | string[] | leer | Kurzform. Glob (wie `scan.ignore`, relativ zur Repo-Wurzel); Dateien ganz ohne `versions`-Prüfung — datei-weit; die `current-from`-Datei ist stets ausgenommen |
| `versions.patterns` | Objekt[] | — (abwesend ⇒ Kurzform-Pfad) | **Liste** von Muster-Quellen-Paaren; jedes Paar trägt `pin-pattern`, `current-from` und `exempt-paths` mit derselben Bedeutung und denselben Rändern wie die Kurzform. Zusammen mit der Kurzform **anwesend** ⇒ Exit 2 (nicht ablesbar, welche Ausnahmen für welches Muster gälten) — Anwesenheit zählt, nicht der Wert; explizit leere Liste ⇒ Exit 2. Ausnahmen und die Selbst-Ausnahme der Quell-Datei sind **paar-lokal**, der Zeilen-Marker `d-check:ignore` wirkt paar-übergreifend |
| `versions.patterns[].pin-pattern` | string | — | Pflicht je Paar (fehlt ⇒ Exit 2); Ränder wie `versions.pin-pattern` |
| `versions.patterns[].current-from` | string | `version.md#aktuell` | Ränder wie `versions.current-from`; jedes Paar löst **seine** Quelle auf, ein nicht auflösendes Paar bricht den Lauf (Exit 2) |
| `versions.patterns[].exempt-paths` | string[] | leer | Ränder wie `versions.exempt-paths`, aber nur für **dieses** Paar |
| `immutable.exclude-sections` | string[] | leer | Heading-Titel, deren Abschnitte **nicht** zum gehashten Core zählen (Vergleich gegen den getrimmten Heading-Text ohne Markdown-Auszeichnung, case-sensitiv — wie `matrix.exclude-sections`); für ADRs typisch `[Geschichte]` ([`DC-FA-IMM-001`](lastenheft.md#dc-fa-imm-001--immutabilitäts-pin-gegen-core-drift-modul-immutable-opt-in)) |
| `vcs.paths` | string[] | leer | Glob-Klasse (wie `scan.ignore`) der zu schützenden Dateien; nur in der Range geänderte Pfade dieser Klasse werden geprüft; leer ⇒ Modul inert ([`DC-FA-VCS-001`](lastenheft.md#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in)) |
| `vcs.immutable-when` | string | — | Zeilen-Regex; die **BASE**-Version gilt als immutabel, wenn ihr **erstes** Vorkommen matcht (z. B. `^\*\*Status:\*\* Accepted`); muss kompilieren (sonst Exit 2) |
| `vcs.exclude-sections` | string[] | leer | wie `immutable.exclude-sections` — Heading-Titel, deren Abschnitte nicht zum Core zählen (für ADRs `[Geschichte]`) |
| `vcs.status-line` | string | leer | Zeilen-Regex der **Kopf**-Status-Zeile; ihr erstes Vorkommen **vor** der ersten `## `-H2 wird aus dem Core entfernt (eine gleichlautende Körper-Zeile bleibt); leer ⇒ keine Status-Zeile gestrippt |
| `vcs.head-allow` | string | leer | Zeilen-Regex; die HEAD-Status-Zeile (erstes Vorkommen) muss matchen, sonst `core-drift-vcs` (unzulässiger Status-Übergang); leer ⇒ keine Status-Übergangs-Prüfung |
| `vcs.ignore-link-targets` | bool | `false` | normiert beim Bilden des Core jedes Link-Ziel, das in BASE oder HEAD auflöst, auf Dateiname und Anker (Links nach der Erkennung des Moduls `links`): ein reiner Pfad-Nachzug einer umgezogenen Datei ist keine Drift, ein Nachzug auf eine Datei mit anderem Namen (ohne `vcs.follow-renames`) und jede Änderung am Linktext oder an der übrigen Zeile bleiben eine; Grenzen in [§`DC-FA-VCS-001.a`](#dc-fa-vcs-001a--git-diff-immutabilität-über-eine-commit-range-vcs) Schritt 4. Aus ⇒ byte-identisch |
| `vcs.follow-renames` | bool | `false` | liest die Umbenennungen der Range aus der git-Historie — Inhalts-Gleichheit (Blob-Kennung und Art) je Commit mit einem Eltern-Commit, mit `--staged` HEAD → Index; Kette entlang der Abstammung, Quelle nur ein Pfad aus BASE; Mehrdeutigkeit, eine Kette, deren Pfad ohne Umbenennung verschwindet, ein Ende, das in HEAD fehlt, und eine Basis, die kein Vorfahr von HEAD ist, ergeben keine Umbenennung — und setzt beim Bilden des Core ein Link-Ziel, dessen Umbenennung teilnimmt (Ende in HEAD, nicht in BASE, Ende genau einer Quelle), auf BASE- und HEAD-Seite gleich auf doppelte Marke, Endpfad und Anker: ein Nachzug auf den neuen Namen ist keine Drift. Unabhängig von `vcs.ignore-link-targets`; mit beiden wird ein teilnehmendes Ziel wie mit diesem Schlüssel allein gleichgesetzt, jedes andere wie mit `vcs.ignore-link-targets` allein normiert, und beide Formen gleichen sich nie. Ein unlesbares Objekt, das allein der Schlüssel liest (auch der Baum eines Eltern-Commits vor BASE) ⇒ Exit 2. Verfahren und Grenzen in [§`DC-FA-VCS-001.a`](#dc-fa-vcs-001a--git-diff-immutabilität-über-eine-commit-range-vcs) Schritt 2 und 4. Aus ⇒ byte-identisch, kein Commit zwischen BASE und HEAD wird gelesen |
| `commits.id-patterns` | string[] | leer | Regex-Liste der gültigen Traceability-Kennungen; eine bereinigte Message ohne Match auf **irgendein** Muster ⇒ `commit-untraceable`; jedes Muster muss kompilieren (sonst Exit 2); leer ⇒ Modul inert (Range-Modus) bzw. Exit 2 (Message-Modus, nichts zu prüfen) ([`DC-FA-COMMITS-001`](lastenheft.md#dc-fa-commits-001--traceability-kennung-in-commit-messages-über-eine-commit-range-modul-commits-opt-in)) |
| `commits.exempt-pattern` | string | leer | Zeilen-Regex gegen den **Betreff** (erste Zeile); Match ⇒ Message kennungs-frei erlaubt (Selbstkonfig `^(Merge \|Revert )`); muss kompilieren (sonst Exit 2); leer ⇒ keine Ausnahme |
| `planning.roadmap` | string | leer | `datei` (Wurzel-relativ, innerhalb der Repo-Wurzel); die Roadmap-Datei mit dem Aktiv-Status-Abschnitt. Ihr Verzeichnis ist das Slice-Verzeichnis. Leer ⇒ Modul inert ([`DC-FA-PLAN-001`](lastenheft.md#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in)) |
| `planning.heading` | string | `## Aktuelle Welle` | die kanonische H2-Überschrift des Aktiv-Status-Abschnitts (exakter, getrimmter Zeilen-Vergleich); fehlt sie ⇒ `planning-drift` (fail-closed) |
| `planning.marker` | string | `Keine aktive Welle` | literaler Ruhe-Marker-Teilstring; nur im `planning.heading`-Block gesucht; vorhanden ⇒ ruhende Welle |
| `planning.slice-glob` | string | `slice-*.md` | Glob (`path.Match` auf den Basisnamen) der Slice-Dateien im Roadmap-Verzeichnis; ≥1 Treffer ⇒ aktive-Welle-erwartet; ein explizit gesetztes Muster muss ein gültiges `path.Match`-Glob sein (sonst Exit 2 — verhindert ein fail-open Silent-Grün) |
| `planning.waves.dir` | string | leer | `verzeichnis` (Wurzel-relativ, innerhalb der Repo-Wurzel); Ort der **flachen** Wellendokumente. Gesetzt ⇒ dritte Fähigkeit aktiv; leer ⇒ inert (kein Wellendokument wird geöffnet) |
| `planning.waves.done-dir` | string | `<dir>/done` | Ruheort der Ergebnisnotizen |
| `planning.waves.mode` | string | `one` | Kardinalitäts-Modell der ersten Wellen-Aussage: `one` = Singleton (`hasActive` ⇔ genau eine Wellen-Kennung unter den flachen Dokumenten), `many` = Kennungs-Mengen-Gleichheit `planning.heading`-Block ⇔ Kennungs-Menge der flachen Dokumente (beide Richtungen, jede Kardinalität; der Ruhe-Marker geht **nicht** ein). Andere Werte — auch der **explizit leere** String — ⇒ Exit 2 |
| `planning.waves.glob` | string | `welle-*.md` | Basisnamen-Glob (`path.Match`) der **Plan**-Dokumente; `results-glob` wird davon **abgezogen** |
| `planning.waves.results-glob` | string | `welle-*-results.md` | Basisnamen-Glob der **Ergebnisnotizen** — das verpflichtende Artefakt einer geschlossenen Welle |
| `planning.waves.next-heading` | string | `## Nächste Wellen` | H2 des Vorschau-Registers (exakter, getrimmter Zeilen-Vergleich) |
| `planning.waves.closed-heading` | string | `## Abgeschlossene Wellen` | H2 des Abschluss-Registers |
| `planning.closure.dir` | string | leer | `verzeichnis` (Wurzel-relativ, innerhalb der Repo-Wurzel); das Verzeichnis der abgeschlossenen Slices, deren Closure-Notiz **strukturell** geprüft wird. Leer ⇒ Closure-Fähigkeit inert (keine Slice-Datei wird gelesen, Befundsatz byte-identisch); gesetzt, aber fehlend/unlesbar ⇒ `closure-note-missing` auf dem Verzeichnis (fail-closed) ([`DC-FA-PLAN-001`](lastenheft.md#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in)) |
| `planning.closure.glob` | string | Wert von `planning.slice-glob` | Basisnamen-Glob (`path.Match`) der Kandidaten **dieser** Fähigkeit — getrennt von `planning.slice-glob`, weil die Lifecycle-Invariante „noch in Arbeit“ und die Closure-Struktur „abgeschlossen“ zählt. Nicht gesetzt ⇒ Default-Verweis (Befundsatz byte-identisch); **explizit** leer oder kein gültiges Glob ⇒ Exit 2; kein Kandidat unter dem gesetzten Glob ⇒ `closure-note-missing` auf dem Verzeichnis (fail-closed) |
| `planning.closure.heading-pattern` | string | `^#{2,3} .*Closure-Notiz` | RE2 gegen die **getrimmte** Überschriften-Zeile; **genau ein** Treffer eröffnet den geprüften Abschnitt (mehrere ⇒ `closure-note-ambiguous`) (bis zur nächsten Überschrift gleicher oder höherer Ebene). Kein Treffer ⇒ `closure-note-missing`; ein nicht kompilierendes Muster ⇒ Exit 2 |
| `planning.closure.min-sentences` | int | `4` | Mindestzahl der Satzende-Zeichen (`.`, `!`, `?`) im Abschnitt **nach** Entfernen der Fenced-Code-Blöcke; darunter ⇒ `closure-note-thin`. Wert < 1 ⇒ Exit 2 (eine Schwelle von 0 wäre ein stilles Grün) |
| `planning.closure.placeholder` | bool | `false` | schaltet die vierte Struktur-Bedingung frei: der unausgefüllte Rumpf einer Vorlage ⇒ `closure-note-placeholder`. Aus ⇒ Schritt C4b entfällt, Befundsatz byte-identisch. Die Erkennung ignoriert **Inline-Code** und verwirft Autolinks/Adressen sowie HTML-Tags per Nachfilter |
| `planning.closure.boilerplate` | string[] | leer | literale Floskel-Phrasen, **case-insensitiv** und an **Wortgrenzen** gegen den bereinigten Abschnitts-Text geprüft; ein Treffer ⇒ `closure-note-boilerplate`. Bewusst **leer** per Default — der Vertrag bringt keine sprach-spezifischen Phrasen mit; ein leerer Eintrag ⇒ Exit 2 (er träfe jeden Text) |
| `planning.closure.recursive` | bool | `false` | liest die Kandidaten auch aus den Unterverzeichnissen von `planning.closure.dir` (die `SKIP_DIRS` ausgenommen); der Filter bleibt der Basisname nach `planning.closure.glob`. Ein unlesbares Unterverzeichnis ⇒ `closure-note-missing` mit seinem Pfad (fail-closed). Aus ⇒ nur das Verzeichnis selbst, Befundsatz byte-identisch |
| `planning.closure.skip-pattern` | string | leer (aus) | RE2 gegen den **rohen Inhalt** eines Kandidaten; trifft es, ist die Datei keine Kandidatin (etwa ein archivierter Stub). Eine unlesbare Datei bleibt Kandidatin und meldet sich fail-closed; nimmt es alle Kandidaten, gilt die Nullmengen-Regel — außer `planning.closure.skip-allows-empty` erklärt die Leere zum Ruhezustand. Nicht kompilierend ⇒ Exit 2 |
| `planning.closure.skip-allows-empty` | bool | `false` | erklärt eine Kandidatenmenge, die erst `planning.closure.skip-pattern` leert (es nahm mindestens eine Datei, keine bleibt übrig), zum Ruhezustand eines Repos, dessen Slices alle archiviert sind: **kein** Befund. Ohne ihn gilt die Nullmengen-Regel. Ohne `planning.closure.skip-pattern` ⇒ Exit 2 (halbe Aktivierung) |
| `structure[].files` | string | — | Glob (Pfad, wie `scan.ignore`) über **Wurzel-relative** Pfade des gesamten Baums, unabhängig von `scan.roots`/`scan.ignore`; Pflicht je Regel. Null Kandidaten — auch nach Abzug von `exempt-paths` und `skip-pattern`; nicht, wenn `skip-allows-empty` die Leere nach `skip-pattern` erklärt — ⇒ `section-missing` auf dem Glob ([`DC-FA-STRUCT-001`](lastenheft.md#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in)) |
| `structure[].section` | string | leer | Heading-**Klartext**, exakter Vergleich der getrimmten Überschriften-Zeile **einschließlich `#`-Folge**. Genau eines von `section`/`section-pattern` ist Pflicht — beide oder keines ⇒ Exit 2 |
| `structure[].section-pattern` | string | leer | RE2 gegen dieselbe getrimmte Zeile; Alternative zu `section` |
| `structure[].sections` | string | `one` | `one` = genau ein Treffer erwartet (0 ⇒ `section-missing`, > 1 ⇒ `section-ambiguous` + Abbruch für diese Datei); `each` = jeder Treffer wird geprüft (für **wiederkehrende** Abschnitte, 0 ⇒ `section-missing`). Anderer Wert ⇒ Exit 2 |
| `structure[].non-empty` | bool | `false` | der bereinigte Abschnitts-Text muss mindestens ein Nicht-Whitespace-Zeichen tragen ⇒ sonst `section-empty` |
| `structure[].min-sentences` | int | abwesend (aus) | Mindestzahl der Satzende-Zeichen (`.`, `!`, `?`) im bereinigten Abschnitts-Text — Fenced-Code entfernt **und Inline-Code geleert** —, gezählt nur, was **vor Whitespace oder Zeilenende** steht (`a.b.c.d.` ⇒ **eins**, nicht vier) ⇒ sonst `section-thin`; **explizit** < 1 ⇒ Exit 2 |
| `structure[].max-lines` | int | abwesend (aus) | Obergrenze der **Zeilenumbrüche** im bereinigten Abschnitts-Text — dieselbe Grundmenge wie `min-sentences`: Fenced-Code ist vollständig entfernt und zählt **nicht** mit ⇒ sonst `section-lines-exceeded` (`line` = Überschriftszeile); **explizit** < 1 ⇒ Exit 2 (Untergrenze **1**, nicht 0: der bereinigte Text ist so gut wie nie leer, `0` wäre faktisch ein Abschnitts-Verbot). **Abgrenzung zu `file[].max-lines`** ([`DC-FA-FILE-001`](lastenheft.md#dc-fa-file-001--zeilen--und-byte-obergrenzen-einer-ganzen-datei-modul-file-opt-in)): jenes zählt die **rohen** Zeilen einer **ganzen** Datei jeder Art (`wc -l`-Zählung), dieses den **bereinigten** Text **eines Abschnitts** einer Markdown-Datei — zwei Schlüssel gleichen Namens unter verschiedenen Top-Level-Blöcken (`structure:` vs. `file:`), keine gemeinsame Zusage |
| `structure[].max-tasks` | int | abwesend (aus) | Obergrenze der Task-Items **im Abschnitt**, nicht dateiweit ⇒ sonst `section-oversized`; **explizit** < 0 ⇒ Exit 2. **Abgrenzung zu `max-open-tasks`:** dieses zählt **alle** Items auf dem **bereinigten** Text und teilt dessen Blindstelle — ein überzähliger Backtick im Absatz macht den Rest unsichtbar; wer eine Zusage über **offene** Items braucht, die daran nicht abschaltet, nimmt den rohen Nachbarn |
| `structure[].max-open-tasks` | int | abwesend (aus) | Obergrenze der **offenen** Task-Items im Abschnitt, gezählt auf den **rohen** Zeilen ⇒ `section-tasks-open` **je Item auf seiner Zeile**; die ersten `max-open-tasks` in Dokument-Reihenfolge sind erlaubt. Erkannt über dieselbe Task-Item-Lexik wie `max-tasks`, verengt auf die leere Box — kein zweites Muster. Fence-treu; eine **mehrzeilige** Inline-Code-Spanne zählt mit, eine einzeilige nicht. Explizit gesetzt < 0 ⇒ Exit 2. **Abgrenzung zu `max-tasks`:** jenes zählt **alle** Items auf dem **bereinigten** Text |
| `structure[].open-tasks-require-marker` | string | leer (aus) | benannte Marke (dieselbe `hasMarker`-Form wie `require-all`), **konditioniert** auf `max-open-tasks`: greift **nur**, wenn dessen Zählung für den Abschnitt bereits mindestens einen Überschuss-Fund liefert — im Normalfall (alle Haken gesetzt) bleibt sie wirkungslos. Ist die Marke im durchsuchten Text vorhanden, entfallen **alle** `section-tasks-open`-Einzelbefunde dieses Abschnitts (Erlaubnis); fehlt sie, ersetzt **ein** `section-open-tasks-marker-missing` (`line` = Überschriftszeile) dieselben Einzelbefunde (Pflicht) — nie beide Grund-Codes zugleich für denselben Abschnitt. **Ohne** `max-open-tasks` ⇒ Exit 2 (halbe Aktivierung, wie `tasks-ignore-pattern` ohne `max-tasks`) |
| `structure[].open-tasks-require-marker-section` | string | leer (derselbe Abschnitt) | RE2 gegen **dieselbe** rohe, getrimmte Überschriften-Zeile wie `section-pattern` (samt `#`-Folge) — verlegt die Marken-Suche von `open-tasks-require-marker` in **jeden** Abschnitt der Datei, dessen Überschrift trifft (Vereinigung mehrerer Treffer). **Abwesend** sucht die Marke weiterhin im **gezählten** Abschnitt selbst (byte-identisch zum Vorzustand ohne den Schlüssel). Trifft das Muster **keinen** Abschnitt, gilt die Marke als fehlend — eine Datei ohne den benannten Abschnitt hat per Definition auch keine Marke darin. **Ohne** `open-tasks-require-marker` ⇒ Exit 2 (halbe Aktivierung); nicht kompilierend ⇒ Exit 2 |
| `structure[].tasks-ignore-pattern` | string | leer (aus) | RE2 gegen den **Item-Text hinter Listen-Marker und Checkbox** (nicht die Zeile — sonst bezeichnete `^` immer den Marker und die verankerte Form wäre unschreibbar); Treffer zählen für `max-tasks` **nicht** mit. Gelesen wird der **bereinigte** Text: ein Muster auf einen Ausdruck in **Backticks** trifft Leerzeichen. Ist der Schlüssel gesetzt, nennt die Meldung die Zahl der ignorierten Items — **auch bei null**; ein `hint` derselben Regel **ersetzt** sie. Nicht kompilierend ⇒ Exit 2; **ohne** `max-tasks` ⇒ Exit 2 (halbe Aktivierung) |
| `structure[].forbid-pattern` | string | leer | RE2 gegen den **gesamten** bereinigten Abschnitts-Text; Treffer ⇒ `section-forbidden` |
| `structure[].require-pattern` | string | leer | RE2, Spiegelbild von `forbid-pattern`; **kein** Treffer ⇒ `section-pattern-missing`. Deckt zugesagte Aussagen, die **innerhalb** einer Auszeichnung stehen und deshalb keine Marke sind |
| `structure[].require-all` | string[] | leer | benannte Marken, die **alle** vorkommen müssen — als hervorgehobener Textlauf am Zeilen-Anfang nach optionalem **Listen-Marker** (`- **M:**`, `**M:**`, `- **M (Zusatz):**`) ⇒ sonst `section-marker-missing`; leerer Eintrag ⇒ Exit 2 |
| `structure[].hint` | string | leer (aus) | vom Konfigurations-Autor **verfasste** Erläuterung dieser Regel: sie schreibt das Befund-Feld `message` ([`SPEC-001`](#spec-001--befund)) und erscheint damit als vierte Spalte der Befund-Zeile und als `Hinweis:`-Zeile in `--doctor`. **Gewinnt** gegen die modul-eigene Meldung — der Grund-Code sagt die **Art** des Defekts, der Hinweis die **Zusage**, die die Regel hütet. **Drei Befunde ausgenommen:** unlesbarer Dateibaum, leer laufende Regel (`section-missing` auf dem Glob) und unlesbare **Einzeldatei** — dort hat die Regel nicht gemessen. **Explizit** leer, nur Whitespace, oder mit Tab/Zeilenumbruch ⇒ Exit 2: ein leerer Hinweis sagt nichts zu, ein mehrzeiliger bräche die Zeilen- und Feldgrenze. **Kein Fix-Kandidat** — der ist abgeleitet und speist `--repair` ([`DC-FA-CLI-007`](lastenheft.md#dc-fa-cli-007--diagnose-modus)), dieser Text wird nie angewendet |
| `structure[].headings-match` | string | leer (aus) | RE2 gegen den **Text** jeder Überschrift der Ebene `headings-level` **innerhalb** des Abschnitts (ohne `#`-Folge, getrimmt); jede nicht matchende ⇒ `section-heading-mismatch` auf **ihrer** Zeile. Nicht kompilierend ⇒ Exit 2 |
| `structure[].table` | map | abwesend (aus) | Klammer der beiden **Tabellen**-Bedingungen: beide sprechen über dieselbe Tabelle, adressieren ihre Spalte aber verschieden — `order-column` über die **Position**, `column[].name` über den **Namen**. Weder `order` noch ein `column`-Eintrag ⇒ Exit 2: eine leere Klammer sagt nichts zu |
| `structure[].table.order` | string | leer (aus) | `asc` oder `desc` — schaltet die **Chronologie-Monotonie** scharf: die Schlüsselspalte jeder zusammenhängenden Tabelle des Abschnitts wird **typisiert** (ISO-Datum, Punkt-Version; **rohe** Zeilen — benannte Ausnahme von der Bereinigung) und nicht-strikt monoton verglichen ⇒ sonst `section-unordered` (auch Leerlauf ohne Datenzeile) bzw. `section-cell-untyped` (untypisierbare Zelle/Typ-Mischung). Anderer Wert ⇒ Exit 2 |
| `structure[].table.order-column` | int | 1 | 1-basierte Schlüsselspalte der Chronologie-Bedingung (**Position**, nicht Name — hier fällt ein Griff daneben als `section-cell-untyped` auf); **explizit** < 1 ⇒ Exit 2, gesetzt ohne `table.order` ⇒ Exit 2. Steht sie **explizit**, gehört sie zur Regel-Identität: zwei Chronologie-Zusagen über denselben Abschnitt sind sonst ein Konfigurations-Duplikat |
| `structure[].table.column` | list | leer (aus) | Liste der **Zellengrenzen**-Zusagen; je Eintrag **eine** Spalte, unabhängig ausgewertet. Mehrere Spalten desselben Abschnitts brauchen damit **keine** zweite Regel mit wiederholtem Selektor. Derselbe `name` zweimal ⇒ Exit 2: beide Einträge trügen dasselbe Befund-Ziel und fielen unter die Deduplikation zusammen |
| `structure[].table.column[].name` | string | Pflicht je Eintrag | **Kopfzeilen-Name** der geprüften Spalte (exakter Vergleich der getrimmten Kopfzelle) — nicht ihre Position: eine eingefügte Spalte verschöbe die Messung sonst still. Bindet je Tabelle; kein Treffer ⇒ Tabelle irrelevant, mehr als einer ⇒ `section-column-missing` auf der Kopfzeile, **keine** bindende Tabelle im Abschnitt ⇒ derselbe Code an der Überschrift. Leer oder nur Weißraum ⇒ Exit 2 |
| `structure[].table.column[].cell-max-chars` | int | abwesend (aus) | Obergrenze der Zellenlänge in **Zeichen** (Unicode-Runen, nicht Bytes) für die Spalte aus `name`; darüber ⇒ `section-cell-oversized` auf **ihrer** Zeile. **Explizit** < 1 ⇒ Exit 2 |
| `structure[].table.column[].cell-min-chars` | int | abwesend (aus) | Untergrenze derselben Zelle; darunter ⇒ `section-cell-undersized` auf **ihrer** Zeile — die **leere** Zelle eingeschlossen, die unter einer Obergrenze allein grün passiert. **Explizit** < 1 ⇒ Exit 2; `cell-min-chars` > `cell-max-chars` ⇒ Exit 2 (keine Zelle erfüllt beides). **Aktivierung:** jeder Eintrag verlangt **mindestens eine** der beiden Grenzen — eine Spalte ohne Schwelle misst nichts ⇒ Exit 2 |
| `structure[].headings-level` | int | Abschnitts-Ebene + 1 | 1-basierte ATX-Ebene der geprüften Überschriften; außerhalb 1–6 ⇒ Exit 2, gesetzt ohne `headings-match` ⇒ Exit 2. **Nicht** zu verwechseln mit `planning.closure.heading-pattern`: jener ist ein **Selektor** (welcher Abschnitt), dies eine **Bedingung** (welche Form) — beide Blöcke können im selben Profil stehen. Ein Wert **flacher** als der Abschnitt kann in ihm nicht vorkommen — die Bedingung ist dann wirkungslos |
| `structure[].exempt-paths` | string[] | leer | Glob (wie `scan.ignore`) über die Quell-Pfade; Treffer werden von **dieser** Regel nicht geprüft — hebeln den Leerlauf-Befund aber nicht aus |
| `structure[].skip-pattern` | string | leer (aus) | RE2 gegen den **rohen Inhalt** einer Datei; trifft es, ist sie für **diese** Regel keine Kandidatin (etwa ein archivierter Stub). Eine unlesbare Datei bleibt Kandidatin und meldet sich fail-closed; nimmt es alle übrigen Dateien, gilt die Nullmengen-Härte — außer `skip-allows-empty` der Regel erklärt die Leere zum Ruhezustand. Nicht kompilierend ⇒ Exit 2 |
| `structure[].skip-allows-empty` | bool | `false` | erklärt eine Kandidatenmenge, die erst `skip-pattern` **dieser** Regel leert (es nahm mindestens eine Datei, keine bleibt übrig), zum Ruhezustand: **kein** Befund. Eine Menge, die `exempt-paths` leert, bleibt `section-missing`. Ohne `skip-pattern` ⇒ Exit 2 (halbe Aktivierung) |
| `structure[].exempt-expect-count` | int | abwesend (Nullmengen-Härte gilt) | **erwartete Anzahl** der von `exempt-section-pattern` abgezogenen Abschnitte. Stimmt sie, ist eine geleerte Menge **kein** Befund (der deklarierte Bestandszustand); weicht sie ab ⇒ `section-exempt-mismatch` (`line` = 1), in **beide** Richtungen und auch bei verbleibender Restmenge. **Zeiger-Semantik:** eine explizit deklarierte **0** bedeutet *„das Muster soll heute noch nichts treffen"* und ist von „nicht deklariert" unterscheidbar. Greift **nur** nach dem Abzug — trifft schon `section-pattern` nichts, bleibt es `section-missing`. Geht **nicht** in die Regel-Identität ein: zwei erwartete Zahlen über derselben Regel sind ein Widerspruch, kein Paar. Ohne `exempt-section-pattern` ⇒ Exit 2; Wert < 0 ⇒ Exit 2 |
| `structure[].exempt-section-pattern` | string | leer (aus) | RE2 gegen **dieselbe** getrimmte Überschriften-Zeile wie `section-pattern` (**einschließlich `#`-Folge** — ein analog geschriebenes Muster soll nicht still danebengreifen); getroffene Abschnitte prüft **diese** Regel nicht. Geschwister von `exempt-paths` eine Granularitätsstufe tiefer, für Bestände **innerhalb einer Datei**. Läuft **vor** der Kardinalitäts-Prüfung; leert es die Menge ⇒ `section-missing` mit Schlüssel und Zahl in der Meldung — und dieser Befund behält seine modul-eigene Meldung auch neben einem `hint` (die Regel hat dort nicht gemessen). **Sieht Inline-Code**, anders als das Item-Muster: es teilt die Zeichenkette mit `section-pattern`. Ein **gesetztes** Muster geht in die Regel-Identität ein (`… :: ohne <muster>`), ein leeres nicht. Nicht kompilierend ⇒ Exit 2 |
| `file[].files` | string | — | Glob (Pfad, wie `scan.ignore`) über **Wurzel-relative** Pfade des gesamten Baums, unabhängig von `scan.roots`/`scan.ignore`; Pflicht je Regel. Null Kandidaten — auch nach Abzug von `exempt-paths` — ⇒ `file-no-match` auf dem Glob ([`DC-FA-FILE-001`](lastenheft.md#dc-fa-file-001--zeilen--und-byte-obergrenzen-einer-ganzen-datei-modul-file-opt-in)) |
| `file[].max-lines` | int | abwesend (aus) | Obergrenze der Zeilen der **ganzen** Datei (roh gezählt, wie `wc -l` plus eine unvollständige Schlusszeile) ⇒ sonst `file-lines-exceeded`; **explizit** < 0 ⇒ Exit 2. Mindestens eines von `max-lines`/`max-bytes` ist Pflicht |
| `file[].max-bytes` | int | abwesend (aus) | Obergrenze der Byte-Größe der **ganzen** Datei (roh, `len(content)` — kein bereinigter Text) ⇒ sonst `file-bytes-exceeded`; **explizit** < 0 ⇒ Exit 2. Mindestens eines von `max-lines`/`max-bytes` ist Pflicht |
| `file[].exempt-paths` | string[] | leer | Glob (wie `scan.ignore`) über die Kandidaten-Pfade dieser Regel — verkleinert nur, trägt keinen eigenen Grund-Code. Hebt den Leerlauf-Befund **nicht** aus: bleiben nach Abzug null Kandidaten, meldet `file-no-match` weiter |
| `file[].hint` | string | leer (aus) | vom Konfigurations-Autor **verfasste** Erläuterung; schreibt das Befund-Feld `message` eines Schwellen-Befunds ([`SPEC-001`](#spec-001--befund)) — dieselbe Form wie `structure[].hint`. **Zwei Befunde ausgenommen:** `file-no-match` und der unlesbare Dateibaum — dort hat die Regel nicht gemessen. Explizit leer oder mit Tab/Zeilenumbruch ⇒ Exit 2 |
| `workflows.dir` | string | leer (aus) | Verzeichnis der Workflow-Dateien — **Aktivierungs-Schalter** des Moduls; leer ⇒ inert (keine Datei geöffnet). Der Ort ist **nicht verdrahtet**, weil er CI-System-spezifisch ist. Gelesen werden die Dateien **unmittelbar** darin mit Endung `.yml` **oder** `.yaml`; null Kandidaten oder null `uses:`-Referenzen ⇒ Befund (fail-closed). Nur Weißraum ⇒ Exit 2 |
| `workflows.exempt-paths` | string[] | leer | Globs über Wurzel-relative Pfade; Treffer werden **nicht** geprüft. Ungültiges Glob ⇒ Exit 2. **Hebt den Leerlauf-Befund nicht aus:** bleiben nach Abzug null Kandidaten, ist das derselbe fail-closed-Befund |
| `reviews.done-dir` | string | leer (aus) | Verzeichnis der `done/`-Slice-Pläne — **Aktivierungs-Schalter** des Moduls; leer ⇒ inert (keine Datei geöffnet). Gelesen werden die Dateien **unmittelbar** darin (mit `reviews.recursive` auch in Unterverzeichnissen) mit Endung `.md` und Präfix `slice-`; null Kandidaten ⇒ Befund (fail-closed). Nur Weißraum ⇒ Exit 2 |
| `reviews.reviews-dir` | string | leer | Verzeichnis der Review-Reports; **Pflicht**, sobald `done-dir` gesetzt ist (sonst Exit 2). Unmittelbar (nicht rekursiv) gelistet; unlesbar ⇒ derselbe fail-closed-Befund wie null Kandidaten |
| `reviews.exempt-paths` | string[] | leer | Globs über Wurzel-relative Pfade; Treffer werden **nicht** geprüft. Ungültiges Glob ⇒ Exit 2. **Hebt den Leerlauf-Befund nicht aus:** bleiben nach Abzug null Kandidaten, ist das derselbe fail-closed-Befund |
| `reviews.promise-pattern` | string | Phrase „unabhängiger Review" oder Vorlagen-Form „Review durchgeführt" am Anfang eines Punkt-Teils (hinter der Task-Box, `;` oder `,`, auch über einen Zeilenumbruch) | RE2 gegen den Text eines DoD-Punkts (Checkbox-Zeile ab dem Bullet samt Folgezeilen); ein Treffer ist eine Review-Zusage. **Explizit** leer ⇒ Exit 2 (es träfe jeden Punkt); ohne Wert (YAML-`null`) ⇒ abwesend; nicht kompilierend ⇒ Exit 2 |
| `reviews.match` | string | `id` | Zuordnung Report → Slice: `id` über die `slice-<NNN>`-Kennung im Report-Namen (ein Slice mit Zusage ohne Kennung im Namen ⇒ `review-missing`), `name` über den Basisnamen des Slice ohne `.md` als Teil des Report-Namens, gefolgt von einem Zeichen, das weder Buchstabe noch Ziffer ist (in jeder Schrift), oder dem Namensende — nötig für Slug-Kennungen; trägt der Report-Name so auch einen längeren Slice-Basisnamen aus `reviews.done-dir`, der den kürzeren enthält, deckt er nur den längeren. Anderer Wert ⇒ Exit 2 |
| `reviews.require-promises` | bool | `false` | Kandidaten ohne eine einzige Zusage ⇒ `review-missing` auf `reviews.done-dir`; aus ⇒ legitimer Zustand, kein Befund |
| `reviews.recursive` | bool | `false` | liest auch die Unterverzeichnisse von `reviews.done-dir` (die `SKIP_DIRS` ausgenommen); ein unlesbares Unterverzeichnis ⇒ `review-missing` mit seinem Pfad |
| `reviews.skip-pattern` | string | leer (aus) | RE2 gegen den **rohen Inhalt** eines Kandidaten; Treffer ist kein Kandidat (etwa ein archivierter Stub); eine unlesbare Datei bleibt Kandidatin; nimmt es alle Kandidaten, gilt die Nullmengen-Regel — außer `reviews.skip-allows-empty` erklärt die Leere zum Ruhezustand. Nicht kompilierend ⇒ Exit 2 |
| `reviews.skip-allows-empty` | bool | `false` | erklärt eine Kandidatenmenge, die erst `reviews.skip-pattern` leert (es nahm mindestens eine Datei, keine bleibt übrig), zum Ruhezustand eines Repos, dessen Slices alle archiviert sind: **kein** Befund. Ohne ihn gilt die Nullmengen-Regel. Ohne `reviews.skip-pattern` ⇒ Exit 2 (halbe Aktivierung) |
| `mentions.artifacts` | Liste von Globs | leer (aus) | **Soll-Menge**: die Artefakte, deren Erwähnung geprüft wird. Aufgesammelt aus dem **ganzen** Baum ab der Repository-Wurzel unter der Skip-Liste **und** `scan.ignore`, **nicht** eingeschränkt auf `scan.roots`; Glob-Semantik wie `scan.ignore` (`**` über beliebig viele Segmente). Verzeichnisse sind keine Mitglieder. Ohne `mentions.documents` ⇒ Exit 2; leeres Glob oder Treffermenge leer ⇒ Exit 2 |
| `mentions.documents` | Liste von Globs | leer (aus) | **Ist-Menge**: die Dokumente, in denen gesucht wird — als **Vereinigung** gelesen. Ein Block ist **ein** Paar: zwei unabhängige Invarianten in einem Block halten keine von beiden. Ohne `mentions.artifacts` ⇒ Exit 2; Treffermenge leer ⇒ Exit 2 |
| `mentions.match` | `path` \| `basename` | `path` | Erkennungsform: der '/'-relative Pfad oder nur der Dateiname. Gesucht wird als **eigenständige Nennung** (Grenz-Prüfung links und rechts; links unter `basename` ist `/` ausgenommen). Ein anderer Wert ⇒ Exit 2 |
| `metrics.plans-dir` | string | leer (aus) | Verzeichnis der Pläne; geprüft wird jede Datei `slice-*.md` **unmittelbar** darin (nicht rekursiv). **Pflicht**, sobald ein `metrics`-Block steht; ein fehlendes Verzeichnis ist Exit 2. Nicht auf `scan.roots` beschränkt. |
| `metrics.block` | string | leer (aus) | Info-String des Fenced-Blocks. **Pflicht.** |
| `metrics.fields.path` · `.base` · `.estimate` · `.limit` · `.exception` · `.cut-reason` | string | `path` · `base` · `estimate` · `limit` · `exception` · `cut-reason` | Feldnamen im Block: Pfad (wiederholbar), Basis, Schätzung, Obergrenze, Ausnahme-Eintrag (wiederholbar), Pflichtfeld der Schwellenregel. Verschieden voneinander. |
| `metrics.estimate-inputs` | Abbildung Feldname → Faktor | leer | Zahlenfelder des Blocks, die mit ihrem Faktor in die Schätzung eingehen; jedes steht in jedem Block (Pflicht), ein Faktor ohne Wert oder < 0 ist Exit 2. |
| `metrics.table.header` | string[] | leer (aus) | Zellen des Tabellenkopfs, bytegleich und in dieser Reihenfolge. **Pflicht.** |
| `metrics.table.key-column` · `.class-column` | string | leer | Kopfzelle der Schlüsselspalte (nicht leer, eindeutig) bzw. der Klassenspalte; beide stehen im Kopf. **Pflicht.** |
| `metrics.table.classes` | Abbildung Klasse → Faktor | leer | zulässige Werte der Klassenspalte mit dem Faktor je Zeile; jede andere Zelle ist ein Eingabefehler. **Pflicht**, nicht leer. |
| `metrics.surcharge.numerator` · `.denominator` | ganze Zahl | leer | Bruch `numerator / denominator` der Aufrundung `rounding · ⌈numerator · Schätzung / denominator⌉`; `denominator` ≥ 1 (im Anlass-Repo 135 und 10000: Zuschlag 1,35, durch die Einheit 100 geteilt). **Pflicht.** |
| `metrics.rounding` | ganze Zahl ≥ 1 | leer | Einheit, auf deren Vielfaches die Obergrenze aufgerundet wird. **Pflicht.** |
| `metrics.cut-threshold` | ganze Zahl ≥ 0 | leer (aus) | Schwelle für `numerator · Schätzung`; darüber ist das Feld `cut-reason` Pflicht. Leer: keine Schwellenregel. |
| `metrics.excluded` | string[] | leer | Pfade (literal), die die Messung immer ausnimmt, auch wenn ein Pfad des Blocks sie enthält. |
| `pinsync.pins` | Liste von Pins | leer (aus) | Die zu vergleichenden Werte. **Pflicht**, sobald das Modul aktiv ist (leer ⇒ Exit 2). |
| `pinsync.pins[].name` | string | leer | Name des Pins; nicht leer, eindeutig über alle Pins. Er steht als `target` im Befund. |
| `pinsync.pins[].sources` | Liste | leer | Quellen des Pins; **mindestens zwei** (sonst Exit 2). Die Reihenfolge ist die der Befunde und bestimmt den Bezug des Vergleichs. |
| `pinsync.pins[].sources[].file` | string | leer | Pfad der Quelle, relativ zur Scan-Wurzel; literal (kein Glob, kein `..`, nicht absolut). Nicht auf `scan.roots` beschränkt. Kein Symlink, auch nicht in einem Verzeichnis-Segment (Exit 2). |
| `pinsync.pins[].sources[].pattern` | string | leer | RE2-Ausdruck mit **genau einer** Fanggruppe; läuft je Zeile. Zwei Quellen eines Pins dürfen nicht dasselbe `file` **und** dasselbe `pattern` tragen. |
| `linelength.max-chars` | int | abwesend | Obergrenze der Zeichen je Zeile (Unicode-Codepunkte der rohen Zeile ohne Zeilenende); Länge **größer** als der Wert ⇒ `line-chars-exceeded`, genau auf der Grenze befundfrei. **Pflicht**, sobald das Modul aktiv ist (fehlt ⇒ Exit 2); gesetzt und keine ganze Zahl ≥ 1 ⇒ Exit 2 ([`DC-FA-LLEN-001`](lastenheft.md#dc-fa-llen-001--zeilenlänge-in-markdown-dateien-modul-linelength-opt-in)) |
| `linelength.exempt-code-blocks` | bool | `true` | Zeilen in Fenced-Code samt Zäunen werden nicht gemessen (Antwort der geteilten Lexik); `false` misst sie mit |
| `linelength.exempt-tables` | bool | `true` | Zeilen außerhalb von Fenced-Code, die nach null bis drei Leerzeichen (U+0020) mit `\|` beginnen, werden nicht gemessen — eine Trennzeile wird nicht verlangt; vier und mehr Leerzeichen, ein Tab und `> \|` davor lassen die Zeile gemessen; `false` misst sie mit |
| `linelength.exempt-unbreakable` | bool | `true` | eine Zeile über der Grenze, die ein Wort (längste Folge ohne Space und Tab) mit mehr als `max-chars` Codepunkten trägt, ist ausgenommen und zählt in der Bezugsmenge; `false` meldet sie |
| `linelength.exempt-paths` | string[] | leer | Glob (wie `scan.ignore`, relativ zur Repo-Wurzel); Dateien ganz ohne `linelength`-Prüfung — datei-weit, nach `linelength.scope` bzw. dem globalen Scan. **Segmentweise** validiert; leerer Eintrag oder ungültiges Segment ⇒ Exit 2 |
| `tracked.exempt-targets` | string[] | leer | Glob (wie `scan.ignore`); **aufgelöste Ziel-Pfade**, die matchen, werden nicht auf Getrackt-Status geprüft — **referenz-weit** (analog `codepaths.ignore-refs`), für absichtlich untrackte Ziele; jedes Glob **segmentweise** gültig und nicht leer (sonst Exit 2); ohne Eintrag byte-identisch ([`DC-FA-TRK-001`](lastenheft.md#dc-fa-trk-001--getrackt-status-auflösbarer-referenz-ziele-modul-tracked-opt-in)) |
| `targets.makefiles` | string[] | leer | Wurzel-relative Makefile-Dateien **oder Glob-Muster** (Eintrag mit `*`/`?`/`[`, `matchGlob`, `**` erlaubt), aus denen Regelnamen per statischer Zeilen-Heuristik extrahiert werden; leer ⇒ Richtungen 1 und 2 inert (Schritt 5a läuft unabhängig); eine fehlende/unlesbare Datei, ein Glob ohne Treffer oder ein ungültiges Glob ⇒ Exit 2 ([`DC-FA-TGT-001`](lastenheft.md#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in)) |
| `targets.doc-tables` | string[] | leer | Wurzel-relative Doku-Dateien; ihre `make X`-**Tabellenzeilen** (nur Zeilen mit Pipe in Spalte 0, keine Prosa) werden gegen die Makefile-Regelmenge geprüft (Richtung 1 `gate-phantom`); leer ⇒ Richtung 1 entfällt; fehlende Datei ⇒ Exit 2 |
| `targets.authority` | string \| string[] | leer | Wurzel-relative Doku-Datei oder Liste wörtlicher Doku-Dateien; **jede** nicht-exempte Makefile-Regel muss in **mindestens einer** als `make X`-Tabellenzeile stehen (Richtung 2 `gate-undocumented`); leer (String, Null oder Liste) ⇒ Richtung 2 entfällt; Einträge wörtlich, auch mit Glob-Zeichen; fehlende Datei oder leerer/Null-/Nicht-Pfad-Listeneintrag ⇒ Exit 2 |
| `targets.authority-disjoint` | bool | `false` | `true` ⇒ ein Target, das in mehr als einer `targets.authority`-Datei von einer Tabellenzeile in der ersten Zelle geführt wird, meldet `gate-declared-twice` an jeder späteren führenden Zeile (Erwähnungen in anderen Zellen zählen nicht; läuft auch ohne `targets.makefiles`); ohne Wirkung bei weniger als zwei verschiedenen Dateien; kein Bool ⇒ Exit 2 |
| `targets.exempt-targets` | string[] | leer | Regelnamen (**exakt**-Vergleich, **kein** Glob — anders als `tracked.exempt-targets`, das Pfad-Globs matcht), die von der Doku-Pflicht (Richtung 2) ausgenommen sind (Utility-Targets); ohne Eintrag prüft Richtung 2 jede Regel |
| `trace.requirements` | map oder Liste von map | — | Objekt (die Schlüssel darunter) **oder** nichtleere Liste solcher Objekte; jeder Eintrag trägt dieselben Schlüssel mit derselben Bedeutung, Fail-closed-Meldungen nennen den Eintrags-Index. Doppelte Kennung über Einträge und leere Liste ⇒ Exit 2; Objekt-Form und fehlender Block byte-identisch ([`DC-FA-REQ-001`](lastenheft.md#dc-fa-req-001--anforderungsquellen-als-headings-oder-tabellen)) |
| `trace.requirements.source` | string | `spec/lastenheft.md` | Wurzel-relative Anforderungsdatei; muss innerhalb der Repo-Wurzel liegen; leer/abwesend ⇒ Default und aktiviert keinen Strict-Guard. Ein **nichtleerer expliziter** Wert aktiviert fail-closed bei fehlender Quelle/null erkannten Anforderungen ([`DC-FA-REQ-001`](lastenheft.md#dc-fa-req-001--anforderungsquellen-als-headings-oder-tabellen)) |
| `trace.requirements.id-pattern` | string | `[A-Z][A-Z0-9]*-(?:FA-[A-Z]+\|QA)-\d+[A-Za-z]?` | Regex; erkennt eine Anforderungs-Kennung als **Ganz-Token** im Heading bzw. **Ganzzelle** der ID-Spalte und als Vorkommen in ADR-/Slice-Dateien; muss kompilieren (sonst Exit 2); leer ⇒ Default |
| `trace.requirements.format` | string | `headings` | `headings` oder `table`; leer ⇒ `headings`; anderer Wert ⇒ Exit 2. `table` aktiviert den Strict-Guard und verlangt `trace.requirements.table`; ohne `trace`-Block bleibt die RTM byte-identisch |
| `trace.requirements.table` | map | — | Pflicht genau bei `format: table`, bei `headings`/leer verboten (sonst Exit 2); bindet Tabellenzellen nach exaktem Header-Namen |
| `trace.requirements.table.id-column` | string | — | nichtleerer Header-Name der ID-Spalte; muss in einer relevanten Tabelle genau einmal vorkommen, sonst Exit 2 |
| `trace.requirements.table.text-column` | string | — | einzelner nichtleerer Header-Name der Text-/Titelspalte; alternativ zu `text-columns` |
| `trace.requirements.table.text-columns` | string[] | — | nichtleere, duplikatfreie Liste alternativer exakter Text-Header; je relevanter Tabelle muss genau einer und jeder deklarierte Name quellweit mindestens einmal vorkommen; alternativ zu `text-column` |
| `trace.requirements.table.modality-column` | string | leer | optionaler Header-Name der alleinigen Modalitätsquelle; gesetzt ⇒ muss genau einmal vorkommen, sonst Exit 2; ohne ihn klassifiziert `modality` die Textspalte |
| `trace.requirements.table.duplicate-ids` | string | `error` | `error`, `first` oder `last`; Default weist doppelte IDs ab, die Overrides lösen historische Mehrfachdefinitionen deterministisch |
| `trace.adrs.dir` | string | `docs/plan/adr` | Wurzel-relatives Referenz-Verzeichnis der ADRs (rekursiv gescannt); fehlt es ⇒ keine ADR-Referenzen (kein Fehler); leer ⇒ Default |
| `trace.adrs.file-pattern` | string | `^(\d{4})-.*\.md$` | Regex auf den **Basisnamen**; **Capture-Gruppe 1** = Owner-Kennung der Datei; muss kompilieren **und ≥1 Capture-Gruppe** haben (sonst Exit 2 — sonst wäre die Owner-Ableitung undefiniert); Dateien ohne Treffer übersprungen; leer ⇒ Default |
| `trace.adrs.id-prefix` | string | `ADR-` | der Owner-Kennung (Capture-Gruppe 1) vorangestellt (`ADR-` + Capture `NNNN` ⇒ die ADR-Kennung `ADR-NNNN`); leer ⇒ Default `ADR-` (ein leerer ADR-Präfix ist nicht ausdrückbar, [`DC-FA-CLI-009`](lastenheft.md#dc-fa-cli-009--requirements-traceability-matrix) Out-of-Scope) |
| `trace.slices.dir` | string | `docs/plan/planning` | Wurzel-relatives Referenz-Verzeichnis der Slices (rekursiv); fehlt es ⇒ keine Slice-Referenzen (alle Anforderungen Waisen); leer ⇒ Default |
| `trace.slices.file-pattern` | string | Default-Erkennung: `^(slice-\d+)-.*\.md$`, sonst `^(slice-[a-z0-9]+(?:-[a-z0-9]+)*)\.md$` (Namens-Fall, ohne Dateien unter einem Segment `observations` unterhalb von `trace.slices.dir`) | Regex auf den **Basisnamen**, gilt gesetzt unverändert und ohne den `observations`-Ausschluss; **Capture-Gruppe 1** = Owner-Kennung; muss kompilieren **und ≥1 Capture-Gruppe** haben (sonst Exit 2); Dateien ohne Treffer (z. B. `README.md`) übersprungen; leer ⇒ Default |
| `trace.slices.id-prefix` | string | leer | der Owner-Kennung vorangestellt; Default **leer** (der Slice-Dateiname trägt die volle Kennung `slice-NNN`); setzbar (z. B. `Slice ` ⇒ `Slice 063`) |
| `trace.coverage` | list | leer | opt-in **Liste** kuratierter Coverage-Quellen ([`DC-FA-COV-001`](lastenheft.md#dc-fa-cov-001--kuratierte-coverage-quellen-der-rtm-tracecoverage-opt-in)); leer/abwesend ⇒ **keine** Coverage-Spalte, RTM byte-identisch ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)) |
| `trace.coverage[].files` | string[] | — | **explizite** Wurzel-relative Pfad-Liste (keine `dir`/`file-pattern`-Ableitung — gegen ADR-/Slice-Kontamination); nicht leer; jede Datei muss existieren (sonst Exit 2, fail-closed) |
| `trace.coverage[].label` | string | — | feste Owner-Kennung in der **Coverage**-Spalte (z. B. `Trace`); nicht leer (Exit 2) |
| `trace.coverage[].ranges` | bool | `true` | expandiert Range-/Enum-Notation: `<FAM>-AAA..BBB` (inklusiv, breiten-erhaltend) + `<FAM>-AAA/BBB/CCC`; jede expandierte ID gegen `trace.requirements.id-pattern` validiert (Nicht-Treffer verworfen); `AAA>BBB` oder Breiten-Mismatch ⇒ Exit 2. `false` ⇒ nur exakte IDs |
| `trace.coverage[].sections` | string[] | leer | **Whitelist**: nur diese H2/H3-Abschnitte zählen als Coverage (Span wie `matrix.exclude-sections` — Überschrift bis zur nächsten gleich-/höherrangigen); leer ⇒ ganze Datei |
| `trace.coverage[].exclude-sections` | string[] | leer | **Blacklist**: diese Abschnitte zählen **nicht** (Span wie `matrix.exclude-sections`); gegen „…ohne Design-Artefakt"-Listen, die sonst nicht gedeckte IDs kreditierten |
| `trace.requirements.modality` | map | leer | opt-in Modalitäts-Klassifikation ([`DC-FA-MOD-001`](lastenheft.md#dc-fa-mod-001--modalitäts-klassifikation-der-anforderungen-tracerequirementsmodality-opt-in)); abwesend ⇒ **keine** Modality-Spalte, `--require-complete` gatet alle Waisen, RTM byte-identisch ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)) |
| `trace.requirements.modality.levels` | map | Built-in DE+EN | Stufen-Name → Schlüsselwort-Liste; leer ⇒ Default (`must`/`should`/`may` mit DE+EN-RFC-2119-Verben inkl. Negationen `DARF NICHT`→must, `MUSS NICHT`→may). Ein leerer Stufen-Name/leeres Keyword ⇒ Exit 2. Matching: erster Treffer im Anforderungs-Body (Span wie `matrix.exclude-sections`), **längste Phrase zuerst**, case-insensitiv, wortgrenzen-genau |
| `trace.requirements.modality.require-levels` | string[] | `[must]` | Stufen, deren Waisen `--require-complete` gaten ([`DC-FA-CLI-011`](lastenheft.md#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code)); jeder Eintrag muss ein deklarierter Stufen-Name **oder** `unknown` sein (sonst Exit 2). Anforderung ohne Keyword-Treffer ⇒ Stufe `unknown` |
| `trace.cross-consistency` | map | leer | opt-in Kreuzverweis-Abgleich zweier Traceability-Sichten ([`DC-FA-XREF-001`](lastenheft.md#dc-fa-xref-001--kreuzverweis-konsistenz-zweier-traceability-sichten-tracecross-consistency-opt-in)); leer/abwesend ⇒ kein Abgleich, RTM byte-identisch ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)); verlangt `forward` **und** `backward` (sonst Exit 2) |
| `trace.cross-consistency.forward.file` | string | — | Wurzel-relative Vorwärts-Tabellendatei (Anforderung → Design); muss innerhalb der Repo-Wurzel liegen und existieren (sonst Exit 2) |
| `trace.cross-consistency.forward.sections` | string[] | leer | **Whitelist** der H2/H3-Abschnitte (Span wie `matrix.exclude-sections`); leer ⇒ ganze Datei |
| `trace.cross-consistency.forward.exclude-sections` | string[] | leer | **Blacklist** der Abschnitte (Span wie `matrix.exclude-sections`) |
| `trace.cross-consistency.forward.req-column` | string | — | header-gebundener Name der Anforderungs-Spalte; muss je relevanter Tabelle genau einmal vorkommen (sonst Exit 2) |
| `trace.cross-consistency.forward.design-column` | string | — | header-gebundener Name der Design-Spalte; genau einmal je Tabelle (sonst Exit 2) |
| `trace.cross-consistency.forward.design-pattern` | string | — | Regex; extrahiert Design-Artefakt-IDs aus der Design-Zelle (alle Treffer); muss kompilieren (sonst Exit 2) |
| `trace.cross-consistency.forward.req-pattern` | string | `trace.requirements.id-pattern` | Regex; erkennt die Anforderungs-IDs in der `req-column`-Zelle — symmetrisch zu `backward.req-pattern`. Muss kompilieren (sonst Exit 2). **Der Default ist eine bewusste Kopplung, keine Ableitung:** wer die RTM auf eine Teilmenge scopt, aber weiter über die volle Menge vergleichen will, setzt ihn explizit — die Vergleichs-Schlüsselmenge ist **nicht** die RTM-Anforderungsmenge |
| `trace.cross-consistency.forward.ranges` | bool | `true` | Range-/Enum-Expansion der Anforderungs-IDs der ID-Spalte (`<FAM>-AAA..BBB`/`/`-Enum, wie `trace.coverage[].ranges`); `false` ⇒ nur exakte IDs |
| `trace.cross-consistency.backward.file` | string | — | Wurzel-relative Rück-Kanten-Datei (Design → Anforderung); muss innerhalb der Repo-Wurzel liegen und existieren (sonst Exit 2) |
| `trace.cross-consistency.backward.sections` | string[] | leer | **Whitelist** der Abschnitte, deren `edge-column`-Tabellen zählen; leer ⇒ ganze Datei |
| `trace.cross-consistency.backward.artifact-id-column` | string | `first` | Header-Name (dann genau einmal je relevanter Tabelle, sonst Exit 2) **oder** Sentinel `first` (erste Spalte — für über die Tabellen heterogene ID-Header); die Artefakt-ID wird per `forward.design-pattern` aus der Zelle extrahiert (bewusst geteilt — sichert den gemeinsamen Namensraum mit der Vorwärts-Sicht) |
| `trace.cross-consistency.backward.edge-column` | string | — | header-gebundener Name der Kanten-Spalte (z. B. `Bezug`); genau einmal je relevanter Tabelle (sonst Exit 2) |
| `trace.cross-consistency.backward.req-pattern` | string | — | Regex; erkennt Anforderungs-IDs in der `edge-column`-Zelle; muss kompilieren (sonst Exit 2) |
| `trace.cross-consistency.backward.ranges` | bool | `true` | Range-/Enum-Expansion der Anforderungs-IDs der Kanten-Zelle; `false` ⇒ nur exakte IDs |
| `trace.cross-consistency.mode` | string | `equal` | `equal` (beide Differenzen `F\B` und `B\F` gaten) oder `superset` (nur `B\F`); anderer Wert ⇒ Exit 2 |
| `trace.cross-consistency.exclude-req` | string | leer | Regex; Anforderungs-IDs, die vor dem Diff aus beiden Sichten fallen (Ableitungssprünge in Mittelschichten); muss kompilieren (sonst Exit 2); leer ⇒ keine Ausnahme |

**Glob-Auswertung.** Alle Glob-Felder (`scan.ignore`, `<modul>.scope.ignore`,
`matrix.classes[].paths`/`.order`, die `*.exempt-paths`) werden **segmentweise
über Go-`path.Match`** ausgewertet (`*`/`?` matchen nicht über `/`), zusätzlich
`**` für beliebig viele Segmente. Eine **negierte** Zeichenklasse ist `[^…]`
(Go-Syntax), **nicht** `[!…]` (Shell/fnmatch) — `[!a]` matcht die Literale `!`
und `a`, nicht „alles außer `a`".

## 3. Defaults und Konstanten

| Kennung | Name | Wert | Begründung | Bezug |
|---|---|---|---|---|
| `SPEC-006` | `DEFAULT_SCAN_ROOTS` | `docs/`, `spec/` (rekursiv, optional) + `*.md` der Repo-Wurzel | [`DC-FA-SCAN-001`](lastenheft.md#dc-fa-scan-001--datei-auswahl-und-ignorier-regeln) | — |
| `SPEC-007` | `SKIP_DIRS` | `.git`, `node_modules`, `build`, `target`, `dist`, `vendor`, `.venv`, `__pycache__`, `.idea`, `.vscode`, `.gradle` | immer übersprungen | [`DC-FA-SCAN-001`](lastenheft.md#dc-fa-scan-001--datei-auswahl-und-ignorier-regeln) |
| `SPEC-008` | `DEFAULT_MODULES` | `links`, `anchors` | [`DC-FA-CLI-002`](lastenheft.md#dc-fa-cli-002--regelmodul-auswahl) | — |
| `SPEC-009` | `EXTERNAL_TIMEOUT` | 10 s | [`DC-FA-EXT-001`](lastenheft.md#dc-fa-ext-001--externe-links-modul-external-opt-in) | konfigurierbar |
| `SPEC-010` | `EXTERNAL_PARALLEL` | 4 | begrenzte Parallelität | konfigurierbar |
| `SPEC-011` | `REDIRECT_MAX` | 5 | [`DC-FA-EXT-001`](lastenheft.md#dc-fa-ext-001--externe-links-modul-external-opt-in) | fest |
| `SPEC-012` | Exit-Codes | 0 / 1 / 2 | [`DC-FA-CLI-003`](lastenheft.md#dc-fa-cli-003--exit-codes) | fest |

## 4. Grund- und Fehler-Codes

Grund-Codes der Befunde (stabil, maschinenlesbar):

| Kennung | Code | Modul | Bedingung |
|---|---|---|---|
| `SPEC-013` | `target-missing` | links | Linkziel existiert nicht |
| `SPEC-014` | `repo-escape` | links, codepaths | aufgelöstes Ziel verlässt die Repo-Wurzel |
| `SPEC-015` | `symlink` | links | Ziel ist/enthält Symlink (Vorrang vor `repo-escape`) |
| `SPEC-016` | `anchor-missing` | anchors, codepaths | Anker entspricht keinem Heading-Slug und keinem HTML-Anker der Zieldatei |
| `SPEC-017` | `id-unlinked` | ids | Kennung im Fließtext ohne Markdown-Link |
| `SPEC-018` | `matrix-forbidden` | matrix | Referenz zwischen Klassen nicht erlaubt (**Link** oder, bei gesetztem `matrix.classes[].token`, **bare ID-Token** im Körper; Token-Form via `<!-- d-check:status-provenance -->` oder, bei `matrix.rules[].allow-if-same-id`, per Instanz-ID-Übereinstimmung ausnehmbar) |
| `SPEC-019` | `matrix-inactive` | matrix | Referenz auf Dokument mit verbotenem Status |
| `SPEC-020` | `matrix-downward` | matrix | klasseninterner Abwärtsverweis gegen die deklarierte Rangordnung (`order`/`direction: no-downward`) |
| `SPEC-021` | `external-status` | external | HTTP-Status ≥ 400 oder Transportfehler (DNS/Verbindung) |
| `SPEC-022` | `external-timeout` | external | Timeout überschritten |
| `SPEC-023` | `codepath-missing` | codepaths | Ziel eines Inline-Code-Pfads existiert nicht |
| `SPEC-024` | `citation-out-of-range` | codepaths, citations | Zeilen-Referenz (`datei:<von>-<bis>`) hinter dem Datei-Ende — oder (bei `citations`) die Zieldatei fehlt; nur bei `codepaths.check-lines` bzw. `d-check:cite` |
| `SPEC-025` | `citation-inverted-range` | codepaths, citations | Zeilen-Referenz invertiert (`<von> > <bis>`) |
| `SPEC-026` | `citation-mismatch` | citations | per `d-check:cite` markiertes Zitat ist kein zusammenhängender Teilstring der whitespace-normalisierten Quell-Spanne (Zitat-Fäule) |
| `SPEC-027` | `hostpath-forbidden` | hostpaths | host-lokaler absoluter oder Home-relativer Pfad (Maschinen-Layout-Leak) in Prosa oder Inline-Code |
| `SPEC-028` | `diagram-id-undefined` | diagrams | Kennung in einem geöffneten Diagramm-Fence ohne Definition in ihrer `defined-in`-Quelle |
| `SPEC-029` | `span-unclosed` | spans | ungeschlossene Code-Span-Öffnung klebt an Nicht-Whitespace (Absatz-Parität gekippt) |
| `SPEC-030` | `fence-unclosed` | spans | Fenced-Code-Block ohne Schluss bis zum **Dateiende** (nicht Absatz-Ende — ein Fence *ist* eine Absatzgrenze): mindestens eine der beiden Fence-Lesarten endet offen, und jedes Modul, das ihr folgt, überspringt alles dahinter. Befund an der Öffnungszeile — eine **Fundstelle**, nicht zwingend die Reparaturstelle —, genau einer je Datei |
| `SPEC-031` | `span-nested-link` | spans | Link-Syntax im Linktext eines weiteren Links (rendert zerrissen) |
| `SPEC-032` | `external-redirects` | external | mehr als `REDIRECT_MAX` Redirects |
| `SPEC-033` | `version-stale` | versions | Versions-Pin weicht von der aktuellen Version (`versions.current-from`) ab |
| `SPEC-034` | `link-stale` | pins | normalisierter Ziel-Span eines gepinnten Links weicht vom hinterlegten `dpin`-Hash ab |
| `SPEC-035` | `core-drift` | immutable | normalisierter Core einer gepinnten Datei (ohne Marker-Zeile + `exclude-sections`) weicht vom hinterlegten `immutable`-Hash ab |
| `SPEC-036` | `core-drift-vcs` | vcs | Core einer immutablen Datei (BASE erfüllt `vcs.immutable-when`) hat sich über die Commit-Range geändert, ihr Status-Übergang ist unzulässig (`vcs.head-allow`), oder die immutable Datei wurde gelöscht/umbenannt |
| `SPEC-037` | `commit-untraceable` | commits | bereinigte Commit-Message trägt keine Kennung nach `commits.id-patterns` und ist nicht per `commits.exempt-pattern` (Betreff) ausgenommen |
| `SPEC-038` | `planning-drift` | planning | Roadmap-Aktiv-Status (`planning.marker` im `planning.heading`-Block) und Präsenz von `planning.slice-glob`-Slices sind inkonsistent (`hasActive ≠ hasSlices`), oder die kanonische Überschrift fehlt/ist mehrdeutig bzw. die Roadmap-Datei fehlt (fail-closed) |
| `SPEC-039` | `closure-note-missing` | planning | ein Kandidat (Schritt C2) **ohne** einen auf `planning.closure.heading-pattern` passenden Abschnitt; oder das gesetzte `planning.closure.dir` bzw. unter `recursive` eines seiner Unterverzeichnisse fehlt oder ist unlesbar; oder die **gesamte** Kandidatenmenge ist leer (fail-closed) — nicht, wenn erst `skip-pattern` sie geleert hat und `planning.closure.skip-allows-empty` das erklärt. Schließt `closure-note-thin`/`-boilerplate` aus (ohne Abschnitt gibt es nichts zu messen) |
| `SPEC-040` | `closure-note-thin` | planning | Closure-Notiz-Abschnitt trägt weniger als `planning.closure.min-sentences` Satzende-Zeichen **außerhalb** der Fenced-Code-Blöcke (Platzhalter, Einzeiler) |
| `SPEC-041` | `closure-note-boilerplate` | planning | bereinigter Closure-Notiz-Text enthält (case-insensitiv, an Wortgrenzen) eine literale Phrasg aus `planning.closure.boilerplate`; der erste Treffer benennt die Meldung |
| `SPEC-042` | `closure-note-placeholder` | planning | Closure-Notiz-Abschnitt trägt einen unausgefüllten Vorlagen-Platzhalter in Auszeichnungs-Form (opt-in über `planning.closure.placeholder`); Inline-Code, Autolinks/Adressen und HTML-Tags sind ausgenommen, gemeldet wird der **erste** Treffer je Kandidat |
| `SPEC-043` | `closure-note-ambiguous` | planning | mehrere auf `planning.closure.heading-pattern` passende Überschriften — ohne eindeutigen Abschnitt wird **nicht** gemessen (schließt `-thin`/`-boilerplate`/`-placeholder` aus); `line` = **zweiter** Treffer |
| `SPEC-044` | `link-position-dependent` | links | relativer Verweis einer Datei in einem `resolve-from`-`dirs`-Verzeichnis löst von mindestens einem Ort der Gruppe nicht auf — oder von verschiedenen Orten auf **verschiedene** Ziele; Reparatur ist das Präfixieren des Pfads. Fail-closed über denselben Code: eine Gruppe ohne einen einzigen existierenden `dirs`-Ort und ein Ort, der als Datei existiert |
| `SPEC-045` | `wave-drift` | planning | **`mode: one`** (Default): Aktiv-Status der Roadmap (`planning.heading`-Block) und Präsenz **genau einer** Wellen-Kennung unter den **flachen** Wellendokumenten (`planning.waves.glob` abzüglich `results-glob`; zwei Dateien derselben Kennung sind ein Element) widersprechen sich; auch bei **mehr als einer** Kennung. **`mode: many`**: die Kennungs-Menge des Blocks und die Kennungs-Menge der flachen Wellendokumente differieren — je Differenz-Element ein Befund, `target` = betroffene Kennung, der Ruhe-Marker geht **nicht** ein. Fail-closed über denselben Code (beide Modi): unlesbares `waves.dir`/`done-dir` und fehlende Register-Überschrift |
| `SPEC-046` | `wave-preview-exists` | planning | eine Zeile des Vorschau-Registers (`planning.waves.next-heading`) nennt in ihrer **ersten Spalte** eine Welle, für die bereits eine Datei existiert (flach oder im Ruheort) — die geplante Welle hätte drei Positionen statt zwei |
| `SPEC-047` | `wave-results-missing` | planning | eine Zeile des Abschluss-Registers (`planning.waves.closed-heading`) nennt eine Welle **ohne** Ergebnisnotiz (`planning.waves.results-glob`) im Ruheort |
| `SPEC-048` | `wave-unregistered` | planning | eine **Ergebnisnotiz** im Ruheort hat **keine** Zeile im Abschluss-Register — die Richtung „Artefakt ⇒ Register" |
| `SPEC-049` | `section-missing` | structure | kein Abschnitt passt auf den Selektor der Regel — **oder** die Regel trifft keine Datei (auch nach Abzug von `exempt-paths` und `skip-pattern`, fail-closed; nicht, wenn erst `skip-pattern` die Menge geleert hat und `skip-allows-empty` das erklärt); `file` = Datei bzw. Glob, `line` = 1 |
| `SPEC-050` | `section-ambiguous` | structure | Abschnitt kommt mehrfach vor, obwohl `sections: one` genau einen erwartet; Abbruch für **diese** Datei in **dieser** Regel, `line` = zweiter Treffer |
| `SPEC-051` | `section-empty` | structure | bereinigter Abschnitts-Text ohne ein einziges Nicht-Whitespace-Zeichen (`non-empty`) |
| `SPEC-052` | `section-thin` | structure | weniger Satzende-Zeichen als `min-sentences` verlangt |
| `SPEC-053` | `section-oversized` | structure | mehr Task-Items als `max-tasks` erlaubt (Zählung **im Abschnitt**, nicht dateiweit) |
| `SPEC-054` | `section-forbidden` | structure | `forbid-pattern` trifft den bereinigten Abschnitts-Text |
| `SPEC-055` | `section-pattern-missing` | structure | `require-pattern` trifft **nicht** — das Spiegelbild von `section-forbidden` |
| `SPEC-056` | `section-marker-missing` | structure | eine Marke aus `require-all` fehlt (Auszeichnungs-Marke am Zeilen-Anfang, nach optionalem Listen-Marker) |
| `SPEC-057` | `section-unordered` | structure | eine Datenzeile bricht die nicht-strikte Monotonie der Schlüsselspalte in Richtung `table.order` (`line` = die brechende Zeile) — **oder** der Abschnitt trägt keine Tabellen-Datenzeile (Leerlauf, `line` = Abschnitts-Überschrift) |
| `SPEC-058` | `section-cell-untyped` | structure | eine Schlüsselzelle der Chronologie-Bedingung ist nicht typisierbar (kein Datums-/Versions-Token, zu wenige Zellen, Segment außerhalb des Zahlbereichs) oder weicht vom Typ ihrer typisierbaren **Vorgänger-Zelle** ab — Befund statt stillem Übersprung; genau einer je gemeldeter Zelle |
| `SPEC-067` | `section-heading-mismatch` | structure | eine Überschrift **innerhalb** des Abschnitts genügt `headings-match` nicht (`line` = die Überschrift, nicht der Abschnittskopf) — geprüft wird ihr Text, auf der Ebene `headings-level` |
| `SPEC-068` | `section-cell-oversized` | structure | eine Zelle der über `table.column[].name` benannten Spalte trägt mehr als `cell-max-chars` **Zeichen** (`line` = ihre Zeile, nicht der Abschnittskopf) — gemessen wird die getrimmte Zelle, wie sie dasteht |
| `SPEC-070` | `section-cell-undersized` | structure | dieselbe Zelle trägt **weniger** als `cell-min-chars` Zeichen — die **leere** Zelle eingeschlossen, die unter einer Obergrenze allein grün passierte (`line` = ihre Zeile). Eigener Code, weil die Reparatur eine andere ist: ausfüllen statt kürzen |
| `SPEC-071` | `uses-pin-missing` | workflows | eine **fremde** `uses:`-Referenz nennt keinen vollen 40-stelligen Commit-SHA (`line` = ihre Zeile) — **oder** die Prüfmenge ist leer: kein Kandidat im Verzeichnis bzw. keine einzige `uses:`-Referenz (`file` = `workflows.dir`, `line` = 1). Geprüft wird die **Form**, nicht die Gültigkeit des SHA |
| `SPEC-072` | `uses-pin-untagged` | workflows | dieselbe Referenz nennt einen vollen SHA, aber keinen Kommentar mit dem Tag dahinter (`line` = ihre Zeile) — ohne ihn ist nicht lesbar, welche Version gepinnt ist |
| `SPEC-073` | `uses-local-missing` | workflows | eine **lokale** Referenz (`./…`) löst auf keine existierende Datei auf (`line` = ihre Zeile, `target` = der aufgelöste Pfad); die Rechte-Prüfung entfällt für sie |
| `SPEC-074` | `uses-local-perms-undeclared` | workflows | das Ziel einer lokalen Referenz verlangt Rechte, der aufrufende **Job** trägt kein eigenes `permissions:` — er erbt den Workflow-Kopf und kann nichts weitergeben, was er nicht deklariert. **Eine** Meldung je Referenz (`line` = ihre Zeile), weil die Reparatur eine ist |
| `SPEC-075` | `uses-local-perms-narrow` | workflows | der aufrufende Job führt einen geforderten Scope niedriger, als das Ziel ihn verlangt (`none` < `read` < `write`; ein nicht genannter Scope ist `none`). **Eine** Meldung je Scope (`line` = die Referenz-Zeile), weil jede eine eigene Reparatur ist |
| `SPEC-076` | `workflow-unparsable` | workflows | eine gelesene Datei ist kein gültiges YAML — eine Kandidaten-Datei (`line` = die Parser-Zeile, sonst 1) oder das Ziel einer lokalen Referenz (`line` = die Referenz-Zeile, `target` = das Ziel). Befund statt Übersprung: eine unlesbare Datei ist kein geprüfter Zustand |
| `SPEC-077` | `section-exempt-mismatch` | structure | die Zahl der von `exempt-section-pattern` abgezogenen Abschnitte weicht von `exempt-expect-count` ab (`line` = 1) — in **beide** Richtungen und auch, wenn eine Restmenge bleibt. Eigener Code, weil die Reparatur eine andere ist als bei `section-missing`: dort ist der Selektor falsch, hier ist die Aufzählung oder die Zahl veraltet |
| `SPEC-078` | `section-tasks-open` | structure | der Abschnitt trägt mehr **offene** Task-Items, als `max-open-tasks` erlaubt — gezählt auf den **rohen** Abschnitts-Zeilen (`line` = Zeile des Items). Ein Befund **je** Item über der Grenze; die ersten `max-open-tasks` in Dokument-Reihenfolge sind erlaubt und melden nicht. Eigener Code neben `section-oversized`, weil beide Bedingungen denselben Abschnitt verletzen können und die Reparatur eine andere ist |
| `SPEC-083` | `section-open-tasks-marker-missing` | structure | `open-tasks-require-marker` ist gesetzt, `max-open-tasks` meldet für den Abschnitt bereits mindestens einen Überschuss-Fund, und die geforderte Marke fehlt im bereinigten Text — **ein** Befund für den ganzen Abschnitt (`line` = Überschriftszeile) **statt** der sonst je Item gemeldeten `section-tasks-open`. Eigener Code, weil die Reparatur eine andere ist: dort Haken setzen oder Punkt auflösen, hier die Marke ergänzen |
| `SPEC-087` | `section-lines-exceeded` | structure | der **bereinigte** Abschnittstext trägt mehr Zeilenumbrüche, als `max-lines` erlaubt (`line` = Überschriftszeile) — dieselbe Grundmenge wie `section-thin`: Fenced-Code ist bereits entfernt und zählt nicht mit. Eigener Code neben `section-oversized`/`section-tasks-open`, weil die Reparatur eine andere ist: kürzen, zerlegen oder auslagern statt Task-Items abzuarbeiten |
| `SPEC-079` | `observation-unregistered` | planning | eine **zitierte** Beobachtungs-Kennung hat **keine** Zeile im Register — die maschinelle Hälfte der Register-Paarung. Nur diese Richtung: die Umkehrung („jede Zeile ist zitiert") ist ausgeschlossen, weil die meisten Zeilen unter der Schwelle stehen. **Gezählt werden Prosa und Linktext**, ein reines Inline-Code-Span nicht — das ist die Trennlinie zwischen Zitat und Beispiel, und sie ist zwingend, weil die verbreitete Zitier-Form die Kennung in Backticks führt |
| `SPEC-080` | `uses-pin-tag-conflict` | workflows | derselbe SHA trägt innerhalb der Scan-Menge — dateiübergreifend gruppiert — mehr als einen distinkten Tag-Kommentar-Text; **eine** Meldung je beteiligter Zeile (`line` = ihre Zeile), mit den distinkten Werten in der Meldung. Ein identischer Kommentar über beliebig viele Zeilen ist Wiederholung, kein Befund; welcher Wert stimmt, ist Netz |
| `SPEC-081` | `review-missing` | reviews | ein `done/`-Slice mit Review-Zusage (DoD-Punkt, dessen Text `reviews.promise-pattern` trifft — ohne den Schlüssel die Phrase „unabhängiger Review" oder die Vorlagen-Form „Review durchgeführt" am Anfang eines Punkt-Teils —, jede Bullet-Form, Haken-Zustand egal) hat **keinen** deckenden Report unter `reviews.reviews-dir` (nach `reviews.match`), oder unter `match: id` trägt sein Dateiname keine `slice-<NNN>`-Kennung — **oder** die Prüfmenge ist leer bzw. nicht lesbar: kein Kandidat in `reviews.done-dir` (nicht, wenn erst `skip-pattern` die Menge geleert hat und `reviews.skip-allows-empty` das erklärt), `reviews.reviews-dir` unlesbar, unter `recursive` ein Unterverzeichnis unlesbar, mit `require-promises` keine einzige Zusage unter den übrig gelassenen Kandidaten (`file` = `reviews.done-dir`, `line` = 1). Geprüft wird die **Deckung**, nicht die Qualität des Reports |
| `SPEC-082` | `artifact-unmentioned` | mentions | ein Mitglied der Soll-Menge (`mentions.artifacts`) kommt in **keinem** Dokument der Ist-Menge (`mentions.documents`) vor. `file` = der Artefakt-Pfad, `line` = **1** (Vertrags-Platzhalter: das Artefakt wird nie geöffnet), `target` = die Ist-Globs. Die **leere** Soll- oder Ist-Menge ist kein Befund, sondern **Exit 2** |
| `SPEC-104` | `metrics-limit-mismatch` | metrics | die Obergrenze des Blocks entspricht nicht der Formel über der Schätzung des Blocks (Prüfung 1). |
| `SPEC-105` | `metrics-reason-empty` | metrics | ein Ausnahme-Eintrag trägt einen leeren oder nur aus Leerraum bestehenden Grund, unabhängig von der Messung (Prüfung 4). |
| `SPEC-106` | `metrics-cut-reason-missing` | metrics | die Schwellenregel ist erfüllt, das Pflichtfeld fehlt oder ist leer (Prüfung 5). |
| `SPEC-107` | `metrics-over-limit` | metrics | die Messung aus git liegt über der Obergrenze, und kein Ausnahme-Eintrag mit `N` ≥ Messung deckt sie (Prüfung 3). |
| `SPEC-108` | `metrics-estimate-mismatch` | metrics | die Schätzung des Blocks entspricht nicht der aus der Tabelle des Plans — nur solange die Messung 0 ist; danach ein Hinweis (Prüfung 2). |
| `SPEC-109` | `pinsync-mismatch` | pinsync | eine Quelle eines Pins fängt einen anderen Wert als die erste Quelle des Pins mit genau einem Treffer (Schritt 7); `file`/`line` = die abweichende Quelle und ihre Treffer-Zeile, `target` = der Pin-Name, die Meldung nennt alle Quellen des Pins mit ihrem Wert (`<file>=?` bei einer Quelle ohne genau einen Treffer) |
| `SPEC-110` | `pinsync-no-match` | pinsync | der Ausdruck einer Quelle trifft in ihrer Datei keine Zeile mit nicht leerem Wert (Schritt 6); `line` = 1, `target` = der Pin-Name. Der Wert dieser Quelle geht in keinen Vergleich ein |
| `SPEC-111` | `pinsync-ambiguous` | pinsync | der Ausdruck einer Quelle trifft mehr als eine Zeile ihrer Datei (Schritt 6); `line` = die erste treffende Zeile, die Meldung nennt alle Zeilennummern, `target` = der Pin-Name. Mehrere Vorkommen innerhalb einer Zeile zählen als eine Zeile |
| `SPEC-112` | `line-chars-exceeded` | linelength | eine geprüfte Zeile einer Markdown-Datei der Eingabemenge trägt mehr Codepunkte der rohen Zeile, als `linelength.max-chars` erlaubt, und keine der Ausnahmen (a) bis (c) nimmt sie aus (Schritt 7); `line` = die Zeile, `target` = `max-chars=<N>`, die Meldung nennt gemessene Länge und Grenze. Ein `d-check:ignore`-Marker wirkt nicht |
| `SPEC-084` | `file-no-match` | file | eine Regel trifft keine Datei (auch nach Abzug von `exempt-paths`) — oder der Dateibaum ist nicht lesbar (ein Befund je Regel, kein Sammel-Befund); `line` = 1, `target` = die Regel-Identität (`files`-Glob) |
| `SPEC-085` | `file-lines-exceeded` | file | eine Datei hat mehr Zeilen, als `max-lines` erlaubt — roh gezählt wie `wc -l` plus eine unvollständige Schlusszeile, **nicht** der von `structure` bereinigte Text; `line` = 1 |
| `SPEC-086` | `file-bytes-exceeded` | file | eine Datei ist größer, als `max-bytes` erlaubt — die rohe Byte-Länge, **kein** bereinigter Text: Fenced-Code und Inline-Code zählen mit; `line` = 1 |
| `SPEC-069` | `section-column-missing` | structure | die über `table.column[].name` benannte Spalte ist nicht adressierbar: keine Tabelle des Abschnitts bindet sie (`line` = Abschnitts-Überschrift), der Name kommt in einer Kopfzeile mehrfach vor (`line` = Kopfzeile) oder eine Datenzeile reicht nicht bis zur Spalte (`line` = diese Zeile) |
| `SPEC-059` | `target-untracked` | tracked | aufgelöstes, **existierendes** Link-/Bild-Ziel ist nicht im git-Index getrackt (untracked/gitignoriert) — die Referenz wäre auf jedem frischen Klon `target-missing` |
| `SPEC-060` | `gate-phantom` | targets | in einer Doku-Tabellenzeile als `make X` behauptetes Target ohne zugehörige Makefile-Regel (halluziniertes Gate) |
| `SPEC-061` | `gate-undocumented` | targets | Makefile-Regel (nicht in `targets.exempt-targets`) ohne Deklaration als `make X` in einer der `targets.authority`-Dokus (undokumentiertes Gate) |
| `SPEC-088` | `gate-declared-twice` | targets | Target in mehr als einer `targets.authority`-Datei von einer Tabellenzeile in der ersten Zelle geführt (opt-in `targets.authority-disjoint`; Teile des Gate-Index nicht disjunkt) |
| `SPEC-062` | `source-drift` | sources | gepinnte externe Quelle (Marker `source-pin` oder Config `sources[]`) inhaltlich gedriftet — Content-Hash der Roh-Bytes bzw. des `unpack: zip`-Content-Manifests weicht vom hinterlegten `sha256` ab; die Meldung trägt den vollen Ist-`sha256` (Re-Pin-Vorlage) |
| `SPEC-063` | `source-unreachable` | sources | gepinnte externe Quelle nicht materialisierbar (Netzfehler, HTTP-Status ≥ 400, Timeout, > `REDIRECT_MAX` Redirects, Body-/Entpack-Limit oder unter `unpack: zip` kein gültiges Zip) — bewusst getrennt von `source-drift` |

Nutzungs-/Umgebungsfehler (Exit 2) melden auf stderr mit Präfix
`d-check: error:`; Konfigurationsfehler nennen Datei und Zeile.

## 5. Metriken und Tracing-Felder

Keine — d-check ist ein CLI-Tool ohne Telemetrie; außerhalb des
Moduls `external` finden keine Netzwerkzugriffe statt
([`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).

## 6. Externe Verträge

| Kennung | System | Version/Stand | Vertrag |
|---|---|---|---|
| `SPEC-064` | `gopkg.in/yaml.v3` | gepinnt via `go.sum` | striktes Decoding (`KnownFields`); vollständig im Config-Adapter gekapselt |
| `SPEC-065` | GitHub Flavored Markdown (Slug-/Anker-Verhalten) | Referenzverhalten, Stand 2026-06 | [§1, DC-FA-ANCH-001.a](#dc-fa-anch-001a--github-slug-algorithmus) |
| `SPEC-066` | Runtime-Basis-Image distroless/static | Digest-gepinnt (Index-Digest; Plattformen `linux/amd64`, `linux/arm64`) | Multi-Stage-Build, die Go-Stufen kompilieren auf der Build-Plattform für die Ziel-Plattform; das veröffentlichte Image ist ein Index beider Plattformen; volle Semver-Tags, `latest` nur für stabile Releases |

## 7. Festlegungen der Harness-Werkzeuge

Was ein Gate, ein Wächter, ein Hook oder ein Prüfer dieses Repos prüft und wie
er an seinen Randformen entscheidet —
für die Werkzeuge, die keine eigene Anforderung verfeinern. Setzt ein Werkzeug
genau eine Anforderung durch, steht seine Festlegung als deren Verfeinerung in
§1 und nicht hier. Eine Randform, die nach der Entscheidung über das Gate
auftaucht, wird hier fortgeschrieben; womit das Werkzeug selbst gedeckt ist,
steht bei ihm, nicht hier.

| Kennung | Werkzeug | Festlegung |
|---|---|---|
| `SPEC-089` | `make coverage-gate` | Gesamt-Coverage aller Pakete unter `internal/` (`-coverpkg` über alle diese Pakete, `-covermode=atomic`), gemessen über die Testsuite des Hauptmoduls; Prüfgröße ist die `total:`-Zeile des Coverage-Berichts je Funktion. Ein roter Testlauf macht das Gate rot, bevor gemessen wird. Schwelle **93 %**, verglichen mit „größer oder gleich" — genau 93,0 besteht; darunter Exit 1. Die Schwelle ist ein Build-Parameter mit diesem Default; ein Wert, der keine nicht negative Zahl ist (leer, Text, negativ), endet mit Exit 2, ebenso eine fehlende Coverage-Eingabe, eine fehlende `total:`-Zeile oder ein nicht lesbarer Wert: gescheitert, nicht bestanden. Die Exit-Codes sind die des Prüfskripts; über `make` endet jedes Scheitern mit 2, und welcher Fall vorliegt, sagt die Meldung. Ein anderer Wert als der Default ist eine Senkung oder Hebung der Schwelle und braucht eine Entscheidung. |
| `SPEC-090` | `make lint` | golangci-lint v2 mit `default: none` und 29 ausdrücklich eingeschalteten Lintern — die Standard-Fünf (errcheck, govet, ineffassign, staticcheck, unused) und das SOLID-nahe Profil —, mit den Schwellen der Konfiguration: cyclop und gocyclo 15, gocognit 20, funlen 100 Zeilen oder 60 Anweisungen, nestif 5, dupl 150, maintidx 20, interfacebloat 10. Jeder Befund ist rot. Ausnahmen gelten nur zentral in der Konfiguration, in zwei Formen. **Pfad-Regeln, sechs:** Komplexitäts- und Längen-Linter, noctx und unparam sowie zwei revive-Regeln (unbenutzte Parameter und Empfänger) für Testdateien; testpackage für den Kern und für eine Testdatei des git-Adapters. **Linter-Einstellungen, drei:** errcheck übergeht `fmt.Fprint`, `fmt.Fprintf` und `fmt.Fprintln` im ganzen Repo; ireturn erlaubt die Rückgabe von `error`, leeren, anonymen, Standardbibliotheks- und generischen Interfaces sowie der Interfaces der getriebenen Ports und von go-billy; generierter Code wird nachsichtig ausgenommen (`generated: lax`). Eine Inline-Direktive prüft nolintlint auf ihre Form — benannter Linter, Begründung, Wirkung —, nicht auf ihre Berechtigung. |
| `SPEC-091` | `make semgrep` | semgrep, Image digest-gepinnt, mit dem Regel-Umfang `go/lang/security` des Regelsets `semgrep-rules` an einem Commit-Pin, netzlos. Gescannt werden die Go-Dateien des Arbeitsbaums, die `.gitignore` nicht ausnimmt — getrackt oder nicht —, **ohne** die Dateien, die die Voreinstellung von semgrep auslässt — gemessen darunter Testdateien (`*_test.go`) und Verzeichnisse wie `test/` und `build/`; die Liste gehört dem Werkzeug, und welche Dateien ein Lauf ausließ, zählt seine Zeile zu den übersprungenen Dateien. Jeder Befund ist rot und endet mit Exit 1. Lädt der Lauf **keine** Regel — ein leerer oder umbenannter Umfang am Pin —, endet er mit Exit 2 statt grün: Ein Lauf ohne Regel ist kein Scan. Die Exit-Codes sind die des Prüfskripts; über `make` endet beides mit 2. Das Holen des Regelsets am Pin ist Setup und braucht Netz; die Prüfung selbst nicht. |
| `SPEC-092` | `make baseline-verify` | Der vendorte Baseline-Baum des gepinnten Tags gegen sein mitgeliefertes Manifest `SHA256SUMS`, drei Fragen, alle nötig: (1) jede Manifest-Zeile stimmt — geänderte und gelöschte Dateien; (2) die Zahl der Dateien im ganzen Tag-Verzeichnis ohne das Manifest ist gleich der Zahl der Manifest-Zeilen und größer null — eingelegte Dateien, auch als Geschwister der beiden Bäume; (3) jeder symbolische Link unterhalb von `.claude/rules/` löst auf ein existierendes Ziel auf, rekursiv und mit Punkt-Namen. Ein fehlendes Host-Werkzeug (`sha256sum`, `find`, `readlink`) oder ein fehlendes Manifest ist rot. Geprüft wird innere Konsistenz, nicht Echtheit: Ein Baum, dessen Manifest mit ihm geändert wurde, besteht. |
| `SPEC-093` | Tool-Call-Wächter (`PreToolUse`, Werkzeug `Bash`) | Blockiert einen Aufruf, wenn in einem seiner Kommando-Segmente an Befehlsposition ein Host-Paketmanager, die Host-Go-Toolchain oder ein Host-Skript-Interpreter steht: eines der 26 Wörter der Sperrliste im Wächter oder `python` mit beliebigem Versions-Suffix. Segmente trennen `;`, `&`, `&&`, `\|`, `\|\|`, `$(`, Backtick, `(` und Zeilenenden; vor dem Kopf übersprungen werden Variablen-Zuweisungen, die Präfixe `sudo`, `env`, `command`, `exec`, `nice`, `time`, `xargs`, `eval` und die Klammern `{` `}`; ein Pfad zählt mit seinem letzten Segment (`/usr/bin/pip` ist `pip`). Ruft ein Segment eine der Shells `bash`, `sh`, `zsh`, `dash`, `ksh` mit `-c` — auch in einem Flag-Bündel wie `-lc` —, wird der Rest rekursiv geprüft, bis Tiefe 3; tiefer blockt. Fail-closed: blockiert wird auch, wenn die JSON-Eingabe nicht zweifelsfrei lesbar ist (kein Objekt, abgeschnitten, ein `\u`-Escape, zwei Strings ohne Trenner, ein Zeichen außerhalb eines Strings, das in keinem JSON-Literal, keiner Zahl und keinem Leerraum vorkommt — geprüft wird das Zeichen, nicht die Wohlgeformtheit des Literals), wenn `awk` fehlt oder der Extraktor fehlt. Ein Block antwortet auf zwei Kanälen — `permissionDecision: deny` mit Grund und Exit 2 —; ein Durchlass gibt nichts aus und endet mit 0, damit die normale Berechtigungs-Entscheidung greift. Quote-blind: ein Trenner innerhalb eines Arguments beginnt ein neues Segment, ein gesperrtes Wort als Daten wird geblockt. Durchgelassen wird ein gesperrtes Wort, das nicht an der so bestimmten Befehlsposition steht: hinter einem Shell-Schlüsselwort als Segment-Kopf (`then`, `do`, `!`), hinter einem Wrapper außerhalb der Präfix-Liste (`timeout`, `nohup`), hinter einem Flag eines Präfixes (`env -i`, `sudo -u`), als Argument eines anderen Programms (`find -exec`, ein `awk`-Programm), zusammengesetzt aus Teilen (`p"i"p`) oder in einer Sub-Shell mit escapten Quotes; ein Interpreter, den die Liste nicht nennt, ebenso. Die zweite Schicht ist die Sperrliste der Werkzeug-Einstellungen: dieselben 26 Wörter und `python`, `python3`, je als Anfang des ganzen Aufrufs. |
| `SPEC-094` | Handoff-Gate (`make gates`, Stop-Hook) | `make gates` schreibt den Inhalts-Hash des Arbeitsbaums nach `.harness/state/gates-passed.diffsha`, im Rezept von `gates` und damit nur, wenn alle Glieder grün sind — auch unter `make -k`; unter `make -i`, das jeden Fehler ignoriert, schreibt das Rezept keinen Nachweis und meldet das — außer bei absichtlich geleerter Erkennung (`make -i gates MAKEFLAGS=`); `make` selbst endet dort mit 0, und der Stop-Hook gibt nur frei, wenn ein früherer grüner Lauf denselben Inhalt belegt. Der Hash geht über alle getrackten und alle nicht ignorierten ungetrackten Dateien, sortiert: je Datei ihr SHA-256, ein Symlink mit seinem Ziel, eine getrackte, im Arbeitsbaum fehlende Datei als eigener Eintrag. Er ist inhaltsbasiert: ein Commit ohne Inhaltsänderung lässt ihn gleich; jede Inhaltsänderung nach dem Lauf, auch eine committete, ändert ihn. Der Stop-Hook gibt frei, wenn der aktuelle Hash dem gespeicherten gleicht, und blockt, wenn er abweicht oder kein Nachweis existiert, aber der Arbeitsbaum Änderungen trägt. Ohne Nachweis gibt er bei sauberem Arbeitsbaum frei (ein frischer Klon — dort ist die CI das Netz), und beim zweiten Anlauf derselben Runde (`stop_hook_active`) gibt er immer frei, damit ein dauerhaft rotes Gate keine Schleife erzeugt. Lässt sich der Hash nicht berechnen oder der gespeicherte nicht lesen, blockt er ebenso. Ein Block antwortet mit `decision: block` und Grund. Scheitert `git status` — außerhalb eines git-Repositorys, bei einem kaputten Index —, blockt er ebenso: ein nicht gelesener Zustand ist kein sauberer. Neben dem Hash schreibt `record-gates` die aufgelöste SHA von `HEAD` nach `.harness/state/gates-passed.head`. Der Hook ist **streng** ohne jeden Schalter: jedes Turn-Ende mit ungedecktem Inhalt blockt, auch ohne neuen `HEAD`; ein fehlender, gelöschter oder unlesbarer Schalter lockert nichts. **Locker** ist er nur mit der Datei `.harness/stop-gate-locker`: ein Turn-Ende, dessen `HEAD` dem gestempelten gleicht, geht dann auch mit ungedeckter Änderung frei; `STOP_GATE_STRENG` genau `1` hebt die Datei auf, jeder andere Wert sagt nichts. Der lockere Modus ist eine Lockerung des Handoff-Gates, die dieses Repo nicht wählt; es legt die Datei nicht an. Jeder unerwartete Fehler jenseits der benannten Lagen endet mit Exit 2 (blockierend), nie mit einem anderen Code. Ist `HEAD` nicht auflösbar und das Repo nicht eng als commitlos erkannt, endet `record-gates` mit Exit 1 und schreibt keinen Stempel; `make gates` wird dann im letzten Schritt rot. |
| `SPEC-095` | git-Hooks (`make hooks`) | `make hooks` setzt `core.hooksPath` auf `.githooks/`; die Bindung gilt nur in einem Klon, der das getan hat. `commit-msg` ruft `make trace-check` mit der Commit-Botschaft. `pre-commit` ruft `make adr-check` über den gestagten Diff und `make doc-check` über den Arbeitsbaum; jeder rote Exit bricht den Commit ab. Benennt der gestagte Diff einen Rename oder Add eines `slice-*.md` irgendwo unter `docs/plan/planning/done/` — direkt, unter `wellenlos/` oder unter einem Wellen-Verzeichnis —, ruft `pre-commit` zusätzlich `make verify-closure-notes`; ein archivierter Stub löst den Lauf ebenso aus. Der ausgelöste Lauf prüft jeden Volltext unter `done/` samt Unterverzeichnissen und nimmt archivierte Stubs an ihrem Marker aus; ein Volltext, der den Marker am Zeilenanfang zitiert, und ein Verzeichnis-Symlink fallen dabei still heraus (§[`DC-FA-PLAN-001.a`](#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning) C2). Dieselbe Erkennung fährt die CI über die Commit-Range eines Push oder Pull-Requests, unabhängig von lokalen Hooks. |
| `SPEC-096` | `make blackbox-probe` | Vergleicht ein Vorher-Image — gebaut aus `git archive` der Referenz `REF`, mit deren Dockerfile und Build-Defaults und derselben eingebetteten Version wie das Nachher-Image — mit dem Nachher-Image aus `make build`, über die Fixtures unter `tools/blackbox-probe/fixtures/` und eine Kopie der nicht ignorierten Dateien des Arbeitsbaums, in den Formen Standard, `--json`, `--yaml` und `--doctor` (`PROBE_FORMS` übersteuert; leer heißt diese vier). Je Lauf werden stdout, stderr und Exit getrennt verglichen; eine Abweichung ist ein Unterschied in einem der drei. Vor und nach allen Vergleichen läuft auf beiden Images ein Kanarienlauf über den Exit-Vertrag allein: die Fixture `sauber` endet mit 0, `links` mit 1. Exit 0 heißt byte-identisch, 1 mindestens eine Abweichung, 2 gescheitert, und zwar in genau diesen Fällen: `REF` fehlt oder ist kein Commit; `PROBE_FORMS` besteht nur aus Leerraum; das Nachher-Image fehlt; `git archive` scheitert; das Vorher-Image ist nicht baubar; unter `tools/blackbox-probe/fixtures/` liegt keine Fixture, oder eine der beiden Kanarien-Fixtures fehlt; die Kopie des Arbeitsbaums scheitert; ein Kanarienlauf endet mit einem anderen Exit; ein Lauf endet mit einem anderen Exit als 0, 1 oder 2 — dann lief kein Werkzeug. Die Exit-Codes sind die des Skripts; über `make` endet jedes Scheitern mit 2. Ein Exit 2 des Werkzeugs selbst ist Verhalten und wird verglichen. Das Werkzeug urteilt nicht, ob eine Abweichung gewollt ist. |
| `SPEC-097` | `make image-scan` | Scannt die publizierten Images (Default `ghcr.io/pt9912/d-check:latest` und `pt9912/d-check:latest`; `IMAGE_SCAN_REFS` übersteuert, nur Leerraum ⇒ Exit 2) mit Trivy an einem Versions- und Digest-Pin, ohne Docker-Socket; die Schwachstellen-Datenbank ist nicht gepinnt. Die Plattformen eines Refs liest das Werkzeug aus seinem Index (`docker buildx imagetools inspect`); Einträge `unknown/*` (Attestations) fallen heraus, und die Liste gilt ganz oder gar nicht — scheitert die Abfrage oder fehlt einem Eintrag die Plattform, ist der Ref gescheitert und wird nicht gescannt. `IMAGE_SCAN_PLATFORMS` ersetzt die Abfrage; ob eine so genannte Plattform im Index steht, prüft dann erst der Scan. Je Plattform drei Läufe: ein Plattform-Nachweis (das erste `architecture` im Ergebnis muss dem zweiten Segment der Plattform gleichen, sonst gescheitert), ein Vollbericht über alle Schweregrade, der nur bei einem Trivy-Fehler scheitert, und der Entscheidungslauf über `CRITICAL,HIGH` mit verfügbarem Fix, der die Befundzeilen zählt. Exit 2, sobald ein Ref oder eine Plattform gescheitert ist — auch neben Befunden —, sonst 1 bei mindestens einem behebbaren CRITICAL/HIGH, sonst 0. Fehlen Docker oder Netz, scheitert der Lauf (fail-closed). Der Nachtlauf `image-scan.yml` liest den Ausgang aus der Ausgabe, nicht aus dem Exit, und wird bei Befund wie bei Scheitern rot. Die Exit-Codes sind die des Skripts; über `make` endet jedes Scheitern mit 2. |
| `SPEC-098` | Versions-Achsen (`make freshness-go`, `freshness-golangci`, `freshness-semgrep`, `freshness-a-check`, `freshness-trivy`, `checkout-pin-freshness`, `login-pin-freshness`, `hubdesc-pin-freshness`, `freshness-frontend`, `freshness-buildkit`, `freshness-binfmt`) | Vergleicht je Achse den gepinnten Stand mit dem jüngsten Upstream-Stand auf **Gleichheit**, ohne Versions-Ordnung im Vergleich: gleich ⇒ ok, Exit 0; ungleich ⇒ `VERALTET` auf stderr, Exit 3. Upstream ist bei GitHub-Achsen das Ziel der Weiterleitung von `releases/latest` (endet es nicht auf `/releases/tag/<x>`, ist der Stand nicht ermittelbar), ein führendes `v` fällt auf beiden Seiten weg; bei der Go-Achse die erste Zeile von `go.dev/VERSION?m=text`, das Präfix `go` fällt auf beiden Seiten weg, und die Antwort muss eine Versionsform tragen. Bei `freshness-frontend`, `freshness-buildkit` und `freshness-binfmt` ist die Quelle die Liste der git-Tags eines GitHub-Repos (`git ls-remote --refs --tags`): Ein Muster, am ganzen Tag-Namen verankert, wählt die Reihe und fängt den Wert; Upstream ist der **höchste** gefangene Wert nach `sort -V`, ein führendes `v` fällt auf beiden Seiten weg, und ein Pin oberhalb dieses Werts meldet ebenfalls `VERALTET`. Die Reihen: Dockerfile-Frontend `dockerfile/X.Y.Z` in `moby/buildkit`, gezählt `X.Y`; BuildKit `vX.Y.Z` in `moby/buildkit`; binfmt `deploy/vX.Y.Z-N` in `tonistiigi/binfmt`, gezählt `X.Y.Z`. Für `gcr.io/distroless/static-debian12` gibt es keine Versions-Achse. Die Pins kommen aus `Makefile`, `tools/semgrep.sh`, `tools/image-scan.sh` und `a-check.mk`; die Action-Pins aus dem Tag-Kommentar der **ersten** passenden `uses:`-Zeile aller Workflows — tragen mehrere Workflows verschiedene Pins derselben Action, sieht die Achse nur einen; der Frontend-Pin aus der `syntax`-Zeile von `Dockerfile` und `tools/archive-wave/Dockerfile`, auf `X.Y` gekürzt (eine Patch-Nummer fällt weg) — jede Datei wird für sich verglichen, auch wenn die erste meldet, und meldet eine, ist der Exit 3; die Pins von BuildKit und binfmt aus dem Tag der ersten Stelle in `.github/workflows/release.yml` außerhalb einer Kommentarzeile, die Tag und Digest des Images nennt, bei binfmt ohne das Präfix `qemu-` und ohne eine Build-Nummer `-N`. Jeder andere Anhang am gepinnten Tag, auch beim Frontend, gehört zum Pin-Wert: Ein Pin mit Vorabversion oder Variante (etwa `-rc1`, `-rootless`, `-labs`) ist keinem Wert der Reihe gleich und meldet `VERALTET`, auch bei einer aktuellen Variante. fail-open: kein `curl`, bei den git-Tag-Achsen kein `git` oder eine gescheiterte Abfrage, kein Netz, kein passender Tag, kein ermittelbarer Upstream-Stand oder ein leerer Pin ⇒ SKIP, Exit 0; nur ein fehlender oder unbekannter Modus ist Exit 1. Die git-Abfrage hat eine Zeitgrenze und fragt nicht am Terminal nach einem Passwort. Im Nachtlauf `upstream-drift.yml` laufen alle Achsen außer `freshness-trivy`. Die Exit-Codes sind die des Skripts; über `make` endet jedes Scheitern mit 2. |
| `SPEC-099` | Digest-Achsen (`make runtime-base-digest`, `go-base-digest`, `lint-base-digest`, `semgrep-digest`, `a-check-digest`, `trivy-digest`, `archive-wave-base-digest`, `frontend-digest`, `buildkit-digest`, `binfmt-digest`) | Vergleicht je Achse den gepinnten Digest eines Fremd-Images mit dem Digest, den dieselbe Referenz upstream heute trägt (`docker buildx imagetools inspect`, bei einem Multi-Plattform-Image der Digest der Liste), als Zeichenkette: gleich ⇒ ok, Exit 0; ungleich ⇒ `ABWEICHEND`, Exit 3. Beide Seiten müssen die Form `sha256:` plus 64 Hex-Zeichen tragen. Referenz und Pin der drei Basis-Achsen kommen aus derselben `FROM`-Zeile des `Dockerfile` (Build-Argumente eingesetzt), die von `archive-wave-base-digest` aus der `FROM`-Zeile der Runtime-Basis in `tools/archive-wave/Dockerfile`; die von `frontend-digest` aus der `syntax`-Zeile beider Dockerfiles — jede Datei wird für sich verglichen, auch wenn die erste meldet, und meldet eine, ist der Exit 3; die von `buildkit-digest` und `binfmt-digest` aus der ersten Stelle in `.github/workflows/release.yml` außerhalb einer Kommentarzeile, die Tag und Digest des Images nennt; die übrigen aus `tools/semgrep.sh`, `tools/image-scan.sh` und `a-check.mk`. fail-open: kein Docker, keine Antwort in Digest-Form, ein Pin ohne Digest oder keine passende Zeile ⇒ SKIP, Exit 0. Im Nachtlauf `upstream-drift.yml` laufen alle Achsen außer `trivy-digest`. Die Exit-Codes sind die des Skripts; über `make` endet jedes Scheitern mit 2. |
| `SPEC-100` | `make baseline-freshness` | Auditiert den Baseline-Pin — die erste `**Stand:**`-Zeile von `harness/conventions.md`, Form `vX.Y.Z`, sonst Exit 1 — in zwei Teilen. **Currency:** die Release-Liste von `ai-harness-course` (eine Seite mit 100 Einträgen, nicht paginiert, ohne Token), nur Tags der Form `vX.Y.Z`, nach Version sortiert: der Pin ist der neueste ⇒ ok; es gibt neuere ⇒ Exit 3; der Pin steht nicht in der Liste ⇒ unbestimmt, ebenfalls Exit 3; Liste leer oder nicht lesbar ⇒ SKIP. **Content-Drift:** lädt `lab-regelwerk.zip` des gepinnten Tags, entpackt es wie beim Vendoring und vergleicht die sortierten SHA-256-Zeilen mit dem committeten `SHA256SUMS`: ungleich ⇒ Exit 4; fehlen `unzip` oder `sha256sum`, das Manifest, der Download oder die Entpackung ⇒ SKIP. Exit 4 hat Vorrang vor 3, sonst 0. Ein fehlendes `curl` ist Exit 1, nicht SKIP. Die Exit-Codes sind die des Skripts; über `make` endet jedes Scheitern mit 2. |
| `SPEC-101` | `make nightly-state` | Liest je Nachtlauf (Default `upstream-drift.yml` und `image-scan.yml`, `NIGHTLY_WORKFLOWS` übersteuert; Repo `NIGHTLY_REPO`) den **jüngsten** Lauf jeder Art über die GitHub-API, ohne Token und ohne `gh`. `success` ⇒ `gruen` auf stdout; noch kein Ausgang ⇒ SKIP; `failure` ⇒ `ROT (failure)` mit Lauf-URL und dem Hinweis, die Ausgabe zu lesen; jeder andere Ausgang (`cancelled`, `timed_out` …) ⇒ `ROT` als Lauf-Störung, neu auslösen. Ob ein rotes Ergebnis planmäßig ist, entscheidet das Werkzeug **nicht** — das steht in der Ausgabe des Nachtlaufs. Kein `curl`, kein Netz oder eine unlesbare Antwort ⇒ SKIP. Exit immer 0, außer im Selbsttest (`--selftest`, Exit 1 bei einer verfehlten Probe); ein `NIGHTLY_WORKFLOWS` aus lauter Leerraum liest nichts und meldet nichts. |
| `SPEC-102` | `make history-range-guard` | Vorlauf der history-lesenden Targets (`trace-check`, `adr-check`): Ist die angeforderte Commit-Range (Default `HEAD~1..HEAD`) nicht auflösbar oder ihre Zählung keine Zahl ⇒ Exit 2; ist sie auflösbar, aber leer ⇒ Exit 1 — ein Lauf über null Commits meldete sonst still grün; sonst Exit 0. Mit `--staged` meldet er einen leeren Index nur und endet mit 0. In einem Repo ohne oder mit nur einem Commit oder einem Klon der Tiefe 1 ist der Default nicht auflösbar; weil `trace-check` den Vorlauf auch im Modus des `commit-msg`-Hooks fährt, der keine Historie liest, bricht der installierte Hook dort jeden Commit mit Exit 2 ab. Die Exit-Codes sind die des Skripts; über `make` endet jedes Scheitern mit 2. |
| `SPEC-103` | `make selbstpruefung` | Negativ-Selbsttest des `commit-msg`-Hooks und des Stop-Hooks in einem Wegwerf-Klon des Stands von `HEAD` — nicht des Arbeitsbaums — über `file://`; ohne Netz klont er, die Image-Builds im Klon — schon die beiden Commit-Versuche bauen das Image über `make trace-check`, danach `make gates` — können Basis-Images aus dem Netz ziehen; Docker ist Voraussetzung: der Klon trägt zunächst kein lokales `core.hooksPath`; nach `make hooks` zeigt es auf `.githooks/` mit `commit-msg`; ein Commit ohne Kennung fällt und lässt `HEAD` unverändert, ein Commit mit Kennung geht durch; danach läuft `make gates` im Klon, und der Stop-Hook fährt dort seine Zweige: ohne Schalter blockt ein Turn-Ende mit ungedeckter Änderung, mit `.harness/stop-gate-locker` geht ein Turn-Ende ohne neuen `HEAD` frei, mit `STOP_GATE_STRENG=1` blockt es trotz der Datei, und ein Commit ohne Nachweis blockt im lockeren Zweig; liegt die Datei schon im Klon, ist das ein Fehler. Jedes verfehlte Glied ⇒ Exit 1. |

## 8. Historie

| Datum | Änderung |
|---|---|
| 2026-11-30 | §[`DC-FA-CLI-006.a`](specification.md#dc-fa-cli-006a--konfigurations-vorschlag): die zwei Beispiel-Zeilen der Spec-Klasse (`paths`, `order`) nennen als Spezifikation `spec/specification.md`; `--print-config` und `--suggest-config` zeigen denselben Namen |
| 2026-11-30 | Nachzug nach Review an §[`DC-FA-CLI-001.a`](specification.md#dc-fa-cli-001a--ablauf-eines-prüflaufs) und §[`DC-FA-CLI-005.a`](specification.md#dc-fa-cli-005a--konfigurations-gerüst) ([`DC-FA-CLI-001`](lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel) 0.116.1): statt „Nutzungsfehler“ stehen die Fehler, die mit `--version` Exit 2 bleiben; keine Verhaltensänderung |
| 2026-11-30 | §[`DC-FA-CLI-001.a`](specification.md#dc-fa-cli-001a--ablauf-eines-prüflaufs): Reihenfolge zu `--version` ([`DC-FA-CLI-001`](lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel) 0.116.0); §[`DC-FA-CLI-005.a`](specification.md#dc-fa-cli-005a--konfigurations-gerüst): `--version`, `-h`/`--help` und Nutzungsfehler vom Vorrang des `--print-config`-Kurzschlusses ausgenommen |
| 2026-11-29 | §[7](#7-festlegungen-der-harness-werkzeuge): [`SPEC-098`](#7-festlegungen-der-harness-werkzeuge) um die Quelle der git-Tags (höchster Wert der Reihe) und die Versions-Achsen für Dockerfile-Frontend, BuildKit und binfmt erweitert; [`SPEC-099`](#7-festlegungen-der-harness-werkzeuge) um die Digest-Achsen für Dockerfile-Frontend, BuildKit, binfmt und die Runtime-Basis von `tools/archive-wave` |
| 2026-11-24 | Nachzug nach Review an §[`DC-FA-LLEN-001.a`](specification.md#dc-fa-llen-001a--zeilenlänge-in-markdown-dateien-linelength) Schritt 4 ([`DC-FA-LLEN-001`](lastenheft.md#dc-fa-llen-001--zeilenlänge-in-markdown-dateien-modul-linelength-opt-in) 0.115.1): `tableRowLine` lesen `targets`, `planning.waves` und `structure`, nicht „die übrigen Module“ |
| 2026-11-24 | §[`DC-FA-LLEN-001.a`](specification.md#dc-fa-llen-001a--zeilenlänge-in-markdown-dateien-linelength) Schritt 4, „Nicht Gegenstand“, „Grenzen, am Gegenstand gelesen“ und die Schema-Zeile `linelength.exempt-tables` in §2 ([`DC-FA-LLEN-001`](lastenheft.md#dc-fa-llen-001--zeilenlänge-in-markdown-dateien-modul-linelength-opt-in) 0.115.0): die Ausnahme (b) fragt „ist die Zeile Teil einer Tabelle und deshalb nicht umbrechbar“ und nimmt auch eine `\|`-Zeile mit null bis drei Leerzeichen (U+0020) davor aus; die Frage schließt `tableRowLine` ein, `tableRowLine` bleibt unverändert, `targets`, `planning.waves` und `structure` lesen eine eingerückte Zeile weiter nicht als Tabellenzeile. Die Grenzen nennen vier und mehr Leerzeichen, Tab, U+00A0, `> \|`, die eingerückte Zeile im Zaun, `- \| a \| b \|` und die Tabelle unter `10. ` mit ihrer Bedingung |
| 2026-11-24 | §[`DC-FA-VCS-001.a`](specification.md#dc-fa-vcs-001a--git-diff-immutabilität-über-eine-commit-range-vcs) Schritt 2: die Enumeration am staged Index nimmt dieselben drei Arten wie der Baum (reguläre Datei, ausführbare Datei, Symlink); ein Gitlink im Index ist kein Datei-Pfad, und der Nebensatz zur Index-Enumeration im Abschnitt zur Umbenennungs-Abbildung folgt dem. Ersetzt ein Gitlink eine immutable Datei an ihrem Pfad, meldet das Modul `core-drift-vcs` — mit `--range` wie mit `--staged` (mit `--staged` war es Exit 2); der benannte Preis „bleibt unbemerkt“ entfällt |
| 2026-11-24 | Nachzug nach Review an §[`DC-FA-VCS-001.a`](specification.md#dc-fa-vcs-001a--git-diff-immutabilität-über-eine-commit-range-vcs) Schritt 4, Teilnahme: eine Umbenennung, deren Ende in BASE lag oder auch Ende einer zweiten Quelle ist, lässt keinen ihrer Pfade über sich teilnehmen; ein Pfad aus BASE, der Ende einer solchen und Quelle einer teilnehmenden Umbenennung ist, nimmt als deren Quelle teil (Rotation). Die Regel bleibt, der Satz lässt sich nicht mehr als Ausschluss der Rotation lesen. Kein neuer Grund-Code |
| 2026-11-23 | Nachzug nach Review an §[`DC-FA-VCS-001.a`](specification.md#dc-fa-vcs-001a--git-diff-immutabilität-über-eine-commit-range-vcs) Schritt 2 und 4 und §2-Schema (`vcs.follow-renames`): eine Linie, auf der der Pfad nicht liegt oder in jedem Schritt bestehen bleibt, ist unberührt; Löschen und Neuanlegen im selben Schritt ist eine Inhaltsänderung; gelesen werden auch die Bäume der Eltern-Commits vor BASE. Eine Umbenennung nimmt nur teil, wenn ihr Ende in HEAD existiert, in BASE nicht und Ende keiner zweiten Quelle ist (ersetzt „zugleich Quelle und Ende“). Ein teilnehmendes Ziel wird mit `vcs.follow-renames` allein wie mit beiden Schlüsseln zu doppelter Marke, Endpfad und Anker, jedes andere bleibt roh bzw. wird wie mit `vcs.ignore-link-targets` allein normiert; die Formen gleichen sich nie, und mit beiden Schlüsseln entfällt ein Befund von `vcs.ignore-link-targets` allein nur bei gleichem Ende beider Ziele. Der Satz zum Nachzug auf eine nur in BASE existierende Datei gilt für Ziele ohne Teilnahme. Kein neuer Grund-Code |
| 2026-11-23 | §[`DC-FA-VCS-001.a`](specification.md#dc-fa-vcs-001a--git-diff-immutabilität-über-eine-commit-range-vcs) und §2-Schema: der opt-in-Schlüssel `vcs.follow-renames` ([`DC-FA-VCS-001`](lastenheft.md#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in) 0.114.0). Schritt 2 führt die Abbildung der Umbenennungen der Range: Commit-Menge (von HEAD erreichbar, von BASE nicht; ein Schritt ist ein Commit mit genau einem Eltern-Commit, mit `--staged` HEAD → Index), Basis kein Vorfahr ⇒ leere Abbildung ohne Exit 2, Umbenennung an gleicher Blob-Kennung und Art (drei Arten, auch im Index; das Ausführbar-Bit zählt nicht), Mehrdeutigkeit ohne Umbenennung, Kette entlang der Abstammung unabhängig von der Aufzählungsreihenfolge (Quelle nur ein Pfad aus BASE, ein Zwischenpfad weder Quelle noch Ende, eine Linie, deren Pfad ohne Umbenennung verschwindet, endet mit „gelöscht“, auch bei Neuanlage und auch auf der Seite eines Merges, die den Pfad nicht umbenennt; unberührt ist nur eine Linie, auf der der Pfad in jedem Schritt bestehen bleibt), fail-closed auf jedes nötige Objekt; die Kandidaten-Mengen bleiben unberührt. Schritt 4 setzt ein teilnehmendes Ziel auf beiden Seiten gleich auf das Ende, mit beiden Schlüsseln vor der Normierung auf den Dateinamen (Drift für einen Nachzug auf eine gleichnamige andere Datei nur, wenn die Umbenennung den Dateinamen wechselt); ohne `vcs.ignore-link-targets` kein zusätzlicher Befund, der fail-closed-Fall eines Zwischen-Commits ist benannt; die Liste der Ziele, die nicht auflösen, nennt jetzt auch Query und Ziel außerhalb des Repos; die Sätze zum anderen Namen, zu „dieselbe Datei“ und zur Umbenennung beim Umzug sind auf den Schlüssel bezogen. §2: neue Zeile `vcs.follow-renames`, die Zeile `vcs.ignore-link-targets` nennt den anderen Namen nur noch ohne ihn. Kein neuer Grund-Code. Das Verfahren gilt für das fertige Modul |
| 2026-11-23 | §[`DC-FA-LLEN-001.a`](specification.md#dc-fa-llen-001a--zeilenlänge-in-markdown-dateien-linelength) Schritt 1: die Regel zum Schlüssel ohne Wert gilt nur für die vier eigenen Werte (`max-chars` und die drei Schalter); `scope` und `exempt-paths` ohne Wert gelten wie bei jedem scannenden Modul als abwesend. Die Grenzen nennen, dass ein YAML-Alias zu seinem Anker aufgelöst und dort geprüft wird |
| 2026-11-23 | §[`DC-FA-LLEN-001.a`](specification.md#dc-fa-llen-001a--zeilenlänge-in-markdown-dateien-linelength) Schritt 1: ein Schlüssel des Blocks ohne Wert (YAML-`null`) ist gesetzt und kein gültiger Wert ⇒ Exit 2 — anders als bei `versions`, `planning` und `structure`; die Grenzen nennen, dass Schritt 1 den YAML-Typ liest, nicht den Zahlwert (`80.0` ⇒ Exit 2) |
| 2026-11-23 | §4: der Grund-Code `line-chars-exceeded` (`SPEC-112`) steht in der Tabelle, weil das Modul `linelength` ihn nun liefert; das Verfahren in §[`DC-FA-LLEN-001.a`](specification.md#dc-fa-llen-001a--zeilenlänge-in-markdown-dateien-linelength) ist unverändert |
| 2026-11-23 | §[`DC-FA-LLEN-001.a`](specification.md#dc-fa-llen-001a--zeilenlänge-in-markdown-dateien-linelength): die Aussage über die Wörter eines Kommentars steht in Schritt 6, wo die Zeile zerlegt wird, und gilt für jeden Kommentar, nicht nur für `d-check:ignore`; Schritt 7 nennt nur noch, dass der Marker nicht wirkt und mitzählt |
| 2026-11-23 | §[`DC-FA-LLEN-001.a`](specification.md#dc-fa-llen-001a--zeilenlänge-in-markdown-dateien-linelength) Schritt 3: ein leerer Inhalt hat keine Zeile — die Zählung deckt sich damit auch für die leere Datei mit §[`DC-FA-FILE-001.a`](specification.md#dc-fa-file-001a--zeilen--und-byte-obergrenzen-einer-ganzen-datei-file) Schritt 5. Schritt 7: die Wörter eines Marker-Kommentars sind Wörter in Schritt 6 |
| 2026-11-23 | §[`DC-FA-LLEN-001.a`](specification.md#dc-fa-llen-001a--zeilenlänge-in-markdown-dateien-linelength) nach Neu-Bestätigung durch den Auftraggeber: Schritt 6 zerlegt die überlange Zeile in Wörter (längste Folgen ohne U+0020 und U+0009) und nimmt sie aus, wenn ein Wort mehr als `max-chars` Codepunkte hat; Schritt 8 und die Schema-Zeile `linelength.exempt-unbreakable` in §2 entsprechend. Schritt 3: ein einzelnes `\r` am Zeilenende gehört nicht zur Zeile, auch am Ende einer letzten Zeile ohne `\n` |
| 2026-11-22 | §[`DC-FA-LLEN-001.a`](specification.md#dc-fa-llen-001a--zeilenlänge-in-markdown-dateien-linelength) neu: Verfahren des opt-in-Moduls `linelength` (Config-Prüfung am Rand, Eingabemenge aus dem effektiven Scan-Scope minus `exempt-paths`, Zeilen wie bei `file`, Ausnahmen (a) und (b) aus `proseLineSet`/`tableRowLine`, Länge in Codepunkten der rohen Zeile, Ausnahme (c) über Leerraum ab Position `max-chars + 1`, kein Zeilen-Marker, Bezugsmenge auch bei leerer Menge), das Schema `linelength.*` in §2 und der Grund-Code `line-chars-exceeded` im Verfahren. Das Schema gilt für das fertige Modul; der Code steht in der Tabelle von §4, sobald das Modul ihn liefert |
| 2026-10-31 | §[`DC-FA-PSYNC-001.a`](specification.md#dc-fa-psync-001a--gleichheit-eines-wertes-an-mehreren-stellen-pinsync) Grenzen: der Selbstvergleich zweier gleichwertiger Ausdrücke derselben Datei, die FIFO/Gerätedatei/Socket als Quelle und das Verhalten eines ungültigen Blocks bei nicht aktivem Modul sind benannt |
| 2026-10-31 | §4: die Grund-Codes `pinsync-mismatch` (`SPEC-109`), `pinsync-no-match` (`SPEC-110`) und `pinsync-ambiguous` (`SPEC-111`) stehen in der Tabelle, weil das Modul `pinsync` sie nun liefert; das Verfahren in §[`DC-FA-PSYNC-001.a`](specification.md#dc-fa-psync-001a--gleichheit-eines-wertes-an-mehreren-stellen-pinsync) ist unverändert |
| 2026-10-31 | §[`DC-FA-PSYNC-001.a`](specification.md#dc-fa-psync-001a--gleichheit-eines-wertes-an-mehreren-stellen-pinsync) neu: Verfahren des opt-in-Moduls `pinsync` (Config-Prüfung vor dem Lauf, Segment-Prüfung auf Symlinks, zeilenweises Lesen, Treffer mit nicht leerer Fanggruppe, Vergleich gegen die erste Quelle mit genau einem Treffer, Bezugsmenge), das Schema `pinsync.*` in §2 und die Grund-Codes `pinsync-mismatch`, `pinsync-no-match` und `pinsync-ambiguous` im Verfahren. Das Schema gilt für das fertige Modul; die Codes stehen in der Tabelle von §4, sobald das Modul sie liefert |
| 2026-10-30 | §[`DC-FA-MET-001.a`](specification.md#dc-fa-met-001a--kennzahl-eines-planungsdokuments-gegen-messung-aus-git-metrics) Schritte 5 bis 8: die Tabelle des Plans, die Schätzung aus Klassenfaktor mal Zeilen und Feldfaktor mal Feld, Prüfung 2 (`metrics-estimate-mismatch`, `SPEC-108`) und der Hinweis „Marke ausstehend“ mit den berechneten Zahlen sind umgesetzt; ein Tabellenende ohne Anfangsstrich-Zeile gilt, wenn der Kopf einen Anfangsstrich trägt; Config-Schlüssel `metrics.estimate-inputs` und `metrics.table.*` sind Pflicht-/Wertebereichs-geprüft |
| 2026-10-30 | §[`DC-FA-MET-001.a`](specification.md#dc-fa-met-001a--kennzahl-eines-planungsdokuments-gegen-messung-aus-git-metrics) Schritt 9: die Messung ist umgesetzt (Grund-Code `metrics-over-limit`, `SPEC-107`); die Binär-Erkennung folgt der Datei-Prüfung von git (NUL in den ersten 8000 Bytes auf einer Seite), ein Submodul trägt 0 bei, ein Pfad mit leerem oder `.`-Segment ist ein Config- bzw. Eingabefehler; die CLI verlangt `.git`, sobald das Modul aktiv ist |
| 2026-10-30 | §[`DC-FA-MET-001.a`](specification.md#dc-fa-met-001a--kennzahl-eines-planungsdokuments-gegen-messung-aus-git-metrics): die Grund-Codes `metrics-limit-mismatch`, `metrics-reason-empty` und `metrics-cut-reason-missing` stehen jetzt in der Tabelle von §4 (`SPEC-104` bis `SPEC-106`); ein Plan als Symlink ist ein Eingabefehler (Schritte 2 und 12). Das Schema `metrics.*` in §2 gilt für das fertige Modul: die Schlüssel `estimate-inputs`, `table.*` und `excluded` kommen mit der Umsetzung der Messung und der Tabelle |
| 2026-10-30 | Neues Modul-Verfahren §[`DC-FA-MET-001.a`](specification.md#dc-fa-met-001a--kennzahl-eines-planungsdokuments-gegen-messung-aus-git-metrics) samt Schema-Zeilen `metrics.*` in §2; die Grund-Codes stehen im Verfahren und kommen mit ihrer Umsetzung in die Tabelle von §4. Block, Formel, Tabellenformat und Messregeln stammen aus den Angaben des Anlass-Repos, nicht aus einer Messung an ihm; die Gleichheit der Zeilen-Summe mit `git diff --numstat --no-renames` ist noch nicht am Fixture belegt |
| 2026-10-30 | §[`DC-FA-CLI-010.a`](specification.md#dc-fa-cli-010a--makefile-fragment) Punkt 5 um das **vierzehnte** Target `doc-manual` erweitert ([`DC-FA-CLI-010`](lastenheft.md#dc-fa-cli-010--makefile-fragment-ausgeben) 0.109.0, Change Request des Auftraggebers): Zahl, Aufzählungspunkt und die Zählung am erzeugten Fragment (sechs der vierzehn tragen eine Fokus-Liste, acht nicht). Es exponiert `--manual` aus [`DC-FA-CLI-013`](lastenheft.md#dc-fa-cli-013--handbuch-und-spezifikation-aus-dem-werkzeug-lesen) als **Modus**-Target; der Begriff kommt aus `MANUAL`, das nicht vorbelegt ist. Kein neues Verhalten des Werkzeugs, kein Grund-Code, keine Schema-Zeile — dieselbe Bauform wie `doc-usage` | — |
| 2026-10-29 | §[`DC-FA-HOST-001.a`](specification.md#dc-fa-host-001a--host-pfad-erkennung) um das **Variablen-Home-Muster** (`$NAME/…`, `${NAME}/…`, `"$NAME"/…`) erweitert, Schritt 4 (Ziel-Ventil) und die §2-Schema-Zeilen `hostpaths.variables` und `hostpaths.exempt-targets`: nur mit gesetztem `hostpaths.variables` aktiv, Punkt-Segment- und Wortgrenzen-Regel wie die Tilde, Unix-Treffer innerhalb eines Variablen-Treffers entfällt, ein `$`-Glob ohne passende Variable ist Exit 2. Ohne den Schlüssel ist der Befundsatz byte-identisch |
| 2026-10-29 | §[`DC-FA-CLI-009.a`](specification.md#dc-fa-cli-009a--requirements-traceability-matrix) Schritt 2 und die Schema-Zeile `trace.slices.file-pattern`: ohne gesetztes Muster gilt die Default-Erkennung — Ziffern-Fall `slice-NNN-…md` (Kennung `slice-NNN`) zuerst, sonst Namens-Fall `slice-<name>.md` (Kennung = Basisname ohne `.md`, nur `[a-z0-9-]`); Namens-Dateien unter einem Pfadsegment `observations` unterhalb von `trace.slices.dir` sind im Default keine Slices (der Ziffern-Fall gilt überall). Ein gesetztes Muster gilt unverändert und ohne Ausschluss |
| 2026-10-20 | §[7](#7-festlegungen-der-harness-werkzeuge): [`SPEC-094`](#7-festlegungen-der-harness-werkzeuge) nennt den HEAD-Stempel, den strengen und den lockeren Modus des Stop-Hooks und den Exit 2 für jeden unerwarteten Fehler; [`SPEC-103`](#7-festlegungen-der-harness-werkzeuge) nennt die Stop-Hook-Zweige der Selbstprüfung |
| 2026-10-20 | §[`DC-FA-REQ-001.a`](specification.md#dc-fa-req-001a--anforderungsquellen-headings-und-tabellen) um Schritt 8 ergänzt: `trace.requirements` als Liste von Quellen-Einträgen — je Eintrag die Schritte 1 bis 7, Vereinigung in Listenreihenfolge, doppelte Kennung über Einträge und leere Liste Exit 2, `modality` je Eintrag; Fehlerpräzedenz und Schlüsseltabelle nachgezogen, Schritt 1 der RTM benennt die Vereinigung |
| 2026-10-09 | §2, Beispiel des `--suggest-config ai-harness`-Vorschlags: `matrix.exclude-sections` nennt auch `"8. Historie"`, den Ort der Historie einer Spezifikation nach der Baseline-Vorlage |
| 2026-10-09 | Nachzug nach Review an §[7](#7-festlegungen-der-harness-werkzeuge): [`SPEC-102`](#7-festlegungen-der-harness-werkzeuge) nennt, dass der `commit-msg`-Hook in einem Repo ohne oder mit einem Commit jeden Commit abbricht; [`SPEC-103`](#7-festlegungen-der-harness-werkzeuge), dass der Klon den Stand von `HEAD` trägt und die Image-Builds im Klon, schon bei den Commit-Versuchen, Netz brauchen können |
| 2026-10-09 | §[7](#7-festlegungen-der-harness-werkzeuge) um die Werkzeuge erweitert, die gegen einen fremden Stand prüfen oder einen Lauf vorbereiten: [`SPEC-097`](#7-festlegungen-der-harness-werkzeuge) `image-scan`, [`SPEC-098`](#7-festlegungen-der-harness-werkzeuge) Versions-Achsen, [`SPEC-099`](#7-festlegungen-der-harness-werkzeuge) Digest-Achsen, [`SPEC-100`](#7-festlegungen-der-harness-werkzeuge) `baseline-freshness`, [`SPEC-101`](#7-festlegungen-der-harness-werkzeuge) `nightly-state`, [`SPEC-102`](#7-festlegungen-der-harness-werkzeuge) `history-range-guard`, [`SPEC-103`](#7-festlegungen-der-harness-werkzeuge) `selbstpruefung`. Am Code nachgelesen; wo Code und Sensor-Doku abwichen, beschreibt der Eintrag den Code |
| 2026-10-09 | Nachzug nach Review an §[`DC-FA-CLI-001.a`](specification.md#dc-fa-cli-001a--ablauf-eines-prüflaufs): die Hilfe nennt nach den Handbuch-URLs den netzlosen Weg `--manual` |
| 2026-10-09 | Neue Verfeinerung §[`DC-FA-CLI-013.a`](specification.md#dc-fa-cli-013a--handbuch-und-spezifikation-ausgeben---manual): `--manual <begriff>` — Treffer in den Überschriften von Handbuch und Spezifikation, Abschnitt bis zur nächsten Überschrift gleicher oder höherer Ebene, Kopfzeile je Abschnitt, kein Treffer ⇒ Exit 2. Kein neuer Grund-Code |
| 2026-10-09 | §[`DC-FA-RVW-001.a`](specification.md#dc-fa-rvw-001a--review-report-deckung-reviews) Schritt 4, die Grenze des Moduls und das §2-Schema: unter `reviews.match: name` deckt ein Report einen Slice nicht mehr, wenn sein Name auch einen längeren Slice-Basisnamen trägt, der den kürzeren enthält — gezählt über alle `slice-*.md` in `reviews.done-dir` vor den Abzügen. Kein neuer Grund-Code |
| 2026-10-09 | Nachzug nach Review an §[`DC-FA-PLAN-001.a`](specification.md#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning) Schritt C1, §[`DC-FA-STRUCT-001.a`](specification.md#dc-fa-struct-001a--struktur-invarianten-innerhalb-eines-dokuments-structure) Schritt 1 und §[`DC-FA-RVW-001.a`](specification.md#dc-fa-rvw-001a--review-report-deckung-reviews) Schritt 1: `skip-allows-empty` ohne `skip-pattern` steht in den Exit-2-Aufzählungen |
| 2026-10-09 | §[`DC-FA-PLAN-001.a`](specification.md#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning) Schritt C2, §[`DC-FA-STRUCT-001.a`](specification.md#dc-fa-struct-001a--struktur-invarianten-innerhalb-eines-dokuments-structure) Schritt 2, §[`DC-FA-RVW-001.a`](specification.md#dc-fa-rvw-001a--review-report-deckung-reviews) Schritte 2 und 5, §2-Schema und die Grund-Code-Zeilen [`SPEC-039`](#4-grund--und-fehler-codes), [`SPEC-049`](#4-grund--und-fehler-codes), [`SPEC-081`](#4-grund--und-fehler-codes): der neue Schlüssel `skip-allows-empty` (in `planning.closure`, je `structure`-Regel und in `reviews`) erklärt eine Kandidatenmenge, die erst `skip-pattern` leert, zum Ruhezustand — dann kein Befund; ohne ihn gilt die Nullmengen-Regel unverändert, ohne `skip-pattern` ist er Exit 2. Kein neuer Grund-Code |
| 2026-10-09 | Nachzug nach Review an §[7](#7-festlegungen-der-harness-werkzeuge) [`SPEC-095`](#7-festlegungen-der-harness-werkzeuge): der Satz zum ausgelösten Lauf nennt die beiden stillen Ausfälle aus §[`DC-FA-PLAN-001.a`](#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning) C2 — einen Volltext, der den Marker zitiert, und einen Verzeichnis-Symlink |
| 2026-10-09 | §[7](#7-festlegungen-der-harness-werkzeuge) [`SPEC-095`](#7-festlegungen-der-harness-werkzeuge): der ausgelöste Lauf prüft jeden Volltext unter `done/` samt Unterverzeichnissen und nimmt archivierte Stubs an ihrem Marker aus — die Aussage, er prüfe nur die Slices direkt unter `done/`, ist zurückgenommen |
| 2026-10-09 | Nachzug nach Review an §[`DC-FA-VCS-001.a`](specification.md#dc-fa-vcs-001a--git-diff-immutabilität-über-eine-commit-range-vcs) Schritt 4: die Marke ist das Zeichen NUL; trägt eine der beiden Fassungen es, wird nicht normiert. Kein neuer Grund-Code |
| 2026-10-09 | Nachzug nach Review an §[`DC-FA-VCS-001.a`](specification.md#dc-fa-vcs-001a--git-diff-immutabilität-über-eine-commit-range-vcs) Schritt 4 und §2-Schema: aufgelöst wird gegen die Vereinigung der Pfad-Bäume von BASE und HEAD (ein unveränderter Link auf eine gelöschte Datei bleibt gleich), die normierte Form trägt eine Marke (ein Ziel aus bloßem Dateinamen gleicht ihr nicht); Grenzen nachgezogen. Kein neuer Grund-Code |
| 2026-10-09 | Nachzug nach Review an §[`DC-FA-VCS-001.a`](specification.md#dc-fa-vcs-001a--git-diff-immutabilität-über-eine-commit-range-vcs) Schritt 4 und §2-Schema: ein Link-Ziel wird nicht mehr geleert, sondern auf Dateiname und Anker normiert, und nur, wenn es im jeweiligen Stand auflöst — Inhaltstext löst nicht auf und bleibt Drift, ebenso ein Nachzug auf eine Datei mit anderem Namen. Weitere Filter: Link im Linktext, Titel einer Referenz-Definition. Kein neuer Grund-Code |
| 2026-10-09 | Nachzug nach Review an §[`DC-FA-VCS-001.a`](specification.md#dc-fa-vcs-001a--git-diff-immutabilität-über-eine-commit-range-vcs) Schritt 4: weitere Filter in Richtung Drift — Zitatzeilen, eingerückter Code hinter einer Listenmarke, ein strenger Fence-Automat neben dem der Vorverarbeitung, HTML-Blöcke bis zum Endmarker ihres Typs, gültiger Zielausdruck, öffnende Klammer in einem zeilenlokalen Code-Span; CRLF als Grenze benannt. Kein neuer Grund-Code |
| 2026-10-09 | Nachzug nach Review an §[`DC-FA-VCS-001.a`](specification.md#dc-fa-vcs-001a--git-diff-immutabilität-über-eine-commit-range-vcs) Schritt 4: die Leerung liest Links mit der Link-Erkennung von §[`DC-FA-LINK-001.a`](#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion) statt mit eigenen Mustern — ein Link mit Code-Span im Linktext ist wieder ein Link; vier Filter in Richtung Drift (Einzug, HTML-Block, escapte Klammer, Fußnote und Referenz-Ziel ohne Pfadzeichen). Kein neuer Grund-Code |
| 2026-10-09 | Nachzug nach Review an §[`DC-FA-VCS-001.a`](specification.md#dc-fa-vcs-001a--git-diff-immutabilität-über-eine-commit-range-vcs) Schritt 4: geleert wird nur ein vollständiger Link einer Prosa-Zeile — nicht in Fenced-Code, nicht in einer eingerückten Zeile, nicht, wo er einen Code-Span berührt, nicht hinter `\[`; Referenz-Definition nur mit pfadartigem Ziel, Fußnote nie. Grenzen in beide Richtungen benannt. Kein neuer Grund-Code |
| 2026-10-09 | §[`DC-FA-VCS-001.a`](specification.md#dc-fa-vcs-001a--git-diff-immutabilität-über-eine-commit-range-vcs) Schritt 4 und §2-Schema: `vcs.ignore-link-targets` leert beim Bilden des Core jedes Link-Ziel (Inline-Link, Bild, Referenz-Definition); ein reiner Pfad-Nachzug ist keine Drift. Grenze: zeilenweise, ohne Code-Kontext. Kein neuer Grund-Code |
| 2026-10-09 | Nachzug nach Review an §[`DC-FA-RVW-001.a`](specification.md#dc-fa-rvw-001a--review-report-deckung-reviews) Schritt 3 und §2-Schema: die Vorlagen-Form zählt hinter der Task-Box oder hinter `;` oder `,`, auch über einen Zeilenumbruch, nicht an jedem Zeilenanfang |
| 2026-10-09 | Nachzug nach Review an §[`DC-FA-RVW-001.a`](specification.md#dc-fa-rvw-001a--review-report-deckung-reviews) Schritt 3, §2-Schema und [`SPEC-081`](#4-grund--und-fehler-codes): die Vorlagen-Form zählt am Anfang jedes Teils eines Punkts — hinter der Task-Box, hinter `;` oder `,`, am Anfang einer Folgezeile |
| 2026-10-09 | Nachzug nach Review an §[`DC-FA-RVW-001.a`](specification.md#dc-fa-rvw-001a--review-report-deckung-reviews) Schritte 3/4, §2-Schema und [`SPEC-081`](#4-grund--und-fehler-codes): die Vorlagen-Form zählt im Default nur direkt hinter der Task-Box; die Wortgrenze von `match: name` gilt für Buchstaben und Ziffern jeder Schrift, und die Grenze nennt Unterstrich und Punkt neben dem Bindestrich |
| 2026-10-09 | Nachzug nach Review an §[`DC-FA-RVW-001.a`](specification.md#dc-fa-rvw-001a--review-report-deckung-reviews), §2-Schema und [`SPEC-081`](#4-grund--und-fehler-codes): der Default erkennt zusätzlich die Vorlagen-Form „Review durchgeführt"; `match: name` verlangt nach dem Basisnamen ein Zeichen, das weder Buchstabe noch Ziffer ist; ein unlesbares Unterverzeichnis lässt die übrigen Einträge geprüft und ersetzt beide Leerlauf-Befunde; benannt, dass jeder Checkbox-Punkt der Datei zählt und das Muster ihn ab dem Bullet sieht; `promise-pattern` ohne Wert gilt als abwesend |
| 2026-10-09 | §[`DC-FA-RVW-001.a`](specification.md#dc-fa-rvw-001a--review-report-deckung-reviews) Schritte 1–5, §2-Schema und Grund-Code-Zeile [`SPEC-081`](#4-grund--und-fehler-codes): `reviews.promise-pattern` erkennt die Zusage an einem eigenen Muster (ohne den Schlüssel die Phrase), `reviews.match: name` ordnet benannte Kennungen über den Basisnamen zu, `reviews.require-promises` macht Kandidaten ohne Zusage zum Befund, `reviews.recursive` und `reviews.skip-pattern` lesen Unterverzeichnisse und nehmen Stubs aus. Unter `match: id` meldet eine Zusage ohne lesbare Kennung, statt still auszufallen. Schritt 3 beschreibt den DoD-Punkt jetzt mit seinen Folgezeilen, wie der Code ihn liest; die Grenze nennt die Präfix-Deckung unter `match: name` und die still ausfallende unlesbare Datei |
| 2026-10-09 | Nachzug nach Review an §[`DC-FA-PLAN-001.a`](specification.md#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning) Schritt C2, §[`DC-FA-STRUCT-001.a`](specification.md#dc-fa-struct-001a--struktur-invarianten-innerhalb-eines-dokuments-structure) Schritt 2 und der Grund-Code-Zeile [`SPEC-039`](#4-grund--und-fehler-codes): zwei Grenzen benannt — ein Symlink auf ein Unterverzeichnis wird nicht verfolgt, und ein Volltext, der den Stub-Marker zitiert, fällt mit `skip-pattern` still aus der Prüfung; die Nullmenge zählt über die **gesamte** Kandidatenmenge; die §2-Zeile `structure[].files` nennt beide Abzüge; die Meldung eines unlesbaren `closure.dir` bleibt ohne die Schlüssel byte-identisch |
| 2026-10-09 | §[`DC-FA-PLAN-001.a`](specification.md#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning) Schritte C1/C2 und §[`DC-FA-STRUCT-001.a`](specification.md#dc-fa-struct-001a--struktur-invarianten-innerhalb-eines-dokuments-structure) Schritte 1/2 samt §2-Schema: `planning.closure.recursive` liest die Closure-Kandidaten auch aus Unterverzeichnissen, `planning.closure.skip-pattern` und `structure[].skip-pattern` nehmen eine Datei nach ihrem Inhalt aus (etwa einen archivierten Stub). Eine unlesbare Datei bleibt Kandidatin; die Nullmengen-Regel gilt nach dem Abzug. Ohne die Schlüssel byte-identisch; kein neuer Grund-Code |
| 2026-10-09 | Nachzug nach Review an §[7](#7-festlegungen-der-harness-werkzeuge): [`SPEC-093`](#7-festlegungen-der-harness-werkzeuge) nennt, was der Wächter durchlässt; [`SPEC-094`](#7-festlegungen-der-harness-werkzeuge) — der Nachweis entsteht auch unter `make -i` nicht, und der Stop-Hook blockt, wenn er den Zustand nicht lesen kann (Hash, Nachweis, `git status`); [`SPEC-095`](#7-festlegungen-der-harness-werkzeuge) — der ausgelöste Lauf prüft nur die Slices direkt unter `done/`; [`SPEC-096`](#7-festlegungen-der-harness-werkzeuge) — ein leeres `PROBE_FORMS` heißt Default |
| 2026-10-08 | §[7](#7-festlegungen-der-harness-werkzeuge) um die lokalen Wächter, Hooks und Prüfer erweitert: [`SPEC-093`](#7-festlegungen-der-harness-werkzeuge) Tool-Call-Wächter, [`SPEC-094`](#7-festlegungen-der-harness-werkzeuge) Handoff-Gate aus `make gates` und Stop-Hook, [`SPEC-095`](#7-festlegungen-der-harness-werkzeuge) git-Hooks, [`SPEC-096`](#7-festlegungen-der-harness-werkzeuge) `make blackbox-probe`. Am Code nachgelesen: der Gate-Nachweis entstand unter `make -k` trotz rotem Glied, und der Closure-Übergangs-Wächter erkannte keinen Slice unter einem Unterverzeichnis von `done/` — beide folgen jetzt der Festlegung |
| 2026-10-08 | Nachzug nach Review an §[7](#7-festlegungen-der-harness-werkzeuge): [`SPEC-089`](#7-festlegungen-der-harness-werkzeuge) nennt den Build-Parameter der Schwelle — ein Wert, der keine nicht negative Zahl ist, endet mit Exit 2 — und dass ein roter Testlauf vor der Messung rot macht; [`SPEC-090`](#7-festlegungen-der-harness-werkzeuge) führt neben den sechs Pfad-Regeln die drei Ausnahmen der Linter-Einstellungen; [`SPEC-091`](#7-festlegungen-der-harness-werkzeuge) nennt den gemessenen Umfang — nicht ignorierte Go-Dateien des Arbeitsbaums, getrackt oder nicht, ohne die Dateien, die die Voreinstellung von semgrep auslässt; die Exit-Codes beider sind die des Prüfskripts, über `make` endet jedes Scheitern mit 2 |
| 2026-10-08 | Neuer Abschnitt §[7](#7-festlegungen-der-harness-werkzeuge) „Festlegungen der Harness-Werkzeuge" — was ein Gate prüft und wie es an seinen Randformen entscheidet, für die Gates ohne eigene Anforderung: [`SPEC-089`](#7-festlegungen-der-harness-werkzeuge) `make coverage-gate`, [`SPEC-090`](#7-festlegungen-der-harness-werkzeuge) `make lint`, [`SPEC-091`](#7-festlegungen-der-harness-werkzeuge) `make semgrep`, [`SPEC-092`](#7-festlegungen-der-harness-werkzeuge) `make baseline-verify`; die Historie ist jetzt §8. Die Festlegungen standen bisher nur in der Harness-Doku; am Code nachgemessen trägt die Lint-Konfiguration sechs Ausnahme-Regeln, nicht fünf |
| 2026-10-07 | §6-Zeile [`SPEC-066`](#6-externe-verträge): das Runtime-Image ist ein Index für `linux/amd64` und `linux/arm64`, die Go-Stufen kompilieren auf der Build-Plattform für die Ziel-Plattform ([`DC-FA-DIST-001`](lastenheft.md#dc-fa-dist-001--docker-image) 0.98.0); die Aussage „kein `latest`" war seit der `latest`-Regel für stabile Releases überholt und ist mitberichtigt |
| 2026-10-07 | Nachzug nach Review: §[`DC-FA-TGT-001.a`](specification.md#dc-fa-tgt-001a--deklarations-konsistenz-doku-und-build-targets-targets) Schritt 5a — nur führende Tabellen-Targets (erste Zelle) zählen, der Schritt läuft unabhängig von `targets.makefiles`, Symlink-Alias zählt als zweite Datei; Schritt 1 und Schema-Zeile `targets.makefiles` entsprechend ("Richtungen 1 und 2 inert") |
| 2026-10-07 | §[`DC-FA-TGT-001.a`](specification.md#dc-fa-tgt-001a--deklarations-konsistenz-doku-und-build-targets-targets) um Schritt 5a (opt-in Disjunktheit der Autoritäts-Dateien, Grund-Code `gate-declared-twice`) erweitert, Schritt 5 verweist darauf; Schema-Zeile `targets.authority-disjoint`, §4-Zeile [`SPEC-088`](#4-grund--und-fehler-codes) |
| 2026-10-06 | Nachzug nach Review: §[`DC-FA-TGT-001.a`](specification.md#dc-fa-tgt-001a--deklarations-konsistenz-doku-und-build-targets-targets) Schritt 5 — Listenelemente je Knoten geprüft (Null-Element ⇒ Exit 2 statt still verworfen), String-Form dekodiert wie zuvor, keine Ablehnung von Glob-Zeichen (Einträge wörtlich); Schema-Zeile nachgezogen |
| 2026-10-06 | §[`DC-FA-TGT-001.a`](specification.md#dc-fa-tgt-001a--deklarations-konsistenz-doku-und-build-targets-targets) Schritt 5: `targets.authority` als Pfad oder Liste wörtlicher Pfade, Vereinigung der Tabellen-Targets, Doppelnennung kein Befund, Meldungstext bei einer Datei unverändert; Schema-Zeile `targets.authority` und Grund-Code-Zeile `gate-undocumented` nachgezogen |
| 2026-10-06 | Nachzug nach Review: §[`DC-FA-TGT-001.a`](specification.md#dc-fa-tgt-001a--deklarations-konsistenz-doku-und-build-targets-targets) Schritt 1a präzisiert — jede Präfix-Komponente muss ein echtes Verzeichnis sein, ein passender Symlink ist Exit 2, SKIP_DIRS gelten nur unterhalb des Präfixes, Dubletten über den bereinigten Pfad, Lesefehler mit Ursache |
| 2026-10-06 | §[`DC-FA-TGT-001.a`](specification.md#dc-fa-tgt-001a--deklarations-konsistenz-doku-und-build-targets-targets) um Schritt 1a erweitert: `targets.makefiles`-Einträge mit Glob-Zeichen expandieren ab ihrem festen Verzeichnis-Präfix per `matchGlob` (SKIP_DIRS wie `file`, keine Symlinks, unabhängig von `scan.*`), Treffer sortiert, erste Nennung gewinnt, Muster ohne Treffer ⇒ Exit 2; Schema-Zeile `targets.makefiles` nachgezogen |
| 2026-10-05 | §[`DC-FA-HOST-001.a`](specification.md#dc-fa-host-001a--host-pfad-erkennung) um das **Home-relative** Muster (Tilde, Schrägstrich, erstes Segment ohne führenden Punkt) und das **Ziel-Ventil** `hostpaths.exempt-targets` (Schritt 4, nur Unix- und Home-relative Funde) erweitert; ein Unix-Treffer, der innerhalb eines Home-relativen Treffers beginnt, entfällt (sonst Doppel- bzw. abgeschnittener Treffer), jeder andere bleibt; Schema-Zeilen `hostpaths.prefixes` (ohne `~`) und `hostpaths.exempt-targets`, Grund-Code-Zeile ergänzt; bekannte Grenze um Home-relative Konventionen ohne Punkt und Markdown-Hervorhebung am Pfadrand erweitert |
| 2026-09-27 | Nachzug nach unabhängigem Review, **vor** der ersten Closure dieser Erweiterung: §[`DC-FA-LINK-001.a`](specification.md#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion) Schritt 3 präzisiert (Begründung in begleitender ADR, supersedet eine vorherige). Der Erstentwurf behauptete, Ziel-Normalisierung UND Titel-Abtrennung einer Definition seien „dieselben wie bei einem Inline-Link" — der Review (R1-H1, HIGH) zeigte am Testfall `[TERM]: First In, First Out`, dass der naive Whitespace-Schnitt eine gewöhnliche Prosazeile fälschlich als Definition mit erfundenem Ziel liest. Die Zusage ist jetzt präzise: das Ziel-Token trägt keinen eingebetteten Whitespace, danach folgt nur optionaler Whitespace oder ein korrekt delimitierter Titel (`"…"`, `'…'`, `(…)`), sonst bleibt die ganze Zeile unerkannt |
| 2026-09-27 | Nachzug **vor** dem ersten Test, **vor** der ersten Closure dieser Erweiterung: §[`DC-FA-LINK-001.a`](specification.md#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion) Schritt 3 präzisiert (Begründung in begleitender ADR, supersedet eine vorherige). Der Erstentwurf beschrieb einen `\]` im Label als „beendet die Label-Erkennung wie ein unescaptes `]`" — die eigene Verifikation der Erkennungs-Regex vor dem ersten Test ergab: die verankerte Regex scheitert an dieser Eingabe vollständig, die **ganze** Zeile bleibt unerkannt, statt nur die Label-Grenze zu verschieben. Die zugesagte Form ändert sich nicht, nur die Beschreibung dieser einen Grenze |
| 2026-09-27 | §[`DC-FA-LINK-001.a`](specification.md#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion) Schritt 3 um die Erkennung von Link-Referenz-Definitionen (`[label]: ziel "titel"`) erweitert ([`DC-FA-LINK-001`](lastenheft.md#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links) 0.93.0, additiv, Begründung in begleitender ADR): dieselbe gemeinsame Extraktion (`ExtractLinks`) erkennt eine Definition unabhängig von ihrer Verwendung und ordnet den Fund ihrer Zeile zu; Ziel-Normalisierung und Titel-Abtrennung sind dieselben wie bei einem Inline-Link. Drei benannte Grenzen: kein Blockquote-/Listen-Präfix, keine Backslash-Escapes im Label, kein Zeilenumbruch vor Ziel oder Titel — die Definition ist strukturell einzeilig. Fünf der sechs Konsumenten behandeln eine Definition wie jeden anderen `LinkRef`; das Modul `anchors` überspringt sie vollständig (neuer Out-of-Scope-Satz in [`DC-FA-ANCH-001`](lastenheft.md#dc-fa-anch-001--heading-anker-validierung-modul-anchors)). **Anlass ist ein Change Request** eines Konsumenten |
| 2026-09-27 | Nachzug nach unabhängigem Review, **vor** der ersten Closure dieser Erweiterung: §[`DC-FA-LINK-001.a`](specification.md#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion) Schritt 3 präzisiert (Begründung in begleitender ADR, supersedet eine vorherige). Der Erstentwurf beschrieb eine **absatzweise Faltung** (ganzer Absatz zu einem String zusammengefügt, wie die Inline-Code-Erkennung aus Schritt 2). Der Review fand: `matchBracket` zählt Klammer-Tiefe ohne Zeilen-Rücksicht — ein unbalanciertes `[` in gewöhnlicher Prosa konnte dadurch mit einer späteren, unabhängigen `](…)`-Sequenz zu einem **erfundenen Link** verschmelzen (empirisch am Testfall nachgewiesen). Die Zusage ist jetzt enger: **nur** die Adress-Klammer darf um eine Zeile verlängert werden, die Linktext-Klammer bleibt **strikt zeilenlokal** — dieselbe Fehlerklasse ist dadurch strukturell ausgeschlossen statt vermieden. Die zugesagte Form selbst (ein Zeilenumbruch hinter `](`, Fundzeile = öffnende Zeile) ändert sich nicht |
| 2026-09-27 | §[`DC-FA-LINK-001.a`](specification.md#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion) Schritt 3 präzisiert ([`DC-FA-LINK-001`](lastenheft.md#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links) 0.92.0, additiv, Begründung in begleitender ADR): die Extraktion bleibt grundsätzlich zeilenbasiert, gewinnt aber eine **absatzweise** Ausnahme für die `[]Line`-Signatur (`ExtractLinks`, sechs Konsumenten) — dieselbe Grenzziehung (Leerzeilen, Fences) wie die absatzweise Inline-Code-Erkennung aus Schritt 2. Ein Fund wird der öffnenden Zeile zugeschrieben. Zwei Grenzen benannt: Zeilenumbruch im Linktext/vor einem Titel bleibt unerkannt; die string-basierte Extraktion (`ExtractLinkSpans`, vier Konsumenten) bleibt strikt zeilenbasiert, weil sie strukturell nie mehr als eine Zeile erhält — kein Fix-Kandidat für `--repair` bei der neuen Form. Ohne die neue Form byte-identisches Verhalten für einzeilige Links (dieselbe Zeilen-Zuordnung wie zuvor) |
| 2026-09-27 | §[`DC-FA-CLI-006.a`](specification.md#dc-fa-cli-006a--konfigurations-vorschlag) um die Randbedingungs-Reihe `RB` erweitert ([`DC-FA-CLI-006`](lastenheft.md#dc-fa-cli-006--konfigurations-vorschlag-aus-autoritäts-dokumenten) 0.91.0, additiv, Begründung in begleitender ADR): der Absatz „Anforderungs-Präfix" erkennt `<PREFIX>-RB-<NN>` bei der Präfix-Ableitung aus `spec/lastenheft.md` gleichrangig zu `FA`/`QA`; das erzeugte Anforderungs-Muster selbst nimmt `RB` aber **nur bedingt** auf — nur wenn derselbe `ai-harness`-Ableitungs-Durchlauf (ohne `--id-prefix`) mindestens eine `-RB-`-Überschrift sah, anders als `FA`/`QA`, die die Alternation unbedingt tragen (feste Konvention). Ohne `-RB-`-Heading im gescannten Lastenheft bleibt die Ausgabe byte-gleich; für `--id-prefix` oder `ai-harness-init` (die das Lastenheft dafür nicht lesen) bleibt `RB` immer außen vor — benannte Grenze. Weitere benannte Grenze: die Erweiterung wirkt nur auf die Prüfungs-Musterableitung, nicht auf die Requirements Traceability Matrix ([`DC-FA-CLI-009`](lastenheft.md#dc-fa-cli-009--requirements-traceability-matrix)) — das bleibt eine Konsumenten-Entscheidung über dessen `id-pattern`-Konfiguration. **Anlass ist ein Change Request** des Konsumenten `ai-harness-course` (2026-09-27) — die Reihe selbst steht dort in einer ungetaggten Welle, die gepinnte Baseline kennt sie nicht |
| 2026-09-27 | §[`DC-FA-STRUCT-001.a`](specification.md#dc-fa-struct-001a--struktur-invarianten-innerhalb-eines-dokuments-structure) Schritt 1/6 und das §2-Schema um `max-lines` erweitert (**zwölfte** Bedingung, [`DC-FA-STRUCT-001`](lastenheft.md#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in) 0.90.0, Begründung in begleitender ADR): Obergrenze der Zeilenumbrüche im **bereinigten** Abschnittstext — dieselbe Grundmenge wie `min-sentences` (Fenced-Code vollständig entfernt, zählt nicht mit) ⇒ sonst [`SPEC-087`](#4-grund--und-fehler-codes) `section-lines-exceeded` (`line` = Überschriftszeile). **Explizit** < 1 ⇒ Exit 2 — Untergrenze `1`, nicht `0` (der bereinigte Text ist so gut wie nie leer, `0` wäre faktisch ein Abschnitts-Verbot). **Abgrenzung zu `file[].max-lines`** ([`DC-FA-FILE-001`](lastenheft.md#dc-fa-file-001--zeilen--und-byte-obergrenzen-einer-ganzen-datei-modul-file-opt-in), 0.89.0): gleicher Schlüsselname unter verschiedenen Top-Level-Blöcken, verschiedene Grundmenge (roh/ganze Datei vs. bereinigt/Abschnitt) — keine gemeinsame Zusage. Ohne den Schlüssel byte-identisches Verhalten. **Anlass ist ein eingehender CR** des Adopters `ai-harness-course` (`docs/plan/cr/2026-09-27-cr-eingehend-ai-harness-course-structure-max-lines.md`), der die Bedingung als „zehnte" zählt; die eigene Ordinal-Zählung des Lastenhefts macht sie zur zwölften. Begründung (Untergrenze, Alternativen) in begleitender ADR |
| 2026-09-27 | Neues Modul-Verfahren §[`DC-FA-FILE-001.a`](specification.md#dc-fa-file-001a--zeilen--und-byte-obergrenzen-einer-ganzen-datei-file) ([`DC-FA-FILE-001`](lastenheft.md#dc-fa-file-001--zeilen--und-byte-obergrenzen-einer-ganzen-datei-modul-file-opt-in) 0.89.0, Begründung in begleitender ADR): sieben Schritte über Zeilen-/Byte-Obergrenzen einer ganzen Datei, unabhängig von Dateiart und `scan.roots`/`scan.ignore` — eigenes Modul statt einer Erweiterung von `structure`, weil jenes den bereinigten Abschnittstext einer Markdown-Datei zählt. §2-Schema um `file[].files`/`max-lines`/`max-bytes`/`exempt-paths`/`hint`, §4 um [`SPEC-084`](#4-grund--und-fehler-codes)/[`SPEC-085`](#4-grund--und-fehler-codes)/[`SPEC-086`](#4-grund--und-fehler-codes) |
| 2026-09-18 | §[`DC-FA-MTX-001.a`](specification.md#dc-fa-mtx-001a--klassen--und-status-auflösung) Schritt 7 + §2-Schema (`matrix.rules[].allow-if-same-id`) ergänzt: Instanz-Identitäts-Ausnahme ([`DC-FA-MTX-003`](lastenheft.md#dc-fa-mtx-003--token-basierte-referenz-richtung-mit-provenance-marker-modul-matrix)) — eine Regel mit `allow-if-same-id: true` nimmt eine Token-Form-`matrix-forbidden`-Kante aus, wenn das (bereits vorhandene) `token`-Muster der Ziel-Klasse am Fund und dasselbe Muster der Quell-Klasse am Pfad der Quelldatei dieselbe Capture-Gruppen-ID liefern — kein neues Klassen-Feld, dieselbe Regex doppelt genutzt. Fail-closed: `allow-if-same-id` ohne genau eine Capture-Gruppe auf **beiden** beteiligten `token`-Mustern ⇒ Exit 2. Wirkt ausschließlich auf die Token-Form (Schritt 6); Link-Form und `matrix-inactive` unberührt. Default-aus byte-identisch. Anlass: eingehender CR des Adopters `pg-change-feed` (`docs/plan/cr/2026-09-18-cr-eingehend-pg-change-feed-matrix-instanz-identitaet.md`). Begründung in begleitender ADR |
| 2026-09-17 | §[`DC-FA-VCS-001.a`](specification.md#dc-fa-vcs-001a--git-diff-immutabilität-über-eine-commit-range-vcs) Schritt 2 um die Pack-Namens-Auflösung ergänzt (slice-226 <!-- d-check:status-provenance -->, eingehender CR `ai-harness-init`, kein Lastenheft-Bump — dieselbe Zusage, eine erweiterte Erkennung): ein Pack mit gültigem SHA1/SHA256-Hash-Suffix und passender Index-Datei wird jetzt **unabhängig vom Dateinamens-Präfix** aufgelöst — vorher machte allein der rekonstruierte kanonische Name `pack-<hash>.{pack,idx}` einen Pack für die Enumeration sichtbar, und `git maintenance run --task=loose-objects` (eine von git selbst empfohlene Routine-Wartung, die `loose-<hash>.pack` schreibt) machte damit gültige Objekte grundlos unsichtbar. Ein Pack ohne gültiges Hash-Suffix oder ohne passenden Index bleibt weiterhin unsichtbar, der fail-closed-Abbruch für eine wirklich unauflösbare Menge ist unverändert. Kein neuer Grund-Code, kein Konfigurations-Schlüssel |
| 2026-09-17 | §[`DC-FA-VCS-001.a`](specification.md#dc-fa-vcs-001a--git-diff-immutabilität-über-eine-commit-range-vcs) Schritt 2 **umgeschrieben** (slice-220 <!-- d-check:status-provenance -->, [`CO-001`](../docs/plan/carveouts/done/CO-001-vcs-range-stiller-skip.md)-Anlass, kein Lastenheft-Bump — dieselbe Zusage, ein anderer Mechanismus): die geschützte Klasse `vcs.paths` wird jetzt **direkt gegen beide vollständigen Tree-Stände** aufgelöst statt gegen einen Diff, und beide Mengen-Enden brechen fail-closed ab, sobald ein Unterbaum-Objekt nicht lesbar ist — der frühere Diff-Walker (ohne bzw. mit Rename-Erkennung) machte aus genau diesem Fall ein stilles Ende der Aufzählung. Damit entfallen ersatzlos: die Diff-Status-Klassen `M`/`T`/`D`/`R`/`A`, der Absatz über die (ab-/an-)geschaltete Rename-Erkennung des Range-Pfads (eine Umbenennung ist jetzt strukturell Löschung+Hinzufügung, weil beide Mengen unabhängig gelesen werden — kein Diff-Modus kann das mehr verdecken) und der Absatz aus dem 2026-09-08-Eintrag darunter über die nachgelesene BASE-Lesbarkeit einer Hinzufügung (`A`) — eine unlesbare BASE lässt schon die Enumeration selbst fehlschlagen, bevor ein Pfad klassifiziert wird. **Die Gegenrichtungs-Zusagen bleiben unverändert:** ein Tree-Eintrag ohne Datei-Inhalt (Verzeichnis, Gitlink) bleibt befundfrei, der Preis (keine Inhalts-Ähnlichkeits-Messung, ein durch Gitlink ersetzter immutabler Pfad bleibt unbemerkt) ebenso. **Anlass:** [`CO-001`](../docs/plan/carveouts/done/CO-001-vcs-range-stiller-skip.md)s dritte Ausprägung (ein geschütztes Verzeichnis wird gelöscht, dessen BASE-Tree unlesbar ist — **ohne** Pendant auf der Gegenseite) lag **unterhalb** jeder Stelle, an der die alte Diff-basierte Fassung hätte eingreifen können; der neue Mechanismus schließt sie strukturell, statt einen vierten Patch auf derselben Schicht zu versuchen ([`BEO-ALL/fix-schliesst-pfad-nicht-klasse`](../docs/plan/planning/observations/BEO-ALL/fix-schliesst-pfad-nicht-klasse/observation.md)). **Eine vierte, bisher fehldiagnostizierte Ausprägung fällt auf denselben Codepfad:** ein unlesbarer **HEAD**-Tree meldete zuvor fälschlich `core-drift-vcs` „gelöscht oder umbenannt" (Exit 1) statt eines Umgebungsfehlers |
| 2026-09-17 | Nachzug nach unabhängigem Review, **vor** der ersten Closure dieser Fähigkeit: §[`DC-FA-STRUCT-001.a`](specification.md#dc-fa-struct-001a--struktur-invarianten-innerhalb-eines-dokuments-structure) Schritt 6 um `open-tasks-require-marker-section` erweitert ([`DC-FA-STRUCT-001`](lastenheft.md#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in), Begründung in begleitender ADR-Geschichte). **Der Erstentwurf traf nur den Gleichschnitt-Fall:** `open-tasks-require-marker` suchte die Marke ausschließlich im selben Abschnitt, den `max-open-tasks` bereits zählt — Baseline `v6.9.0` verortet die Zeile `Gegenstand:` aber in einem **eigenen** Abschnitt „Closure-Notiz", nicht im DoD-Abschnitt. Ein Dokument, das exakt der Baseline-Ziel-Form folgt (Marke nur in Closure-Notiz), erhielt fälschlich `section-open-tasks-marker-missing` — empirisch reproduziert und durch neue Tests belegt. Der neue Schlüssel (RE2, dieselbe Zeile wie `section-pattern`) durchsucht stattdessen **jeden** Abschnitt, dessen Überschrift trifft; **abwesend** bleibt das Verhalten wie zuvor (derselbe Abschnitt), **byte-identisch** für Bestandskonfigurationen. Trifft das Muster keinen Abschnitt, gilt die Marke als fehlend. **Ohne** `open-tasks-require-marker` ⇒ Exit 2 |
| 2026-09-17 | §[`DC-FA-STRUCT-001.a`](specification.md#dc-fa-struct-001a--struktur-invarianten-innerhalb-eines-dokuments-structure) Schritt 6 um `open-tasks-require-marker` erweitert ([`DC-FA-STRUCT-001`](lastenheft.md#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in), Begründung in begleitender ADR): eine Marke (`hasMarker`-Form wie `require-all`), konditioniert auf `max-open-tasks` — greift nur, wenn dessen Zählung bereits meldet. Vorhanden ⇒ alle `section-tasks-open`-Einzelbefunde des Abschnitts entfallen (Erlaubnis); fehlt sie ⇒ **ein** neuer `section-open-tasks-marker-missing` ([`SPEC-083`](#4-grund--und-fehler-codes)) ersetzt sie (Pflicht) — nie beide Codes zugleich. **Anlass ist ein eingehender CR** des Adopters `ai-harness-init` (`docs/plan/cr/2026-09-17-cr-eingehend-ai-harness-init-stilllegungs-form.md`), der die Pflicht-Hälfte bittet; die Erlaubnis-Hälfte trägt den eigenen Ursprungs-Zweck (Träger slice-225 <!-- d-check:status-provenance -->). Ohne den Schlüssel byte-identisches Verhalten. **Ohne** `max-open-tasks` ⇒ Exit 2 |
| 2026-09-08 | §[`DC-FA-VCS-001.a`](specification.md#dc-fa-vcs-001a--git-diff-immutabilität-über-eine-commit-range-vcs) Schritt 2 nennt den **Mechanismus**, durch den eine Hinzufügung (`A`) als solche ankommt — das Geschwister zur Rename-Zusage darüber. `A` ist auch die Antwort eines Tree-Diffs, der den **BASE-Stand nicht lesen konnte**; der Schritt sah dann eine freie neue Datei, wo eine geschützte geändert wurde, und der Befund entstand nie. Zugrunde liegt eine Zusammenfassung zweier Zustände in der verwendeten Bibliothek: ein **unlesbares** Objekt wird mit demselben Fehler gemeldet wie eine **im Tree fehlende** Datei. Reproduziert mit einer Pack-Datei unter unkanonischem Namen (`git maintenance run --task=loose-objects` schreibt solche), in zwei Ausprägungen — unsichtbares BASE-**Blob** (kam als `M` an, wurde in Schritt 4 übersprungen) und unsichtbares BASE-**Tree** (kam als `A` an) —, je gemessen als `0 Befund(e)`/Exit 0 gegen `1 Befund`/Exit 1 bei kanonischem Namen. **Kein Lastenheft-Bump:** die Anforderung sagte den Befund bereits zu, ohne einen Repo-Zustand auszunehmen; sie wurde nicht geändert, sondern eingelöst. Kein neuer Grund-Code. **Die Gegenrichtung ist Teil der Zusage:** ein Tree-Eintrag ohne Datei-Inhalt (Verzeichnis, Gitlink) bleibt befundfrei — sonst tauschte die Schärfung ein stilles Übersehen gegen einen Fehlalarm. **Der Preis gehört dazu:** Wird eine immutable Datei am geschützten Pfad durch einen Gitlink ersetzt, bleibt das unbemerkt|
| 2026-09-06 | Neues Modul-Verfahren §[`DC-FA-MENT-001.a`](specification.md#dc-fa-ment-001a--erwähnungs-deckung-einer-artefakt-menge-mentions) ([`DC-FA-MENT-001`](lastenheft.md#dc-fa-ment-001--erwähnungs-deckung-einer-artefakt-menge-modul-mentions-opt-in) 0.86.0, Begründung in begleitender ADR): sieben Schritte über eine Soll-Menge von Artefakten gegen eine Ist-Menge von Dokumenten. §2-Schema um `mentions.artifacts`/`mentions.documents`/`mentions.match`, §4 um [`SPEC-082`](#4-grund--und-fehler-codes). **Drei Zusagen sind nach dem unabhängigen Review geschärft** (Lastenheft 0.86.3): das Vorkommen ist eine **eigenständige Nennung** mit Grenz-Prüfung, nicht eine beliebige Teilzeichenkette (sonst deckte `image-test.md` das Mitglied `test.md`); die Soll-/Ist-Auflösung folgt der **Prün-Regel der Discovery** samt `scan.ignore` und ein unlesbares Verzeichnis ist Exit 2; und die **Vereinigung der Ist-Menge** ist als Grenze benannt — ein Block ist **ein** Paar. **Die §3.8-Grenze ist ausgesprochen** und hat hier **zwei** Achsen: das Modul öffnet die Soll-Artefakte nie, und es sammelt aus dem ganzen Baum statt aus `scan.roots` |
| 2026-09-02 | §[`DC-FA-WF-001.a`](specification.md#dc-fa-wf-001a--deklarations-konsistenz-von-workflow-referenzen-workflows) um Schritt 5 **Tag-Konflikt (dateiübergreifend)** ergänzt ([`DC-FA-WF-001`](lastenheft.md#dc-fa-wf-001--deklarations-konsistenz-von-workflow-referenzen-modul-workflows-opt-in) 0.83.0, Begründung in begleitender ADR): fremde, voll gepinnte, tag-kommentierte Referenzen werden über **alle** Kandidaten-Dateien nach SHA gruppiert; führt eine Gruppe mehr als einen distinkten Tag-Kommentar, meldet jede beteiligte Zeile. Die alten Schritte 5–7 rücken zu 6–8. §4 um [`SPEC-080`](#4-grund--und-fehler-codes) `uses-pin-tag-conflict`. **Erste dateiübergreifende Bedingung des Moduls** — bisher urteilte jede Bedingung isoliert je Datei. Anlass ein eingehender CR der Schwester-Anwendung `a-check` (`docs/plan/cr/2026-08-30-cr-a-check-uses-tag-kohaerenz.md`) | — |
| 2026-09-01 | §[`DC-FA-CLI-001.a`](specification.md#dc-fa-cli-001a--ablauf-eines-prüflaufs) und §[`DC-FA-CLI-010.a`](specification.md#dc-fa-cli-010a--makefile-fragment) um die **zweite Handbuch-URL-Form** ergänzt ([`DC-FA-CLI-001`](lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel)/[`DC-FA-CLI-010`](lastenheft.md#dc-fa-cli-010--makefile-fragment-ausgeben) 0.82.0): die geschlossene Usage-Aufzählung bzw. der Kopfkommentar-Punkt nennen jetzt **beide** URLs (gerenderte GitHub-Seite, dann die rohe `raw.githubusercontent.com`-Form) statt einer. Beide Stellen sind geschlossene Aufzählungen — dieselbe Klasse, die diese Historie für §[`DC-FA-CLI-010.a`](specification.md#dc-fa-cli-010a--makefile-fragment) bereits zweimal nachziehen musste (Target-Enumeration): eine geschlossene Aufzählung, die dem Bau nicht mehr entspricht, ist der Rückstand, nicht der Zusatz | — |
| 2026-08-31 | §[`DC-FA-VCS-001.a`](specification.md#dc-fa-vcs-001a--git-diff-immutabilität-über-eine-commit-range-vcs) Schritt 2 nennt den **Mechanismus**, durch den eine Umbenennung sichtbar wird: der Range-Pfad difft **ohne Rename-Erkennung**. Der Schritt sagte die Pfad-Stabilitäts-Prüfung für `D`/`R` seit jeher zu, aber nicht, wodurch ein `R` überhaupt entsteht — und der Adapter lieferte sie im Range-Pfad **nicht**: mit der eingeschalteten Erkennung der verwendeten Bibliothek kam ein **reiner** Rename als eine Änderung auf dem neuen Pfad an, der alte verschwand, und der Befund für die umbenannte immutable Datei entstand nie. Der `--staged`-Pfad war über seine eigene Übersetzung immer korrekt; **die Zusage war damit modus-abhängig, ohne dass das irgendwo stand** — und still war ausgerechnet der Modus, den die CI fährt. Gemeldet von einem Adopter, reproduziert in beiden Modi und in den drei Kontrollfällen (Löschen, Rename mit Umformulierung, `--staged`). **Kein Lastenheft-Bump:** die Anforderung sagte den Befund bereits zu, ohne einen Modus einzuschränken; sie wurde nicht geändert, sondern eingelöst. Kein neuer Grund-Code | — |
| 2026-08-31 | §[`DC-FA-CLI-010.a`](specification.md#dc-fa-cli-010a--makefile-fragment) Punkt 5 um das **dreizehnte** Target `doc-usage` erweitert ([`DC-FA-CLI-010`](lastenheft.md#dc-fa-cli-010--makefile-fragment-ausgeben) 0.80.0, Change Request des Auftraggebers): Zahl **und** Aufzählungspunkt. Es exponiert den Hilfe-Modus aus [`DC-FA-CLI-001`](lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel) und trägt als **Modus**-Target keine `--enable`/`--disable`-Wahl — darin nicht allein: gezählt am erzeugten Fragment tragen sechs der dreizehn eine Fokus-Liste, sieben nicht. Zwei Eigenschaften stehen ausdrücklich dabei, weil sie sonst erst beim Aufruf auffielen: die Hilfe erscheint auf `stderr`, und der Mount bleibt, obwohl `--help` vor der Wurzel-Auflösung kurzschließt. Kein neues Verhalten, kein Grund-Code, keine Schema-Zeile — dieselbe Bauform wie die Target-Erweiterungen davor | — |
| 2026-08-31 | §[`DC-FA-CLI-010.a`](specification.md#dc-fa-cli-010a--makefile-fragment) Punkt 5: `doc-structure` in die Aufzählung der Targets nachgetragen. **Die Zahl war korrigiert, die Aufzählung darunter nicht** — sie führte weiter elf Einträge und ließ genau das Target aus, das die Zahl auf zwölf bewegt hatte. Der Nachzug vom 2026-08-30 hat die Ziffer an dieser Stelle gehoben, die Liste im selben Punkt aber nicht ergänzt; dieselbe Enumeration ist im Lastenheft für diese Anforderung schon zweimal saniert worden (Beschreibung und Out-of-Scope zu 0.57.0, Akzeptanzkriterien zu 0.57.1). **Keine Änderung einer Festlegung:** Lastenheft, ausgeliefertes Fragment und Handbuch führen `doc-structure` seit 0.57.0 — abweichend war allein diese Aufzählung |
| 2026-08-30 | §[`DC-FA-STRUCT-001.a`](specification.md#dc-fa-struct-001a--struktur-invarianten-innerhalb-eines-dokuments-structure) um die Bedingung **offene Task-Items** (`max-open-tasks`) erweitert: eigener Block im Ablauf (roh statt bereinigt, geteilte Lexik ohne zweites Muster, Fence-Treue, ein Befund je Item, Abschnittsgrenze, drei benannte Grenzen), §2-Schema-Zeile, §4-Grund-Code `SPEC-078` und Schritt 7 um die vierte zeilen-meldende Bedingung — samt der Klarstellung, dass sie als einzige **keinen** Leerlauf-Fall hat. Dabei korrigiert: der Zellenlängen-Block war als **zweite** Roh-Bedingung geführt und die neue ist die **dritte** |
| 2026-08-30 | §[`DC-FA-STRUCT-001.a`](specification.md#dc-fa-struct-001a--struktur-invarianten-innerhalb-eines-dokuments-structure) Schritt 3 und das §2-Schema um `exempt-expect-count` erweitert, §4 um [`SPEC-077`](#4-grund--und-fehler-codes) `section-exempt-mismatch` ([`DC-FA-STRUCT-001`](lastenheft.md#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in) 0.78.0, Begründung in begleitender ADR): die Nullmengen-Härte des Abschnitts-Ventils bekommt einen **erklärten** Ausnahmefall. Stimmt die deklarierte Anzahl, ist die geleerte Menge **kein** Befund; weicht sie ab, entsteht einer — **in beide Richtungen und unabhängig von einer Restmenge**, denn eine erweiterte Aufzählung ohne nachgezogene Zahl ist dieselbe Lücke wie eine veraltete. **Zwei Zustände, die vorher denselben Code teilten, sind getrennt:** der Konfigurationsdefekt (`section-pattern` trifft nichts) bleibt `section-missing`, der Bestandszustand bekommt seinen eigenen. Der neue Befund ist **nicht** von `hint` ausgenommen — anders als der Nullmengen-Befund hat die Regel hier gemessen. Der Schlüssel geht **nicht** in die Regel-Identität ein: zwei erwartete Zahlen über derselben Regel sind ein Widerspruch, kein Paar. Zwei neue Exit-2-Ränder in Schritt 1 |
| 2026-08-30 | §[`DC-FA-CLI-001.a`](specification.md#dc-fa-cli-001a--ablauf-eines-prüflaufs) und §[`DC-FA-CLI-010.a`](specification.md#dc-fa-cli-010a--makefile-fragment) um den **Handbuch-Zeiger** ergänzt ([`DC-FA-CLI-001`](lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel)/[`DC-FA-CLI-010`](lastenheft.md#dc-fa-cli-010--makefile-fragment-ausgeben) 0.77.0). **Beide Stellen waren abschließende Aufzählungen** — die Usage-Ausgabe „in dieser Reihenfolge" mit fünf Elementen, der Kommentar-Kopf mit zweien —, und beide widersprachen nach dem Lastenheft-Bump der ausgelieferten Ausgabe. **Der Nachzug ist die Regel, nicht der Zusatz:** wer eine geschlossene Enumeration in der Spezifikation befolgt, entfernt den Zeiger beim nächsten Umbau regelkonform wieder. Gefunden hat es der unabhängige Review, nicht der Bau. Dabei mitkorrigiert: Punkt 5 sagte **elf** `.PHONY`-Targets und zählt seit `doc-structure` **zwölf** — dieselbe Enumerations-Drift, die die Lastenheft-Historie für diese Stelle schon zweimal protokolliert |
| 2026-08-30 | §[`DC-FA-STRUCT-001.a`](specification.md#dc-fa-struct-001a--struktur-invarianten-innerhalb-eines-dokuments-structure) Schritt 1/3/6 und das §2-Schema um die **erklärte Grundmenge** erweitert ([`DC-FA-STRUCT-001`](lastenheft.md#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in) 0.76.0, Begründung in begleitender ADR): `tasks-ignore-pattern` nimmt Task-Items aus der `max-tasks`-Zählung, `exempt-section-pattern` nimmt **Abschnitte** aus der Regel. Beide **verkleinern** nur; **kein** neuer Grund-Code, und ohne sie ist das Verhalten byte-identisch. **Die beiden Muster sehen verschiedene Zeichenketten, und das ist der Kern:** `exempt-section-pattern` dieselbe wie `section-pattern` (rohe Überschriften-Zeile samt `#`-Folge), `tasks-ignore-pattern` den **Item-Text hinter der Checkbox** — gegen die Zeile bezeichnete `^` immer den Listen-Marker, und gemessen ist die **verankerte** Form die tragfähige (444 Items: frei 13 Treffer, davon **zwei** echte Liefer-Zusagen; **dasselbe** Muster verankert nur noch eines, und auch das eine; erst ein Muster, das verankert ist **und** auf Text zielt, den die Bereinigung übrig lässt, traf 26 ohne einen falschen). **Schritt 5 bekommt eine dritte dazugesagte Folge:** die Item-Ausnahme liest den **bereinigten** Text, ein Muster auf einen Ausdruck in Backticks trifft also Leerzeichen — gemessen trifft `make gates` **null** von 444 Items. Die Abschnitts-Ausnahme läuft **vor** Schritt 4, weil sie die Grundmenge erklärt; leert sie die Menge ⇒ `section-missing` mit Schlüssel und Zahl (Nullmengen-Härte wie `exempt-paths`), und dieser Befund behält seine Meldung auch neben einem `hint`. Ein **gesetztes** Abschnitts-Muster geht in die **Regel-Identität** ein — ohne das wäre die Grandfathering-Paarung (Bedingung A für alle, B nur für die übrigen) ein Konfigurations-Duplikat. Die `section-oversized`-Meldung nennt bei gesetztem Muster die Zahl der ignorierten Items, **auch bei null** — mit **zwei** benannten Grenzen: sie greift nur, solange die Regel meldet, und ein `hint` ersetzt die Meldung samt der Zahl. Zwei neue Exit-2-Ränder in Schritt 1 |
| 2026-08-29 | Neues Modul-Verfahren §[`DC-FA-WF-001.a`](specification.md#dc-fa-wf-001a--deklarations-konsistenz-von-workflow-referenzen-workflows) ([`DC-FA-WF-001`](lastenheft.md#dc-fa-wf-001--deklarations-konsistenz-von-workflow-referenzen-modul-workflows-opt-in) 0.74.0, Begründung in begleitender ADR): sieben Schritte über die `uses:`-Referenzen eines konfigurierten Workflow-Verzeichnisses — Pin-**Form** für fremde Referenzen, Existenz **und** Rechte-Deckung für lokale. §2-Schema um `workflows.dir`/`workflows.exempt-paths`, §4 um sechs Codes [`SPEC-071`](#4-grund--und-fehler-codes) bis [`SPEC-076`](#4-grund--und-fehler-codes). **Die Referenzen kommen aus dem YAML-Baum, nicht aus einer Textsuche** — damit entfällt die Zeilen-Näherung des abgelösten Skripts, und `read-all`/`write-all`/Flow-Mappings sind gelesen statt gemeldet. **Schritt 5 trifft eine Aussage, die das Skript nicht traf:** ein Job ohne eigenes `permissions:` erbt zwar den Workflow-Kopf, kann aber an einen aufgerufenen Workflow nichts weitergeben, was er nicht selbst deklariert. **Die §3.8-Grenze ist ausgesprochen**: das Modul liest die Ziele lokaler Referenzen, die es nicht scannt, und dieselbe Parse-Zusage gilt dort |
| 2026-08-29 | §[`DC-FA-STRUCT-001.a`](specification.md#dc-fa-struct-001a--struktur-invarianten-innerhalb-eines-dokuments-structure) Schritt 1/6 und das §2-Schema auf die **Tabellen-Klammer** `table` umgestellt ([`DC-FA-STRUCT-001`](lastenheft.md#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in) 0.73.0, Begründung in begleitender ADR): die fünf flachen Schlüssel `table-order`/`table-column`/`cell-max-column`/`cell-max-chars`/`cell-min-chars` heißen jetzt `table.order`, `table.order-column` und `table.column[]` mit `name`/`cell-max-chars`/`cell-min-chars`. **Die Zellengrenzen sind eine Liste je Spalte**, kein Schlüssel-Tripel je Regel — mehrere Spalten desselben Abschnitts stehen unter **einem** Selektor. Das §2-Schema führt die `table.*`-Zeilen zusammen und benennt die **Abgrenzung der beiden Spalten-Begriffe**: `order-column` adressiert über die **Position** (ein Griff daneben fällt als `section-cell-untyped` auf), `column[].name` über den **Namen** (eine Längen-Messung hat diese Selbstkontrolle nicht). Schritt 1 trägt **zwei neue Exit-2-Ränder**, die erst die Liste möglich macht — leere Klammer, doppelter Spaltenname — und die Abweisung der fünf Vorgänger-Schlüssel **mit dem neuen Ort in der Meldung**. Schritt 6 sagt erstmals aus, dass jeder Listen-Eintrag ein **eigener Lauf** ist und das Befund-Ziel die Spalte trägt: die Regel-Identität tut es für die Zellen-Spalten **nicht mehr**, weil sie innerhalb einer Regel keine zwei Regeln kollidieren lassen können. **Kein Grund-Code und keine Befund-Form ändert sich** |
| 2026-08-28 | §[`DC-FA-STRUCT-001.a`](specification.md#dc-fa-struct-001a--struktur-invarianten-innerhalb-eines-dokuments-structure) Schritt 6 um die **neunte Bedingung** `cell-max-column`/`cell-max-chars` erweitert, §2-Schema um zwei Zeilen, §4 um die Grund-Codes [`SPEC-068`](#4-grund--und-fehler-codes) `section-cell-oversized` und [`SPEC-069`](#4-grund--und-fehler-codes) `section-column-missing` ([`DC-FA-STRUCT-001`](lastenheft.md#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in) 0.72.0, Begründung in begleitender ADR): jede Zelle einer über ihren **Kopfzeilen-Namen** benannten Spalte trägt höchstens N **Zeichen**, gemeldet auf **ihrer** Zeile. Die Bindung erfolgt **je Tabelle** — kein Treffer macht die Tabelle irrelevant statt den Abschnitt blind, ein doppelter Name und eine zu kurze Datenzeile sind Befunde, und der Leerlauf trägt dieselbe Doppel-Rolle wie bei der Chronologie. **Die Zell-Zerlegung ist jetzt die eine des Produkts:** escape- und backtick-bewusst, womit die in Schritt 6 benannte Grenze der Chronologie-Bedingung (`\|` verschiebt die Spaltenadresse) **entfällt**; ohne diesen Zug erbte die neue Bedingung genau das Loch, gegen das sie gebaut ist. Schritt 7 sagt zudem erstmals aus, dass die drei zeilen-gebundenen Bedingungen auf **der Zeile melden, an der repariert wird**, und nur im Leerlauf auf die Abschnitts-Überschrift zurückfallen |
| 2026-08-27 | §[`DC-FA-CODE-001.a`](specification.md#dc-fa-code-001a--pfade-in-inline-code) Schritt 1 und §[`DC-FA-ID-001.a`](specification.md#dc-fa-id-001a--kennungs-prüfung) Bedingung 4 fordern für den Zeilen-Marker jetzt die **HTML-Kommentar-Form**; eine blanke Erwähnung wirkt dort nicht mehr. Die Form folgt der **Kommentar-Lexik der Eingabe** und ist deshalb je Konsument verschieden — §[`DC-FA-DIAG-001.a`](specification.md#dc-fa-diag-001a--kennungs-konsistenz-in-diagramm-fences-diagrams) legt den **Token** ausdrücklich fest (Diagramm-Sprache statt Markdown), und §[`DC-FA-VER-001.a`](specification.md#dc-fa-ver-001a--versions-pin-konsistenz-versions) liest alle Zeilen sprachgemischt. Die Bedingung ist **konservativ**: ein `>` im Kommentar vor dem Marker lässt ihn nicht gelten — ein verpasster Marker ist Falsch-Rot und laut, ein erfundener wäre stilles Grün. Im Bestand kostenlos (null zusätzliche Befunde), Zähne per Gegenprobe belegt. Begründung in begleitender ADR |
| 2026-08-27 | §[`DC-FA-REF-001.a`](specification.md#dc-fa-ref-001a--geteiltes-referenz-ventil-ignore-refs) §Achsen-Präzedenz sowie §[`DC-FA-CODE-001.a`](specification.md#dc-fa-code-001a--pfade-in-inline-code) Schritt 1 und §[`DC-FA-ID-001.a`](specification.md#dc-fa-id-001a--kennungs-prüfung) Bedingung 4 sagt jetzt zu, **wo der Zeilen-Marker gilt und wo er nur erwähnt ist**: die Frage *„ist diese Zeile eine Direktive"* bekommt die geteilte Prosa-Antwort (fence-bewusst **und inline-code-gestrippt**) bei den zwei Konsumenten, deren Eingabe Prosa ist — `codepaths` und `ids`. Bei `versions` (liest alle Zeilen inkl. Fences) und `diagrams` (liest Zeilen **innerhalb** eines Fence) bleibt die Erkennung **roh**, als benannte Skopierung: dort ist ein Backtick literaler Inhalt, es gibt keine geteilte Antwort zu übernehmen. Anlass ist ein gemessener stiller Grün-Pfad — von 250 Marker-Zeilen tragen 160 den Marker nur in Inline-Code, und der Angleich legt fünf **echte** Befunde frei: Zeilen des Lastenhefts, die das Ventil beschreiben und sich dadurch selbst ausnahmen. **Nicht** Gegenstand ist die **Form** des Markers (die Spec nennt einen HTML-Kommentar, die Erkennung akzeptiert jedes Vorkommen der Zeichenkette). Begründung in begleitender ADR |
| 2026-08-27 | §[`DC-FA-CITE-001.a`](specification.md#dc-fa-cite-001a--verbatim-zitat-verifikation-citations) Kopfsatz und Schritt 1: der **Marker-Scan** bekommt die geteilte Prosa-Antwort — fence-bewusst **und inline-code-gestrippt** —, Suche und Parse auf demselben gestrippten Text, und der `<pfad>` beginnt mit einem Nicht-Whitespace-Zeichen (ein Pfad in Backticks wird sonst zu einem gültigen Parse mit leerem Ziel statt zum fail-closed-Fall); der **Zitattext** bleibt ausdrücklich **roh**. Der Vorfassungs-Satz *„Arbeitet auf den rohen Zeilen (fence-aware wie die übrigen Module)"* sagte beides zugleich und ließ die Inline-Hälfte offen; gemessen wurde eine andere Antwort als bei den übrigen Modulen, mit der Folge, dass die Dokumentation der Direktive selbst den Lauf fail-closed abbrach (25 Marker-Zeilen über 544 Dateien, davon 24 in Inline-Code, keine frei, null produktive Direktiven). **Drei Grenzen des Strippens** neu benannt (absatzweite Verschluckung, Erzeugung einer Direktive, die roh bleibende Ventil-Direktive) und die **Ziel-Seite** als außerhalb aller Prosa-Zusagen ausgewiesen (roh, typunabhängig, nicht von `scan.ignore`/`scope` erfasst). Begründung in begleitender ADR |
| 2026-08-26 | §2-Schema: `matrix.classes[].paths` ist **optional** — eine Klasse ohne Pfade hat keine Mitglieder und ist reines **Token-Ziel**. Die Fähigkeit bestand in der Implementierung, war aber nicht zugesagt; die Zeile führte `paths` wie das Pflichtfeld `name`. Kein Verhaltens-Delta |
| 2026-08-23 | Nachzug nach unabhängigem Review: **redaktionell, keine Semantik-Änderung.** Schritt 4 unter §[`DC-FA-MTX-001.a`](specification.md#dc-fa-mtx-001a--klassen--und-status-auflösung) wies `matrix` als Gegen-Beleg zur **benannten Liste** der marker-tragenden Module aus und blieb dabei bei einem einzigen Beispiel; genannt sind jetzt auch `structure` und `citations`, die ebenfalls auf Zeilen melden und den Marker nicht tragen. Ein einzelner Gegen-Beleg lässt die Liste weiter als ableitbares Kriterium erscheinen |
| 2026-08-23 | Nachzug nach unabhängigem Review, vor dem Release: **redaktionell, keine Semantik-Änderung.** Zwei Stellen führten den Zeilen-Marker `d-check:ignore` als exklusiv für `codepaths` bzw. `codepaths`/`ids` — die Achsen-Präzedenz unter §[`DC-FA-REF-001.a`](specification.md#dc-fa-ref-001a--geteiltes-referenz-ventil-ignore-refs) und Schritt 4 unter §[`DC-FA-MTX-001.a`](specification.md#dc-fa-mtx-001a--klassen--und-status-auflösung). Beide nennen jetzt alle **vier** honorierenden Module (`codepaths`, `ids`, `versions`, `diagrams`) und weisen die Menge als **benannte Liste** statt als ableitbares Kriterium aus — `matrix` und `structure` erfüllen ein Kriterium „eigene Muster, Befunde an Zeilen“ ebenfalls, tragen den Marker aber nicht. Der Spiegel in der Nutzer-Doku wurde im selben Zug gezogen; kein Grund-Code, kein Schema, kein Befundsatz betroffen |
| 2026-08-22 | §[`DC-FA-DIAG-001.a`](specification.md#dc-fa-diag-001a--kennungs-konsistenz-in-diagramm-fences-diagrams) um **Schritt 5 (Ventile)** erweitert und das §2-Schema um **sechs** `diagrams.*`-Zeilen ergänzt ([`DC-FA-DIAG-001`](lastenheft.md#dc-fa-diag-001--kennungs-konsistenz-in-diagramm-fences-modul-diagrams-opt-in) 0.65.0, Begründung in begleitender ADR): `exempt-paths` datei-weit und der Zeilen-Marker `d-check:ignore`, der hier ein **Token** ist (die Diagramm-Sprache versteckt ihn, nicht Markdown) und an **zwei Orten** wirkt — auf einer Diagramm-Zeile für sie, auf der **Öffnungszeile** für den ganzen Block. Beide Ventile wirken **scan-seitig** — die Definitionsmenge aus Schritt 3 kennt sie nicht —, und die **schließende** Fence-Zeile ist kein Ventil-Ort. Schritt 4 verlangt für `defined-in` jetzt ausdrücklich eine **Datei** (ein Verzeichnis lieferte die leere Definitionsmenge und damit einen Befund-Sturm). **Die Schema-Lücke ist älter als die Erweiterung:** die Schlüssel des Moduls standen bisher nur im Algorithmus, als einziges Modul; sie sind mit derselben Änderung nachgetragen (die generischen `<modul>.scope.*`-Zeilen decken den Scope, eine eigene Zeile wäre eine zweite Pflegestelle) |
| 2026-08-22 | §[`DC-FA-STRUCT-001.a`](specification.md#dc-fa-struct-001a--struktur-invarianten-innerhalb-eines-dokuments-structure) um die **achte Bedingung** `headings-match`/`headings-level` erweitert, §2-Schema um zwei Zeilen, §4 um den Grund-Code [`SPEC-067`](#4-grund--und-fehler-codes) `section-heading-mismatch` ([`DC-FA-STRUCT-001`](lastenheft.md#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in) 0.64.0, Begründung in begleitender ADR): *jede* Überschrift des Abschnitts genügt einem Muster, **positiv** formuliert, **je Überschrift** gemeldet, auf **ihrer** Zeile. Sie ist als **zweite** Bedingung nicht auf dem bereinigten Abschnitts-Text definiert (Schritt 5 nennt seither beide Ausnahmen), sondern auf den Überschriften selbst — mit derselben Erkennung wie Schritt 3, weil der Anlass eine nachgebaute Lexik war (die abgelöste Präfix-Negation ließ eine **eingerückte** Sektion still entkommen). Geprüft wird der Überschriften-**Text**, nicht die rohe Zeile; Default-Ebene ist Abschnitts-Ebene + 1. Zwei Grenzen benannt: ohne Überschrift der geprüften Ebene ist die Bedingung wirkungslos, ebenso bei einer Ebene flacher als der Abschnitt |
| 2026-08-22 | Nachzug nach unabhängigem Review, vor dem Release: §[`DC-FA-VER-001.a`](specification.md#dc-fa-ver-001a--versions-pin-konsistenz-versions) Schritt 3 sagt jetzt **eine Befund-Adresse, alle Erwartungen** — die Vorfassung versprach zwei Befunde je Paar, die die geteilte Nachrunde ([§DC-QA-02.a](#dc-qa-02a--determinismus-und-sortierung)) nachweislich auf einen zusammenzieht, samt der zweiten Erwartung; und die **Ausgabe**-Reihenfolge ist die der Sortierung, nicht die Deklarationsreihenfolge (die alte Aussage war als beobachtbare Eigenschaft falsch). Der Wortlaut jeder Meldung ist an die Paar-Zahl gebunden (ein Paar ⇒ Kurzform-Schlüssel, byte-identisch; ab zwei ⇒ `versions.patterns[i]`). Schritt 0 und die `versions.patterns`-Schema-Zeile binden die Mischform an die **Anwesenheit** des Schlüssels statt an seinen Wert, mit der benannten Grenze des wertlosen Schlüssels |
| 2026-08-22 | §[`DC-FA-VER-001.a`](specification.md#dc-fa-ver-001a--versions-pin-konsistenz-versions) auf **mehrere Muster-Quellen-Paare** gezogen und die `versions.*`-Zeilen unter [`SPEC-005`](#spec-005--d-checkyml) um `versions.patterns[]` ergänzt ([`DC-FA-VER-001`](lastenheft.md#dc-fa-ver-001--versions-pin-konsistenz-modul-versions-opt-in) 0.63.0, Begründung in begleitender ADR): die Schritte 1–4 gelten **je Paar**, die Kurzform **ist** die einelementige Liste und wird am Config-Rand übersetzt (ein Auswertungspfad), beide Schreibweisen zugleich sowie leere Liste, fehlendes `pin-pattern` und nicht auflösende Quelle eines Paares sind **fail-closed**. Neu ausgesprochen, weil sonst die Iterationsreihenfolge entschiede: Befunde je Zeile in **Deklarationsreihenfolge** der Paare, identische Befund-Tupel **einmal**. Die beiden **Datei**-Ventile sind paar-lokal, der **Zeilen**-Marker ist es nicht — er sagt „diese Zeile nicht", nicht „diese Reihe nicht". Kein neuer Grund-Code |
| 2026-08-22 | **Struktur-IDs `SPEC-<NNN>` vergeben** (Baseline-Default, [`MR-000`](../harness/conventions.md#mr-000--baseline-aussage)): §2 trägt sie in den fünf Schema-Überschriften, §3/§4/§6 in einer neuen ersten Spalte `Kennung` — fortlaufend je Datei (001–066), Lücken werden nicht nachbelegt; der Link trägt den Abschnitt, der Text die Kennung. Die §2-Anker wandern damit (`#befund` → `#spec-001--befund` usw.); alle zwölf Verweise im Baum sind retargetet. Keine inhaltliche Änderung einer Festlegung |
| 2026-08-22 | §[`DC-FA-PLAN-001.a`](specification.md#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning) W3, §2-Schema-Zeile `planning.waves.mode` und §4 `wave-drift`-Zeile: Wortlaut auf die Kennungs-Menge aus W2 gezogen (Lastenheft 0.62.1) — auch das Singleton unter `one` zählt Kennungen, nicht Dateien; zwei flache Dokumente derselben Kennung sind ein Element. Keine Verhaltensänderung; der Beleg ist ein Pinning-Test in beiden Modi |
| 2026-08-21 | §[`DC-FA-PLAN-001.a`](specification.md#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning) **W3 auf zwei Kardinalitäts-Modelle** (`planning.waves.mode: one`\|`many`, Lastenheft 0.62.0 — formaler Konsumenten-CR „Bijektion statt Singleton"): `one` (Default) unverändert; unter `many` Kennungs-Mengen-Gleichheit der **Prosa-Zeilen** des `planning.heading`-Blocks gegen die flachen Wellendokumente (Kennung wie W2, Fences zählen nicht, Mehrfachnennung einmal), je Differenz-Element ein `wave-drift` mit der **Kennung** als `target`; der Ruhe-Marker geht nicht ein (`planning-drift`-Territorium). W1: `mode` außerhalb `one`/`many` inkl. explizit leer ⇒ Exit 2. §2-Schema + §4-Zeile nachgezogen |
| 2026-08-21 | Nachzug nach unabhängigem Review, vor dem Release: die **Typ-Mischungs-Semantik** der Chronologie-Bedingung stand in §6 zweimal verschieden (Bedingungs-Tabelle „Spalten-Typ" gegen Fließtext „Vorgänger-Typ") — gepinnt auf die **Paar-Lesart mit Anker-Reset** (die Misch-Zelle meldet sich selbst, die gesunde Folge-Zeile dahinter nicht; beide Stellen sagen jetzt dasselbe, der Kaskaden-Fall ist getestet). Ferner ist ein Versions-Segment außerhalb des Zahlbereichs **nicht typisierbar** (Befund statt stillem Kleinst-Vergleich) — §4-Zeile zu `section-cell-untyped` entsprechend |
| 2026-08-21 | §[`DC-FA-STRUCT-001.a`](specification.md#dc-fa-struct-001a--struktur-invarianten-innerhalb-eines-dokuments-structure) um die **Chronologie-Monotonie** erweitert (`table-order`/`table-column`, §2-Schema + zwei §4-Codes `section-unordered`/`section-cell-untyped`): Datenzeilen über die **geteilte** Tabellenzeilen-Lexik (dieselbe Antwort wie `targets`/`planning`, Kopf-/Trennzeile deklarieren nichts, je zusammenhängender Tabelle), Schlüssel **typisiert** aus der **rohen** Zelle (ISO-Datum, Punkt-Version segmentweise numerisch; erste benannte Ausnahme von Schritt 5 — die Bereinigung leert Inline-Code, reale Schlüsselspalten stehen dort), Vergleich nicht-strikt in Regel-Richtung; untypisierbare Zelle und Leerlauf sind Befunde, drei neue Exit-2-Ränder in Schritt 1. Begründung in begleitender ADR |
| 2026-08-16 | §[`DC-FA-LINK-001.a`](specification.md#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion) Schritt 6 nach unabhängigem Review und einem **CI-Realfund** nachgezogen: die Ist-Ort-Vorbedingung ist normativ (die Klasse ist „am Ist-Ort grün", kein Doppelbefund), die fail-closed-Zusage der Gruppen-Orte ist an der git-Realität justiert (ein **einzelner** fehlender Ort ist von einem legitim geleerten Verzeichnis nicht unterscheidbar — gemeldet wird die Gruppe ohne einen einzigen existierenden Ort und der Ort, der als Datei existiert), die Scan-Bereichs-Kopplung ist benannt, und die Ventil-Wirkung von §[`DC-FA-REF-001.a`](specification.md#dc-fa-ref-001a--geteiltes-referenz-ventil-ignore-refs) zählt alle fünf unterdrückten Codes |
| 2026-08-16 | §[`DC-FA-LINK-001.a`](specification.md#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion) um Schritt **6** + §2-Schema (`links.resolve-from`) erweitert: **ortsfeste Verweise** — je Gruppe wandernder Geschwister-Verzeichnisse wird jedes relative Ziel zusätzlich von jedem Ort der Gruppe aufgelöst; nicht überall auflösbar **oder** nicht überall dasselbe Ziel ⇒ `link-position-dependent`. Dateien in `fixed-dirs` sind keine Quellen (die Bestandsmessung zeigt sonst 108 Falsch-Positive auf Ruheort-Dokumenten). Grund-Code (§4) folgt mit der Implementierung (AllReasons-↔-§4-Lockstep). Begründung in begleitender ADR |
| 2026-08-16 | §[`DC-FA-PLAN-001.a`](specification.md#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning) um die Schritte **W1–W5** + §2-Schema (`planning.waves.*`) erweitert: die Lifecycle-Invariante eine Ebene höher, die **Wellen**-Abschnitte der Roadmap gegen die Wellen-Dateien. W3 liest den Aktiv-Status **aus Schritt 4**, statt ihn neu zu bestimmen. Zwei Festlegungen kommen aus der Bestandsmessung: das Artefakt einer geschlossenen Welle ist die **Ergebnisnotiz** (gegen das Plan-Dokument geprüft meldet die Aussage 19-mal über zwei Bäume), und die Vorschau-Aussage liest die **erste Spalte** und überspringt Zeilen ohne Kennung (geplante Wellen tragen Namen; die Trigger-Spalte darf andere Wellen nennen). Tabellenzeilen nach derselben Lexik wie §[`DC-FA-TGT-001.a`](specification.md#dc-fa-tgt-001a--deklarations-konsistenz-doku-und-build-targets-targets) — deren **zweiter** Konsument. Vier Grund-Codes folgen mit der Implementierung. Begründung in begleitender ADR |
| 2026-08-16 | Nachzug nach **dritter** Review-Runde: drei weitere Module beantworteten eine Lexik-Frage roh. §[`DC-FA-VCS-001.a`](specification.md#dc-fa-vcs-001a--git-diff-immutabilität-über-eine-commit-range-vcs) — `immutable-when` und die Kopf-Status-Zeile gelten nur **außerhalb** von Fenced-Code (vorher: eine Datei, die ihren Kopf als Beispiel zeigt, galt als immutabel bzw. verschob die gestrippte Zeile ⇒ **stilles Grün** im Immutabilitäts-Gate). §[`DC-FA-PLAN-001.a`](specification.md#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning) Schritt 4 — die Block-Grenze ist die **geteilte** Abschnitts-Grenze statt eines rohen `## `-Präfix-Vergleichs (eingerückte H2, tab-getrennte H2, H1). §[`DC-FA-TGT-001.a`](specification.md#dc-fa-tgt-001a--deklarations-konsistenz-doku-und-build-targets-targets) — Tabellenzeilen zählen nur außerhalb von Fenced-Code |
| 2026-08-16 | Nachzug nach bestätigender Re-Review: §[`DC-FA-CITE-001.a`](specification.md#dc-fa-cite-001a--verbatim-zitat-verifikation-citations) Schritt 2 sagt jetzt **beides** — Leerzeilen trennen **nicht** (die Direktive paart mit dem nächsten nicht-leeren Kandidaten), ein Fenced-Block trennt in beiden Zweigen; die Vorfassung erklärte die Fence-Regel mit einem Vergleich, den ein Lauf widerlegt. Ferner: §[`DC-FA-VER-001.a`](specification.md#dc-fa-ver-001a--versions-pin-konsistenz-versions) Schritt 1 und §[`DC-FA-PIN-001.a`](specification.md#dc-fa-pin-001a--content-pin-gegen-inhaltlichen-drift-pins) Schritt 2 sagen die Anker-Antwort jetzt **ganz** zu (Duplikat-Slug, Prozent-Dekodierung, Groß-/Kleinschreibung), nicht nur ihre Fence-Hälfte, und §[`DC-FA-PLAN-001.a`](specification.md#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning) Schritte 3 und 4 binden den Aktiv-Status-Guard an dieselbe Zeilen-Menge (zwei belegte Falsch-Rot) |
| 2026-08-16 | Drei Konsumenten der geteilten Lexik nachgezogen (Begründung in begleitender ADR): §[`DC-FA-CITE-001.a`](specification.md#dc-fa-cite-001a--verbatim-zitat-verifikation-citations) Schritt 2 nennt den **Absatz** ausdrücklich als den geteilten (Leerzeile **und** Fenced-Block begrenzen) — ein Fenced-Block zwischen Direktive und Zitat trennt und führt in den fail-closed-Fall; §[`DC-FA-VER-001.a`](specification.md#dc-fa-ver-001a--versions-pin-konsistenz-versions) Schritt 1 und §[`DC-FA-PIN-001.a`](specification.md#dc-fa-pin-001a--content-pin-gegen-inhaltlichen-drift-pins) Schritt 2 sagen, dass **beide Anker-Formen nur außerhalb von Fences** erkannt werden (§[`DC-FA-ANCH-001.b`](specification.md#dc-fa-anch-001b--inline-html-anker)), der adressierte bzw. gehashte **Span** aber roh bleibt. Beide Zusagen standen dem Kopfsatz „fence-aware wie die übrigen Module“ nach schon zu; gemessen wurde eine andere Antwort |
| 2026-08-15 | Nachzug aus der Closure des Struktur-Moduls, vier Vertragsflächen: §1 sagt die Symlink-Grenze jetzt für **beide** Formen (auch eine nur über einen **Datei**-Symlink erreichbare Markdown-Datei ist keine Kandidatin — bisher stand dort nur der Verzeichnis-Symlink), §[`DC-FA-STRUCT-001.a`](specification.md#dc-fa-struct-001a--struktur-invarianten-innerhalb-eines-dokuments-structure) Schritt 2 zeigt darauf und sagt zusätzlich den **unlesbaren Dateibaum** fail-closed zu (je Regel ein Befund statt eines leeren Befundsatzes), Schritt 6 nennt den Wort-Begriff der **Marke** ausdrücklich unicode-weit und grenzt ihn gegen die ASCII-Wortgrenze der Floskel aus Schritt C4 ab (dieselbe geteilte Mechanik, zwei Wort-Begriffe — ein Umlaut setzt hier ein Wort fort, dort beendet er eines), und die §2-Schema-Zeile zu `structure[].min-sentences` trägt die Zähl-Semantik aus Schritt 6 („Inline-Code geleert“, „nur vor Whitespace oder Zeilenende“) statt der überholten Kurzfassung |
| 2026-08-15 | §[`DC-FA-STRUCT-001.a`](specification.md#dc-fa-struct-001a--struktur-invarianten-innerhalb-eines-dokuments-structure) Schritte 5 und 6 an die **geteilte** Mechanik angeglichen: die Bereinigung leert auch die Inline-Code-Spans, und ein Satzende zählt nur vor Whitespace oder Zeilenende — beides stand seit Lastenheft 0.55.0 für den Preset-Partner im Vertrag, für `structure` nirgends. Die Folge ist ausdrücklich benannt: ein `forbid-pattern` auf ein Wort in Backticks trifft **nicht** |
| 2026-08-10 | §[`DC-FA-PLAN-001.a`](specification.md#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning) Schritt C2: YAML-`null` bei `closure.glob` ausdrücklich als **abwesend** ausgewiesen (nicht als leer — die Exit-2-Zusage gilt dem explizit leeren String); §4-Zeile zu `closure-note-missing` nennt den geprüften Gegenstand jetzt „Kandidat“ statt „Slice“ samt effektivem Filter, weil die Kandidaten-Menge seit `planning.closure.glob` nicht mehr aus Slice-Dateien bestehen muss |
| 2026-08-10 | §[`DC-FA-PLAN-001.a`](specification.md#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning) Schritt C2 + §2-Schema (`planning.closure.glob`): die Closure-Fähigkeit bekommt einen **eigenen** Kandidaten-Filter, dessen Default ein **Verweis** auf `planning.slice-glob` ist (nicht ein kopiertes Literal — ein zweites Muster wäre eine zweite Pflegestelle). Anlass: die beiden Fähigkeiten zählen verschiedene Mengen („noch in Arbeit“ gegen „abgeschlossen“) und teilten sich einen Schlüssel; wer die eine weitet, verbiegt die andere. Ein **explizit** leerer oder ungültiger Glob ⇒ Exit 2 statt stillem Rückfall auf den Default. Kein neuer Grund-Code |
| 2026-08-10 | §2-Schema und §4-Grund-Code-Zeile zu `closure-note-boilerplate` nachgezogen (Wortgrenzen statt Teilstring) sowie Schritt C4b: er sagte „die Zählung aus C4 bleibt unberührt, sie sieht Inline-Code weiterhin“ — seit der Zähl-Angleichung falsch, beide lesen denselben einmal bereinigten Text |
| 2026-08-10 | §[`DC-FA-PLAN-001.a`](specification.md#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning) Schritt **C4**: die Floskel-Prüfung vergleicht an **Wortgrenzen** statt als Teilstring (Wortzeichen = ASCII `0-9A-Za-z_`, Zeilenränder sind Grenzen). Anlass: kurze Phrasen waren unbrauchbar — `ok` traf auch in *dokumentiert* und *Protokoll*; am eigenen Bestand 68 Treffer, davon einer echt. Mehrwortige Phrasen sind verhaltensgleich. Kein neuer Grund-Code |
| 2026-08-10 | §[`DC-FA-PLAN-001.a`](specification.md#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning) Schritt **C4** angeglichen (Parität zum abzulösenden Adopter-Skript): der Abschnitt wird **einmal** bereinigt — Fences **und** Inline-Code-Spans —, und alle Bedingungen lesen diesen einen Text; ein Satzende zählt nur vor **Whitespace oder Zeilenende**. Gemessen am eigenen Bestand tragen mehr als die Hälfte aller Satzende-Vorkommen keinen Satz (Link-Pfade, Versionsnummern). Die Änderung wirkt in **zwei** Richtungen: `closure-note-thin` wird **schärfer**, `closure-note-boilerplate` **lockerer** (eine zitierte Floskel in Backticks trifft nicht mehr) — die Lockerung ist begleitend per ADR entschieden. C4b liest damit denselben Text und leert Inline-Code nicht mehr selbst |
| 2026-08-10 | §[`DC-FA-PLAN-001.a`](specification.md#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning) nach unabhängigem Review nachgezogen: **C5 war auf der Fassung vor C4b stehengeblieben** und widersprach ihr (Zeilen-Angabe, Kombinierbarkeit) — C5 nennt jetzt die C4b-Ausnahme („Zeile des Treffers“) und alle drei kombinierbaren Bedingungen; C4b sagt umgekehrt, dass der Treffer in der `message` steht und `target` das Verzeichnis bleibt. Fachlich verengt: das Innere eines Platzhalters muss **frei von Whitespace** sein, und ein Winkelklammer-Linkziel ist ein dritter Nachfilter |
| 2026-08-10 | §[`DC-FA-PLAN-001.a`](specification.md#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning) um Schritt **C4b** + §2-Schema (`planning.closure.placeholder`) erweitert: opt-in Erkennung unausgefüllter Vorlagen-Platzhalter. Auf dem C4-Abschnittstext werden zusätzlich die **Inline-Code-Spans geleert** — am eigenen Bestand gemessen liegen alle zwölf Treffer dort und keiner außerhalb, ohne die Einschränkung wäre jeder ein Falsch-Positiv. Zwei Nachfilter (Autolink/Adresse, HTML-Tag) sind ausdrücklich **Code**, nicht Teil des Musters. Erster Treffer je Kandidat; die Zählung aus C4 bleibt unberührt. Die Konsumenten-Vorlage nutzt Lookarounds und ist in RE2 nicht ausdrückbar — portiert durch Konsumieren des Vorzeichens. Grund-Code (§4) folgt mit der Implementierung (AllReasons-↔-§4-Lockstep) |
| 2026-08-10 | §4-Grund-Code-Zeile zu `fence-unclosed` nachgezogen: sie trug weiter die mit Lastenheft 0.52.1 widerrufene Reichweite („von **allen** Modulen übersprungen. Befund an der Öffnungszeile") und widersprach damit der Anforderung — ein Lauf widerlegte sie in derselben Ausgabe. Jetzt „mindestens eine Lesart endet offen" und **Fundstelle** statt Reparaturstelle. Der `--doctor`-Klartext desselben Grund-Codes ist mitgezogen |
| 2026-08-10 | §[`DC-FA-SPAN-001.a`](specification.md#dc-fa-span-001a--span-artefakt-erkennung) Schritt 3 nach bestätigender Re-Review nachgezogen: die Trimmung ist als **geteiltes** Prädikat festgeschrieben (das Modul `planning` trimmte weiter unicode-weit und trug den Anlassfall des Slice unverändert weiter), das Befund-Ziel verliert auch das CR einer CRLF-Zeile, und die Fundstellen-Klausel gilt für **beide** Lesarten — auch die strenge zeigt daneben, wenn eine längere Fence-Zeile eine kürzere Öffnung geschlossen hat |
| 2026-08-09 | §[`DC-FA-SPAN-001.a`](specification.md#dc-fa-span-001a--span-artefakt-erkennung) Schritt 3 nach unabhängigem Code-Review überarbeitet: der Algorithmus führt jede Zeile durch **beide** Schluss-Lesarten des Produkts (naiver Toggle und längenabgeglichener CommonMark-Schluss) und meldet, sobald **eine** von beiden am Dateiende offen steht — vorher nur die naive, wodurch der Tabellen-Leser aus §[`DC-FA-REQ-001.a`](specification.md#dc-fa-req-001a--anforderungsquellen-headings-und-tabellen) unbewacht blieb. Die Trimmung ist auf Space/Tab festgeschrieben (identisch zur Vorverarbeitung, nicht unicode-weit); die Zeilenwahl ist präzisiert (Öffnungszeile der strengen Lesart, sonst letzte öffnend gewertete Zeile — unter reiner Paritätskippung ist die fehlende Öffnung nicht bestimmbar); die Kappung zählt **Runen** |
| 2026-08-09 | §[`DC-FA-SPAN-001.a`](specification.md#dc-fa-span-001a--span-artefakt-erkennung) um eine **dritte** Artefakt-Klasse erweitert: `fence-unclosed` — eine Fence-Öffnung ohne Schluss bis zum **Dateiende**. Dateiweit statt absatzweise (ein Fence *ist* eine Absatzgrenze), Befund an der Öffnungszeile, genau einer je Datei. Anlass ist ein belegter **stiller Grün-Pfad**: hinter einem offenen Fence überspringt jede Vorverarbeitung den Rest, und ein Gate meldet grün, ohne geprüft zu haben. **Bewusst nicht** mitgelöst wird die Fence-**Paarung** (längenabgeglichener CommonMark-Schluss) — sie ist auf dem gemessenen Bestand wirkungslos und löst den Fall ohnehin nicht, weil ein nie geschlossener Fence unter jeder Paarungsregel offen bleibt. Grund-Code (§4) folgt mit der Implementierung (AllReasons-↔-§4-Lockstep). Begründung (Modul-Wahl, Reichweite, Nicht-Lösung der Paarung) in begleitender ADR |
| 2026-08-09 | Neue §[`DC-FA-STRUCT-001.a`](specification.md#dc-fa-struct-001a--struktur-invarianten-innerhalb-eines-dokuments-structure) + §2-Schema (`structure[]`) — **Struktur-Invarianten innerhalb eines Dokuments** (Modul `structure`, opt-in, hermetisch, Post-Pass): je Regel eine Dokumentklasse über **eigene** Globs (unabhängig vom globalen Scan-Scope, daher kein `<modul>.scope`), ein Abschnitts-Typ (`section` Klartext **oder** `section-pattern` RE2) und ein **Kardinalitäts-Modus** `sections`: `one` (Default; mehrere Treffer ⇒ `section-ambiguous` und Abbruch für diese Datei) oder `each` (jeder Treffer wird geprüft — für **wiederkehrende** Abschnitte). Null Kandidaten ⇒ `section-missing`, auch wenn erst `exempt-paths` die Menge geleert hat. Nach Fence-Bereinigung sechs Bedingungen mit **je eigenem** Grund-Code (`section-empty`/`-thin`/`-oversized`/`-forbidden`/`-pattern-missing`/`-marker-missing`), weil die Befund-Deduplikation zwei Verletzungen desselben Abschnitts sonst zusammenfallen ließe. Marken sind **Auszeichnungs-Marken** am Zeilen-Anfang nach optionalem **Listen-Marker**; `require-pattern` ist das Spiegelbild von `forbid-pattern` und deckt Aussagen **innerhalb** einer Auszeichnung. §[`DC-FA-PLAN-001.a`](specification.md#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning) Schritt C3 um dieselbe Mehrdeutigkeits-Härte ergänzt (`closure-note-ambiguous`) und als **Preset** im Modus `one` ausgewiesen — beide teilen Abschnitts-Findung, Kardinalitäts-Behandlung, Bereinigung und Zählung; eine Änderung an nur einer Stelle ist ein Spezifikations-Bug. Grund-Codes (§4) folgen mit der Implementierung (AllReasons-↔-§4-Lockstep). Begründung in begleitender ADR |
| 2026-08-09 | §[`DC-FA-PLAN-001.a`](specification.md#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning) um die **Closure-Note-Struktur** (Schritte C1–C5) erweitert + neue §[`DC-FA-CLI-012.a`](specification.md#dc-fa-cli-012a--konfigurations-pfad---config) + §2-Schema (`planning.closure.dir`/`heading-pattern`/`min-sentences`/`boilerplate`). Die Closure-Fähigkeit ist opt-in **innerhalb** des opt-in Moduls (leere `dir` ⇒ keine Slice-Datei wird geöffnet, byte-identisch): erster auf `heading-pattern` passender Abschnitt (bis zur nächsten gleich-/höherrangigen Überschrift), Fenced-Code entfernt, Satzende-Zeichen gezählt (< `min-sentences` ⇒ `closure-note-thin`), Rest case-insensitiv gegen die literalen `boilerplate`-Teilstrings (⇒ `closure-note-boilerplate`); kein passender Abschnitt bzw. fehlendes gesetztes Verzeichnis ⇒ `closure-note-missing`. Leeres Closure-Verzeichnis ist befundfrei, `min-sentences` < 1 und leerer Floskel-Eintrag ⇒ Exit 2; diagnose-only. `--config <datei>` verschiebt **nur die Herkunft** der Konfiguration (Wurzel-Constraint + Existenz fail-closed, ersetzt statt ergänzt, Validierung und Semantik unverändert, Befund-Provenance nennt die geladene Datei) — es trennt die Prüf-Profile zweier Bindepunkte, ohne die Modulwahl auf der Kommandozeile nachzubauen. Grund-Codes `closure-note-missing`/`closure-note-thin`/`closure-note-boilerplate` in §4 (im Lockstep mit der Implementierung ergänzt). Begründung (Modul-Schnitt statt neues Modul, Bindepunkt-Trennung, Struktur-vs-Bedeutung-Grenze, Schwellenwahl) in begleitender ADR |
| 2026-07-19 | Neue §[`DC-FA-SRC-001.a`](specification.md#dc-fa-src-001a--upstream-content-drift-externer-quellen-sources) + §2-Schema (`sources[]`: `url`/`sha256`/`unpack`) — **Upstream-Content-Drift** (Modul `sources`, opt-in, **Netz**): eine auf `sha256` gepinnte externe Quelle (Marker `source-pin` am Link **oder** Config `sources:`) wird geholt, gehasht, verglichen; Abweichung → `source-drift` (voller Ist-Hash), Fetch-Fehler → `source-unreachable`. Einzeldatei (Roh-Byte-Hash) oder Archiv (`unpack: zip` → `LC_ALL=C`-sortiertes, reihenfolge-invariantes Content-Manifest). Post-Pass wie `external`; zweite Netz-Tür ([`DC-QA-03`](lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)). Grund-Codes `source-drift`/`source-unreachable` (§4) folgen mit der Modul-Implementierung (AllReasons-↔-§4-Lockstep). Begründung (Netz-Modul-Design, Amendment der Netz-Sparsamkeit, Manifest-Hash, Marker + Config) in begleitender ADR |
| 2026-07-18 | §[`DC-FA-CODE-001.a`](specification.md#dc-fa-code-001a--pfade-in-inline-code) Schritt 3/6 + neue §[`DC-FA-CITE-001.a`](specification.md#dc-fa-cite-001a--verbatim-zitat-verifikation-citations) + §2-Schema (`codepaths.check-lines`) — **Zitat-Verifikation** in zwei Teilen: (1) opt-in `codepaths.check-lines` verifiziert die Zeilen-Referenz eines `datei:<von>-<bis>`-Pfads (Ziel existiert + ≥ `<bis>` Zeilen ⇒ sonst `citation-out-of-range`; `<von> ≤ <bis>` ⇒ sonst `citation-inverted-range`), das Suffix wurde bisher abgetrennt und verworfen, default-aus **byte-identisch**. (2) neues Modul `citations`: die Direktive `<!-- d-check:cite <pfad>:<von>-<bis> -->` vor einem `>`-Zitatblock ⇒ **zeichengenauer** Vergleich der Zeilen `<von>`–`<bis>` gegen den Zitatblock (`citation-mismatch`), hermetisch, fail-closed (fehlende Datei/Spanne/ungültiger Bereich ⇒ Exit 2), greift die `codepaths`-`datei:zeile`-Erkennung auf. Grund-Codes (§4) folgen mit der Modul-Implementierung (AllReasons-↔-§4-Lockstep). Begründung (Erweiterung vs. eigenes Modul, `verbatim`/Direktiven-Design) in begleitender ADR |
| 2026-07-18 | §[`DC-FA-REF-001.a`](specification.md#dc-fa-ref-001a--geteiltes-referenz-ventil-ignore-refs) — neues **geteiltes Referenz-Ventil** `ignore-refs` mit **Quell-Skopus** (`in`) und Zwei-Feld-Semantik (`refs ∧ ¬keep`; `keep` reihenfolge-unabhängig, kein gitignore-Last-Match), honoriert von `links`/`anchors`/`codepaths`. §[`DC-FA-CODE-001.a`](specification.md#dc-fa-code-001a--pfade-in-inline-code) Referenz-Ventil **und** Schritt 5 auf das geteilte Ventil umgestellt; die modul-lokale Liste `codepaths.ignore-refs` bleibt **Alias** (byte-identisch). §[`DC-FA-LINK-001.a`](specification.md#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion) und §[`DC-FA-ANCH-001.a`](specification.md#dc-fa-anch-001a--github-slug-algorithmus) honorieren es (Existenz-/Escape-/Anker-Prüfung übersprungen, Symlink-Prüfung bleibt). §2-Schema: Top-Level `ignore-refs[].in`/`refs`/`keep` + `codepaths.ignore-refs` als Alias annotiert. **CR** (Konsument `ai-harness-course`); Begründung (Zwei-Feld vs. `!`-Negation, Alias-Pfad) in der begleitenden ADR |
| 2026-07-18 | §[`DC-FA-REQ-001.a`](specification.md#dc-fa-req-001a--anforderungsquellen-headings-und-tabellen) Schritt 5 — **Direktiven-Toleranz** ergänzt: eine Datenzeile mit **genau einer** überzähligen, ganzzelligen HTML-Kommentar-Zelle (`<!-- … -->` hinter der letzten Pipe) wird auf Header-Breite gelesen (GFM-nachsichtig für Body); d-checks eigene `<!-- d-check:ignore … -->`-Konvention in einer Tabellenzeile bricht den Reader nicht mehr ab. Zwei überzählige Zellen oder eine Nicht-Kommentar-Zelle bleiben Exit 2. **Sicherer Aufsatz** auf der Tabellengrenze (Schritt 5): eine relevante Folgetabelle wird nicht mehr verschluckt — der zuvor fünffach reproduzierte stille Übersprung ist strukturell zu. Wirkt über den geteilten Reader zugleich auf §[`DC-FA-XREF-001.a`](specification.md#dc-fa-xref-001a--kreuzverweis-konsistenz-cross-consistency). **Defekt-Fix (rot→grün: ein spurioser Exit 2 wird lesbar), kein CR; SemVer-Patch.** |
| 2026-07-18 | §[`DC-FA-REQ-001.a`](specification.md#dc-fa-req-001a--anforderungsquellen-headings-und-tabellen) Schritt 5 — **Tabellengrenze am relevanten Header** ergänzt: bildet eine Zeile mit ihrer Folgezeile einen gültigen Header + Trennzeile und **bindet ihr Header eine Rolle** (Schritt 4), beendet sie die laufende Tabelle — auch bei passender Zellenzahl. Damit wird jede relevante Tabelle erkannt und kann nicht mehr still in einer vorangehenden (irrelevanten) verschwinden; ein rollenloser Header (z. B. all-dashes) beendet **nicht** (Gegenprobe `fx-t`). Wirkt über den geteilten Reader zugleich auf §[`DC-FA-XREF-001.a`](specification.md#dc-fa-xref-001a--kreuzverweis-konsistenz-cross-consistency). **Defekt-Fix, kein CR** (das Lastenheft definiert keine Tabellengrenze), aber **SemVer-Minor**: d-check findet danach **mehr**. Belegt gegen das ausgelieferte v0.47.0-Image (`fx-s`: still `1 Waise` statt 3). |
| 2026-07-17 | §[`DC-FA-COV-001.a`](specification.md#dc-fa-cov-001a--kuratierte-coverage-quellen-tracecoverage) Schritt 3 — **Komma-Kurzform-Regel geschärft** (bei der Implementierung): sie greift nicht nur direkt hinter der Kennung, sondern **auch hinter einer konsumierten Range/Enum** (`<FAM>-AAA..CCC, DDD`). Anlass: der reale Auslöser in grid-gyms `traceability.md` ist `GG-SCN-001..005, 007, 008` — die enge Erst-Formulierung („folgt der Fundstelle ein Komma") ließ `007, 008` **still** fallen (Exit 0, 3 Waisen, gemessen), obwohl genau dieser stille Drop der Zweck des Slice war. Ein Komma vor einer vollständigen Kennung bleibt auch nach einer Range unberührt. |
| 2026-07-17 | **Markdown-Lexik an CommonMark/GFM angeglichen**, zwei Regeln: §[`DC-FA-REQ-001.a`](specification.md#dc-fa-req-001a--anforderungsquellen-headings-und-tabellen) Schritt 3 — Trennzelle `^:?-{3,}:?$` → `^:?-+:?$` (GFM verlangt **einen** Bindestrich, wir verlangten drei; jede reale Tabelle mit `\| -- \|` war für d-check keine Tabelle). §[`DC-FA-LINK-001.a`](specification.md#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion) Schritt 1 — **Infozeilen-Regel**: eine ` ``` `-Zeile mit Backtick im Rest ist kein Fence-Öffner (CommonMark), sondern Fließtext; ohne sie blendet ein Satz **über** einen Fence **alle** Module bis zum Dateiende (Exit 1 ⇒ Exit 0, gemessen). Beides **still** und **ausgeliefert**; belegt per Differential-Spike gegen goldmark v1.8.4 über 522 reale Dateien (490 Tabellen ⇒ 8 Abweichungen, alle „d-check ist blind"). **Defekt-Fix, kein CR** (das Lastenheft sagt weder, was eine Trennzeile ist, noch was einen Fence öffnet), aber **SemVer-Minor**: d-check findet danach **mehr**. |
| 2026-07-17 | §[`DC-FA-COV-001.a`](specification.md#dc-fa-cov-001a--kuratierte-coverage-quellen-tracecoverage) Schritt 3 um die **Komma-Kurzform** ergänzt: Kennung + Komma + Ziffern ⇒ Exit 2 mit Hinweis auf die zugesagten Notationen, statt stillem Drop oder geratener Expansion. Komma vor einer vollständigen Kennung bleibt unberührt. Lastenheft-CR 0.46.0; Begründung in der begleitenden ADR |
| 2026-07-17 | §[`DC-FA-XREF-001.a`](specification.md#dc-fa-xref-001a--kreuzverweis-konsistenz-cross-consistency) Schritt 2 + §2-Schema um **`forward.req-pattern`** ergänzt (Default `trace.requirements.id-pattern`, symmetrisch zu `backward.req-pattern`). Die Vorwärts-Sicht las ihre IDs bis dahin **still** über das RTM-Muster — die Kopplung war nirgends ausgesprochen. Festgehalten: die **Vergleichs-Schlüsselmenge ist nicht die RTM-Anforderungsmenge** (das Muster entscheidet, nicht die RTM-Mitgliedschaft). Lastenheft-CR 0.45.0. |
| 2026-07-17 | §[`DC-FA-COV-001.a`](specification.md#dc-fa-cov-001a--kuratierte-coverage-quellen-tracecoverage) Schritt 3 (Range-Parser) um **Link-Transparenz** geschärft: die Fortsetzung `..NNN`/`/NNN` darf **genau einmal** durch ein Markdown-Link-Suffix `](…)` unterbrochen sein, dahinter gilt wieder „unmittelbar“; weitergehendes Peeling (Whitespace, Emphasis, zweites Suffix) bleibt ausgeschlossen. Wirkt über den geteilten Parser zugleich auf §[`DC-FA-XREF-001.a`](specification.md#dc-fa-xref-001a--kreuzverweis-konsistenz-cross-consistency). **Defekt-Fix, kein CR:** das Lastenheft verspricht die Expansion unqualifiziert — die Verengung „unmittelbar“ stand allein hier und kollidierte strukturell mit der Linkpflicht ([`DC-FA-ID-001`](lastenheft.md#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids)); betroffen war `trace.coverage` seit v0.41.0 (verlinkte Range ⇒ falsche Waisen). |
| 2026-07-17 | §[`DC-FA-XREF-001.a`](specification.md#dc-fa-xref-001a--kreuzverweis-konsistenz-cross-consistency) um die **Vakuitäts-Stufe** (Schritt 5) geschärft: ein Abgleich ohne eine einzige Kante ist Exit 2 statt `0 Differenz(en)`/Exit 0 — beide Sichten kantenleer (geteiltes `design-pattern` greift am Namensraum vorbei) oder Rück-Sicht kantenleer unter `mode: superset`. Eine **einseitig** leere Vorwärts-Sicht bleibt wohldefiniert (Diff über `keys(F) ∪ keys(B)`) und meldet `B \ F` laut. Vakuität wird **nach** dem Ausschluss (Schritt 4) gemessen — ein `exclude-req`, das alle Anforderungen verschluckt, schaltet das Gate ebenso still ab wie ein fehlgreifendes Muster. Fehlerpräzedenz um die Abschnitts-Spannungs- und die Ausschluss-Stufe ergänzt und als **stufenweise über beide Sichten** präzisiert. Lastenheft-CR 0.44.1. |
| 2026-07-16 | §[`DC-FA-XREF-001.a`](specification.md#dc-fa-xref-001a--kreuzverweis-konsistenz-cross-consistency) + §2-Schema (`trace.cross-consistency.*`) ergänzt: opt-in Mengenabgleich zweier Traceability-Sichten — Vorwärts-RTM-Tabelle (Anforderung→Design) gegen Rückwärts-`Bezug`-Kanten (Design→Anforderung), je Anforderung `F\B`/`B\F` mit Richtung, Modus `equal`/`superset`. Beide über den header-gebundenen Reader ([§`DC-FA-REQ-001.a`](specification.md#dc-fa-req-001a--anforderungsquellen-headings-und-tabellen)) + range-aware Span-Semantik ([§`DC-FA-COV-001.a`](specification.md#dc-fa-cov-001a--kuratierte-coverage-quellen-tracecoverage)); Rück-Artefakt-ID = erste Spalte via `design-pattern`, `exclude-req`-Ventil (RE2). Advisory unter `--trace`; Gatung über globales `--require-complete` ([`DC-FA-CLI-011`](lastenheft.md#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code)). Fail-closed, ohne Block byte-identisch ([`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)). |
| 2026-07-14 | §[`DC-FA-REQ-001.a`](specification.md#dc-fa-req-001a--anforderungsquellen-headings-und-tabellen) + §2-Schema (`trace.requirements.format`/`table.*`) ergänzt: `headings` bleibt Default, `table` extrahiert Markdown-Pipe-Tabellen außerhalb von Fences über exakt benannte ID-/Text-/optionale Modalitätsheader; `\|` und Pipes in einzeiligen Code-Spans teilen keine Zelle. Beide Extraktoren liefern dasselbe `{id,title,modalityText}`-Modell vor Referenzscan/Gating. Nichtleer explizite Quelle oder Tabellenmodus aktiviert fail-closed (fehlende Quelle, Header-/Zeilenstruktur, Duplicate-ID, null Treffer ⇒ Exit 2); `source: ""` und unkonfigurierter Heading-Pfad behalten Empty⇒Default/Deduplizierung/leere RTM byte-identisch. Modalität klassifiziert im Tabellenmodus die konfigurierte Modalitätsspalte, sonst die Textspalte. |
| 2026-07-11 | §[`DC-FA-CLI-009.a`](specification.md#dc-fa-cli-009a--requirements-traceability-matrix) Schritte 1/2 + Config-Auflösungs-Absatz + §2-Schema (`trace.requirements.source`/`.id-pattern`, `trace.adrs.dir`/`.file-pattern`/`.id-prefix`, `trace.slices.dir`/`.file-pattern`/`.id-prefix`) ergänzt: die vier RTM-Konventions-Annahmen ([`DC-FA-CLI-009`](lastenheft.md#dc-fa-cli-009--requirements-traceability-matrix)) sind über einen opt-in `trace`-Block überschreibbar — Anforderungs-Quelldatei + Kennungs-Regex (Ganz-Token im Heading, Referenz-Zählung in ADR/Slice) sowie je Referenzklasse Verzeichnis + Basisnamen-Regex (Capture-Gruppe 1 = Owner-Kennung) + Owner-Präfix. Jedes Feld optional, abwesend ⇒ Default (byte-identisch, [`DC-QA-02`](lastenheft.md#dc-qa-02--determinismus)); fail-closed zur Config-Zeit (ungültige Regex bzw. `file-pattern` ohne Capture-Gruppe ⇒ Exit 2). Gilt unverändert für `--require-complete` ([`DC-FA-CLI-011`](lastenheft.md#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code)). Kein neuer Grund-Code (`--trace` bleibt advisory). Design spiegelt `ids.patterns` (begleitende ADR) |
| 2026-07-11 | §[`DC-FA-COV-001.a`](specification.md#dc-fa-cov-001a--kuratierte-coverage-quellen-tracecoverage) + §2-Schema (`trace.coverage[].files`/`label`/`ranges`/`sections`/`exclude-sections`) ergänzt: dritte opt-in RTM-Referenzklasse `trace.coverage` ([`DC-FA-COV-001`](lastenheft.md#dc-fa-cov-001--kuratierte-coverage-quellen-der-rtm-tracecoverage-opt-in)) liest kuratierte Matrizen range-aware als Coverage — Abschnitts-Whitelist/Blacklist über die bestehende `matrix`-Span-Semantik (`excludedRanges`), Range-Parser (`<FAM>-AAA..BBB` breiten-erhaltend + `/`-Enum, gegen `id-pattern` validiert, `AAA>BBB`/Breite ⇒ Exit 2), Waise = ¬slice ∧ ¬coverage. Konditionale Coverage-Spalte + `coverage`-Feld (omitempty) ⇒ ohne Quelle byte-identisch. Mit-Modifikation §[`DC-FA-CLI-009.a`](specification.md#dc-fa-cli-009a--requirements-traceability-matrix) (Spalte) + [`DC-FA-CLI-011`](lastenheft.md#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code) (Waisen-Definition). `--print-config` führt den `coverage`-Block. Fail-closed |
| 2026-07-11 | §[`DC-FA-MOD-001.a`](specification.md#dc-fa-mod-001a--modalitäts-klassifikation-tracerequirementsmodality) + §2-Schema (`trace.requirements.modality.levels`/`require-levels`) ergänzt: opt-in Modalitäts-Klassifikation ([`DC-FA-MOD-001`](lastenheft.md#dc-fa-mod-001--modalitäts-klassifikation-der-anforderungen-tracerequirementsmodality-opt-in)) — je Anforderung die RFC-2119-Stufe aus konfigurierbaren Modal-Verb-Keywords (DE+EN-Defaults, erster/längster Treffer im Body-Abschnitt via Span-Mechanik, `unknown`-Fallback), konditionale Modality-Spalte; `--require-complete` gatet nur `require-levels`-Stufen (Default `[must]`, `unknown` explizit). Byte-identisch ohne Block; fail-closed (leerer Stufen-Name/Keyword, `require-levels` weder Stufe noch `unknown` ⇒ Exit 2). Mit-Modifikation §[`DC-FA-CLI-009.a`](specification.md#dc-fa-cli-009a--requirements-traceability-matrix) (Spalte) + [`DC-FA-CLI-011`](lastenheft.md#dc-fa-cli-011--vollständigkeits-prüfung-als-opt-in-exit-code) (gatende Stufen). `--print-config` führt den `modality`-Block |
| 2026-07-05 | §[`DC-FA-TGT-001.a`](specification.md#dc-fa-tgt-001a--deklarations-konsistenz-doku-und-build-targets-targets) + §2-Schema (`targets.makefiles`/`doc-tables`/`authority`/`exempt-targets`) ergänzt: opt-in Modul `targets` prüft **hermetisch** (Filesystem-Port `ReadFile`, **kein** git/Netz/Makefile-Ausführen) die Doku-↔-Makefile-Deklarations-Konsistenz — ein nur aus **Tabellenzeilen** (Pipe-Präfix, keine Prosa) dokumentiertes `make X` ohne Makefile-Regel ⇒ `gate-phantom`, eine Makefile-Regel (nicht `targets.exempt-targets`) ohne Eintrag in `targets.authority` ⇒ `gate-undocumented`; statische Zeilen-Heuristik für Regelnamen (keine Pattern-Rules/variablen Targets, in Parität zu `tools/gate-consistency.sh`), fail-closed bei fehlender konfigurierter Datei, diagnose-only, default-aus byte-identisch; Analogie zu `planning` (Doku-Behauptung ↔ Repo-Struktur, hermetisch). Außerdem §[`DC-FA-CLI-010.a`](specification.md#dc-fa-cli-010a--makefile-fragment) (10→11 Targets): `--print-mk` trägt `doc-targets` (`--enable targets`, hermetisch ohne Range). Die Grund-Codes `gate-phantom`/`gate-undocumented` (§4) folgen mit der Modul-Implementierung (AllReasons-↔-§4-Lockstep) |
| 2026-07-03 | Review R1/R2 zu §[`DC-FA-TRK-001.a`](specification.md#dc-fa-trk-001a--getrackt-status-auflösbarer-referenz-ziele-tracked), präzisiert: Prüfung **je gescannter Quell-Datei** statt „Post-Pass" (Auflösungs-Mechanik unabhängig von der Aktivierung des Moduls `links` — ein fokussierter Lauf prüft vollständig); Verzeichnis-Ziele und Symlink-Referenzen (Ziel ist/durchläuft einen Symlink) explizit kein Kandidat ([`DC-FA-LINK-002`](lastenheft.md#dc-fa-link-002--symlink-ablehnung)-Domäne — false-positive hinter getrackten Verzeichnis-Symlinks vermieden); `target` = aufgelöster Pfad bekräftigt (Ventil-Parität); `exempt-targets` segmentweise validiert (Exit 2) |
| 2026-07-03 | §[`DC-FA-TRK-001.a`](specification.md#dc-fa-trk-001a--getrackt-status-auflösbarer-referenz-ziele-tracked) + §2-Schema (`tracked.exempt-targets`) + Grund-Code `target-untracked` (§4) ergänzt: opt-in Modul `tracked` prüft die Datei-Ebene der von `links` aufgelösten, **existierenden** repo-internen Ziele gegen den **git-Index** — dritte VCS-Port-Nutzung (`vcs` Range-Diff, `commits` Messages, `tracked` Index), **ohne** Range/`--staged`; Index statt `.gitignore`-Interpretation (gestagte Dateien gelten als getrackt), kein Doppelbefund (`target-missing` bleibt `links`), Ventil referenz-weit analog `codepaths.ignore-refs`; fail-closed ohne lesbares `.git` (Exit 2), diagnose-only, default-aus byte-identisch. Außerdem §[`DC-FA-CLI-010.a`](specification.md#dc-fa-cli-010a--makefile-fragment) (9→10 Targets): `--print-mk` trägt `doc-tracked` (`--enable tracked` + fokussierte `--disable`-Liste, ohne Range) |
| 2026-07-01 | §[`DC-FA-PLAN-001.a`](specification.md#dc-fa-plan-001a--planning-lifecycle-konsistenz-planning) + §2-Schema (`planning.roadmap`/`heading`/`marker`/`slice-glob`) + Grund-Code `planning-drift` (§4) ergänzt: opt-in Modul `planning` prüft **hermetisch** (nur Arbeitsbaum, kein git/Netz) die Roadmap-↔-in-progress-Invariante — Ruhe-Marker im `## Aktuelle Welle`-Block genau dann, wenn kein `slice-*` im Verzeichnis (`hasActive == hasSlices`), sonst `planning-drift`; Heading-Guard fail-closed, Post-Pass wie `codepaths`-Existenz, diagnose-only. Default-aus byte-identisch. Portierung des abgelösten `tools/planning-consistency.sh`. Außerdem §[`DC-FA-CLI-010.a`](specification.md#dc-fa-cli-010a--makefile-fragment) (8→9 Targets): `--print-mk` trägt `doc-planning` (`--enable planning`, hermetisch ohne `--range`) |
| 2026-07-01 | §[`DC-FA-COMMITS-001.a`](specification.md#dc-fa-commits-001a--traceability-kennung-in-commit-messages-über-eine-commit-range-commits) + §2-Schema (`commits.id-patterns`/`commits.exempt-pattern`) + Grund-Code `commit-untraceable` (§4) ergänzt: opt-in Modul `commits` prüft, dass jede Commit-Message eine Kennung nach `commits.id-patterns` trägt (`commit-untraceable`), über **denselben VCS-Port** wie `vcs` (reine-Go-git, ohne git-Binary, ohne Netz), erweitert um Message-Lesen; zwei Quellen: `--range <base>..<head>` (Nicht-Merge-Commits, `--no-merges`-Parität) und `--commit-msg <datei\|->` (Kurzschluss-Modus für den commit-msg-Hook, einzelne Pending-Message). Uniforme `#`-/scissors-Bereinigung (Kennung auf Inhalts-Zeile), Betreff-Ausnahme `commits.exempt-pattern`; fail-closed ohne `.git`/Range/Message-Datei, diagnose-only. Default-aus byte-identisch. Portierung des abgelösten `tools/trace-check.sh` (dieselbe VCS-Port-Präzedenz wie `vcs`, auf Commit-Messages statt Datei-Inhalt). Außerdem §[`DC-FA-CLI-010.a`](specification.md#dc-fa-cli-010a--makefile-fragment) (7→8 Targets): `--print-mk` trägt `doc-commits` (`--enable commits` + aus `ValidModules` abgeleitete Fokus-`--disable`-Liste, `--range`) — verteilt die Commit-Traceability an Konsumenten |
| 2026-06-29 | §[`DC-FA-CODE-001.a`](specification.md#dc-fa-code-001a--pfade-in-inline-code) + §2-Schema (`codepaths.ignore-refs`) ergänzt: Referenz-Ventil `ignore-refs` — ein aufgelöster Ziel-Pfad, der ein Glob matcht, wird nicht existenz-/anker-geprüft (**referenz-weit**, Tombstone-Register entfernter Artefakte); dritte Ventil-Achse neben dem zeilenweisen `d-check:ignore` und dem datei-weiten `exempt-paths`, in Schritt 5 vor `codepath-missing`, ohne Eintrag byte-identisch. Anlass: Frozen-Doc-Refactoring-Falle (immutable ADRs zitieren entfernte Pfade) — zugleich das behaltene `adr-immutable-check.sh` entfernt |
| 2026-06-29 | §[`DC-FA-VCS-001.a`](specification.md#dc-fa-vcs-001a--git-diff-immutabilität-über-eine-commit-range-vcs) + §2-Schema (`vcs.paths`/`immutable-when`/`exclude-sections`/`status-line`/`head-allow`) + Grund-Code `core-drift-vcs` (§4) ergänzt: opt-in Modul `vcs` vergleicht `core(BASE)` vs. `core(HEAD)` über eine Commit-Range (`--range <base>..<head>` / `--staged`), liest das read-only `.git` über einen reine-Go-VCS-Port (ohne git-Binary, ohne Netz); erweiterter Eingabe-Scope (git + Range), aber lokal/lesend/deterministisch — Determinismus/Read-only gehalten; fail-closed ohne `.git`/Range, diagnose-only. Core-Semantik in Parität zum abgelösten `adr-immutable-check.sh` (nur Kopf-Status-Zeile gestrippt, `exclude-sections`-Abschnitte). Default-aus byte-identisch. Außerdem §[`DC-FA-CLI-010.a`](specification.md#dc-fa-cli-010a--makefile-fragment) (6→7 Targets): `--print-mk` trägt `doc-immutable` (`--enable vcs` + aus `ValidModules` abgeleitete Fokus-`--disable`-Liste, `RANGE`/`STAGED`) — verteilt die git-Garantie an Konsumenten |
| 2026-06-28 | §[`DC-FA-MTX-001.a`](specification.md#dc-fa-mtx-001a--klassen--und-status-auflösung) Schritt 6 + §2-Schema (`matrix.classes[].token`, `matrix.exempt-paths`) + §4 (`matrix-forbidden` Token-Form) ergänzt: token-basierte Referenz-Richtung ([`DC-FA-MTX-003`](lastenheft.md#dc-fa-mtx-003--token-basierte-referenz-richtung-mit-provenance-marker-modul-matrix)) — `matrix` fängt verbotene Referenzen auch als bare ID-Token im Prosa-Körper (außer Links/Fences/`exclude-sections`); Provenance-Marker `<!-- d-check:status-provenance -->` auf der rohen Zeile nimmt aus; `exempt-paths` grandfathered ganze Dateien. Fail-closed (`token` kompiliert/Leerstring). Default-aus byte-identisch. Außerdem §[`DC-FA-SPAN-001.a`](lastenheft.md#dc-fa-span-001--markdown-span-artefakte-modul-spans-opt-in): Slice-Token aus dem Spec-Körper entfernt (Provenance gehört in die Historie) |
| 2026-06-28 | §2 „Glob-Auswertung" ergänzt: alle Glob-Felder (`scan.ignore`, `<modul>.scope.ignore`, `matrix.classes[].paths`/`.order`, `*.exempt-paths`) werden segmentweise über Go-`path.Match` ausgewertet (`**` segmentübergreifend); negierte Zeichenklasse `[^…]` (Go), **nicht** `[!…]` (fnmatch). Reine Klarstellung des Bestands (`matchGlob`), kein Verhaltens-/Schema-Change |
| 2026-06-28 | §[`DC-FA-MTX-001.a`](specification.md#dc-fa-mtx-001a--klassen--und-status-auflösung) Schritt 5 + §2-Schema (`matrix.classes[].order`/`.direction`) + Grund-Code `matrix-downward` (§4) + Config-Beispiel ergänzt: klasseninterne Verweisrichtung ([`DC-FA-MTX-002`](lastenheft.md#dc-fa-mtx-002--verweisrichtung-innerhalb-einer-geordneten-dokumentklasse-modul-matrix)) — eine Klasse mit `order` (Glob-Rang, First-Match) + `direction: no-downward` meldet klasseninterne Abwärtsverweise (Rang *i* → *j > i*, auch transitiv) als `matrix-downward`; rangfreie Mitglieder und klassenübergreifende Referenzen ausgenommen; fail-closed-Config (`order`/`direction` nur zusammen, unbekannter `direction`-Wert ⇒ Exit 2); Default-aus byte-identisch |
| 2026-06-24 | §[`DC-FA-PIN-001.a`](specification.md#dc-fa-pin-001a--content-pin-gegen-inhaltlichen-drift-pins) + Grund-Code `link-stale` (§4) ergänzt: opt-in Modul `pins` hasst den whitespace-normalisierten **rohen** Ziel-Span (Datei/Heading-Section inkl. Fenced-Code) eines gepinnten Links (`<!-- dpin: sha256:… -->`, gebunden an den unmittelbar vorausgehenden Link derselben Zeile, sonst inert) und meldet `link-stale` bei Drift; nur auflösbare repo-interne Ziele (struktureller Befund bleibt `links`/`anchors`, kein Doppelbefund), Scope-treu (nur Quell-Dateien), diagnose-only; §2-`rule`-Feld zeigt jetzt auf die Modulliste statt einer Enum |
| 2026-06-24 | §[`DC-FA-VER-001.a`](specification.md#dc-fa-ver-001a--versions-pin-konsistenz-versions) + §2-Schema (`versions.pin-pattern`/`versions.current-from`/`versions.exempt-paths`) + Grund-Code `version-stale` ergänzt: opt-in Modul `versions` prüft Versions-Pins gegen die aus `versions.current-from` (Default `version.md#aktuell`) gelesene aktuelle Version; liest Pins **auch in Fences** (gescopte Ausnahme, Muster-Scan ohne Parser), Ventile `exempt-paths`/`d-check:ignore`, fail-closed bei unauflösbarer Quelle, diagnose-only (Auto-Bump-`--repair` als Folge-CR). Default-aus byte-identisch |
| 2026-06-22 | §[`DC-FA-CODE-001.a`](specification.md#dc-fa-code-001a--pfade-in-inline-code) + §2-Schema ergänzt: Datei-Ventil `codepaths.exempt-paths` (Glob wie `scan.ignore`) nimmt ganze Dateien von der `codepaths`-Prüfung aus — datei-weit, unabhängig von `codepaths.roots`; Vorbild das gleichnamige ids-Ventil. Abwärtskompatibel: ohne gesetztes `exempt-paths` byte-identisch |
| 2026-06-19 | §[`DC-FA-CLI-007.a`](specification.md#dc-fa-cli-007a--diagnose-modus) Schritt 6 + [JSON-Diagnose](specification.md#spec-003--json-diagnose---doctor---json)-Schema (§2) ergänzt: `--doctor --json` rendert dieselbe Diagnose maschinenlesbar — `findings` zusätzlich mit `reasonText` und `fixCandidate` (`{original,replacement,note}` oder explizit `null`), `file`-Gruppierung; nur noch `--repair`+`--json` und `--doctor`+`--repair` sind Nutzungsfehler |
| 2026-06-18 | §[`DC-FA-CLI-008.a`](specification.md#dc-fa-cli-008a--reparatur-patch) ergänzt: Reparatur-Modus `--repair` — unified diff auf stdout (`git apply`-kompatibel), zwei Stufen (`--repair`/`--repair-broad`); konservativ nur eindeutige `id-unlinked`-Fixes auf nackte Prosa-Vorkommen, breit Best-Guess `target-missing` (eindeutiger Basisname) mit review-pflichtig-Marker auf stderr; nicht mit `--json`/`--doctor` kombinierbar; Determinismus über sortierte Edits |
| 2026-06-18 | §[`DC-FA-CLI-007.a`](specification.md#dc-fa-cli-007a--diagnose-modus) ergänzt: Diagnose-Modus `--doctor` — Lese-Lauf, nach Datei gruppierte Klartext-Diagnose auf stdout (statt Befund-Zeilen), Fix-Kandidat nur für `id-unlinked` (Link auf das ids-`target`); Grund-Klartext-Mapping über alle 14 Grund-Codes mit Vollständigkeits-Prüfung gegen die Reason-Konstanten; `--doctor`+`--json` = Nutzungsfehler (Exit 2); Determinismus über die sortierte Befundliste |
| 2026-06-17 | §[`DC-FA-MTX-001.a`](specification.md#dc-fa-mtx-001a--klassen--und-status-auflösung) Schritt 4 ergänzt: Supersede-Lineage-Ausnahme (`allow-supersede-lineage`, `supersede-fields`) nimmt die deklarierte Lineage-Kante von der `matrix-inactive`-Prüfung aus (Match über Linktext bzw. Zielpfad der Referenz); Default aus ⇒ byte-identisch. Schema-Tabelle + Beispiel ergänzt |
| 2026-06-15 | §[`DC-FA-ANCH-001.b`](specification.md#dc-fa-anch-001b--inline-html-anker) ergänzt: Inline-HTML-Anker (`id` an beliebigem Element, `name` an `<a>`) zählen wörtlich zur gültigen Anker-Menge; konservativ, zeilenbasiert, außerhalb Fences. §[`DC-FA-CODE-001.a`](specification.md#dc-fa-code-001a--pfade-in-inline-code) fortgeschrieben: `codepaths`-Anker-Prüfung gegen die gemeinsame Anker-Menge statt nur Heading-Slugs |
| 2026-06-12 | Inline-Code-Erkennung absatzweise statt zeilenweise (§[`DC-FA-LINK-001.a`](specification.md#dc-fa-link-001a--markdown-vorverarbeitung-und-link-extraktion) Schritt 2): mehrzeilige Code-Spans gemäß CommonMark, Absatzgrenzen Leerzeile/Fence, ungeschlossene Folge literal. Anlass: [`DC-QA-04`](lastenheft.md#dc-qa-04--migrationsabdeckung-der-alt-tools)-Gegentest u-boot — über Zeilenumbrüche gebrochene Befehls-Spans invertierten die Backtick-Parität der Folgezeile und erzeugten False-Positive-`id-unlinked`-Befunde auf korrekt verlinkten Kennungen. Zeilenbasierte **Link**-Extraktion (Schritt 3) bleibt normative Grenze |
| 2026-06-12 | Scan-Härtung aus der pkcs11-course-Adoption: `scan.ignore`-Muster prunen den Verzeichnis-Abstieg (vollständig ignorierte Teilbäume werden nicht betreten — unlesbare ignorierte Verzeichnisse wie root-eigene Build-Reste sind kein Laufzeitfehler mehr); `SKIP_DIRS` um `.gradle` ergänzt (Parität zur JS-Alt-Familie) |
| 2026-06-12 | Modul-lokaler Scan-Scope normiert (§[`DC-FA-CONF-002.a`](specification.md#dc-fa-conf-002a--effektiver-scan-scope-pro-modul): `<modul>.scope` ersetzt den globalen Scope je Modul, `roots` Pflicht innerhalb `scope`, Lauf über die Vereinigungsmenge mit Einmal-Lese-Garantie, Zusammenfassung zählt die Union); Schema um `<modul>.scope.roots`/`.ignore` |
| 2026-06-12 | Modul `spans` normiert (§[`DC-FA-SPAN-001.a`](specification.md#dc-fa-span-001a--span-artefakt-erkennung): `span-unclosed` absatzweise mit Folgezeichen-Bedingung und 30-Zeichen-Kappung, `span-nested-link` lexikalisch auf vorverarbeiteten Zeilen mit 40-Zeichen-Kappung; kein Opt-out, nur generischer `scope`); Grund-Codes ergänzt |
| 2026-06-12 | Modul `hostpaths` normiert (§[`DC-FA-HOST-001.a`](specification.md#dc-fa-host-001a--host-pfad-erkennung): Prosa inkl. Inline-Code, Fences ausgenommen; Unix-Präfixliste konfigurierbar via `hostpaths.prefixes`, Windows-/UNC-Muster fest; Wortgrenzen-Vorbedingung, Satzzeichen-Normalisierung; bekannte Grenze Repo-Verzeichnis mit Präfix-Namen dokumentiert); Schema + Grund-Code ergänzt |
| 2026-06-12 | Kalibrierungs-Verengungen `hostpaths`: UNC-Servername beginnt alphanumerisch (escapte Regex-Beispiele matchen nicht mehr); Default-Präfixliste ohne tmp (Lastenheft 0.7.2) |
| 2026-06-11 | Modul `codepaths` normiert (§[`DC-FA-CODE-001.a`](specification.md#dc-fa-code-001a--pfade-in-inline-code): rohe Prosa-Zeilen, Marker-Semantik, Normalisierung, konservative Erkennung, Anker-Prüfung); Schema um `codepaths.roots`, Grund-Code `codepath-missing`, `repo-escape`/`anchor-missing` auch für codepaths; Modul-Aufzählungen ergänzt |
| 2026-06-11 | Review R1: §[`DC-QA-01.a`](specification.md#dc-qa-01a--benchmark)-Messprotokoll um die 2-vCPU-Begrenzung aus dem Lastenheft präzisiert (`--cpus 2`); N ungerade (Median = mittleres Element) |
| 2026-06-11 | Spez-Schuld eingelöst: §[`DC-QA-01.a`](specification.md#dc-qa-01a--benchmark) Benchmark-Definition (Fixture, Messprotokoll, Pass-Kriterium) |
| 2026-06-11 | Review R1: Fragment-Teil vor Prüfung/Dedupe entfernt (Befund nennt Original-Linkziel); Schema-Vergleich case-insensitiv; Timeout gilt pro Request (Fallback: bis zu zwei Requests); explizit gesetzte 0 in `external.timeout-seconds`/`parallel` ist Konfigurationsfehler |
| 2026-06-11 | Modul `external` normiert umgesetzt; §[`DC-FA-EXT-001.a`](specification.md#dc-fa-ext-001a--externe-erreichbarkeit) präzisiert: Transportfehler (DNS/Verbindung) → `external-status` (Status 0); Dedupe-Semantik expliziert (eine Prüfung pro URL, Befund an jedem Vorkommen) |
| 2026-06-11 | Review R1: Status-Extraktion liest nur Prosa-Zeilen (Fence-Inhalt ist kein Statuswert) und nur Markdown-Ziele (andere gelten als aktiv); Regel- und Status-Prüfung als unabhängig expliziert (ein Link kann zwei Befunde erzeugen) |
| 2026-06-11 | Modul `matrix` normiert umgesetzt; §[`DC-FA-ID-001.a`](specification.md#dc-fa-id-001a--kennungs-prüfung) fortgeschrieben (Befund der Dogfooding-Selbstkonfiguration): ATX-Heading-Zeilen und Vorkommen im deklarierten Muster-Target (Definitions-Ort) sind linkpflichtfrei |
| 2026-06-11 | Review R1: Inline-Code-Stripping positionserhaltend (Leerzeichen statt Entfernen — keine Schein-Vorkommen); Repo-Escape-Verbot für `scan.roots` und `ids.patterns[].target`; Leerstring-matchende ids-Regexe als Konfigurationsfehler; zeilenbasierte Link-Extraktion als normative Grenze dokumentiert |
| 2026-06-11 | Modul `ids` normiert umgesetzt; §[`DC-FA-ID-001.a`](specification.md#dc-fa-id-001a--kennungs-prüfung) präzisiert: Ziel-Klammern von Links und Bildreferenzen (Alt-Text, Ziel) sind kein Fließtext (linkpflichtfrei); Überlappungs-Semantik der Muster-Präzedenz expliziert; Target-Existenz-Constraint im Algorithmus-Text verankert |
| 2026-06-10 | Modul `anchors` normiert umgesetzt; `scan.roots`-Wert `"."` = gesamte Repo-Wurzel; Slug-Schritt 1 präzisiert: Emphasis-Sterne entfallen, literale Unterstriche bleiben (GitHub-Verhalten) |
| 2026-06-10 | Review R2 (Black-Box): hängendes wertnehmendes Flag = Nutzungsfehler; `d-check: error:`-Präfix für Flag-Fehler; `-h` → Usage auf stderr, Exit 0 |
| 2026-06-10 | Review-Runde Implementierung (Black-Box): Optionen vor/nach Pfad-Argument; gänzlich leere Wurzel → Exit 2 mit Mount-Hinweis vs. „ohne Markdown" → Exit 0; leere `.d-check.yml` = Defaults; explizit leere Listen; absolute Ziele; Verzeichnis-Symlinks beim Scan |
| 2026-06-10 | Referenzrichtungs-Korrektur: ADR-Abwärtsverweise entfernt — Spec-Straten verweisen nie abwärts; Traceability über die `Schärft:`-Felder der ADRs (Kurs-Baseline-Korrektur, [`MR-006`](../harness/conventions.md#mr-006--referenzrichtung-spec-straten-verweisen-nie-abwärts-auf-adrs)) |
| 2026-06-10 | Review R2: Status-Extraktions-Reihenfolge fixiert (`**Status:**` vor `Status`-Heading), `exclude-sections`-Matching definiert (getrimmt, case-sensitiv), Exit-2-Hinweis an Config-Constraint-Tabelle |
| 2026-06-10 | Review R1: `scan.roots`-Constraint präzisiert (nur deklarierte Wurzeln pflichtig), Symlink-Prüf-Scope präzisiert, unspezifizierter Grund-Code `nested-link` entfernt |
| 2026-06-10 | Initiale Fassung |
