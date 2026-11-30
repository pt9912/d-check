# Slice slice-303: `AGENTS.md` §3.3 nach `harness/rules/` auslagern

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.
Übernimmt ein anderer Slice den Gegenstand oder entfällt er, geht diese Datei
aus `open/` oder `next/` nach `done/` — §7 nennt in der Zeile `Gegenstand:`
Kennung oder Grund, die Liefer-Punkte der DoD bleiben leer
(§Ein Slice, dessen Gegenstand ein anderer übernimmt).

**Welle:** [`wave-99-v700-adoption-and-version`](../wave-99-v700-adoption-and-version.md).

**Bezug:** [ADR-0096](../../adr/0096-agents-md-regel-auslagerung-harness-rules.md).

**Berührte Spec-Stellen:** —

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

**Ziel:** Der Text von `AGENTS.md` §3.3 liegt unter `harness/rules/`; Überschrift, Anker und Kernregel bleiben in
`AGENTS.md`.

Grundlage: Der Re-Evaluierungs-Trigger von
[ADR-0096](../../adr/0096-agents-md-regel-auslagerung-harness-rules.md) ist fällig (362 Zeilen). Entscheid des
Auftraggebers vom 2026-11-29: §3.3 auslagern, die Schwelle 400 nicht anheben, vor dem Slice zur Umgebungs-Zusage.

**Ausdrücklich NICHT in diesem Slice:**

- Kein anderer Abschnitt wandert — entschieden ist §3.3.
- Die Schwelle in `.d-check.yml` bleibt bei 400.
- Die Regel selbst ändert sich nicht; nur der Ort ihres Textes.
- Keine Datei, die §3.3 zitiert, wird geändert — mit dem Kern aus §3 bleibt jeder Verweis gültig; `done/` und
  `docs/reviews/` bleiben ohnehin.

**Architect-Verdikt** ([Hygiene, Vertrauensgrenzen, §3.3](../../../reviews/2026-11-30-wave-99-hygiene-trust-rules-architect-verdikt.md),
2026-11-30): **Keine neue ADR** — das Auslagern ist die erste der zwei Antworten, die der Trigger selbst nennt. Die
Zeile in §Geschichte von [ADR-0096](../../adr/0096-agents-md-regel-auslagerung-harness-rules.md) steht schon (Commit
`22d6c317`).

## 2. Definition of Done

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Slice — **≤ 3 Liefer-Punkte**; mehr heißt: der Slice ist zu groß und
gehört zurück zur Zerlegung. Gezählt wird nur, was mit dem Umfang wächst — die
Gate-Läufe und die fünf Closure-Pflichten darunter zählen nicht mit.

- [ ] Eine neue Datei unter `harness/rules/` trägt, was aus §3.3 wandert; `AGENTS.md` behält alles aus der Tabelle
      *Was in `AGENTS.md` bleibt* (§3, der Maßstab). Beleg: Jeder Satz des alten Abschnitts steht an einer der zwei
      Stellen; `wc -l AGENTS.md` vorher und nachher in §7.
- [ ] Der Nachzug sitzt: Das Zeilen-Zitat `d-check:cite AGENTS.md:287-287` in `.harness/skills/reviewer.md` ist neu
      geankert, **im selben Commit** wie die Änderung an `AGENTS.md` (sonst ist `make doc-check` rot). Es ist das
      einzige Zeilen-Zitat auf `AGENTS.md`.
- [ ] `make gates` grün.
- [ ] Review durchgeführt, Report unter `docs/reviews/` liegt vor
      (`.harness/skills/reviewer.md`) — Rollenwechsel nach Schritt 8 des
      Minimal Agent Workflow (`AGENTS.md` §6), kein Self-Review (Modul 8).
- [ ] Closure-Notiz mit Steering-Loop-Lerneintrag.
- [ ] Beobachtungs-Register (`../observations/`) fortgeschrieben — neues Verzeichnis `BEO-<KUERZEL>/<slug>/` oder eine weitere Datei in dessen `evidence/`; **kein Zaehler wird gesetzt**, er folgt aus den Dateien. Keine Beobachtung angefallen ist ebenfalls eine Antwort und wird in §7 notiert.
- [ ] Jedes Risiko aus §6 trägt einen Ausgang (eingetreten / entfallen / weiter offen).
- [ ] Die drei Paarungen (Anker · Folge-Slice · Register) sind getragen — im Repo **ohne** Wellen-Betrieb hier geprüft, im Repo **mit** Wellen von der nächsten Welle-Closure (auch für Slices ohne Wellen-Zugehörigkeit).

## 3. Plan (vor Code)

