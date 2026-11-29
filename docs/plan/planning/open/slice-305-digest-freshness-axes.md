# Slice slice-305: Frische-Achse für die digest-gepinnten Images, die heute keine Achse liest

**Lifecycle:** Der Zustand dieses Slice ist das Verzeichnis, in dem diese
Datei liegt — eines von `open/`, `next/`, `in-progress/`, `done/`. Er
wechselt nur durch `git mv`, siehe
Baseline-Regelwerk `modul-05-planning-harness.md` §Lifecycle als State Machine.
Übernimmt ein anderer Slice den Gegenstand oder entfällt er, geht diese Datei
aus `open/` oder `next/` nach `done/` — §7 nennt in der Zeile `Gegenstand:`
Kennung oder Grund, die Liefer-Punkte der DoD bleiben leer
(§Ein Slice, dessen Gegenstand ein anderer übernimmt).

**Welle:** [`wave-99-v700-adoption-and-version`](../wave-99-v700-adoption-and-version.md).

**Bezug:** [ADR-0011](../../adr/0011-digest-pins-build-gate-images.md),
[ADR-0102](../../adr/0102-multi-arch-index-und-spiegel-per-index-digest.md).

**Berührte Spec-Stellen:** [`SPEC-099`](../../../../spec/specification.md#7-festlegungen-der-harness-werkzeuge).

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

**Ziel:** Vier digest-gepinnte Bezüge, die heute kein Nachtlauf-Target liest, bekommen eine meldende Digest-Achse, die
der Nachtlauf `upstream-drift.yml` ruft.

Die vier Bezüge ([Architect-Verdikt](../../../reviews/2026-11-29-wave-99-pins-architect-verdikt.md), §Aufteilung):

1. `docker/dockerfile:1.7` — „beide `syntax`-Zeilen“ (den Digest setzt
   [slice-299](../in-progress/slice-299-pin-digests-and-image-hash.md));
2. `moby/buildkit` in `release.yml`;
3. `tonistiigi/binfmt` in `release.yml`;
4. der `distroless`-Digest in `tools/archive-wave/Dockerfile` (`make runtime-base-digest` liest nur die Wurzel).

Grundlage: Der Auftraggeber hat den Slice am 2026-11-29 beschlossen, als Antwort auf
[`BEO-ALL/digest-pin-ohne-frische-achse`](../observations/BEO-ALL/digest-pin-ohne-frische-achse/observation.md). Er
ist die kleinste Fassung aus dem Verdikt.

**Grenze der Zusage:** Eine Digest-Achse vergleicht den Pin mit dem Digest, den **derselbe Tag** heute trägt
([`SPEC-099`](../../../../spec/specification.md#7-festlegungen-der-harness-werkzeuge)). Sie meldet einen neuen Bau
desselben Tags. Sie meldet **nicht**, dass es eine neuere Version unter einem anderen Tag gibt: `docker/dockerfile:1`
war am 2026-11-29 schon ein anderer Stand als `1.7` (Verdikt, M3). Wie oft ein Tag mit voller Versionsnummer
(`moby/buildkit`, `tonistiigi/binfmt`) neu gebaut wird, ist nicht gemessen; dort kann die Achse lange schweigen,
obwohl neuere Versionen da sind.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- Keine Versions-Achsen für diese Images. Das ist die größere Fassung; sie ist nur benannt. Ob der Auftraggeber sie
  will, ist offen und vor der Beanspruchung zu klären (§4).
- Kein Gate und keine ADR — das Verdikt: „Der Folge-Slice braucht keine ADR: meldende Werkzeuge, kein Gate, keine
  Senkung, kein Widerspruch zu [ADR-0011](../../adr/0011-digest-pins-build-gate-images.md).“
- Keine eigene Achse für den Go-Digest in `tools/archive-wave` und an `make tidy` — der `pinsync`-Pin aus
  [slice-299](../in-progress/slice-299-pin-digests-and-image-hash.md) hält ihn an der Wurzel, und die liest `make go-base-digest`.
- Kein weiterer `pinsync`-Pin (über `distroless` oder die `syntax`-Zeilen) — im Verdikt nur benannt.
- Keine Hebung eines gemeldeten Digests — die Hebung bleibt ein bewusster Akt mit eigenem Commit.
- `make trivy-digest` bleibt außerhalb des Nachtlaufs, die vorhandenen Achsen bleiben unverändert — Bestand, nicht
  Gegenstand.
- Der Satz in [ADR-0102](../../adr/0102-multi-arch-index-und-spiegel-per-index-digest.md) §Konsequenzen über die
  fehlende Achse für die Builder-Images bleibt: Er beschreibt den Stand bei ihrer Annahme (Verdikt).

## 2. Definition of Done

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Slice — **≤ 3 Liefer-Punkte**; mehr heißt: der Slice ist zu groß und
gehört zurück zur Zerlegung. Gezählt wird nur, was mit dem Umfang wächst — die
Gate-Läufe und die fünf Closure-Pflichten darunter zählen nicht mit.

- [ ] **Achsen:** Je Bezug aus §1 gibt es eine meldende Achse nach dem Muster der vorhandenen `*-digest`-Targets:
      Referenz und Pin aus der Datei, die pinnt, Vergleich über `pin-freshness.sh --digest`, fail-open, nicht in
      `make gates`. Die Frontend-Achse liest beide `syntax`-Zeilen. Beleg je Achse: Der Lauf mit Netz endet mit `ok`
      oder `ABWEICHEND`, nicht mit `SKIP`; an einer Kopie mit verfälschtem Pin `ABWEICHEND`.
- [ ] **Nachtlauf:** `upstream-drift.yml` ruft jede neue Achse in einem eigenen Schritt mit `if: always()`; der
      Kopfkommentar nennt die neuen Achsen und führt die Builder-Images nicht mehr als ungewacht. Beleg: `git grep`
      zeigt Schritt und Target je Achse.
- [ ] **Doku:** [`SPEC-099`](../../../../spec/specification.md#7-festlegungen-der-harness-werkzeuge) samt
      Historie-Zeile, die Werkzeug-Zeile in `harness/README.md` und `harness/sensors/runtime-base-digest.md`
      („Sechs Achsen“) führen die neuen Achsen; die Sensor-Datei nennt die Grenze aus §1 (neuer Bau desselben Tags,
      keine neuere Version).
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
| `Makefile` | update | die neuen Achsen samt `.PHONY` und Hilfetext; die Namen wählt die Umsetzung |
| `.github/workflows/upstream-drift.yml` | update | ein Schritt je Achse; Kopfkommentar (Zahl der Digest-Achsen, `GRENZE`) |
| `spec/specification.md` | update | [`SPEC-099`](../../../../spec/specification.md#7-festlegungen-der-harness-werkzeuge) und Historie-Zeile; ohne ADR-, Slice- und Wellen-Bezug ([`AGENTS.md`](../../../../AGENTS.md) §3.4) |
| `harness/README.md` | update | Werkzeug-Zeile; `make gate-consistency` hält Index und Makefile in beide Richtungen |
| `harness/sensors/runtime-base-digest.md` | update | Zahl der Achsen, Quellen, Grenze |
| `Dockerfile`, `tools/archive-wave/Dockerfile`, `.github/workflows/release.yml` | nur gelesen | hier stehen die Pins |

Für Shell- oder Makefile-Achsen gibt es keinen Testlauf in `make test`; die Belege sind die Läufe aus §2.

## 4. Trigger

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Trigger je Lifecycle-Übergang und WIP-Limit.

**Vor der Beanspruchung** (`open` → `next`) — **offene Frage an den Auftraggeber:** Reicht die kleinste Fassung
(neuer Bau desselben Tags), oder will er die größere (zusätzlich Versions-Achsen für diese Images)? Die Antwort steht
hier, bevor der Slice beansprucht wird. Bei der größeren Fassung wird der Plan neu geschnitten. *Antwort: offen.*

**Start** (`next` → `in-progress`): [slice-299](../in-progress/slice-299-pin-digests-and-image-hash.md) liegt in `done/`; die Frage
oben ist beantwortet; `in-progress/` trägt keinen Slice.

**Rückführungen:**

- `in-progress` → `next`: Der Review passt nicht in eine Sitzung — dann zuerst Frontend und `distroless`, die
  Builder-Images danach.
- `in-progress` → `open`: Eine der vier Referenzen lässt sich mit `docker buildx imagetools inspect` nicht abfragen,
  und die Ursache ist nicht in diesem Slice zu beheben.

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

- Eine Achse greift ihren Pin nicht und meldet dauerhaft `SKIP`; weil die Achsen fail-open sind, sieht das wie Grün
  aus. — **Ausgang:** *entfallen*, wenn jede Achse die Belege aus §2 liefert; sonst *eingetreten*.
- Die neuere Version bleibt ungemeldet (§1). — **Ausgang:** *weiter offen* →
  [`BEO-ALL/digest-pin-ohne-frische-achse`](../observations/BEO-ALL/digest-pin-ohne-frische-achse/observation.md);
  *entfallen* nur, wenn der Auftraggeber die größere Fassung wählt und der Plan sie aufnimmt.
- Eine Achse meldet schon beim Einbau `ABWEICHEND`; dann ist der Nachtlauf rot, bis jemand den Pin hebt, und verdeckt
  neue Meldungen anderer Achsen (benannt im Kopf von `upstream-drift.yml`). — **Ausgang:** *entfallen*, wenn alle
  Achsen `ok` melden; sonst *eingetreten* mit Kennung des Vorgangs, der hebt.
- Der geänderte Nachtlauf ist erst nach dem Push auf GitHub zu sehen; der Push liegt beim Auftraggeber. —
  **Ausgang:** *entfallen*, wenn ein Lauf mit den neuen Schritten beobachtet ist; sonst *weiter offen* mit Nennung in
  §7.
- Ein Spiegel der Achsen-Zahl bleibt stehen
  ([`BEO-ALL/semantic-change-body-only-edges-stale`](../observations/BEO-ALL/semantic-change-body-only-edges-stale/observation.md)).
  — **Ausgang:** *entfallen*, wenn Review und Verifikation keinen finden; sonst *eingetreten*.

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

**Vorgelagert — Sub-Area-Wahl prüfen:** berührt ist der Default `*` (`Makefile`, `.github/workflows/`, `spec/`,
`harness/`). `tools/harness/` bleibt unberührt: `pin-freshness.sh` wird nur gerufen.

<!-- d-check:cite .harness/baseline/v7.0.0/regelwerk/modul-05-planning-harness.md:422-422 -->

> **Offene Beobachtungen sichten.** Das

**Vorgelagert — offene Beobachtungen sichten:** Register durchgegangen (Stand 2026-11-29, Zähler = Dateien unter
`evidence/`). Treffer:
[`BEO-ALL/digest-pin-ohne-frische-achse`](../observations/BEO-ALL/digest-pin-ohne-frische-achse/observation.md)
(offen, 2×; mit [slice-299](../in-progress/slice-299-pin-digests-and-image-hash.md) 3×),
[`BEO-ALL/pin-bump-mirrors-ungated`](../observations/BEO-ALL/pin-bump-mirrors-ungated/observation.md) (ohne
formgültigen Ausgang, 8×),
[`BEO-ALL/grenz-aussage-ohne-ihre-bedingung`](../observations/BEO-ALL/grenz-aussage-ohne-ihre-bedingung/observation.md)
(verkörpert, 4×),
[`BEO-ALL/semantic-change-body-only-edges-stale`](../observations/BEO-ALL/semantic-change-body-only-edges-stale/observation.md)
(verkörpert, 22×).

**Vorgelagert — Nachtlauf-Stand lesen** ([`MR-053`](../../../../harness/conventions.md#mr-053)):
`make nightly-state` am 2026-11-29: `upstream-drift` grün (Lauf 2026-11-28T08:36:46Z), `image-scan` grün (Lauf
2026-11-28T11:51:06Z). Beim Beanspruchen neu lesen.

**Modus-Begründungsblock:** alle berührten Sub-Areas GF.
