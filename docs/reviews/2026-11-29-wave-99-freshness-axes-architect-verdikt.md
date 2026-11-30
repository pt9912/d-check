# Architect-Verdikt — wave-99, Frische-Achsen für Digest-Pins, Plan gegen Entscheidungslage

**Rolle:** Architect (Modul 8), frischer Kontext, **vor** der Beanspruchung. Rolleninhaber: pt9912.
**Gegenstand:** Plan `slice-305` (Frische-Achsen: neuer Bau desselben Tags und neuere Version) in
[wave-99](../plan/planning/done/wave-99/wave-99-v700-adoption-and-version.md), Stand `46bf1a32`.
**Datum:** 2026-11-29.
**Geändert:** nur diese Datei. Keine ADR, kein Code, kein Makefile, kein Workflow, kein Plan. Die Plan-Änderungen
unten trägt der Planner ein.

Der Name dieser Datei nennt den Slice bewusst nicht: Sie ist kein Review und soll nicht als Review-Report zählen.

Verdikt-Kürzel (Modul 8, Konflikt-Pfad): **V1** = Entscheidung gilt, Plan hat falsch behauptet oder ausgelassen ·
**E** = Frage beantwortet, kein Konflikt.

## Gesamturteil

Der Plan trägt und passt in einen Lauf. **Keine ADR.** Drei Bezüge haben eine Versionsreihe, einer nicht
(`distroless`). Zwei der drei Versions-Achsen melden schon beim Einbau `VERALTET`; das braucht eine Antwort des
Auftraggebers (unten, Frage 1). Vor der Beanspruchung sind die Änderungen unter *Plan* einzutragen.

## Messungen

2026-11-29, nur lesend, ohne Anmeldung gegen Registries und GitHub.

| Nr | Messung | Ergebnis |
|---|---|---|
| M1 | `imagetools inspect` der vier gepinnten Tags | alle vier Digests gleich dem Pin; die vier Digest-Achsen starten mit `ok` |
| M2 | `releases/latest` (GitHub) | `moby/buildkit` → `v0.35.1`; `tonistiigi/binfmt` → `deploy/v10.2.3-68`; `GoogleContainerTools/distroless` → `…/releases`, kein Tag |
| M3 | Release-Titel von `tonistiigi/binfmt` | drei Reihen in einem Repo: `deploy/`, `desktop/`, `buildkit/` |
| M4 | Tags des BuildKit-Frontends | stehen in `moby/buildkit` als `dockerfile/X.Y.Z`, neben den `vX.Y.Z` von BuildKit; höchster stabiler `dockerfile/1.29.0` |
| M5 | `git ls-remote --refs --tags` mit Filter je Reihe, höchster Wert per `sort -V` | BuildKit `0.35.1`, Frontend `1.29`, binfmt `10.2.3`; je rund 0,4 s; fehlendes Repo: Exit 128 |
| M6 | passende Image-Tags zu M5 | `docker/dockerfile:1.29.0`, `moby/buildkit:v0.35.1`, `tonistiigi/binfmt:qemu-v10.2.3-68` sind vorhanden; der letzte trägt denselben Digest wie der gepinnte `qemu-v10.2.3` |
| M7 | Tag-Liste `gcr.io/distroless/static-debian12` | 18471 Tags, **kein** Tag in Versionsform |
| M8 | `static-debian13:nonroot`, `static-debian14:nonroot` | `13` ist vorhanden, `14` nicht |
| M9 | GitHub-API `releases` von `moby/buildkit`, eine Seite | rund 4,1 MB, Grenze 60 Abfragen je Stunde ohne Token |
| M10 | alle `@sha256:`-Pins des Repos | nach diesem Slice hat jeder eine Digest-Achse oder hängt per `pinsync` an einem Pin mit Achse; `trivy` bleibt außerhalb des Nachtlaufs (Bestand) |
| M11 | `make nightly-state` | beide Nachtläufe grün (`upstream-drift` 2026-11-29T08:12:17Z) |

Nicht gemessen: ein Lauf auf einem GitHub-Runner; ob ein neuer binfmt-Build den Tag `qemu-vX.Y.Z` immer mitzieht
(M6 zeigt nur den heutigen Stand); die Hebung eines der Pins; die Support-Dauer von Debian 12.

## Frage 1 — Welche Images haben eine Versionsreihe? — **E**

| Bezug | Pin steht in | Pin-Wert | Reihe (Muster auf dem Tag-Namen) | höchster Stand | beim Einbau |
|---|---|---|---|---|---|
| `docker/dockerfile` | beide `syntax`-Zeilen | `X.Y`, heute `1.7` | `dockerfile/([0-9]+\.[0-9]+)\.[0-9]+` in `moby/buildkit` | `1.29` | `VERALTET` |
| `moby/buildkit` | `release.yml` | `X.Y.Z`, heute `0.33.1` | `v([0-9]+\.[0-9]+\.[0-9]+)` in `moby/buildkit` | `0.35.1` | `VERALTET` |
| `tonistiigi/binfmt` | `release.yml` | `X.Y.Z` (QEMU), heute `10.2.3` | `deploy/v([0-9]+\.[0-9]+\.[0-9]+)-[0-9]+` in `tonistiigi/binfmt` | `10.2.3` | `ok` |
| `distroless/static-debian12:nonroot` | `tools/archive-wave/Dockerfile` | — | **keine** | — | keine Versions-Achse |

