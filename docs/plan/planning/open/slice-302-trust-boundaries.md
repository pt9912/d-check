# Slice slice-302: Vertrauensgrenzen in der Sicht, Prüffrage und Kontext im Reviewer-Skill

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.
Übernimmt ein anderer Slice den Gegenstand oder entfällt er, geht diese Datei
aus `open/` oder `next/` nach `done/` — §7 nennt in der Zeile `Gegenstand:`
Kennung oder Grund, die Liefer-Punkte der DoD bleiben leer
(§Ein Slice, dessen Gegenstand ein anderer übernimmt).

**Welle:** [`wave-99-v700-adoption-and-version`](../wave-99-v700-adoption-and-version.md).

**Bezug:** [ADR-0005](../../adr/0005-modul-layout-hexagon-ordner.md) (die Schichten, deren Schnittstellen die Sicht
mit `ARC-*` führt); Baseline-Regelwerk `modul-04-adrs.md` §Bedrohung, Grenze, Ausgang und
`modul-10-review-harness.md`.

**Berührte Spec-Stellen:** `spec/architecture.md`, neuer Abschnitt §6 mit den `ARC-*` aus §1 und §3.

**Verantwortlich:** —

**Autor:** pt9912. **Datum:** 2026-11-29.

---

## 1. Ziel und Abgrenzung

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Slice — Schnitt nach Lieferwert, nicht nach Schichten; jeder Slice
ist einzeln lieferbar. **§1 nennt Ziel und Abgrenzung** (Out-of-Scope-Disziplin
des Lastenhefts, auf den Slice-Plan angewandt); die vier Klassen des
Ausschlusses stehen in **eben diesem Abschnitt** des Baseline-Regelwerks,
zusammen mit der Begründungs-Pflicht je Punkt.

**Ziel:** Die Sicht nennt, wo Daten oder Steuerung von außen nach innen kommen, und der Reviewer fragt im Plan- und
Design-Review nach dem Ausgang der Bedrohungen dort.

Grundlage: [Entscheidungsvorlage](../baseline-v700-neuerungen.md), Zeilen 4a, 4b, 7a, 7c („ja“, 2026-11-27). 4b
braucht keine Datei; die Regel gilt über den Baseline-Pin und wird mit 7a abgefragt.

**Ausdrücklich NICHT in diesem Slice:**

- Keine Durchsicht aller Bedrohungen je Grenze — größere Fassung von 4a.
- Kein HIGH-Anker „Sicherheits-Anti-Pattern“ — Zeile 7b „nichts tun“ (2026-11-27), zweite Frage „nicht jetzt“
  (2026-11-29).
- Keine Grenzen des Harness selbst (Prompt-Injection, Rechte des Agenten, Container) — der Baseline-Abschnitt deckt
  sie nicht.
- Keine Bedrohungsliste und kein Register dafür — der Kanon schließt es aus.

## 2. Definition of Done

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Slice — **≤ 3 Liefer-Punkte**; mehr heißt: der Slice ist zu groß und
gehört zurück zur Zerlegung. Gezählt wird nur, was mit dem Umfang wächst — die
Gate-Läufe und die fünf Closure-Pflichten darunter zählen nicht mit.

- [ ] **Sicht (zuerst, eigener Commit):** `spec/architecture.md` trägt den Abschnitt *Vertrauensgrenzen und
      Datenflüsse* in der Form der Vorlage (Grenze `ARC-*` · Außen · Innen · Was kreuzt), rund 15 Zeilen, ohne
      Bedrohungen, ohne Modul-Pfade, ohne neue Kennungen.
- [ ] **Reviewer-Skill:** eine Frage *Berührt der Schnitt eine Vertrauensgrenze?*, nur für Plan- und Design-Review,
      fehlender Ausgang ist MEDIUM; der Kontext-Eingang nennt dazu die Sicht, die aktiven ADRs der berührten
      `ARC-*` und die Slices in `open/`, die sie nennen. Version des Skills hochgezählt.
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
| `spec/architecture.md` | update | 4a |
| `.harness/skills/reviewer.md` | update | 7a, 7c |

## 4. Trigger

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Trigger je Lifecycle-Übergang und WIP-Limit.

**Start** (`next` → `in-progress`): `slice-301` liegt in `done/`; `in-progress/` trägt keinen Slice.

**Rückführungen:**

- `in-progress` → `next`: Die Tabelle braucht neue `ARC-*`-Kennungen, also eine Änderung an §1 oder §3 der Sicht.
- `in-progress` → `open`: Beim Schreiben fällt eine Bedrohung auf, deren Ausgang eine Entscheidung des Auftraggebers
  braucht.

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

- Beim Schreiben der Tabelle fällt eine Bedrohung auf. Der Kanon verlangt sofort einen Ausgang, wenigstens einen Slice
  in `open/`; so ein Slice ist nicht freigegeben. — **Ausgang:** *eingetreten* → Frage an den Auftraggeber, sonst
  *entfallen*.
- Die Tabelle wird als vollständig gelesen, ist es aber nicht
  ([`BEO-ALL/grenzen-liste-wird-als-vollstaendig-gelesen`](../observations/BEO-ALL/grenzen-liste-wird-als-vollstaendig-gelesen/observation.md)).
  — **Ausgang:** *entfallen*, wenn jede Schnittstelle aus §1 und §3 geprüft ist und der Abschnitt seine Grenze nennt;
  sonst *eingetreten*.
- Zusammen machen 4a und 7a jede Bedrohung ohne Ausgang zum Befund (Befund F-11 aus
  [wave-98](../done/wave-98-results.md)). — **Ausgang:** *weiter offen*, die Durchsicht ist nicht Teil der Welle.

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

**Vorgelagert — Sub-Area-Wahl prüfen:** berührt ist nur der Default `*` (`spec/architecture.md`, `.harness/skills/`).

<!-- d-check:cite .harness/baseline/v7.0.0/regelwerk/modul-05-planning-harness.md:422-422 -->

> **Offene Beobachtungen sichten.** Das

**Vorgelagert — offene Beobachtungen sichten:** Register durchgegangen (Stand 2026-11-29). Treffer:
[`BEO-ALL/grenzen-liste-wird-als-vollstaendig-gelesen`](../observations/BEO-ALL/grenzen-liste-wird-als-vollstaendig-gelesen/observation.md)
(verkörpert, 20×),
[`BEO-ALL/citation-stretched-beyond-scope`](../observations/BEO-ALL/citation-stretched-beyond-scope/observation.md)
(verkörpert, 21×),
[`BEO-ALL/empfehlung-weitet-anforderung-ueber-den-anlass`](../observations/BEO-ALL/empfehlung-weitet-anforderung-ueber-den-anlass/observation.md)
(offen, 2×; kleinste Fassung, siehe §1).

**Vorgelagert — Nachtlauf-Stand lesen** ([`MR-053`](../../../../harness/conventions.md#mr-053)):
`make nightly-state` am 2026-11-29: `upstream-drift` grün (Lauf 2026-11-28T08:36:46Z), `image-scan` grün (Lauf
2026-11-28T11:51:06Z). Beim Beanspruchen neu lesen.

**Modus-Begründungsblock:** alle berührten Sub-Areas GF.
