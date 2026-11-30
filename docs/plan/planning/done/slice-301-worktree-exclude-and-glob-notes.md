# Slice slice-301: Arbeitsbäume ausnehmen, Handbuch-Satz zu den Wellen-Globs, Beispiel-Pfade auf `specification.md`

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.
Übernimmt ein anderer Slice den Gegenstand oder entfällt er, geht diese Datei
aus `open/` oder `next/` nach `done/` — §7 nennt in der Zeile `Gegenstand:`
Kennung oder Grund, die Liefer-Punkte der DoD bleiben leer
(§Ein Slice, dessen Gegenstand ein anderer übernimmt).

**Welle:** [`wave-99-v700-adoption-and-version`](../wave-99-v700-adoption-and-version.md).

**Bezug:** [`DC-FA-PLAN-001`](../../../../spec/lastenheft.md#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in),
[`DC-FA-CLI-005`](../../../../spec/lastenheft.md#dc-fa-cli-005--konfigurations-gerüst-ausgeben),
[`DC-FA-CLI-006`](../../../../spec/lastenheft.md#dc-fa-cli-006--konfigurations-vorschlag-aus-autoritäts-dokumenten),
[`MR-025`](../../../../harness/conventions.md#mr-025), [ADR-0117](../../adr/0117-wellen-namen-ueber-die-konfiguration.md),
[ADR-0029](../../adr/0029-arch-check-via-a-check.md).

**Berührte Spec-Stellen:** `spec/specification.md` §1, Konfigurations-Vorschlag (die zwei Beispiel-Zeilen).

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

**Ziel:** Ein Arbeitsbaum unter `.claude/worktrees/` macht `make gates` nicht rot, das Handbuch sagt, was bei
`wave-<NN>` zu setzen ist, und die Beispiel-Pfade nennen `spec/specification.md`.

Grundlage: [Entscheidungsvorlage](../baseline-v700-neuerungen.md), Zeilen 5b, B1, B2 („ja“, 2026-11-27; B1 und B2 in
der kleinsten Fassung).

**Ausdrücklich NICHT in diesem Slice:**

- Die Default-Globs bleiben, es kommen keine weiteren Präfixe — größere Fassungen von B1.
- `--suggest-config` erkennt den vorhandenen Dateinamen nicht selbst — größere Fassung von B2.
- Code-Kommentare mit dem alten Spezifikations-Namen bleiben — B2 meint die acht Beispiel-Zeilen.
- Kein Absatz zu parallelen Läufen (Zeile 5a: nichts tun).
- `.dockerignore` bleibt: Die Kopie wandert in den Build-Kontext und kostet Cache, färbt aber kein Gate rot. Das ist
  nicht freigegeben und bleibt eine Nennung (Verdikt, akzeptierte Negative).

**Architect-Verdikt** ([Hygiene, Vertrauensgrenzen, §3.3](../../../reviews/2026-11-30-wave-99-hygiene-trust-rules-architect-verdikt.md),
2026-11-30): Die Ausschlüsse sind keine Lockerung nach [`AGENTS.md`](../../../../AGENTS.md) §3.6, also **keine ADR** und
kein Adaptions-Eintrag. Bedingung: Das Muster ist genau `.claude/worktrees/**` (in `.gitignore`:
`.claude/worktrees/`). Ein weiteres Muster braucht ein neues Urteil. Benannt und angenommen: Eine mit `git add -f`
erzwungene Datei unter diesem Pfad prüfen `d-check` und a-check nicht.

## 2. Definition of Done

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Slice — **≤ 3 Liefer-Punkte**; mehr heißt: der Slice ist zu groß und
gehört zurück zur Zerlegung. Gezählt wird nur, was mit dem Umfang wächst — die
Gate-Läufe und die fünf Closure-Pflichten darunter zählen nicht mit.

- [x] **5b:** Vier Zeilen in drei Dateien, Muster genau `.claude/worktrees/**`: `.d-check.yml` (`scan.ignore` und
      `citations.scope.ignore`), `.a-check.yml` (`exclude`) und `.gitignore` nehmen die Arbeitsbäume aus. Die zwei
      Kommentare in `.d-check.yml` ziehen mit (der Kopplungs-Satz am `citations`-Scope spricht von „beiden“
      Ausschlüssen). Beleg: Wegwerf-Klon mit echtem `git worktree` unter `.claude/worktrees/w1` — vorher rot, nachher
      `make gates` Exit 0, und `make semgrep` nennt dieselbe Dateizahl wie ohne Arbeitsbaum (`semgrep` wäre auch bei
      fehlender `.gitignore`-Zeile grün).
- [x] **B1:** Das Handbuch sagt im Abschnitt zum Modul `planning` (Wellen-Register), was bei `wave-<NN>` gilt (rund
      12 Zeilen, kein Verhalten ändert sich), in drei Fällen: ohne Glob sieht die Prüfung die `wave-`-Namen nicht, ohne
      `welle-`-Bestand daneben also 0 Befunde und Exit 0, unter `mode: one` nur mit Ruhe-Marker, und mit genau einem
      offenen `welle-`-Dokument umgekehrt (§3, Plan-Änderungen); nur `planning.waves.glob` oder nur `results-glob` gibt
      Exit 2 (Präfixe passen nicht); **beide** gesetzt prüft `wave-` (`wave-drift`, `wave-results-missing`, Exit 1 bei
      Befund) und den `welle-`-Bestand nicht mehr. Die Kennung braucht Ziffern.
- [x] **B2:** Alle acht Zeilen in vier Dateien nennen `spec/specification.md`, oder keine
      ([`MR-025`](../../../../harness/conventions.md#mr-025)). Beleg: `git grep -c 'spec/spezifikation\.md'` über die
      vier Dateien aus §3 ist leer; `make test` grün.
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

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `.d-check.yml`, `.a-check.yml`, `.gitignore` | update | 5b, vier Zeilen; dazu die zwei Kommentare in `.d-check.yml` |
| `docs/user/benutzerhandbuch.md` | update | B1; B2 (zwei Zeilen) |
| `spec/specification.md` | update | B2 (zwei Zeilen) und Historie-Zeile (ohne den alten Pfad im Wortlaut) |
| `internal/adapter/driving/cli/config_template.go` | update | B2: `--print-config` |
| `internal/hexagon/core/app/suggest.go` | update | B2: `--suggest-config` |

**Plan-Änderung (2026-11-30, Implementer, vor dem Code):** Der erste Fall von B1 gilt nicht ohne Bedingung. Gemessen
mit `d-check:latest` aus `f44fcdf9` an Wegwerf-Verzeichnissen (`--network none`): `waves.dir` gesetzt, ein Dokument
`wave-99-x.md`, eine Register-Zeile `wave-98` ohne Notiz, kein `glob`.

| `mode` | Ruhe-Marker | Ergebnis |
|---|---|---|
| `many` | steht | 0 Befunde, Exit 0 |
| `many` | fehlt, ein Slice liegt | 0 Befunde, Exit 0 |
| `one` (Default) | steht | 0 Befunde, Exit 0 |
| `one` (Default) | fehlt, ein Slice liegt | `wave-drift`, Exit 1 |

Ursache, am Code gelesen: `waveDrift` vergleicht den Aktiv-Status mit der Zahl der erkannten Dokumente, und ohne `glob`
**und ohne offenes `welle-`-Dokument daneben** ist sie null. Die Tabelle gilt nur unter dieser Bedingung. Das Handbuch
nennt sie mit
([`BEO-ALL/grenz-aussage-ohne-ihre-bedingung`](../observations/BEO-ALL/grenz-aussage-ohne-ihre-bedingung/observation.md)).
Fall zwei (Exit 2) und Fall drei (`wave-drift`, `wave-results-missing`, Exit 1) sind so gemessen wie geplant; ein
`wave-cache-warmup.md` ohne Ziffern ergibt mit beiden Globs 0 Befunde. Dateien und Umfang bleiben.

**Plan-Änderung (2026-11-30, Implementer, nach Review F-1 und F-2):** Zwei Bedingungen fehlten im Handbuch-Absatz.
Gemessen mit `d-check:latest` aus `92f2b813` an Wegwerf-Verzeichnissen (`--network none`). „`welle-`-Bestand mit vier
Verstößen“ heißt: Dokument ohne Zeiger, Vorschau-Zeile mit vorhandener Datei, Registerzeile ohne Notiz, Notiz ohne
Zeile.

| Bestand | Glob | `mode` | Ruhe-Marker | Ergebnis |
|---|---|---|---|---|
| `wave-`, ein offenes `welle-`-Dokument | keiner | `one` | steht | `wave-drift`, Exit 1 |
| `wave-`, ein offenes `welle-`-Dokument | keiner | `one` | fehlt | 0 Befunde, Exit 0 |
| `wave-`, zwei offene `welle-`-Dokumente | keiner | `one` | steht / fehlt | Exit 0 / `wave-drift`, Exit 1 |
| `welle-`-Bestand mit vier Verstößen | keiner | `many`, `one` | steht | 4 Befunde, Exit 1 |
| derselbe | beide auf `wave-` | `many`, `one` | steht | 0 Befunde, Exit 0 |
| beide Bestände mit Verstößen | beide auf `wave-` | `many` | steht | 4 Befunde, nur zu `wave-` |
| beide Bestände mit Verstößen | keiner | `many` | steht | 4 Befunde, nur zu `welle-` |

Fundstellen der zwei Aussagen (`git grep` nach „ohne Glob“, „beide Globs“ und `wave-*-results`, ohne `done/`, Reviews,
Code): `docs/user/benutzerhandbuch.md` (Absatz „Namen mit `wave-<NN>`“) und diese Datei (DoD B1, Tabelle oben) werden
geändert. `.d-check.yml` (Kommentar an `waves`) und [ADR-0117](../../adr/0117-wellen-namen-ueber-die-konfiguration.md)
nennen die `welle-`-Lücke schon. Die Zeile B1 der [Entscheidungsvorlage](../baseline-v700-neuerungen.md) nennt ihre
Messbedingung (`mode: many`) und bleibt als Stand der Entscheidung.

## 4. Trigger

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Trigger je Lifecycle-Übergang und WIP-Limit.

**Start** (`next` → `in-progress`): `slice-300` liegt in `done/`. Die ADR-Frage zu den Ausschlüssen
([`AGENTS.md`](../../../../AGENTS.md) §3.6) ist beantwortet: keine ADR (Verdikt, §1).

**Rückführungen:**

- `in-progress` → `next`: Der Wegwerf-Klon braucht Ausschlüsse an weiteren Gates, die mehr als eine Zeile je Gate sind.
- `in-progress` → `open`: Es braucht ein anderes Muster als `.claude/worktrees/**`; das verlangt ein neues Urteil.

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

- Ein noch nicht gemessenes Target liest den Arbeitsbaum als zweite Kopie. Gefahren mit Arbeitsbaum (Verdikt,
  Tabelle): `doc-check`, `a-check`, `semgrep`, `lint`, `test`, `coverage-gate`, `workflow-pins`, `planning-check`,
  `gate-consistency`, `baseline-verify`, `mention-coverage`, `verify-closure-notes`, `completeness-check`,
  `review-coverage` und `gates` als Ganzes. Nicht gefahren: `image-test`, `bench`, `trace-check`, `adr-check`,
  `blackbox-probe`, `selbstpruefung`. Gemessen ist nur ein sauberer Arbeitsbaum auf demselben Commit. —
  **Ausgang:** *weiter offen* → Register, falls es auftritt; sonst *entfallen* mit der Liste der gefahrenen Targets.
  **Befund bei der Closure:** *entfallen.* Es ist nicht aufgetreten. Die
  [Verifikation](../../../reviews/2026-11-30-slice-301-worktree-exclude-verify.md) hat am Stand `5bc56ef2` mit
  Arbeitsbaum gefahren: `gates`, `verify-closure-notes`, `completeness-check`, `review-coverage`, `mention-coverage`,
  je Exit 0. Für die sechs nicht gefahrenen Targets ist nichts belegt.
- Ein Konsument mit dem alten Namen `spec/spezifikation.md` bekommt mit dem neuen Vorschlag keinen Befund (in der
  Vorlage benannt, nicht eigens gemessen). — **Ausgang:** *weiter offen*, Nennung für die Release-Prep.
  **Befund bei der Closure:** *weiter offen.* Die
  [Verifikation](../../../reviews/2026-11-30-slice-301-worktree-exclude-verify.md) hat es jetzt gemessen: Bei
  `spezifikation.md` gibt der Vorschlag aus `f44fcdf9` `matrix-downward` mit Exit 1, der aus `5bc56ef2` 0 Befunde.
  Register:
  [`BEO-ALL/vorgeschlagener-pfad-ohne-treffer-ist-still`](../observations/BEO-ALL/vorgeschlagener-pfad-ohne-treffer-ist-still/observation.md).
  Nennung für die Release-Prep in §7.
- Der Ausschluss senkt ein Gate ohne Träger. — **Ausgang:** *entfallen*, wenn das Muster genau
  `.claude/worktrees/**` ist (Verdikt, §1); sonst *eingetreten*.
  **Befund bei der Closure:** *entfallen.* Das Muster ist an allen vier Stellen das des Verdikts
  ([Verifikation](../../../reviews/2026-11-30-slice-301-worktree-exclude-verify.md), Abschnitt 5b).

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

- **Geliefert:** Ein Arbeitsbaum unter `.claude/worktrees/` macht `make gates` nicht mehr rot (`5c088015`). Das
  Benutzerhandbuch sagt, was bei `wave-<NN>` gilt (`6e1b359f`, `5bc56ef2`). Die Beispiel-Pfade von `--print-config` und
  `--suggest-config`, Spezifikation und Handbuch nennen `spec/specification.md` (`92f2b813`). Belege:
  [Review](../../../reviews/2026-11-30-slice-301-review.md) (eine Runde über `f44fcdf9..92f2b813`, 0 HIGH, 2 MEDIUM,
  0 LOW, 0 INFO) und
  [Verifikation](../../../reviews/2026-11-30-slice-301-worktree-exclude-verify.md) (Stand `5bc56ef2`, `make gates`
  Exit 0, die drei Liefer-Punkte erfüllt).
- **Nach dem Review:** `5bc56ef2`, die Einarbeitung von F-1 und F-2 in den Handbuch-Absatz, **hat kein Review
  gesehen**. Die Verifikation hat seine Aussagen am Image nachgemessen. Das ist kein Review. Der Commit ändert nur
  `docs/user/benutzerhandbuch.md`.
- **Was hat funktioniert:** Jede der vier Ausschluss-Zeilen ist einzeln belegt: Ohne `scan.ignore`,
  `citations.scope.ignore` oder den Eintrag in `.a-check.yml` wird ein Gate rot; ohne die Zeile in `.gitignore` bleibt
  `semgrep` grün, liest aber 150 statt 75 Dateien. Die Plan-Änderungen zu B1 standen vor dem jeweiligen Commit am
  Handbuch im Repo.
- **Was ging anders als geplant:** Der Handbuch-Satz zu B1 brauchte zweimal weitere Bedingungen. Vor dem Code fiel auf,
  dass „ohne Glob 0 Befunde“ unter `mode: one` nur mit Ruhe-Marker gilt (`a2457cf9`). Das Review fand danach, dass ein
  `welle-`-Dokument daneben das Ergebnis umkehrt (F-2) und dass der Absatz nicht sagte, dass beide Globs den
  `welle-`-Bestand nicht mehr prüfen (F-1). Beides ist behoben (`fec2d15a`, `5bc56ef2`).
- **Steering-Loop-Eintrag:** **Geschärfte Regel**, gezählt und nicht verkörpert, deshalb kein Zielort-Feld. Eine
  Grenz-Aussage zu einem Schalter, der zwischen zwei Schreibweisen wählt, wird vor dem Schreiben als Matrix gemessen:
  Bestand (nur neu, nur alt, gemischt) mal Schalter (aus, an) mal Modus. Je Feld steht auch, was ein grüner Lauf dort
  nicht mehr prüft. **Ursache:** Beide Befunde entstanden, **weil** an nur einem Bestand gemessen wurde. Die Tabelle im
  [Verdikt](../../../reviews/2026-11-30-wave-99-hygiene-trust-rules-architect-verdikt.md) lief unter `mode: many` mit
  `wave-`-Namen, und die DoD übernahm sie; die erste Plan-Änderung ergänzte den Modus, nicht den `welle-`-Bestand. Die
  Lücke aus F-1 stand schon in [ADR-0117](../../adr/0117-wellen-namen-ueber-die-konfiguration.md) und als Kommentar in
  `.d-check.yml`.
- **Befunde ohne Umsetzung:**
  - Kein Test hält die Beispiel-Pfade (B2): Mit den vier Dateien auf `f44fcdf9` bleibt `make test` grün. Der Beleg ist
    nur der `git grep`; ein Rückfall auf den alten Namen fiele keinem Sensor auf.
  - Der Handbuch-Absatz nennt den Fall mit **zwei** offenen `welle-`-Dokumenten unter `mode: one` nicht. Er behauptet
    dazu auch nichts Falsches (dort gilt wieder der erste Fall).
  - `.dockerignore` nimmt die Arbeitsbäume nicht aus, und eine per `git add -f` getrackte Datei dort prüfen `d-check`
    und a-check nicht (beides im Verdikt benannt und angenommen).
- **Nicht belegt:** ein Arbeitsbaum auf einem anderen Stand als der Klon, die sechs Targets aus §6 (Risiko 1) mit
  Arbeitsbaum und ein CI-Lauf auf diesen Commits (nicht gepusht).
- **Release:** keiner mit diesem Slice. **Hinweis an die Release-Prep:** `CHANGELOG.md` nennt, dass `--print-config` und
  `--suggest-config` jetzt `spec/specification.md` statt `spec/spezifikation.md` vorschlagen, und dazu die Folge: Wer
  den neuen Vorschlag in ein Repo übernimmt, dessen Datei `spezifikation.md` heißt, bekommt für sie keinen
  `matrix`-Befund mehr und auch keinen Hinweis; er muss den Pfad anpassen. Bis zum nächsten Release nennen Handbuch und
  Spezifikation auf `main` den neuen Pfad, das empfohlene Image gibt noch den alten aus.
- **Beobachtungs-Register (`../observations/`):** neu angelegt
  [`BEO-ALL/vorgeschlagener-pfad-ohne-treffer-ist-still`](../observations/BEO-ALL/vorgeschlagener-pfad-ohne-treffer-ist-still/observation.md)
  (`offen`, 1×; Risiko 2). Je eine `evidence/slice-301.md` in
  [`BEO-ALL/grenz-aussage-ohne-ihre-bedingung`](../observations/BEO-ALL/grenz-aussage-ohne-ihre-bedingung/observation.md)
  (`verkörpert`: erneut nach der Regel; Plan-Änderung vor dem Code und F-2) und
  [`BEO-ALL/grenzen-liste-wird-als-vollstaendig-gelesen`](../observations/BEO-ALL/grenzen-liste-wird-als-vollstaendig-gelesen/observation.md)
  (`verkörpert`: erneut; F-1). Kein neuer Beleg bei
  [`BEO-ALL/praefix-umstellung-schaltet-waechter-der-anderen-schreibweise-ab`](../observations/BEO-ALL/praefix-umstellung-schaltet-waechter-der-anderen-schreibweise-ab/observation.md):
  Der Slice hat keine Umstellung vorgenommen, er beschreibt die aus `slice-298`.
- **Trigger:** Der Diff ändert weder `AGENTS.md` noch eine ADR noch `.github/`; `docs/plan/carveouts/` führt keinen
  offenen Carveout. Das volle Trigger-Audit macht die Closure der Welle.
- **Aufgaben für die Closure von [`wave-99`](../wave-99-v700-adoption-and-version.md):** Closure-Trigger (b) fährt den
  Klon-Lauf mit Arbeitsbaum am Endstand erneut; Trigger (c) nennt die B2-Abweichung der Black-Box-Probe schon. Den
  Hinweis an die Release-Prep in die Ergebnisnotiz übernehmen.
- **Folge-Slices:** keine neuen.
- **Risiken aus §6:** 1 *entfallen*, 2 *weiter offen*, 3 *entfallen* — Begründung je Risiko in §6.
- **Paarungen:** kein Zielort-Feld, kein genannter Folge-Slice; die drei Register-Verzeichnisse mit Beleg aus diesem
  Slice bestehen. Die Welle-Closure prüft sie noch einmal.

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

**Vorgelagert — Sub-Area-Wahl prüfen:** berührt ist nur der Default `*` (Gate-Konfiguration, `docs/user/`, `spec/`,
`internal/`).

<!-- d-check:cite .harness/baseline/v7.0.0/regelwerk/modul-05-planning-harness.md:422-422 -->

> **Offene Beobachtungen sichten.** Das

**Vorgelagert — offene Beobachtungen sichten:** Register durchgegangen (Stand 2026-11-29). Treffer:
[`BEO-ALL/praefix-umstellung-schaltet-waechter-der-anderen-schreibweise-ab`](../observations/BEO-ALL/praefix-umstellung-schaltet-waechter-der-anderen-schreibweise-ab/observation.md)
(offen, 1×; B1 beschreibt die Lage, behebt sie nicht),
[`BEO-ALL/suggest-vorlage-nennt-alten-baseline-stand`](../observations/BEO-ALL/suggest-vorlage-nennt-alten-baseline-stand/observation.md)
(offen, 1×; dieselbe Vorlage, **nicht** Gegenstand),
[`BEO-ALL/semantic-change-body-only-edges-stale`](../observations/BEO-ALL/semantic-change-body-only-edges-stale/observation.md)
(verkörpert, 22×).

**Vorgelagert — Nachtlauf-Stand lesen** ([`MR-053`](../../../../harness/conventions.md#mr-053)):
`make nightly-state` beim Beanspruchen am 2026-11-30: `upstream-drift` grün (Lauf 2026-11-29T08:12:17Z),
`image-scan` grün (Lauf 2026-11-29T11:59:29Z).

**Modus-Begründungsblock:** alle berührten Sub-Areas GF.