Die Muster sind am ganzen Tag-Namen verankert; `-rc` und `-labs` fallen damit heraus.

**Quelle: die git-Tags**, gelesen mit `git ls-remote --refs --tags https://github.com/<repo>`. Eine Quellen-Form für
alle drei, ohne Token und ohne API-Grenze; `git` gehört schon zur Host-Klasse ([`AGENTS.md`](../../AGENTS.md) §3.1).

Verworfen:

- `releases/latest`: erreicht das Frontend nicht (M2, M4), und bei binfmt zeigt es auf die jeweils jüngste von drei
  Reihen (M3). Damit wäre Risiko 3 des Plans offen.
- GitHub-API: groß und begrenzt (M9).
- Tag-Liste der Registry: braucht ein anonymes Token und das Lesen von JSON.

**Vergleich:** Upstream ist der **höchste** Wert der Reihe (`sort -V`); verglichen wird weiter auf Gleichheit. Das ist
die ausdrückliche Festlegung, die der Kopf von `pin-freshness.sh` für eine Quelle ohne eigene Reihenfolge verlangt.
Sie steht nach der Umsetzung in
[`SPEC-098`](../../spec/specification.md#7-festlegungen-der-harness-werkzeuge).

**Beim Frontend zählt die Minor-Reihe** (`1.7` gegen `1.29`). Neue Patches innerhalb der Reihe bewegen den Tag `1.7`
und fallen an der Digest-Achse auf.

**`distroless` hat keine Versionsreihe** (M7). Neu ist dort nur ein **anderer Image-Name** mit der nächsten
Debian-Suite (M8). Das ist keine Version des gepinnten Tags und wird nicht als Achse nachgebaut: Sie meldete ab
Einbau und ließe sich nur durch einen Wechsel auf `static-debian13` abstellen.
[ADR-0002](../plan/adr/0002-distribution-ghcr-image.md) §Entscheidung 1 und
[ADR-0011](../plan/adr/0011-digest-pins-build-gate-images.md) §Entscheidung 1 nennen beide `static-debian12`; der
Wechsel braucht eine Folge-ADR. **Akzeptiertes Negativ:** Für `distroless` meldet nur die Digest-Achse; der Satz
steht in `harness/sensors/runtime-base-digest.md` und gilt auch für die Wurzel.

## Frage 2 — Wie passen die Achsen zum Bestand? — **E**

**Neue Form im Skript:** `pin-freshness.sh --git-tags <owner/repo> <Muster mit einer Fanggruppe>`, `NAME` und `PINNED`
wie bisher.

- **Netz-Ausfall:** `git` fehlt, Abfrage scheitert, kein Tag passt oder der Pin ist leer ⇒ `SKIP`, Exit 0. Davor
  `timeout` (wie beim Digest-Zweig) und `GIT_TERMINAL_PROMPT=0`, damit nie nach einem Passwort gefragt wird.
- **Exit-Codes:** wie `SPEC-098`: 0 = `ok` oder `SKIP`, 3 = `VERALTET`, 1 nur bei fehlendem Modus; über `make` 2.
- **Digest-Achsen:** keine neue Form. Referenz und Pin für die zwei Builder-Images aus `release.yml` (dasselbe Muster
  wie in `make versions`), für `distroless` aus der `FROM`-Zeile in `tools/archive-wave/Dockerfile`. Das Makro
  `image-digest-axis` liest heute fest `Dockerfile`; es bekommt die Datei als Parameter, die drei vorhandenen Achsen
  verhalten sich danach gleich.
- **Frontend:** beide Dateien werden geprüft. Meldet die erste, läuft die zweite trotzdem; meldet eine, ist der Exit 3.
- **Pin-Auszug:** der Frontend-Wert wird auf `X.Y` gekürzt, damit auch ein späterer Pin `X.Y.Z` verglichen werden kann.
- **Nachtlauf:** je Achse ein Schritt mit `if: always()`. Neue Achsen, Namen als Vorschlag:
  `frontend-digest`, `buildkit-digest`, `binfmt-digest`, `archive-wave-base-digest`,
  `freshness-frontend`, `freshness-buildkit`, `freshness-binfmt`.
- **`SPEC-098`/`SPEC-099`:** Achsen-Liste, Quelle, Pin-Herkunft und der Satz zum Nachtlauf; dazu eine Historie-Zeile.

**Akzeptierte Negative:**

- Ein git-Tag kann kurz vor dem Image erscheinen. Die Achse meldet dann zu früh; sie meldet nur, sie baut nichts.
- Hängt das Netz bei vielen Achsen, kann der Job seine 15 Minuten überschreiten. Er ist dann rot, nicht still grün.

## Frage 3 — Ist eine ADR nötig? — **E**: nein

- Die Achsen sind **Werkzeuge, kein Gate**. [`AGENTS.md`](../../AGENTS.md) §3.6 regelt Gates; hier wird keine Schwelle
  gesenkt und nichts blockiert.
- Die Toolchain- und Digest-Achsen sind ohne eigene ADR entstanden; die Commits der Digest-Achsen führen
  [ADR-0011](../plan/adr/0011-digest-pins-build-gate-images.md) als Bezug. Die neuen Achsen
  melden, was deren Entscheidung 4 (Hebung als bewusster Commit) und deren Re-Evaluierungs-Trigger brauchen.
- Kein Widerspruch zu [ADR-0067](../plan/adr/0067-dependabot-als-hebender-kanal.md) (Dependabot ohne `docker`) und zu
  [ADR-0102](../plan/adr/0102-multi-arch-index-und-spiegel-per-index-digest.md).
- Die neue Quellen-Form und der Höchstwert sind Verhalten eines Harness-Werkzeugs; ihren Ort haben sie in
  `SPEC-098`.

**Akzeptierte Negative:** ADR-0102 §Konsequenzen („keine Frische-Achse“) und ADR-0067 §Entscheidung 4 („fünf
Digest-Achsen“) beschreiben den Stand bei ihrer Annahme und werden nicht abgelöst.

## Frage 4 — Größe — **E**: ein Lauf, **M**

Sieben neue Targets, sieben Nachtlauf-Schritte, ein neuer Zweig im Skript (rund 30 Zeilen). Dateien: `Makefile`,
`tools/harness/pin-freshness.sh`, `.github/workflows/upstream-drift.yml`, `spec/specification.md`,
`harness/README.md`, zwei Sensor-Dateien, `harness/rules/docker-make-only.md`. Grob 150 bis 220 geänderte Zeilen.
Eine Review-Sitzung reicht; keine Teilung. Die Rückführung im Plan (§4) bleibt als Netz.

## Plan — **V1** (trägt der Planner ein)

1. **§1:** „Nicht gemessen“ durch die Tabelle aus Frage 1 ersetzen; Quelle der neuen Versions-Achsen sind die
   git-Tags, nicht `releases/latest`.
2. **DoD „Neuere Version“:** drei Achsen (Frontend, BuildKit, binfmt), `distroless` mit Satz in der Sensor-Datei.
   Der Beleg „an einer Kopie mit verfälschtem Pin `VERALTET`“ beweist bei zwei Achsen nichts, weil sie schon so
   melden. Dazu die Gegenrichtung: Pin der Kopie auf den gemeldeten Stand ⇒ `ok`. Ein Lauf mit nicht vorhandenem
   Repo ⇒ `SKIP`, Exit 0.
3. **DoD „Nachtlauf und Doku“:** zusätzlich der Kopf von `pin-freshness.sh` („DREI QUELLEN-FORMEN“, Werkzeug je
   Zweig), die Kommentare über den Achsen im `Makefile`, die Zahlen im Kopf von `upstream-drift.yml` und
   `harness/rules/docker-make-only.md` (`pin-freshness.sh` braucht dann auch `git`).
4. **§3:** `tools/harness/pin-freshness.sh` ist `update`, nicht `offen`; `harness/rules/docker-make-only.md` ergänzen.
5. **§4:** die drei Fragen sind beantwortet (dieses Verdikt).
6. **§6:** Das Risiko zur fehlenden Versionsreihe tritt für `distroless` ein. Das Risiko „meldet schon beim Einbau“
   tritt ein (Frontend, BuildKit), sobald die Achsen stehen; Kennung des hebenden Vorgangs nach Frage 1 unten.
7. **§8:** `tools/harness/` ist eine eigene Sub-Area (`HARN`) und berührt; Prüfung neu führen.
8. **Welle:** Größe M eintragen; die Sätze „offen“ zu Versions-Achsen und ADR sind beantwortet.

## Beim Auftraggeber

1. **Was geschieht mit den zwei Ständen, die ab Einbau `VERALTET` sind** (Frontend `1.7` gegen `1.29`, BuildKit
   `0.33.1` gegen `0.35.1`)? Ohne Hebung ist `upstream-drift` jede Nacht rot, und eine neue Meldung geht darin unter.
   **Empfehlung:** beide direkt nach dem Slice in eigenen Pin-Commits heben, möglichst vor dem Push; das gehört nicht
   in den Slice und braucht deine Freigabe. Das Frontend lässt sich lokal prüfen (`make ci`,
   `make archive-wave-test`). BuildKit baut das ausgelieferte Binary und ist erst mit dem nächsten Release-Lauf
   belegt.
2. **Soll der Wechsel von `distroless` auf Debian 13 vorgemerkt werden?** `static-debian13` ist vorhanden (M8), keine
   Achse meldet das. **Empfehlung:** jetzt nichts tun; der Wechsel ist ein eigener Vorgang mit Folge-ADR zu ADR-0002
   und ADR-0011.
