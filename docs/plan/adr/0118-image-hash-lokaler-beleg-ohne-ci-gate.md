# ADR-0118: Der Image-Hash ist ein lokaler, nicht versionierter Beleg — das CI-Gate auf digest-stabilen Bau wird nicht gebaut

**Status:** Accepted

**Datum:** 2026-11-29

**Autor:** pt9912

**Bezug:** [ADR-0002](0002-distribution-ghcr-image.md) (§Fitness Function, erster Punkt),
[ADR-0011](0011-digest-pins-build-gate-images.md) (Digest-Pins der Eingaben),
[ADR-0102](0102-multi-arch-index-und-spiegel-per-index-digest.md) (Gegenprobe am Release-Pfad),
[`DC-FA-DIST-001`](../../../spec/lastenheft.md#dc-fa-dist-001--docker-image),
slice-299 <!-- d-check:status-provenance -->.

**Supersedes:** [ADR-0002](0002-distribution-ghcr-image.md) — **nur** den ersten Punkt unter §Fitness Function
(„Image-Build aus identischem Source-Tree ist digest-stabil“, mit der Beleg-Datei). Entscheidung 1 bis 5 und der
zweite Punkt der Fitness Function bleiben.

**Schärft:** — (Prozess der Reproduzierbarkeit in diesem Repo; kein Produktverhalten, keine Spec-Stelle).

**Regeln:** Baseline-Regelwerk `modul-04-adrs.md` §Ziel-Form: ADR (MADR) und `modul-14-docker-harness.md`
§Zwei Formen des Belegs beim Docker-Träger.

---

## Kontext

[ADR-0002](0002-distribution-ghcr-image.md) kündigt unter §Fitness Function zwei Dinge an: ein CI-Gate, nach dem der
Bau aus gleichem Quellstand digest-stabil ist, und die Datei `harness/image-hash.txt` als Beleg. <!-- d-check:ignore (Beleg-Datei, nicht versioniert) -->
Beides gibt es nicht. Die Datei wird jetzt angelegt; das Regelwerk verlangt sie. Offen ist, ob sie versioniert wird
und was mit dem Gate geschieht.

Gemessen am 2026-11-29 an einer Kopie des Repos (Stand `f4eaa2c5`, Docker 29.10.0, buildx 0.39.1, Image-Store
containerd):

- Mit den heutigen Bau-Optionen ändert sich die Image-ID **bei jedem Bau**, auch wenn alle Schichten aus dem Cache
  kommen.
- Mit `--provenance=false` bleibt sie bei Cache-Treffern gleich. Zwei Bauten ohne Cache (`--no-cache`,
  `--provenance=false`) liefern ein **byte-gleiches Binary**, aber **zwei verschiedene Image-IDs**.

Zum Build-Kontext, gemessen am 2026-11-29 an einem Wegwerf-Klon (Stand `53f76a4a`, gleiche Umgebung):

- Liegt die Datei im Build-Kontext, bricht sie den Cache von Bauten **ohne** `--iidfile`: Nach `make compile` und
  `make build` übersetzt das nächste `make compile` die Go-Stufe neu. Mit dem Eintrag in `.dockerignore` nicht.
- `make build` selbst ist davon nicht betroffen, auch ohne den Eintrag: `--iidfile` entfernt die alte Datei, bevor der
  Kontext gelesen wird. Ein zweiter `make build` trifft den Cache.
- Die Stufen von `make lint`, `make test`, `make coverage-gate` und `make abdeckung` werden ohnehin neu ausgewertet
  (`--no-cache-filter` im `Makefile`).
- `.git` und `.harness/state/` liegen ebenfalls im Kontext. Nach einem Commit, nach einem Neuschreiben des Git-Index
  und nach neuem Inhalt unter `.harness/state/` übersetzt `make build` neu, auch mit dem Eintrag.

## Entscheidung

1. `make build` schreibt die ID des gebauten Runtime-Images (`d-check:latest`) in `harness/image-hash.txt`. <!-- d-check:ignore (Beleg-Datei, nicht versioniert) -->
2. Die Datei wird **nicht versioniert** (`.gitignore`) und liegt **nicht im Build-Kontext** (`.dockerignore`).
3. Sie sagt, **welches Image der letzte Bau auf diesem Rechner erzeugt hat**. Sie ist kein Schlüssel zum
   Wiederholen. Wiederholbar sind die Eingaben: der Commit und die Digest-Pins
   ([ADR-0011](0011-digest-pins-build-gate-images.md)).
4. Ein CI-Gate auf digest-stabilen Bau wird **nicht** gebaut. Die Ankündigung in
   [ADR-0002](0002-distribution-ghcr-image.md) gilt insoweit nicht mehr.

Der Eintrag in `.dockerignore` (Punkt 2) hat einen engen Zweck: Der Beleg, den diese Entscheidung einführt, soll nicht
selbst ein Grund für eine Neuübersetzung sein. Gegen andere Änderungen im Kontext hält er den Cache nicht.

## Verglichene Alternativen

| Option | Pro | Contra |
|---|---|---|
| A — nichts tun | kein Aufwand | die verlangte Beleg-Datei fehlt, und eine `Accepted`-ADR nennt weiter ein Gate, das es nicht gibt |
| B — die Datei versionieren | der Hash steht in der Historie | die ID ändert sich bei jedem Bau: Der Arbeitsbaum wäre nach jedem `make gates` verändert, und der Nachweis für den Stop-Hook passte nicht mehr |
| C — den Bau digest-stabil machen und das Gate bauen | löst die Ankündigung ein | ändert die Bau-Optionen lokal und am Release-Pfad (Provenance, Zeitstempel der Schichten); nicht erprobt, nicht beauftragt; die Eigenschaft am Binary prüft der Release-Pfad schon ([ADR-0102](0102-multi-arch-index-und-spiegel-per-index-digest.md)) |
| **D — lokaler Beleg, nicht versioniert; Gate fällt (gewählt)** | kleinste Form, die den Beleg liefert; die ADR-Lage stimmt mit dem Repo überein | der Beleg bleibt auf dem Rechner, auf dem gebaut wurde |

## Konsequenzen

- Positiv: Nach jedem Bau steht die Image-ID in einer Datei; der Arbeitsbaum bleibt sauber.
- Negativ, hingenommen: In der CI verschwindet die Datei mit dem Runner. Wer den Hash eines CI-Laufs braucht, hat ihn
  nicht aus der Datei.
- Negativ, hingenommen: Erfasst ist nur `d-check:latest` — nicht die Images der Gate-Stufen, nicht die
  `arm64`-Variante, nicht der Release-Index (dessen Digest nennt der Release-Lauf).
- Negativ, hingenommen: Ein frischer Klon hat die Datei erst nach dem ersten Bau; nach `make clean` kann sie ein
  entferntes Image nennen.
- Negativ, hingenommen: `.git` und `.harness/state/` bleiben im Build-Kontext. Der Eintrag nützt deshalb nur zwischen
  Bauten, zwischen denen sich dort nichts ändert. Der Preis ist eine Neuübersetzung der Go-Stufe (gemessen 6 bis 7 s);
  die Verzeichnisse auszuschließen ist nicht Gegenstand dieser Entscheidung, und ob eine Stufe sie liest, ist nicht
  geprüft.
- Folgepflicht: bei `Accepted` führt der ADR-Index [ADR-0002](0002-distribution-ghcr-image.md) als teil-superseded,
  und deren `## Geschichte` bekommt eine Zeile.

## Fitness Function (falls maschinell prüfbar)

Kein Gate. Probe beim Einbau (slice-299 <!-- d-check:status-provenance -->):

| Tooling | Regel | Make-Target |
|---|---|---|
| Probe von Hand | der Datei-Inhalt ist gleich `docker image inspect d-check:latest --format '{{.Id}}'`; `git status` zeigt die Datei nicht; von `make compile`, `make build`, `make compile` übersetzt der dritte Lauf nichts neu | `make build` · `make compile` |

Die dritte Regel prüft den Eintrag in `.dockerignore`: Ohne ihn übersetzt der dritte Lauf neu. Sie gilt nur, wenn sich
zwischen den drei Läufen sonst nichts im Kontext ändert (kein Commit, kein Git-Befehl, der den Index neu schreibt, kein
neuer Inhalt unter `.harness/state/`). Ein zweiter `make build` allein prüft den Eintrag nicht: Er trifft den Cache
auch ohne ihn.

## Re-Evaluierungs-Trigger

- Ein Lauf oder ein Konsument braucht ein Image, das sich aus dem Commit **mit demselben Digest** neu bauen lässt
  (dann Option C).
- Ein Replay oder ein Audit braucht den Hash eines CI-Laufs nachträglich (dann den Beleg in der CI sichern).

## Geschichte

| Datum | Ereignis | Verweis |
|---|---|---|
| 2026-11-29 | Proposed: Architect-Verdikt vor der Umsetzung; `Accepted` mit der Closure des Vorgangs, nach Review und Verifikation | slice-299 <!-- d-check:status-provenance --> |
| 2026-11-29 | Weiter `Proposed`: Aussagen und Probe zum Build-Kontext nach einem Review-Befund neu gemessen und berichtigt; die Punkte 1 bis 4 der Entscheidung sind unverändert | slice-299 <!-- d-check:status-provenance --> |
| 2026-11-29 | `Accepted`: Der Auftraggeber hat die ADR angenommen (Antwort „ja“ auf die Frage „ADR-0118 annehmen?“), nach Review und Verifikation | slice-299 <!-- d-check:status-provenance --> |
