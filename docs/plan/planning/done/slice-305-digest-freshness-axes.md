# Slice slice-305: Frische-Achsen für die digest-gepinnten Images, die heute keine Achse liest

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
[ADR-0067](../../adr/0067-dependabot-als-hebender-kanal.md),
[ADR-0102](../../adr/0102-multi-arch-index-und-spiegel-per-index-digest.md),
[Architect-Verdikt zu den Frische-Achsen](../../../reviews/2026-11-29-wave-99-freshness-axes-architect-verdikt.md)
(**keine neue ADR**).

**Berührte Spec-Stellen:** [`SPEC-098`](../../../../spec/specification.md#7-festlegungen-der-harness-werkzeuge),
[`SPEC-099`](../../../../spec/specification.md#7-festlegungen-der-harness-werkzeuge).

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

**Ziel:** Vier digest-gepinnte Bezüge, die heute kein Nachtlauf-Target liest, bekommen meldende Achsen, die der
Nachtlauf `upstream-drift.yml` ruft. Gemeldet wird **beides**: ein neuer Bau desselben Tags **und** eine neuere
Version.

Die vier Bezüge ([Architect-Verdikt zu den Pins](../../../reviews/2026-11-29-wave-99-pins-architect-verdikt.md),
§Aufteilung), mit den Tags, die am 2026-11-29 in den Dateien stehen:

1. `docker/dockerfile:1.7` — „beide `syntax`-Zeilen“ (den Digest setzt
   [slice-299](../done/slice-299-pin-digests-and-image-hash.md));
2. `moby/buildkit:v0.33.1` in `release.yml`;
3. `tonistiigi/binfmt:qemu-v10.2.3` in `release.yml`;
4. `gcr.io/distroless/static-debian12:nonroot` in `tools/archive-wave/Dockerfile` (`make runtime-base-digest` liest nur
   die Wurzel).

Grundlage: Der Auftraggeber hat den Slice am 2026-11-29 beschlossen, als Antwort auf
[`BEO-ALL/digest-pin-ohne-frische-achse`](../observations/BEO-ALL/digest-pin-ohne-frische-achse/observation.md).
Ebenfalls am 2026-11-29 hat er zum Umfang entschieden: **„auch neuere Versionen melden“**. Damit gilt nicht mehr die
kleinste Fassung aus dem Verdikt (nur Digest-Achsen).

**Zwei Arten von Achsen:**

- **Neuer Bau desselben Tags** (alle vier Bezüge): Vergleich des Pins mit dem Digest, den derselbe Tag heute trägt
  ([`SPEC-099`](../../../../spec/specification.md#7-festlegungen-der-harness-werkzeuge); Vorbild die
  `*-digest`-Targets).
- **Neuere Version** (drei Bezüge): Quelle sind die **git-Tags** des Upstream-Repos
  (`git ls-remote --refs --tags`), **nicht** `releases/latest`. Upstream ist der höchste Wert der Reihe (`sort -V`);
  verglichen wird weiter auf Gleichheit
  ([`SPEC-098`](../../../../spec/specification.md#7-festlegungen-der-harness-werkzeuge)).

**Versionsreihen** (gemessen am 2026-11-29,
[Verdikt](../../../reviews/2026-11-29-wave-99-freshness-axes-architect-verdikt.md), Frage 1; Muster am ganzen
Tag-Namen verankert, `-rc` und `-labs` fallen heraus):

| Bezug | Pin steht in | Pin-Wert | Reihe (Repo und Muster) | höchster Stand | beim Einbau |
|---|---|---|---|---|---|
| `docker/dockerfile` | beide `syntax`-Zeilen | `X.Y`, heute `1.7` | `moby/buildkit`: `dockerfile/([0-9]+\.[0-9]+)\.[0-9]+` | `1.29` | `VERALTET` |
| `moby/buildkit` | `release.yml` | `X.Y.Z`, heute `0.33.1` | `moby/buildkit`: `v([0-9]+\.[0-9]+\.[0-9]+)` | `0.35.1` | `VERALTET` |
| `tonistiigi/binfmt` | `release.yml` | `X.Y.Z` (QEMU), heute `10.2.3` | `tonistiigi/binfmt`: `deploy/v([0-9]+\.[0-9]+\.[0-9]+)-[0-9]+` | `10.2.3` | `ok` |
| `distroless/static-debian12:nonroot` | `tools/archive-wave/Dockerfile` | — | **keine** | — | keine Versions-Achse |

Beim Frontend zählt die Minor-Reihe; neue Patches innerhalb der Reihe bewegen den Tag und fallen an der Digest-Achse
auf. `distroless` hat keine Tags in Versionsform; ein neuer Image-Name mit der nächsten Debian-Suite ist keine Version
des gepinnten Tags und wird nicht als Achse nachgebaut.

**Ausdrücklich NICHT in diesem Slice** — je Punkt mit Begründung:

- Kein Gate — die Achsen melden, wie die vorhandenen `freshness-*`- und `*-digest`-Targets. Der Entscheid des
  Auftraggebers weitet, was gemeldet wird, nicht was blockiert.
- Keine eigene Achse für den Go-Digest in `tools/archive-wave` und an `make tidy` — der `pinsync`-Pin aus
  [slice-299](../done/slice-299-pin-digests-and-image-hash.md) hält ihn an der Wurzel, und die liest `make go-base-digest`.
- Kein weiterer `pinsync`-Pin (über `distroless` oder die `syntax`-Zeilen) — im Verdikt nur benannt.
- Keine Hebung eines gemeldeten Stands (Digest oder Version) in diesem Slice — die Hebung bleibt ein bewusster Akt mit
  eigenem Commit. Für Frontend und BuildKit ist sie freigegeben und folgt **nach** dem Slice
  ([Welle](../wave-99-v700-adoption-and-version.md) §1).
- Kein Wechsel von `distroless` auf Debian 13 — Entscheid des Auftraggebers vom 2026-11-29 („jetzt nichts tun“); der
  Wechsel wäre ein eigener Vorgang mit Folge-ADR.
- `make trivy-digest` und `make freshness-trivy` bleiben außerhalb des Nachtlaufs, die vorhandenen Achsen verhalten
  sich unverändert — Bestand, nicht Gegenstand.
- Die Sätze in [ADR-0102](../../adr/0102-multi-arch-index-und-spiegel-per-index-digest.md) §Konsequenzen („keine
  Frische-Achse“) und [ADR-0067](../../adr/0067-dependabot-als-hebender-kanal.md) §Entscheidung 4 („fünf
  Digest-Achsen“) bleiben: Sie beschreiben den Stand bei ihrer Annahme (Verdikt).

## 2. Definition of Done

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Ziel-Form: Slice — **≤ 3 Liefer-Punkte**; mehr heißt: der Slice ist zu groß und
gehört zurück zur Zerlegung. Gezählt wird nur, was mit dem Umfang wächst — die
Gate-Läufe und die fünf Closure-Pflichten darunter zählen nicht mit.

- [x] **Neuer Bau desselben Tags:** Je Bezug aus §1 gibt es eine meldende Achse nach dem Muster der vorhandenen
      `*-digest`-Targets: Referenz und Pin aus der Datei, die pinnt, Vergleich über `pin-freshness.sh --digest`,
      fail-open, nicht in `make gates`. Das Makro `image-digest-axis` bekommt die Datei als Parameter; die drei
      vorhandenen Achsen verhalten sich danach gleich. Die Frontend-Achse prüft beide `syntax`-Zeilen: Meldet die erste
      Datei, läuft die zweite trotzdem; meldet eine, ist der Exit 3 (über `make` 2). Beleg je Achse: Der Lauf mit Netz endet mit
      `ok` oder `ABWEICHEND`, nicht mit `SKIP`; an einer Kopie mit verfälschtem Pin `ABWEICHEND`.
- [x] **Neuere Version:** Frontend, BuildKit und binfmt haben je eine meldende Achse über die neue Quellen-Form
      `pin-freshness.sh --git-tags <owner/repo> <Muster mit einer Fanggruppe>` mit der Reihe aus §1; Pin aus der Datei,
      die pinnt (der Frontend-Wert auf `X.Y` gekürzt), fail-open, nicht in `make gates`. `SKIP` mit Exit 0, wenn `git`
      fehlt, die Abfrage scheitert, kein Tag passt oder der Pin leer ist; davor `timeout` und `GIT_TERMINAL_PROMPT=0`.
      Belege je Achse: Der Lauf mit Netz endet mit `ok` oder `VERALTET`, nicht mit `SKIP`; an einer Kopie mit dem Pin
      auf dem gemeldeten Stand `ok`; an einer Kopie mit verfälschtem Pin `VERALTET` (allein belegt das nichts, weil
      zwei Achsen schon so melden). Dazu einmal: ein nicht vorhandenes Repo ergibt `SKIP`, Exit 0. Für `distroless`
      steht in `harness/sensors/runtime-base-digest.md`, dass keine neuere Version gemeldet wird, und warum; der Satz
      gilt auch für das Image der Wurzel.
- [x] **Nachtlauf und Doku:** `upstream-drift.yml` ruft jede neue Achse (vier Digest-, drei Versions-Achsen) in einem
      eigenen Schritt mit `if: always()`; sein Kopfkommentar nennt die neuen Achsen und Zahlen und führt die
      Builder-Images nicht mehr als ungewacht.
      [`SPEC-098`](../../../../spec/specification.md#7-festlegungen-der-harness-werkzeuge) (neue Quellen-Form und
      Höchstwert) und [`SPEC-099`](../../../../spec/specification.md#7-festlegungen-der-harness-werkzeuge) samt
      Historie-Zeile, die Werkzeug-Zeilen in `harness/README.md`, `harness/sensors/freshness-go.md` („Fünf
      Versions-Achsen“) und `harness/sensors/runtime-base-digest.md` („Sechs Achsen“), der Kopf von
      `pin-freshness.sh` („DREI QUELLEN-FORMEN“, Werkzeug je Zweig), die Kommentare über den Achsen im `Makefile` und
      `harness/rules/docker-make-only.md` (`pin-freshness.sh` braucht dann auch `git`) führen die neuen Achsen samt
      ihren Grenzen. Beleg: `git grep` zeigt Schritt und Target je Achse.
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
| `Makefile` | update | sieben neue Achsen samt `.PHONY`, Hilfetext und Kommentaren; Datei-Parameter am Makro `image-digest-axis`; die Namen wählt die Umsetzung (Vorschlag im Verdikt, Frage 2) |
| `tools/harness/pin-freshness.sh` | update | neue Quellen-Form `--git-tags` (rund 30 Zeilen) und Kopfkommentar |
| `.github/workflows/upstream-drift.yml` | update | ein Schritt je Achse; Kopfkommentar (Zahl der Achsen, `GRENZE`) |
| `spec/specification.md` | update | [`SPEC-098`](../../../../spec/specification.md#7-festlegungen-der-harness-werkzeuge), [`SPEC-099`](../../../../spec/specification.md#7-festlegungen-der-harness-werkzeuge) (Achsen-Liste, Quelle, Pin-Herkunft, Satz zum Nachtlauf) und Historie-Zeile; ohne ADR-, Slice- und Wellen-Bezug ([`AGENTS.md`](../../../../AGENTS.md) §3.4) |
| `harness/README.md` | update | Werkzeug-Zeilen; `make gate-consistency` hält Index und Makefile in beide Richtungen |
| `harness/sensors/freshness-go.md`, `harness/sensors/runtime-base-digest.md` | update | Zahl der Achsen, Quellen, Grenze; der Satz zu `distroless` |
| `harness/rules/docker-make-only.md` | update | `pin-freshness.sh` braucht dann neben `curl` auch `git` |
| `Dockerfile`, `tools/archive-wave/Dockerfile`, `.github/workflows/release.yml` | nur gelesen | hier stehen die Pins; für die Builder-Images dasselbe Muster wie in `make versions` |

**Plan-Änderung (2026-11-29, nach Review-Runde 1, Befunde F-1 und F-2):** Beide Befunde sind nach ihrer Aussage
gesucht, nicht nur an der zitierten Stelle. Alle berührten Dateien stehen schon in der Tabelle.

- **F-1** („ungleich heißt neuer“): die Kommentare in `tools/harness/pin-freshness.sh` (beim Urteilswort und die erste
  Kopfzeile „meldet, wenn upstream einen NEUEREN Stand führt“) und der Kopf von `upstream-drift.yml`. Titel,
  Hilfetexte und Zeilen, die nur die Frage einer Achse nennen („gibt es einen neueren Stand“), bleiben; die Bedeutung
  von `VERALTET` steht in der Grenze der Sensor-Datei.
- **F-2** (Pin-Auszug schneidet einen Anhang ab, Ergebnis `ok`): außer bei BuildKit und binfmt trifft das auch den
  Frontend-Auszug (`1.30.0-rc1` wird zu `1.30`). Alle drei Auszüge werden gleich behandelt: Es fällt nur weg, was die
  Reihe nicht zählt (Patch-Nummer beim Frontend, Build-Nummer bei binfmt); jeder andere Anhang bleibt am Wert. Die
  übrigen Versions-Achsen übernehmen den Pin ganz (gezählt mit `grep -n 'PINNED=' Makefile`). Die Grenze steht in
  [`SPEC-098`](../../../../spec/specification.md#7-festlegungen-der-harness-werkzeuge), in
  `harness/sensors/freshness-go.md` und im Kommentar im `Makefile`.

**Größe: M** — passt in einen Lauf und eine Review-Sitzung, grob 150 bis 220 geänderte Zeilen (Verdikt, Frage 4).
**Keine ADR:** Die Achsen sind Werkzeuge, kein Gate (Verdikt, Frage 3).

**Hingenommen** (Verdikt): Ein git-Tag kann kurz vor dem Image erscheinen; die Achse meldet dann zu früh, sie baut
nichts. Hängt das Netz bei vielen Achsen, kann der Nachtlauf-Job seine 15 Minuten überschreiten; er ist dann rot,
nicht still grün.

Für Shell- oder Makefile-Achsen gibt es keinen Testlauf in `make test`; die Belege sind die Läufe aus §2.

## 4. Trigger

Regeln dieser Sektion: Baseline-Regelwerk `modul-05-planning-harness.md`
§Trigger je Lifecycle-Übergang und WIP-Limit.

**Beim Auftraggeber beantwortet** (2026-11-29): „auch neuere Versionen melden“ (§1).

**Vom Architect beantwortet** (2026-11-29, vor der Beanspruchung,
[Verdikt](../../../reviews/2026-11-29-wave-99-freshness-axes-architect-verdikt.md)):

1. Versionsreihen haben Frontend, BuildKit und binfmt, Quelle sind die git-Tags; `distroless` hat keine (Tabelle in
   §1).
2. Keine ADR.
3. Ein Lauf, Größe M, keine Teilung.

**Start** (`next` → `in-progress`): [slice-299](../done/slice-299-pin-digests-and-image-hash.md) liegt in `done/`; die drei
Fragen sind beantwortet; `in-progress/` trägt keinen Slice.

**Rückführungen:**

- `in-progress` → `next`: Der Review passt nicht in eine Sitzung — dann zuerst die Digest-Achsen, die
  Versions-Achsen als eigener Slice.
- `in-progress` → `open`: Eine der vier Referenzen oder eine Versionsquelle lässt sich nicht abfragen, und die
  Ursache ist nicht in diesem Slice zu beheben.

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
  **Befund bei der Closure:** *entfallen.* Alle sieben neuen Achsen liefern mit Netz ein Urteil, keine `SKIP`
  ([Verifikation](../../../reviews/2026-11-29-slice-305-verify.md)). Das gilt für die heutigen Pins und diesen Rechner;
  der Runner ist Risiko 5, die Form eines Pins ohne Zahl der Befund V-1 (§7).
- Für einen der vier Bezüge gibt es keine brauchbare Versionsreihe; dann bleibt dort die neuere Version ungemeldet. —
  **Ausgang:** *entfallen*, wenn jeder Bezug eine Versions-Achse mit den Belegen aus §2 hat; sonst *weiter offen* →
  [`BEO-ALL/digest-pin-ohne-frische-achse`](../observations/BEO-ALL/digest-pin-ohne-frische-achse/observation.md).
  **Stand vor der Umsetzung:** Das tritt für `distroless` ein (Verdikt, M7); dort meldet nur die Digest-Achse.
  **Befund bei der Closure:** *weiter offen* →
  [`BEO-ALL/digest-pin-ohne-frische-achse`](../observations/BEO-ALL/digest-pin-ohne-frische-achse/observation.md).
  Frontend, BuildKit und binfmt haben eine Versions-Achse, `distroless` nicht; eine neue Debian-Suite meldet keine
  Achse (`harness/sensors/runtime-base-digest.md` Grenze 6).
- Eine Versions-Achse vergleicht auf Gleichheit, ohne Versions-Ordnung
  ([`SPEC-098`](../../../../spec/specification.md#7-festlegungen-der-harness-werkzeuge)), und meldet etwas als
  `VERALTET`, das nicht neuer ist. Dagegen stehen das am ganzen Tag-Namen verankerte Muster je Reihe und der Höchstwert
  (§1). — **Ausgang:** *entfallen*, wenn je Achse belegt ist, dass der gemeldete Upstream-Stand zur Reihe des Pins
  gehört; sonst *eingetreten*.
  **Befund bei der Closure:** *entfallen.* Die gemeldeten Stände gehören zur Reihe: 1.29 aus `dockerfile/1.29.0`,
  0.35.1 aus `v0.35.1`, 10.2.3 aus `deploy/v10.2.3-68`
  ([Verifikation](../../../reviews/2026-11-29-slice-305-verify.md)). Liegt ein Pin darüber oder trägt er eine Variante,
  meldet die Achse gewollt `VERALTET`; das Wort heißt „ungleich“, nicht „neuer“.
- Eine Achse meldet schon beim Einbau `ABWEICHEND` oder `VERALTET`; dann ist der Nachtlauf rot, bis jemand den Pin
  hebt, und verdeckt neue Meldungen anderer Achsen (benannt im Kopf von `upstream-drift.yml`). — **Ausgang:**
  *entfallen*, wenn alle Achsen `ok` melden; sonst *eingetreten* mit Kennung des Vorgangs, der hebt.
  **Stand vor der Umsetzung:** Das tritt ein, sobald die Achsen stehen: Frontend (`1.7` gegen `1.29`) und BuildKit
  (`0.33.1` gegen `0.35.1`) melden `VERALTET` (Verdikt, M5). Der Auftraggeber hat am 2026-11-29 entschieden, beide
  direkt nach diesem Slice in eigenen kleinen Pin-Commits anzuheben, möglichst vor dem nächsten Push
  ([Welle](../wave-99-v700-adoption-and-version.md) §1). Diese Commits haben keine Slice-Kennung.
  **Befund bei der Closure:** *eingetreten.* `make freshness-frontend` (1.7 gegen 1.29) und `make freshness-buildkit`
  (0.33.1 gegen 0.35.1) melden `VERALTET`; alle zehn Digest-Achsen und die Achse für binfmt melden `ok`
  ([Verifikation](../../../reviews/2026-11-29-slice-305-verify.md)). Der Vorgang, der hebt: die zwei vom Auftraggeber am
  2026-11-29 freigegebenen Pin-Commits (Frontend, `moby/buildkit`) nach
  [ADR-0011](../../adr/0011-digest-pins-build-gate-images.md)
  ([Welle](../wave-99-v700-adoption-and-version.md) §1, Entscheid 5). Sie folgen direkt nach dieser Closure und stehen
  bei ihr noch aus. Es gibt dafür weder Carveout noch Folge-Slice-Kennung
  ([`BEO-ALL/eingetreten-ohne-folge-kennung`](../observations/BEO-ALL/eingetreten-ohne-folge-kennung/observation.md)).
- Der geänderte Nachtlauf ist erst nach dem Push auf GitHub zu sehen; der Push liegt beim Auftraggeber. —
  **Ausgang:** *entfallen*, wenn ein Lauf mit den neuen Schritten beobachtet ist; sonst *weiter offen* mit Nennung in
  §7.
  **Befund bei der Closure:** *weiter offen* →
  [`BEO-ALL/workflow-aenderung-vor-dem-push-ungelaufen`](../observations/BEO-ALL/workflow-aenderung-vor-dem-push-ungelaufen/observation.md).
  Die Commits sind nicht gepusht; kein Lauf auf einem Runner hat die neuen Schritte gesehen. Genannt in §7.
- Ein Spiegel der Achsen-Zahl bleibt stehen
  ([`BEO-ALL/semantic-change-body-only-edges-stale`](../observations/BEO-ALL/semantic-change-body-only-edges-stale/observation.md)).
  — **Ausgang:** *entfallen*, wenn Review und Verifikation keinen finden; sonst *eingetreten*.
  **Befund bei der Closure:** *entfallen.* Review und Verifikation haben die Zahlen (acht Versions-Achsen, sieben im
  Nachtlauf; zehn Digest-Achsen, neun im Nachtlauf) gegen `Makefile` und Workflow gezählt und keinen stehen gebliebenen
  Spiegel gefunden.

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

- **Geliefert:** vier Digest-Achsen (`archive-wave-base-digest`, `frontend-digest`, `buildkit-digest`,
  `binfmt-digest`) und drei Versions-Achsen (`freshness-frontend`, `freshness-buildkit`, `freshness-binfmt`) über die
  neue Quellen-Form `pin-freshness.sh --git-tags`; `upstream-drift.yml` ruft alle sieben,
  [`SPEC-098`](../../../../spec/specification.md#7-festlegungen-der-harness-werkzeuge) und
  [`SPEC-099`](../../../../spec/specification.md#7-festlegungen-der-harness-werkzeuge) führen sie. Kein Gate, kein Pin
  gehoben. Belege: [Review](../../../reviews/2026-11-29-slice-305-review.md) (eine Runde, 0 HIGH, 2 MEDIUM) und
  [Verifikation](../../../reviews/2026-11-29-slice-305-verify.md) (Stand `042ea97c`, keine DoD-Verletzung, `make gates`
  Exit 0).
- **Was hat funktioniert:** Die Plan-Änderung zu den Befunden stand vor dem Fix im Repo und suchte nach der Aussage,
  nicht nach der zitierten Stelle; so wurde der Frontend-Auszug mit behoben, den der Review nicht genannt hatte.
  Die drei vorhandenen Digest-Achsen verhalten sich nach dem Umbau des Makros gleich (Verifikation).
- **Was ging anders als geplant:** Zwei MEDIUM aus dem Review. Ein Pin auf eine Vorabversion meldete `ok`, weil der
  Auszug den Anhang abschnitt (F-2, behoben mit `042ea97c`). Zwei Kommentare begründeten das Wort `VERALTET` noch mit
  „anders heißt neuer“ (F-1, behoben mit `857cd0e5`). Diese zwei Commits hat die Verifikation geprüft, kein Review.
  Umfang: 250 Zeilen hinzu, 70 weg, geschätzt waren 150 bis 220.
- **Steering-Loop-Eintrag:** **Neuer Sensor:** sieben meldende Frische-Achsen im Nachtlauf, kein Gate. Sie melden einen
  neuen Bau desselben Tags und, außer für `distroless`, eine abweichende Version. Sie stammen aus dem Plan, nicht aus
  dem Steering-Loop; deshalb steht kein Zielort-Feld.
  **Lernsignal, mit Ursache:** Die Belege aus §2 gaben den Versions-Achsen nur Pins in der Form der Reihe: den
  gemeldeten Stand und eine verfälschte Zahl. Sie waren erfüllt, während ein Pin auf eine Vorabversion `ok` meldete,
  **weil** der Plan die Reihe nur von der Upstream-Seite festlegte (Muster am ganzen Tag-Namen, `-rc` fällt heraus) und
  für die Pin-Seite dieselbe Strenge nicht verlangte. Vergleicht eine Achse zwei Auszüge, nennt die DoD für **beide**
  Seiten mindestens einen Wert außerhalb der Form und das erwartete Ergebnis. Auch nach dem Fix fehlte ein solcher Wert:
  einer ohne Zahl (V-1).
- **Befunde ohne Umsetzung** (Vorgabe der Welle: nur HIGH und MEDIUM; F- aus dem Review, V- aus der Verifikation):

  | Befund | Was offen bleibt |
  |---|---|
  | V-1, LOW | Der Satz „ein Pin mit Vorabversion oder Variante meldet `VERALTET`“ ([`SPEC-098`](../../../../spec/specification.md#7-festlegungen-der-harness-werkzeuge), `harness/sensors/freshness-go.md` Grenze 6, `Makefile`-Kommentar) gilt nur, wenn der Tag eine Zahl in der Form der Reihe trägt. `docker/dockerfile:1`, `1-labs` und `labs` enden als `SKIP`. Heute ohne Wirkung (Pin 1.7). |
  | V-2, Hinweis | Der Kopf von `upstream-drift.yml` sagt, keines der zwei Wörter sage, welche Seite neuer ist; `baseline-freshness` zählt dort zu den Versions-Achsen, sortiert aber. |
  | F-3, INFO | Nicht als Grenze aufgeschrieben: Führt Upstream neue Stände unter einer anderen Tag-Form, bleibt der alte Höchstwert und die Achse meldet `ok`. |
  | F-4, INFO | Ungemessen: `git ls-remote` läuft im Nachtlauf mit den Anmeldedaten aus dem Checkout. Würde die Anmeldung abgewiesen, wären die drei Versions-Schritte `SKIP` und grün. |
  | F-5, INFO | Die Meldung „PINNED ist leer — SKIP“ nennt weder Achse noch Datei. |

- **Nicht belegt:** ein Lauf von `upstream-drift.yml` mit den neuen Schritten (nicht gepusht); die Aufrufe von
  `sort -V` und `timeout` auf einem BSD-Host; ein wiederholbarer Test für die Pin-Auszüge und `--git-tags` (die Belege
  sind Handläufe, §3).
- **Beobachtungs-Register (`../observations/`):** neu
  [`BEO-ALL/workflow-aenderung-vor-dem-push-ungelaufen`](../observations/BEO-ALL/workflow-aenderung-vor-dem-push-ungelaufen/observation.md)
  (Risiko 5, `offen`). Je eine `evidence/slice-305.md` in
  [`BEO-ALL/digest-pin-ohne-frische-achse`](../observations/BEO-ALL/digest-pin-ohne-frische-achse/observation.md)
  (`offen`, Rest `distroless`),
  [`BEO-ALL/eingetreten-ohne-folge-kennung`](../observations/BEO-ALL/eingetreten-ohne-folge-kennung/observation.md)
  (`offen`),
  [`BEO-ALL/spec-randbedingung-ohne-test`](../observations/BEO-ALL/spec-randbedingung-ohne-test/observation.md)
  (`offen`, jetzt über der Schwelle),
  [`BEO-ALL/erkennungs-regex-nur-gegen-positivfaelle-getestet`](../observations/BEO-ALL/erkennungs-regex-nur-gegen-positivfaelle-getestet/observation.md)
  (F-2),
  [`BEO-ALL/begruendung-traegt-entscheidung-nicht`](../observations/BEO-ALL/begruendung-traegt-entscheidung-nicht/observation.md)
  (F-1) und
  [`BEO-ALL/grenz-aussage-ohne-ihre-bedingung`](../observations/BEO-ALL/grenz-aussage-ohne-ihre-bedingung/observation.md)
  (V-1; die letzten drei `verkörpert`, erneut nach der Regel).
- **Trigger:** Berührt ist der erste Re-Evaluierungs-Trigger von
  [ADR-0011](../../adr/0011-digest-pins-build-gate-images.md) („ein Image-Update, Digest mitheben“) für Frontend und
  BuildKit; die Antwort sind die zwei Pin-Commits. Das volle Trigger-Audit macht die Closure der Welle.
- **Nächste Schritte, in dieser Reihenfolge:** die zwei Pin-Commits (beide `syntax`-Zeilen, `moby/buildkit` in
  `release.yml`; Digests beim Heben neu lesen), möglichst vor dem Push. Bis dahin sind zwei Schritte des Nachtlaufs
  nach einem Push rot. BuildKit ist erst mit dem nächsten Release-Lauf belegt. Danach der nächste Slice der Welle.
- **Aufgaben für die Closure von [`wave-99`](../wave-99-v700-adoption-and-version.md):** Ausgang für die Einträge über
  der Schwelle (`digest-pin-ohne-frische-achse`, `eingetreten-ohne-folge-kennung`, `spec-randbedingung-ohne-test`);
  die drei Paarungen; Push, danach im ersten Nachtlauf die drei Versions-Schritte lesen: Sie müssen `ok` oder
  `VERALTET` zeigen, ein grüner Schritt mit `SKIP` belegt nichts.
- **Folge-Slices:** keine neuen.
- **Release:** keiner mit diesem Slice.
- **Risiken aus §6:** 1 *entfallen*, 2 *weiter offen*, 3 *entfallen*, 4 *eingetreten*, 5 *weiter offen*, 6
  *entfallen* — Begründung je Risiko in §6.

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

**Vorgelagert — Sub-Area-Wahl prüfen** (neu geführt am 2026-11-29, nach dem Verdikt): berührt sind der Default `*`
(`Makefile`, `.github/workflows/`, `spec/`, `harness/`) und die Sub-Area `tools/harness/` (`HARN`,
`pin-freshness.sh`). `HARN` ist in [`harness/conventions.md`](../../../../harness/conventions.md#modus-deklaration-pro-sub-area)
deklariert und erfüllt alle drei Achsen: eigene Regeln möglich und vorhanden
([`MR-004`](../../../../harness/conventions.md#mr-004)), Skript und Sensor-Beschreibung als abgleichbares Paar, eigenes
Verzeichnis.

<!-- d-check:cite .harness/baseline/v7.0.0/regelwerk/modul-05-planning-harness.md:422-422 -->

> **Offene Beobachtungen sichten.** Das

**Vorgelagert — offene Beobachtungen sichten:** Register durchgegangen (Stand 2026-11-29, Zähler = Dateien unter
`evidence/`). Treffer in `*`:
[`BEO-ALL/digest-pin-ohne-frische-achse`](../observations/BEO-ALL/digest-pin-ohne-frische-achse/observation.md)
(offen, 3× einschließlich [slice-299](../done/slice-299-pin-digests-and-image-hash.md)),
[`BEO-ALL/pin-bump-mirrors-ungated`](../observations/BEO-ALL/pin-bump-mirrors-ungated/observation.md) (ohne
formgültigen Ausgang, 8×),
[`BEO-ALL/grenz-aussage-ohne-ihre-bedingung`](../observations/BEO-ALL/grenz-aussage-ohne-ihre-bedingung/observation.md)
(verkörpert, 5×),
[`BEO-ALL/semantic-change-body-only-edges-stale`](../observations/BEO-ALL/semantic-change-body-only-edges-stale/observation.md)
(verkörpert, 23×). Treffer in `HARN`:
[`BEO-HARN/gnu-coreutils-annahme-bricht-auf-bsd-host`](../observations/BEO-HARN/gnu-coreutils-annahme-bricht-auf-bsd-host/observation.md)
(offen, 1×; die neue Quellen-Form ruft `sort -V` und `timeout` — beim Umsetzen mitlesen, auf BSD ist nichts gemessen),
[`BEO-HARN/check-latest-blind-before-pin`](../observations/BEO-HARN/check-latest-blind-before-pin/observation.md)
(offen, 1×; anderes Skript und andere Quelle). Die zwei übrigen `HARN`-Einträge (`commit-msg`-Hook,
`make slice-mv`) berühren diesen Gegenstand nicht.

**Vorgelagert — Nachtlauf-Stand lesen** ([`MR-053`](../../../../harness/conventions.md#mr-053)):
`make nightly-state` am 2026-11-29, beim Beanspruchen neu gelesen: `upstream-drift` grün (Lauf 2026-11-29T08:12:17Z),
`image-scan` grün (Lauf 2026-11-28T11:51:06Z).

**Modus-Begründungsblock:** alle berührten Sub-Areas GF.
