# d-check

> 🇩🇪 **Deutsch** · 🇬🇧 [English](README.md)

Konsistenz-Checker: prüft die Dokumentation eines Repos gegen dessen
tatsächlichen Zustand — Markdown-Referenzen (Links, Bilder, Anker, Kennungen)
plus Deklarationen (Build-Targets, Versions-Pins, Commit-Trace, Planning,
Workflow-Referenzen).
Deterministisch, seiteneffektfrei, als Container-Image.

## Was ist d-check?

**d-check** prüft Markdown-Dokumentation als prüfbares **Invarianten-Netz**: jede
maschinell entscheidbare Doku-Invariante ist ein einzeln aktivierbares Regelmodul
mit eigener Anforderung im [Lastenheft](spec/lastenheft.md) — vom **Referenz-Netz**
(Links, Anker, ID-Linkpflicht, Referenzmatrix) über Markdown-Hygiene (Span-Artefakte,
Host-Pfad-Leaks), Content-Drift und Immutabilität (Content-/Core-Pins, git-Diff) bis
zu Versions-Pin-, Commit-Traceability-, Planning-Lifecycle- und
Getrackt-Status-Konsistenz, bis hin zu Struktur-Invarianten **innerhalb** eines
Dokuments:

- `links` — lokale Link- und Bildreferenzen: Ziel existiert, kein
  Repo-Escape — auch bei Zieladresse hinter einem einzigen Zeilenumbruch
  nach `](` und bei Link-Referenz-Definitionen (`[label]: ziel`,
  unabhängig von ihrer Verwendung); opt-in `resolve-from`: Dateien in
  **wandernden** Lifecycle-Verzeichnissen lösen jedes relative Ziel von
  jedem Ort ihrer Gruppe auf — gemeldet **vor** dem `git mv`
  ([`DC-FA-LINK-001`](spec/lastenheft.md#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links))
- `anchors` — Heading-Anker (GitHub-Slug-Verfahren) und Inline-HTML-Anker
  (`<a name>`, `id=`)
  ([`DC-FA-ANCH-001`](spec/lastenheft.md#dc-fa-anch-001--heading-anker-validierung-modul-anchors))
- `ids` — Linkpflicht für Kennungen (z. B. `ADR-NNNN`) nach
  deklarierten Mustern ([`DC-FA-ID-001`](spec/lastenheft.md#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids))
- `matrix` — Referenzrichtungs-Regeln zwischen Dokumentklassen
  ([`DC-FA-MTX-001`](spec/lastenheft.md#dc-fa-mtx-001--referenzmatrix-zwischen-dokumentklassen-modul-matrix)),
  **innerhalb** einer geordneten Klasse (`order`/`direction` ⇒ `matrix-downward`,
  [`DC-FA-MTX-002`](spec/lastenheft.md#dc-fa-mtx-002--verweisrichtung-innerhalb-einer-geordneten-dokumentklasse-modul-matrix))
  und auch als **bare ID-Token** im Körper (`token` ⇒ `matrix-forbidden`,
  [`DC-FA-MTX-003`](spec/lastenheft.md#dc-fa-mtx-003--token-basierte-referenz-richtung-mit-provenance-marker-modul-matrix))
  plus Status-Bedingungen; Ausnahmen sind strukturell (`exclude-sections`,
  `allow-supersede-lineage`) oder per Provenance-Marker
  `<!-- d-check:status-provenance -->` deklariert
- `external` — Erreichbarkeit externer URLs, strikt opt-in
  ([`DC-FA-EXT-001`](spec/lastenheft.md#dc-fa-ext-001--externe-links-modul-external-opt-in))
- `sources` — Content-Pin externer Quellen gegen Upstream-Drift, opt-in und —
  neben `external` — die **zweite** Netz-Tür: eine per Marker
  `<!-- source-pin: … -->` am `http(s)`-Link oder per Config-Block `sources:` auf
  einen `sha256` gepinnte Quelle wird geholt, gehasht und verglichen
  (`source-drift` mit vollem Ist-Hash, `source-unreachable` bei Netzfehler);
  Einzeldatei oder Archiv (`unpack: zip`)
  ([`DC-FA-SRC-001`](spec/lastenheft.md#dc-fa-src-001--upstream-content-drift-externer-quellen-modul-sources-opt-in-netz))
- `codepaths` — explizite Pfade in Inline-Code, opt-in; das opt-in `check-lines`
  verifiziert `datei:<von>-<bis>`-Zeilen-Referenzen (`citation-out-of-range`,
  `citation-inverted-range`)
  ([`DC-FA-CODE-001`](spec/lastenheft.md#dc-fa-code-001--explizite-pfade-in-inline-code-modul-codepaths-opt-in))
- `spans` — Markdown-Span-Artefakte (ungeschlossene Code-Spans,
  verschachtelte Links), opt-in
  ([`DC-FA-SPAN-001`](spec/lastenheft.md#dc-fa-span-001--markdown-span-artefakte-modul-spans-opt-in))
- `hostpaths` — host-lokale absolute und Home-relative Pfade
  (Maschinen-Layout-Leaks; `~/.config` u. ä. bleiben still; optional `$HOME/…`
  über `hostpaths.variables`),
  opt-in
  ([`DC-FA-HOST-001`](spec/lastenheft.md#dc-fa-host-001--host-lokale-absolute-pfade-modul-hostpaths-opt-in))
- `diagrams` — Kennungs-Existenz in Diagramm-Fences (z. B. `mermaid`): jede
  im Diagramm gefundene Kennung muss in ihrer `defined-in`-Quelle definiert
  sein, opt-in; **beide Ventile** wie `ids`/`codepaths` — `exempt-paths`
  (datei-weit) und der Zeilen-Marker, hier als **Token** statt HTML-Kommentar
  und auf der **Öffnungszeile** des Fence für den ganzen Block
  ([`DC-FA-DIAG-001`](spec/lastenheft.md#dc-fa-diag-001--kennungs-konsistenz-in-diagramm-fences-modul-diagrams-opt-in))
- `versions` — Versions-Pin-Konsistenz: gepinnte `ghcr`-Image-Verweise müssen
  die aktuelle Version (aus `version.md#aktuell`) tragen, liest auch
  Fenced-Code, opt-in; der **Anker** von `current-from` folgt dabei derselben
  Antwort wie in `anchors`, nicht der Fence-Ausnahme. `versions.patterns` trägt
  **mehrere** Muster-Quellen-Paare (eigenes Release **und** ein fremder
  gepinnter Stand) — die Kurzform ist die einelementige Liste, Ausnahmen gelten
  paar-lokal
  ([`DC-FA-VER-001`](spec/lastenheft.md#dc-fa-ver-001--versions-pin-konsistenz-modul-versions-opt-in))
- `pins` — Content-Pin gegen inhaltlichen Drift: ein Link mit
  `<!-- dpin: … -->` wird gegen den Hash seines Ziel-Spans geprüft (Befund
  `link-stale` bei Drift), opt-in pro Link; **welcher Anker den Span adressiert,
  entscheidet dieselbe Antwort wie in `anchors`** (Duplikat-Slug,
  Prozent-Dekodierung, case-sensitiv, nur außerhalb von Code)
  ([`DC-FA-PIN-001`](spec/lastenheft.md#dc-fa-pin-001--content-pin-gegen-inhaltlichen-drift-modul-pins-opt-in))
- `immutable` — Immutabilitäts-Pin gegen Core-Drift: eine Datei mit
  `<!-- immutable: … -->` wird gegen den Hash ihres normalisierten **Core**
  (ohne Marker-Zeile + `exclude-sections`) geprüft (Befund `core-drift` bei
  Drift), opt-in pro Datei; hermetisch (kein git, read-only-Arbeitsbaum)
  ([`DC-FA-IMM-001`](spec/lastenheft.md#dc-fa-imm-001--immutabilitäts-pin-gegen-core-drift-modul-immutable-opt-in))
- `vcs` — git-Diff-Immutabilität des Core über eine Commit-Range: mechanisiert die
  ADR-Immutabilität als verteilbares Modul (`core-drift-vcs`), reine-Go-git im
  read-only `.git` (**kein** git-Binary, **kein** Netz); mit
  `ignore-link-targets` ist der reine Pfad-Nachzug einer umgezogenen Datei
  keine Drift, mit `follow-renames` auch der Nachzug auf den neuen Namen einer
  in der Range umbenannten Datei, opt-in
  ([`DC-FA-VCS-001`](spec/lastenheft.md#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in))
- `commits` — Traceability-Kennung in Commit-Messages über eine Range (`--range`)
  bzw. der Pending-Message (`--commit-msg`): jede Commit-Message trägt eine
  `DC-`/`ADR-`/`MR-`/`slice-`-ID (`commit-untraceable`), teilt den VCS-Port mit `vcs`,
  opt-in
  ([`DC-FA-COMMITS-001`](spec/lastenheft.md#dc-fa-commits-001--traceability-kennung-in-commit-messages-über-eine-commit-range-modul-commits-opt-in))
- `planning` — Lifecycle-Konsistenz, alle drei Seiten. **Eintritt:** der Ruhe-Marker
  steht im `## Aktuelle Welle`-Block genau dann, wenn kein `slice-*` im
  Verzeichnis liegt (`planning-drift`). **Austritt** (zusätzlich opt-in über
  `closure.dir`): die **Struktur** der Closure-Notizen abgeschlossener Pakete —
  Abschnitt vorhanden, genug Satzende-Zeichen außerhalb von Code-Blöcken, keine
  deklarierte Floskel (`closure-note-missing`/`-thin`/`-boilerplate`); mit
  `closure.recursive` und `closure.skip-pattern` auch in Unterverzeichnissen,
  ohne archivierte Stubs. Prüft Struktur, nicht Bedeutung. Hermetisch (kein git), fail-closed bei
  fehlender/mehrdeutiger Überschrift, fehlendem Closure-Verzeichnis und bei null
  Kandidaten. **Wellen-Register** (zusätzlich opt-in über `waves.dir`): die
  Wellen-Abschnitte der Roadmap gegen die Wellen-Dateien — aktive Welle ⟺
  flaches Wellendokument (`waves.mode: one`, Default) **oder**
  Kennungs-Bijektion Aktiv-Block ⟺ Dateien, Ruhe-Marker außen vor
  (`waves.mode: many`); Vorschau ohne Datei, Abschluss-Register ⟺
  Ergebnisnotizen beidseitig (`wave-drift`, `wave-preview-exists`,
  `wave-results-missing`, `wave-unregistered`), opt-in. **Register-Deckung**
  (zusätzlich opt-in über `observations.register` **oder** `observations.dir`,
  sich gegenseitig ausschließend): eine zitierte Beobachtungs-Kennung ohne Nachweis
  (`observation-unregistered`) — im Tabellen-Modus eine Zeile im Register, im
  Verzeichnis-Modus ein Ordner `<pfad>/observation.md`; gezählt werden Prosa
  und Linktext, ein reines Inline-Code-Beispiel nicht
  ([`DC-FA-PLAN-001`](spec/lastenheft.md#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in))
- `tracked` — Getrackt-Status auflösbarer, **existierender** Link-/Bild-Ziele
  gegen den git-**Index** (`target-untracked`: ein untracktes/gitignoriertes
  Ziel fehlt auf jedem frischen Klon); Index-Wahrheit (gestagt = getrackt,
  keine `.gitignore`-Interpretation), liest `.git` read-only ohne Range, opt-in
  ([`DC-FA-TRK-001`](spec/lastenheft.md#dc-fa-trk-001--getrackt-status-auflösbarer-referenz-ziele-modul-tracked-opt-in))
- `targets` — Deklarations-Konsistenz zwischen Doku und Build-Targets: ein in
  einer Doku-**Tabellenzeile** als `make X` behauptetes Target ohne
  Makefile-Regel (`gate-phantom`), oder eine Makefile-Regel ohne Eintrag in der
  Autoritäts-Doku (`gate-undocumented`); **hermetisch** (kein git, kein
  Makefile-Ausführen), fail-closed, opt-in; Makefile-Quellen auch als Glob
  (etwa Fragmente unter einem `mk`-Verzeichnis), Autoritäts-Doku auch als
  Liste mehrerer Dateien, opt-in mit Disjunktheits-Prüfung (`gate-declared-twice`)
  ([`DC-FA-TGT-001`](spec/lastenheft.md#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in))
- `citations` — Verbatim-Zitat-Verifikation: die Direktive
  `<!-- d-check:cite <pfad>:<von>-<bis> -->` markiert das folgende Zitat (ein
  `>`-Blockquote oder inline `„…"`/`"…"`; Leerzeilen dazwischen sind unschädlich,
  ein Code-Block dazwischen trennt); der whitespace-normalisierte Zitattext muss
  ein zusammenhängender Teilstring der Quell-Spanne sein (`citation-mismatch`); die
  Direktive zählt nur **außerhalb** von Code-Blöcken **und außerhalb von
  Inline-Code** — in Backticks ist sie eine Erwähnung, keine Direktive —, während
  die zitierte Quell-Spanne **roh** gelesen wird, opt-in
  ([`DC-FA-CITE-001`](spec/lastenheft.md#dc-fa-cite-001--verbatim-zitat-verifikation-modul-citations-opt-in))
- `structure` — Struktur-Invarianten **innerhalb** eines Dokuments: je Regel eine
  Dokumentklasse über **eigene** Globs, ein Abschnitt (Klartext oder RE2) und bis
  zu **zwölf** Bedingungen mit je eigenem Grund-Code — nicht leer (`section-empty`),
  Mindest-Sätze (`section-thin`), ein Zeilenbudget des **bereinigten** Textes
  (`max-lines` ⇒ `section-lines-exceeded`, dieselbe Grundmenge wie `section-thin`
  — Fenced-Code zählt nicht mit), Task-Obergrenze (`section-oversized`),
  **offene** Task-Items auf den **rohen** Zeilen (`max-open-tasks` ⇒
  `section-tasks-open`, ein Befund je Haken auf **seiner** Zeile — anders als
  `max-tasks` immun gegen die absatzweise Inline-Code-Paarung, dabei ebenso
  fence-treu), eine **bedingte Pflicht-Marke** dazu (`open-tasks-require-marker`,
  nur wirksam mit Überschuss-Fund von `max-open-tasks`): eine vorhandene Marke
  tilgt alle `section-tasks-open`-Einzelbefunde des Abschnitts, eine fehlende
  ersetzt sie durch **einen** `section-open-tasks-marker-missing` —
  `open-tasks-require-marker-section` verlegt die Suche wahlweise in einen
  **anderen**, benannten Abschnitt derselben Datei,
  verbotenes bzw. gefordertes Muster (`section-forbidden`,
  `section-pattern-missing`), geforderte Marken (`section-marker-missing`),
  Chronologie-Monotonie der Schlüsselspalte (`section-unordered`,
  `section-cell-untyped`), die Form **jeder** Überschrift des Abschnitts
  (`headings-match`/`headings-level` ⇒ `section-heading-mismatch`, gemeldet je
  Überschrift auf ihrer Zeile) und die **Zellenlänge** einer über ihren
  Kopfzeilen-**Namen** benannten Tabellenspalte (`table.column` ⇒
  `section-cell-oversized`/`section-cell-undersized` auf **ihrer** Zeile,
  `section-column-missing` für die nicht adressierbare Spalte);
  fehlt der Abschnitt oder trifft die Regel keine Datei ⇒ `section-missing`,
  mehrfach vorhanden bei `sections: one` ⇒ `section-ambiguous`. Jede Regel darf
  **ihre Grundmenge erklären** — `tasks-ignore-pattern` nimmt Task-Items aus der
  `max-tasks`-Zählung (geprüft wird der **Item-Text hinter der Checkbox**, damit
  `^` „das Item beginnt so" heißt), `exempt-section-pattern` nimmt **Abschnitte**
  aus der Regel (geprüft wird **dieselbe** rohe Überschriften-Zeile wie bei
  `section-pattern`, samt `#`-Folge). Beide **verkleinern** nur, tragen keinen
  eigenen Grund-Code, und ohne sie ist der Befundsatz byte-identisch; leert die
  Abschnitts-Ausnahme die Menge ⇒ `section-missing` statt stillem Grün —
  **es sei denn, die Regel sagt, wie viele sie ausnimmt:** `exempt-expect-count`
  (int ≥ 0, nur mit dem Muster) macht die erklärte Leermenge stumm, solange die
  Zahl stimmt, und meldet sonst `section-exempt-mismatch` — in **beide**
  Richtungen und **unabhängig** von einer Restmenge. Der Konfigurationsdefekt
  (der Selektor trifft nichts) bleibt `section-missing`, auch mit gesetzter
  Zahl. Die Zahl gilt **je Datei**, ihr Befund **bricht die Datei ab**, und sie
  altert wie jeder Autoren-Text. Und
  `hint` lässt eine Regel ihre **Erläuterung selbst verfassen** — was der Leser
  tun soll, weiß nur sie; der Grund-Code sagt die **Art** des Defekts.
  **Hermetisch**,
  opt-in; die Closure-Note-Struktur des Moduls `planning` ist ein **Preset**
  derselben Semantik
  ([`DC-FA-STRUCT-001`](spec/lastenheft.md#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in))
- `file` — Zeilen-/Byte-Obergrenzen einer **ganzen** Datei, unabhängig von
  Dateiart und `scan.roots`/`scan.ignore`: `max-lines` (roh, wie `wc -l`) ⇒
  `file-lines-exceeded`, `max-bytes` (roh, Fenced-/Inline-Code zählt mit) ⇒
  `file-bytes-exceeded`, mindestens eine Pflicht. Eigenes Modul statt einer
  Erweiterung von `structure`, weil jenes den **bereinigten** Abschnittstext
  einer Markdown-Datei zählt und `file` die **rohe** Datei jeder Art.
  Hermetisch, opt-in
  ([`DC-FA-FILE-001`](spec/lastenheft.md#dc-fa-file-001--zeilen--und-byte-obergrenzen-einer-ganzen-datei-modul-file-opt-in))
- `metrics` — Kennzahl eines Planungsdokuments: die Marke im Block eines Plans
  (Pfade, Basis, Schätzung, Marke, `schluessel: wert`-Zeilen) wird gegen eine
  konfigurierte, ganzzahlige Formel gehalten, die Zeilen-Summe aus git
  (`numstat` ohne Rename-Erkennung, lesend, ohne git-Binary) gegen die Marke,
  und ein Ausnahme-Eintrag braucht einen nicht leeren Grund; die Schätzung
  zählt das Modul aus einer Tabelle des Plans. Eingabefehler und fehlendes
  `.git` sind Exit 2; opt-in
  ([`DC-FA-MET-001`](spec/lastenheft.md#dc-fa-met-001--kennzahl-eines-planungsdokuments-gegen-messung-aus-git-modul-metrics-opt-in))
- `pinsync` — Gleichheit eines Wertes an mehreren Stellen: ein benannter Pin
  trägt mindestens zwei Quellen (Datei und RE2-Ausdruck mit genau einer
  Fanggruppe), zeilenweise gelesen; Befund bei ungleichen Werten, bei keinem
  und bei mehr als einem Treffer. Ein Konfigurationsfehler, eine fehlende
  Quelle und ein Symlink als Quelle sind Exit 2; die Quellen sind benannte
  Dateien außerhalb der Scan-Menge. Hermetisch, opt-in
  ([`DC-FA-PSYNC-001`](spec/lastenheft.md#dc-fa-psync-001--gleichheit-eines-wertes-an-mehreren-stellen-modul-pinsync-opt-in))
- `linelength` — Zeichen je Zeile in den Markdown-Dateien der Scan-Menge
  (`linelength.scope`, `exempt-paths`): eine Zeile mit mehr Unicode-Codepunkten
  als `max-chars` ist ein Befund; Fenced-Code, Zeilen, die mit `|` beginnen
  (nach höchstens drei Leerzeichen),
  und eine Zeile mit einem Wort über der Grenze sind im Default ausgenommen,
  je einzeln schaltbar. Kein Zeilen-Marker; ein fehlendes oder ungültiges
  `max-chars` ist Exit 2. Hermetisch, opt-in
  ([`DC-FA-LLEN-001`](spec/lastenheft.md#dc-fa-llen-001--zeilenlänge-in-markdown-dateien-modul-linelength-opt-in))
- `workflows` — Deklarations-Konsistenz der `uses:`-Referenzen von CI-Workflows
  unterhalb eines **konfigurierten** Verzeichnisses (`workflows.dir` — nicht
  verdrahtet, weil CI-System-spezifisch), opt-in. Eine **fremde** Referenz nennt
  einen vollen 40-stelligen Commit-SHA (`uses-pin-missing`) mit Tag-Kommentar
  dahinter (`uses-pin-untagged`) — ein Tag lässt sich umhängen, ein SHA nicht;
  geprüft wird die **Form**, nicht die Gültigkeit (das wäre Netz). Trägt
  derselbe SHA innerhalb der Scan-Menge — dateiübergreifend — mehr als einen
  Tag-Kommentar, meldet jede beteiligte Zeile (`uses-pin-tag-conflict`);
  Wiederholung bleibt befundfrei, welcher Kommentar stimmt bleibt Netz. Eine
  **lokale** Referenz (`./…`) braucht keinen Pin, dafür zwei andere Zusagen: das
  Ziel existiert (`uses-local-missing`), und der aufrufende **Job** führt die
  Rechte, die es verlangt (`uses-local-perms-undeclared`,
  `uses-local-perms-narrow`) — ein Job ohne eigenes `permissions:` erbt zwar den
  Workflow-Kopf, kann aber nichts weitergeben, was er nicht deklariert.
  Unlesbares YAML meldet (`workflow-unparsable`), statt übersprungen zu werden.
  **Hermetisch** (kein git, kein Netz, kein Ausführen); die Referenzen kommen aus
  dem **YAML-Baum**, nicht aus einer Textsuche
  ([`DC-FA-WF-001`](spec/lastenheft.md#dc-fa-wf-001--deklarations-konsistenz-von-workflow-referenzen-modul-workflows-opt-in))
- `reviews` — Review-Report-Deckung: jeder `done/`-Slice-Plan mit einer
  Review-Zusage braucht mindestens einen Report unter einem
  **konfigurierten** Verzeichnis (`reviews.reviews-dir`) — sonst
  `review-missing`. Als Zusage zählt ein Checkbox-Punkt, auf den
  `reviews.promise-pattern` passt; der Default erkennt „unabhängiger Review"
  und die Vorlagen-Form „Review durchgeführt". Zugeordnet wird über die
  `slice-<NNN>`-Kennung im Report-Namen oder, mit `match: name`, über den
  Basisnamen des Slice (für Slug-Kennungen; ein Report deckt nur den längsten
  passenden Namen). Mit `recursive` und
  `skip-pattern` liest das Modul Unterverzeichnisse ohne archivierte Stubs;
  `skip-allows-empty` erklärt ein voll archiviertes `done/` zum Ruhezustand.
  Geprüft wird die **Deckung**, nicht die Qualität des Reports.
  **Hermetisch** (kein git, kein Netz), opt-in
  ([`DC-FA-RVW-001`](spec/lastenheft.md#dc-fa-rvw-001--review-report-deckung-modul-reviews-opt-in))
- `mentions` — Erwähnungs-Deckung einer Artefakt-Menge: jedes Mitglied einer
  über Pfad-Globs konfigurierten **Soll-Menge** (`mentions.artifacts`) muss in
  mindestens einem Dokument der ebenso konfigurierten **Ist-Menge**
  (`mentions.documents`) vorkommen — sonst `artifact-unmentioned`. **Andere
  Achse als die Referenzmatrix:** jene misst *verfolgt* über Kennungen, diese
  misst *erwähnt* über Pfade und ist damit schema-frei — für Artefakte, die
  keiner Kennungs-Konvention folgen. Gesucht wird eine **eigenständige**
  Nennung, keine Teilzeichenkette; die Soll-Artefakte werden **nie geöffnet**.
  **Fail-closed** bei fehlender oder leerer Menge (Exit 2, nicht „0 Befunde").
  **Hermetisch** (kein git, kein Netz), opt-in
  ([`DC-FA-MENT-001`](spec/lastenheft.md#dc-fa-ment-001--erwähnungs-deckung-einer-artefakt-menge-modul-mentions-opt-in))

Jeder Befund nennt Datei, Zeile, Ziel und Grund; Exit-Codes:
`0` sauber, `1` Befunde, `2` Umgebungs- oder Konfigurationsfehler.

## Warum d-check?

Zwölf funktional überlappende Tool-Kopien aus drei Familien
(`verify-doc-refs.sh` — Shell, `check_refs.py` — Python,
`docs-check.js` — JavaScript) sind in den Schwester-Repositories des
Entwicklungs-Workspace gewachsen — jede mit eigenem Funktionsstand,
eigener Drift, eigener Pflege. d-check ersetzt sie durch **ein** Tool:

- **Konfiguration statt Fork:** repo-spezifisches Verhalten lebt
  deklarativ in `.d-check.yml`
  ([`DC-FA-CONF-001`](spec/lastenheft.md#dc-fa-conf-001--konfigurationsdatei)),
  nicht in kopierten Skripten.
- **Ersetzbarkeit ist messbar:** Jedes Alt-Tool muss durch d-check
  mit passender Konfiguration ablösbar sein — mindestens dieselben
  echten Befunde, keine False-Positives, die eine grüne CI brechen
  ([`DC-QA-04`](spec/lastenheft.md#dc-qa-04--migrationsabdeckung-der-alt-tools)).
- **Ein Distributionsweg:** Container-Image mit Digest-Pin statt
  n gepflegter Kopien
  ([`DC-FA-DIST-001`](spec/lastenheft.md#dc-fa-dist-001--docker-image)).

## Kerngedanke

**Dokumentation ist ein Referenz-Graph mit prüfbaren Invarianten.**
Ob ein Link sein Ziel erreicht, ein Anker existiert, eine Kennung auf
ihre Definition verlinkt oder eine Dokumentklasse abwärts zeigt, ist
maschinell entscheidbar — d-check macht diese Invarianten zum Gate
statt zur Review-Meinung.

Dabei gilt: **berichten, nie reparieren.** d-check ist ein reines
Lese-Tool ([`DC-QA-03`](spec/lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit));
deterministische Befunde werden behoben, nicht unterdrückt. Einen
Opt-out-Marker gibt es nur dort, wo ein nicht existierendes Ziel oder
eine illustrative Kennung dokumentierte Absicht sein kann
(`d-check:ignore`, zeilenweise) — er stellt vier Module still: `codepaths`,
`ids`, `versions` und `diagrams`. Das ist eine **benannte Liste**, kein
ableitbares Kriterium: `matrix`, `structure` und `citations` melden ebenfalls
auf Zeilen und kennen den Marker nicht. Bei `codepaths` und `ids` zählt er nur **außerhalb von Inline-Code** — in Backticks ist er eine Erwähnung, und er muss in einem HTML-Kommentar stehen; bei `versions` und `diagrams` bleibt er ein roh gelesenes **Token** — bei `diagrams` strukturell, bei `versions` als benannte Grenze (es liest auch Prosa-Zeilen)
([`DC-FA-CODE-001`](spec/lastenheft.md#dc-fa-code-001--explizite-pfade-in-inline-code-modul-codepaths-opt-in),
[`DC-FA-ID-001`](spec/lastenheft.md#dc-fa-id-001--linkpflicht-für-kennungen-modul-ids),
[`DC-FA-VER-001`](spec/lastenheft.md#dc-fa-ver-001--versions-pin-konsistenz-modul-versions-opt-in),
[`DC-FA-DIAG-001`](spec/lastenheft.md#dc-fa-diag-001--kennungs-konsistenz-in-diagramm-fences-modul-diagrams-opt-in));
alle übrigen kennen ihn nicht.

## Was macht es vertrauenswürdig?

**Ein Prüf-Tool, dessen eigene Aussagen wackeln, ist wertlos** —
Determinismus und Seiteneffektfreiheit sind deshalb Kernverträge des
Lastenhefts, und beide werden gemessen, nicht behauptet:

- **Determinismus:** identische Eingabe ⇒ byte-identische Ausgabe,
  stabil sortiert; getestet über zehn wiederholte Läufe mit
  Hash-Vergleich
  ([`DC-QA-02`](spec/lastenheft.md#dc-qa-02--determinismus)).
- **Seiteneffektfrei und netzlos:** schreibt nie in das geprüfte
  Repository, öffnet außer in den opt-in-Modulen `external` und `sources`
  keine Netzwerkverbindungen — gemessen im Gate-Lauf mit read-only-Mount
  und `--network none`
  ([`DC-QA-03`](spec/lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit)).
- **Keine stillen Defaults:** Jede ungültige `.d-check.yml` bricht
  mit Exit 2 ab; geprüft wird nie mit geratener Konfiguration
  ([`DC-FA-CONF-001`](spec/lastenheft.md#dc-fa-conf-001--konfigurationsdatei)).
- **Dogfooding:** d-check validiert die eigene Doku bei jedem
  Gate-Lauf — mit der [Selbstkonfiguration](.d-check.yml) im
  Vollausbau (**dreizehn** Module inkl. Referenzmatrix, Span-Artefakten,
  Host-Pfad-Hygiene, Versions-Pin-Konsistenz, Struktur-Invarianten,
  Diagramm-Kennungen, wortgleichen Zitaten und Wertgleichheit mehrfach geführter Pins).
- **Container nativ-identisch:** Befund-Ausgabe und Exit-Code des
  Images sind byte-identisch zur nativen Ausführung, je Plattform
  (`linux/amd64`, `linux/arm64`) automatisiert getestet
  ([`DC-FA-DIST-001`](spec/lastenheft.md#dc-fa-dist-001--docker-image));
  CI-Konsum per Digest-Pin.

## Nutzung

Verteilung als Multi-Plattform-Container-Image (`linux/amd64`, `linux/arm64`)
über GHCR
([`DC-FA-DIST-001`](spec/lastenheft.md#dc-fa-dist-001--docker-image)),
zusätzlich nach Docker Hub gespiegelt als
`pt9912/d-check` — dasselbe Bild, kein zweiter Bau, gleicher **Index**-Digest
(ein Digest-Pin gilt für beide Registries)
([`DC-FA-DIST-002`](spec/lastenheft.md#dc-fa-dist-002--docker-hub-spiegel)):

```bash
docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:v0.94.0
```

CI-Pipelines pinnen auf den Digest aus den Release-Notes statt auf
bewegliche Tags. Der aufgabenorientierte Einstieg — von der ersten Prüfung bis
zu jedem einzelnen Modul — ist das
[Benutzerhandbuch](docs/user/benutzerhandbuch.md); die knappe Aufruf-Referenz
mit Optionen und Exit-Codes steht in
[`docs/user/operations.md`](docs/user/operations.md), der Release- und
Digest-Pin-Weg in [`docs/maintainer/releasing.md`](docs/maintainer/releasing.md).
Ohne Netz liefert `d-check --manual <begriff>` die passenden Abschnitte von
Handbuch und Spezifikation aus dem Image selbst.

## Konfiguration (`.d-check.yml`)

Optional in der Repo-Wurzel; ohne Datei laufen die Default-Module
`links` + `anchors` über `docs/`, `spec/` und die Root-`*.md`:

```yaml
scan:
  roots: ["."]                  # gesamte Repo-Wurzel
modules: [links, anchors, ids]  # external + sources bleiben strikt opt-in (Netz)
ids:
  patterns:
    - regex: 'ADR-\d{4}'
      target: docs/adr/         # Kennungen müssen hierhin verlinken
```

Das vollständige Schema mit allen Schlüsseln, Defaults und
Validierungs-Constraints steht in der
[Spezifikation §`.d-check.yml`](spec/specification.md#spec-005--d-checkyml);
ein lebendes Beispiel im Vollausbau (inkl. Referenzmatrix) ist die
[Selbstkonfiguration dieses Repos](.d-check.yml). Jede ungültige
Konfiguration bricht mit Exit 2 ab — geprüft wird nie mit
stillschweigenden Defaults
([`DC-FA-CONF-001`](spec/lastenheft.md#dc-fa-conf-001--konfigurationsdatei)).

## Einstieg

| Dokument | Inhalt |
|---|---|
| [`docs/user/benutzerhandbuch.md`](docs/user/benutzerhandbuch.md) | **Benutzerhandbuch**: aufgabenorientiert, jedes Regelmodul mit Beispiel-Konfiguration |
| [`docs/user/operations.md`](docs/user/operations.md) | Aufruf-Referenz: Optionen, Exit-Codes, Konfiguration |
| [`docs/maintainer/releasing.md`](docs/maintainer/releasing.md) | Release-Prozess, Digest-Pin-Konsum |
| [`spec/lastenheft.md`](spec/lastenheft.md) | Anforderungen (`DC-FA-*`, `DC-QA-*`), Akzeptanzkriterien |
| [`harness/README.md`](harness/README.md) | Harness-Einstieg: Source Precedence, Guides, Sensors |
| [`AGENTS.md`](AGENTS.md) | Briefing für AI-Coding-Agenten, Hard Rules |
| [`docs/plan/planning/in-progress/roadmap.md`](docs/plan/planning/in-progress/roadmap.md) | Wellen und Slices |
| [`CHANGELOG.md`](CHANGELOG.md) | Änderungshistorie |

## Entwicklung

Der Host braucht nur `git`, GNU `make`, `bash` und Docker
(siehe [`AGENTS.md`](AGENTS.md) §3.1).

```bash
make help     # verfügbare Targets
make gates    # alle inneren Gates (mandatory vor Handoff)
```

## Lizenz

Dieses Projekt steht unter der [MIT-Lizenz](LICENSE).
