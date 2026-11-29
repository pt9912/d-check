# Slice slice-304: Umgebungs-Zusage ins Lastenheft und Tool-/Versions-Check als erster Schritt von `make gates`

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.
Übernimmt ein anderer Slice den Gegenstand oder entfällt er, geht diese Datei
aus `open/` oder `next/` nach `done/` — §7 nennt in der Zeile `Gegenstand:`
Kennung oder Grund, die Liefer-Punkte der DoD bleiben leer
(§Ein Slice, dessen Gegenstand ein anderer übernimmt).

**Welle:** [`wave-99-v700-adoption-and-version`](../wave-99-v700-adoption-and-version.md).

**Bezug:** [ADR-0011](../../adr/0011-digest-pins-build-gate-images.md), [`MR-076`](../../../../harness/conventions.md#mr-076)
(Gate-Nachweis im Rezept von `gates`), [`MR-040`](../../../../harness/conventions.md#mr-040). Neue Anforderung, neue
ADR und neuer Adaptions-Eintrag bekommen ihre Kennung beim Schreiben; dann werden sie hier nachgetragen.

**Berührte Spec-Stellen:** `spec/lastenheft.md` §4; `spec/specification.md` §1.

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

**Ziel:** Das Lastenheft sagt die Umgebung eines Laufs zu, und `make gates` prüft sie als Erstes mit einem
Tool-/Versions-Check.

Grundlage: [Entscheidungsvorlage](../baseline-v700-neuerungen.md), Zeilen A3, A6, A7 („Lastenheft und Prüfung“,
2026-11-27; A9 bis A20 folgen daraus), 10b („ja“); Freigabe der großen Fassung am 2026-11-29. Der Kanon dazu,
Baseline-Regelwerk `modul-14-docker-harness.md`: „Der Check ist der **erste Check in `make gates`**.“

**Ausdrücklich NICHT in diesem Slice:**

- Keine Probe im leeren Kontext (A14). A14 folgt A6, und die kleinste Antwort dort führt keine; die Baseline lässt den
  Check ohne sie zu. Die Sensor-Datei sagt dann „handgepflegt und unbelegt“.
- Die Frische-Targets (`freshness-*`, `*-digest`) bleiben — sie fragen etwas anderes (A9).
- Der Tool-Call-Wächter ändert sich nicht — der Check ergänzt ihn nur.
- Keine Änderung an den CI-Workflows über das hinaus, was `make gates` dort ohnehin fährt; verlangt das Verdikt mehr,
  ist das eine Plan-Änderung vor dem Code.

## 2. Definition of Done

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Slice — **≤ 3 Liefer-Punkte**; mehr heißt: der Slice ist zu groß und
gehört zurück zur Zerlegung. Gezählt wird nur, was mit dem Umfang wächst — die
Gate-Läufe und die fünf Closure-Pflichten darunter zählen nicht mit.

- [ ] **Die Zusage steht:** neue Qualitäts-Anforderung im Lastenheft, so knapp wie möglich, mit dem Check als
      Messmethode, Version und Historie; ADR für das neue Gate (Architect); die Regel des Checks (Prüfformen,
      Vergleich, rot und Warnung) als Verfeinerung in `spec/specification.md` §1; ein Adaptions-Eintrag für Soll-Quelle
      und Ausführungsort. Nachweis: `make completeness-check` Exit 0.
- [ ] **Der Check läuft:** Skript und Inventar-Datei (je Werkzeug Prüfform, Soll, Kontext, Grund), eigenes Target,
      **erstes** Prerequisite von `gates`. Die fünf Pflichten aus `modul-14` §Wo der Check läuft sind erfüllt.
      Break-Test: Werkzeug fehlt, Version verschoben, Bash unter der Mindestversion — jedes rot; unverändert grün.
- [ ] **Die Doku zeigt ihn:** Sensor-Datei aus der Vorlage (`cp`), Index-Zeile in `harness/README.md` erst nach dem
      Break-Test, in `AGENTS.md` §3.1 der Begründungssatz „Docker ist hier der Träger der Umgebungs-Zusage“ (10b) und
      der Verweis, dass das Inventar die Host-Werkzeuge nennt (10a).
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

Spiegel ([`MR-025`](../../../../harness/conventions.md#mr-025)): Der Implementer leitet sie per `grep` nach
`baseline-verify` ab (Aufzählungen der Glieder von `gates`).

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `spec/lastenheft.md`, `spec/specification.md` | update | Anforderung und Festlegung. §7 der Spezifikation sagt: „Setzt ein Werkzeug genau eine Anforderung durch, steht seine Festlegung als deren Verfeinerung in §1 und nicht hier.“ |
| ADR unter `docs/plan/adr/` und deren Index | neu | neues Gate ([`AGENTS.md`](../../../../AGENTS.md) §3.6) |
| Skript unter `tools/harness/`, Inventar-Datei | neu | Laufzeit-Gate; Pfad der Inventar-Datei nach Verdikt |
| `Makefile` | update | Target, erstes Glied von `gates`, Erfolgszeile |
| `harness/sensors/environment-check.md`, `harness/README.md` | neu / update | Sensor-Datei, Index, Zeile `make gates`, Gate-Taxonomie <!-- d-check:ignore (geplante Datei, noch nicht angelegt) --> |
| `harness/conventions/`, `harness/conventions.md` | neu / update | Adaptions-Eintrag und Index-Zeile |
| `AGENTS.md`, `harness/rules/docker-make-only.md` | update | 10a, 10b; §3.9 verweist auf „dieselbe Härtung“ in §3.1 und wird mitgeprüft |

## 4. Trigger

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Trigger je Lifecycle-Übergang und WIP-Limit.

**Start** (`next` → `in-progress`): `slice-299` und `slice-303` liegen in `done/`. Das Architect-Verdikt und die ADR
liegen vor und beantworten: Ausführungsort (nur Host, Host und Image, CI-Runner), Soll-Quelle, und ob die neue
Anforderung den globalen Ausschluss „Build-Reproduzierbarkeits-Prüfung“ im Lastenheft §5 trifft.

**Rückführungen:**

- `in-progress` → `next`: Der Review passt nicht in eine Sitzung — dann trennen in Check (Anforderung, ADR, Skript)
  und Doku; die Ersatz-Form der Prüfung sonst nach [`MR-066`](../../../../harness/conventions.md#mr-066).
- `in-progress` → `open`: Die Anforderung trifft den Ausschluss in §5, und der Auftraggeber hat nicht entschieden.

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

- Der Check ist lokal grün und auf dem CI-Runner rot; sichtbar erst nach dem Push. — **Ausgang:** *weiter offen* bis
  zum ersten CI-Lauf, danach *entfallen* oder *eingetreten*.
- Die Anforderung trifft den globalen Ausschluss im Lastenheft §5
  ([`BEO-ALL/neue-anforderung-gegen-globalen-ausschluss-ungeprueft`](../observations/BEO-ALL/neue-anforderung-gegen-globalen-ausschluss-ungeprueft/observation.md)).
  — **Ausgang:** *entfallen*, wenn das Verdikt ihn mit Wortlaut verneint; sonst *eingetreten*.
- Das Skript nimmt GNU-Werkzeuge an und bricht auf anderen Hosts
  ([`BEO-HARN/gnu-coreutils-annahme-bricht-auf-bsd-host`](../observations/BEO-HARN/gnu-coreutils-annahme-bricht-auf-bsd-host/observation.md)).
  — **Ausgang:** *weiter offen*, wenn nur auf GNU gemessen ist; sonst *entfallen*.
- Der Vergleich lässt Falsches durch (Teilstring statt ganzer Version). — **Ausgang:** *entfallen*, wenn der
  Break-Test die Fälle aus `modul-14` §Vergleichsregeln fährt; sonst *eingetreten*.
- Die ADR wird `Accepted`, bevor der Mechanismus steht
  ([`BEO-ALL/adr-accepted-bevor-der-mechanismus-steht`](../observations/BEO-ALL/adr-accepted-bevor-der-mechanismus-steht/observation.md),
  zwei Belege). — **Ausgang:** *entfallen*, wenn ADR und Skript am Ende übereinstimmen; sonst *eingetreten*.
- Nach dem Archivieren findet `completeness-check` die neue Anforderung nicht mehr. — **Ausgang:** *entfallen*, wenn
  der Lauf nach dem Archivieren grün ist; sonst *eingetreten*.
- Der Break-Test mit alter Bash braucht ein weiteres Image — dann per Digest
  ([ADR-0011](../../adr/0011-digest-pins-build-gate-images.md)). — **Ausgang:** *entfallen* oder *eingetreten* nach
  dem Test.

**Vor der Umsetzung mitlesen** (aus [wave-98](../done/wave-98-results.md)): R2-2 — verlangt waren A1, A3, A5, A7, A8;
A6 und A9 bis A20 sind wahlfrei und hier freigegeben. V-5 zu Zeile 28 — für die Werkzeuge im Image gilt die Vorstufe
nur, wenn der Check im Image läuft. N-4, V-7 — Zeile 1a nennt A1 nicht; 1d lässt eine Stelle aus.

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

**Vorgelagert — Sub-Area-Wahl prüfen:** berührt sind der Default `*` (`spec/`, `docs/plan/adr/`, `harness/`,
`AGENTS.md`, `Makefile`) und `tools/harness/` (das neue Skript); beide Greenfield.

<!-- d-check:cite .harness/baseline/v7.0.0/regelwerk/modul-05-planning-harness.md:422-422 -->

> **Offene Beobachtungen sichten.** Das

**Vorgelagert — offene Beobachtungen sichten:** Register durchgegangen (Stand 2026-11-29). Treffer in `HARN`:
[`BEO-HARN/gnu-coreutils-annahme-bricht-auf-bsd-host`](../observations/BEO-HARN/gnu-coreutils-annahme-bricht-auf-bsd-host/observation.md)
(offen, 1×). Die drei anderen `HARN`-Einträge betreffen andere Skripte. Treffer in `*`:
[`BEO-ALL/adr-accepted-bevor-der-mechanismus-steht`](../observations/BEO-ALL/adr-accepted-bevor-der-mechanismus-steht/observation.md)
(offen, 2×),
[`BEO-ALL/empfehlung-weitet-anforderung-ueber-den-anlass`](../observations/BEO-ALL/empfehlung-weitet-anforderung-ueber-den-anlass/observation.md)
(offen, 2×),
[`BEO-ALL/spec-randbedingung-ohne-test`](../observations/BEO-ALL/spec-randbedingung-ohne-test/observation.md) (offen,
2×),
[`BEO-ALL/neue-anforderung-gegen-globalen-ausschluss-ungeprueft`](../observations/BEO-ALL/neue-anforderung-gegen-globalen-ausschluss-ungeprueft/observation.md)
(offen, 1×),
[`BEO-ALL/gate-rot-aus-falschem-grund`](../observations/BEO-ALL/gate-rot-aus-falschem-grund/observation.md)
(verkörpert, 3×).

**Vorgelagert — Nachtlauf-Stand lesen** ([`MR-053`](../../../../harness/conventions.md#mr-053)):
`make nightly-state` am 2026-11-29: `upstream-drift` grün (Lauf 2026-11-28T08:36:46Z), `image-scan` grün (Lauf
2026-11-28T11:51:06Z). Beim Beanspruchen neu lesen.

**Modus-Begründungsblock:** alle berührten Sub-Areas GF.
