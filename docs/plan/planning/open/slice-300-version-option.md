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

**Bezug:** [`DC-FA-CLI-001`](../../../../spec/lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel),
[`DC-FA-CLI-013`](../../../../spec/lastenheft.md#dc-fa-cli-013--handbuch-und-spezifikation-aus-dem-werkzeug-lesen),
[`DC-QA-02`](../../../../spec/lastenheft.md#dc-qa-02--determinismus),
[`DC-QA-03`](../../../../spec/lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit). Die neue
Anforderung bekommt ihre Kennung erst beim Schreiben ins Lastenheft; dann wird sie hier nachgetragen.

**Berührte Spec-Stellen:** `spec/lastenheft.md` §3; `spec/specification.md` §1.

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

**Ziel:** `d-check --version` schreibt eine Zeile auf stdout und endet mit Exit 0, ohne etwas zu scannen.

Grundlage ist die Freigabe des Auftraggebers vom 2026-11-29: „kleinste Fassung: eine Zeile `d-check 0.93.0` (der
vorhandene Wert `cli.version`) auf stdout, Exit 0, es wird nichts gescannt.“ Der Wert kommt aus dem Bau: Ein Release
setzt ihn aus dem Tag ohne führendes `v`, ein lokaler Bau trägt `0.0.0-dev`. Die Option wirkt für Konsumenten mit dem
nächsten Release.

**Ausdrücklich NICHT in diesem Slice:**

- Keine weiteren Angaben (Commit, Go-Version, Digest), kein anderes Ausgabeformat, keine Kurzform — nicht freigegeben.
- Kein Release; `CHANGELOG.md`, READMEs und Handbuch-Kopf entstehen in der Release-Prep
  ([`AGENTS.md`](../../../../AGENTS.md) §5 Regel 17).

## 2. Definition of Done

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Slice — **≤ 3 Liefer-Punkte**; mehr heißt: der Slice ist zu groß und
gehört zurück zur Zerlegung. Gezählt wird nur, was mit dem Umfang wächst — die
Gate-Läufe und die fünf Closure-Pflichten darunter zählen nicht mit.

- [ ] **Anforderung und Spezifikation:** Das Lastenheft sagt die Option mit prüfbaren Akzeptanzkriterien zu (eine
      Zeile, Exit 0, kein Lesen des Repos — auch im Container-Aufruf mit Pfad-Argument), mit Version und Historie; die
      Spezifikation legt Reihenfolge und Randformen fest. So kurz wie möglich.
- [ ] **Verhalten und Test:** Die Option ist gebaut, ein Test nennt die Kennung in seinem Doc-Kommentar,
      `make abdeckung` ist nachgezogen. Rot-Beleg: Ohne den neuen Zweig wird der Test rot.
- [ ] **Hilfe und Handbuch:** `--help` führt die Option; Benutzerhandbuch (Körper) und die Optionen-Tabelle in
      `docs/user/operations.md` nennen sie.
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

Spiegel ([`MR-025`](../../../../harness/conventions.md#mr-025)): Der Implementer leitet sie vor dem Editieren per
`grep` nach `--print-mk` ab.

| Datei / Komponente | Änderungs-Art | Begründung |
|---|---|---|
| `spec/lastenheft.md` | update | Anforderung, Version, Historie |
| `spec/specification.md` | update | Festlegung und Historie |
| `internal/adapter/driving/cli/cli.go` | update | Option, Ausgabe vor jedem Repo-Zugriff |
| Testdatei unter `internal/adapter/driving/cli/` | neu / update | Happy, Container-Aufruf, Kombination nach Verdikt |
| `docs/user/abdeckung-tests.md` | update | `make abdeckung` |
| `docs/user/benutzerhandbuch.md`, `docs/user/operations.md` | update | Nutzer-Doku |

## 4. Trigger

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Trigger je Lifecycle-Übergang und WIP-Limit.

**Start** (`next` → `in-progress`): `slice-299` liegt in `done/`. Das Architect-Verdikt beantwortet: eigene
Anforderung oder Kriterium an einer bestehenden? Was gilt, wenn `--version` mit anderen Optionen zusammensteht — und
zieht dann die Liste der Modus-Optionen in
[`DC-FA-CLI-013`](../../../../spec/lastenheft.md#dc-fa-cli-013--handbuch-und-spezifikation-aus-dem-werkzeug-lesen)
mit?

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
- Die Anforderung trifft einen globalen Ausschluss im Lastenheft §5
  ([`BEO-ALL/neue-anforderung-gegen-globalen-ausschluss-ungeprueft`](../observations/BEO-ALL/neue-anforderung-gegen-globalen-ausschluss-ungeprueft/observation.md)).
  — **Ausgang:** *entfallen*, wenn §5 gelesen ist und kein Punkt trifft; sonst *eingetreten*.
- Die Spec-Arbeit wächst über die kleinste Fassung hinaus. — **Ausgang:** *entfallen*, wenn nur das in §2 Genannte
  geändert ist; sonst *eingetreten*.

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

**Vorgelagert — Sub-Area-Wahl prüfen:** berührt ist nur der Default `*` (`spec/`, `internal/`, `docs/user/`).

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
`make nightly-state` am 2026-11-29: `upstream-drift` grün (Lauf 2026-11-28T08:36:46Z), `image-scan` grün (Lauf
2026-11-28T11:51:06Z). Beim Beanspruchen neu lesen.

**Modus-Begründungsblock:** alle berührten Sub-Areas GF.