Regeln dieser Sektion: Baseline-Regelwerk `grundlagen-bootstrap.md`
§Was ist eine Sub-Area? — diese Liste liefert die **Pfad-Kandidaten** für §8,
nicht die Antwort: Pfad-Berührung ist nicht hinreichend, und eine
Aussagen-Berührung steht hier gar nicht.

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `harness/rules/git-mv-two-commits.md` | neu | Körper von §3.3 (Dateiname englisch, [`MR-082`](../../../../harness/conventions.md#mr-082)) <!-- d-check:ignore (geplante Datei, noch nicht angelegt) --> |
| `AGENTS.md` | update | Kern und Verweis |
| `.harness/skills/reviewer.md` | update | `d-check:cite`-Spanne auf `AGENTS.md` verschiebt sich (`slice-304` noch einmal) |

**Was in `AGENTS.md` bleibt** (Verdikt; andere Stellen verlassen sich auf diese Sätze in §3.3):

| bleibt | weil es dort gesucht wird |
|---|---|
| Überschrift im Wortlaut | Anker-Link aus [ADR-0028](../../adr/0028-planning-lifecycle-modul.md) |
| zwei Commits, Move-Commit rein; beide Reihenfolgen (Regelfall, auch MR- und Wellen-Move · nach `done/` samt „andere Dateien dürfen mitreisen“) | [ADR-0115](../../adr/0115-vcs-folgt-umbenennung.md), `implement-slice.md`, `close-welle.md`, `AGENTS.md` §5 Regel 7, `harness/README.md`, `docs/plan/planning/README.md` |
| die Ausnahme „vollständig ersetzter Inhalt: ein deklarierter Commit“, als ein Satz | `harness/conventions.md`, Zeile [`MR-059`](../../../../harness/conventions.md#mr-059) |
| `make planning-check` hält die Kopplung Lifecycle ↔ Ruhe-Marker; die Zerlegung sieht kein Gate | `spec/lastenheft.md` (Modul `planning`) und `harness/sensors/planning-check.md` |
| Zeiger auf die neue Datei | [ADR-0096](../../adr/0096-agents-md-regel-auslagerung-harness-rules.md) |

**Wandert:** die Begründung, die Einzelheiten zu MR- und Wellen-Move (Zwischenstand nie Spitze eines Push, die Lücke
des `pre-commit`-Hooks, [`MR-013`](../../../../harness/conventions.md#mr-013)) und die Beispiele und Einzelfälle zur
Ausnahme. In der neuen Datei werden die relativen Links eine Ebene tiefer geschrieben (ein `..` vor
Konventionsspeicher und `conventions/done/`); Kopf wie bei den anderen Dateien unter `harness/rules/`.

**Plan-Änderung (2026-11-30, vor dem Code):** Der Auftraggeber hat zwei kleine Textänderungen in diesen Slice
gelegt, um die Welle abzuschließen: einen Absatz im Benutzerhandbuch (§4.2) zu Repositorys, denen man nicht traut,
und den Begründungssatz in `AGENTS.md` §3.1 (Vorlage 10b) samt einem Abweichungs-Eintrag im Konventionsspeicher statt der großen
Fassung aus `slice-304`. Dateien: `docs/user/benutzerhandbuch.md`, `harness/conventions.md` und der Eintrag.

## 4. Trigger

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Trigger je Lifecycle-Übergang und WIP-Limit.

**Start** (`next` → `in-progress`): `slice-302` liegt in `done/`; `in-progress/` trägt keinen Slice.

**Rückführungen:**

- `in-progress` → `next`: —, der Schnitt ist klein.
- `in-progress` → `open`: Ein Gate oder Werkzeug liest den Text von §3.3 an seinem heutigen Ort. Nach dem Verdikt
  tritt das nicht ein: In `internal/`, `tools/`, `.githooks/` und `.d-check.yml` liest nichts diesen Text (gesucht
  über Textmuster).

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

- Nach dem Auslagern bleibt `AGENTS.md` über dem Beispielwert 320 des Triggers. Schätzung: §3.3 hat 42 Zeilen, der
  Kern braucht rund 18 bis 20, `AGENTS.md` landet bei rund **340**, mit rund 60 Zeilen Reserve unter der Schwelle 400;
  `slice-304` fügt noch Zeilen hinzu. Die Zahl misst der Slice. — **Ausgang:** *eingetreten* oder *entfallen* nach
  Messung; bei *eingetreten* geht die Zahl bei der Closure an den Auftraggeber (Empfehlung des Architect: nichts
  weiter verschieben, `make doc-check` meldet das Überschreiten von 400).
- Beim Verschieben geht ein Satz oder eine Bedingung verloren. — **Ausgang:** *entfallen*, wenn der Review den alten
  Abschnitt Satz für Satz wiederfindet; sonst *eingetreten*.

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

*(Wird bei der Closure gefüllt.)*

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

**Vorgelagert — Sub-Area-Wahl prüfen:** berührt ist nur der Default `*` (`AGENTS.md`, `harness/rules/`,
`.harness/skills/`).

<!-- d-check:cite .harness/baseline/v7.0.0/regelwerk/modul-05-planning-harness.md:422-422 -->

> **Offene Beobachtungen sichten.** Das

**Vorgelagert — offene Beobachtungen sichten:** Register durchgegangen (Stand 2026-11-29). Treffer:
[`BEO-ALL/briefing-datei-ueberschreitet-lade-budget`](../observations/BEO-ALL/briefing-datei-ueberschreitet-lade-budget/observation.md)
(verkörpert, 3×),
[`BEO-ALL/semantic-change-body-only-edges-stale`](../observations/BEO-ALL/semantic-change-body-only-edges-stale/observation.md)
(verkörpert, 22×).

**Vorgelagert — Nachtlauf-Stand lesen** ([`MR-053`](../../../../harness/conventions.md#mr-053)):
`make nightly-state` am 2026-11-29: `upstream-drift` grün (Lauf 2026-11-28T08:36:46Z), `image-scan` grün (Lauf
2026-11-28T11:51:06Z). Beim Beanspruchen neu lesen.

**Modus-Begründungsblock:** alle berührten Sub-Areas GF.
