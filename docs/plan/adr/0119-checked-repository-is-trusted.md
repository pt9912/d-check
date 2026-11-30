# ADR-0119: d-check traut dem geprüften Repository; die Grenze ist der Aufruf

**Status:** Accepted

**Datum:** 2026-11-30

**Autor:** pt9912

**Bezug:** [`DC-QA-03`](../../../spec/lastenheft.md#dc-qa-03--seiteneffektfreiheit-und-netzwerk-sparsamkeit),
[`DC-FA-CLI-002`](../../../spec/lastenheft.md#dc-fa-cli-002--regelmodul-auswahl),
[`DC-FA-CLI-004`](../../../spec/lastenheft.md#dc-fa-cli-004--ausgabeformate),
[`DC-FA-CLI-012`](../../../spec/lastenheft.md#dc-fa-cli-012--konfigurations-pfad-überschreiben),
[`DC-FA-DIST-001`](../../../spec/lastenheft.md#dc-fa-dist-001--docker-image),
[`DC-FA-LINK-002`](../../../spec/lastenheft.md#dc-fa-link-002--symlink-ablehnung),
[`DC-FA-EXT-001`](../../../spec/lastenheft.md#dc-fa-ext-001--externe-links-modul-external-opt-in),
[`DC-FA-SRC-001`](../../../spec/lastenheft.md#dc-fa-src-001--upstream-content-drift-externer-quellen-modul-sources-opt-in-netz),
[ADR-0113](0113-pinsync-modul.md), slice-302 <!-- d-check:status-provenance -->.

**Schärft:** [`ARC-001`](../../../spec/architecture.md#1-komponenten-übersicht),
[`ARC-003`](../../../spec/architecture.md#1-komponenten-übersicht),
[`ARC-004`](../../../spec/architecture.md#1-komponenten-übersicht),
[`ARC-006`](../../../spec/architecture.md#1-komponenten-übersicht),
[`ARC-007`](../../../spec/architecture.md#1-komponenten-übersicht).

**Regeln:** Baseline-Regelwerk `modul-04-adrs.md` §Bedrohung, Grenze, Ausgang.

---

## Kontext

`d-check` liest ein Repository und seine Konfiguration `.d-check.yml`. Wer das Repository ändern kann, steuert damit
auch den Prüflauf. Drei Bedrohungen sind benannt (Funde, keine vollständige Liste):

- **T1** ([`ARC-006`](../../../spec/architecture.md#1-komponenten-übersicht),
  [`ARC-004`](../../../spec/architecture.md#1-komponenten-übersicht)): Ein fremdes Repository schaltet in
  seiner `.d-check.yml` ein Netz-Modul ein und lässt
  `d-check` beliebige, auch interne Adressen aufrufen.
- **T2** ([`ARC-003`](../../../spec/architecture.md#1-komponenten-übersicht)): Ein symbolischer Link an einem
  konfigurierten Pfad lässt `d-check` außerhalb der Wurzel lesen;
  Teile des Inhalts stehen in den Befunden.
- **T3** ([`ARC-007`](../../../spec/architecture.md#1-komponenten-übersicht)): Steuerzeichen aus dem Repository
  erreichen unverändert Terminal und CI-Protokoll.

Der Auftraggeber hat am 2026-11-30 entschieden, alle drei zu akzeptieren.

**Gemessen** am 2026-11-30 am veröffentlichten Image `v0.93.0`, an Wegwerf-Repos:

| Maßnahme am Aufruf | wirkt | wirkt nicht |
|---|---|---|
| `--network none` | T1: keine Verbindung | Die Netz-Module bleiben an; der Lauf endet rot (`source-unreachable`, `external-status`, Exit 1). T2 und T3 bleiben. |
| `--disable external --disable sources` | T1: 0 Befunde, Exit 0, auch gegen die Konfiguration | Nur eines der zwei: Das andere fragt weiter an. |
| nur das Repository einhängen (`-v …:/repo:ro`) | Der Aufruf hängt keine weiteren Dateien des Rechners ein | Docker hängt selbst `/etc/hostname`, `/etc/hosts` und `/etc/resolv.conf` ein; `resolv.conf` nannte die Such-Domäne des Rechners. `/proc/self/mountinfo` nennt Pfade des Rechners, auch den des Repositorys. Ein Link liest das und das übrige Dateisystem des Containers (T2). |
| keine Umgebungsvariablen übergeben (kein `-e`) | Variablen aus der Shell des Rechners kommen nicht an | Image und Docker setzen eigene. Nennt die Docker-Client-Konfiguration `proxies`, steht `HTTP_PROXY` samt Zugangsdaten im Container und ein Link liest sie; ohne `proxies` nicht. |
| eine Speicher-Obergrenze (`--memory 256m`) | ein Link auf `/dev/zero` endet mit Exit 137 | Sie begrenzt den Schaden; der Link wird weiter gelesen. |
| eine eigene Konfiguration (`--config`) | `.d-check.yml` des Repositorys wirkt nicht: Ihr `modules: []` schaltet nichts ab, ihr `external` fragt nichts an, ihre Pfade gelten nicht | Links des Repositorys an Pfaden der eigenen Konfiguration werden gelesen. Schaltet diese `citations` ein, wählt eine `d-check:cite`-Direktive im Inhalt die gelesene Datei, auch über einen Link. `d-check:ignore` im Inhalt nimmt weiter Befunde weg (an `codepaths` gemessen; `links` beachtet den Marker nicht). Schaltet die eigene Konfiguration `external` ein, werden Adressen aus dem Inhalt abgefragt. |
| `--json` | maskiert ESC; auf `stdout` beginnt ein Zeilenumbruch im Dateinamen keine eigene Zeile | DEL, das C1-Zeichen U+009B und das Richtungszeichen U+202E stehen roh darin. Bei Exit 2 wirkt es nicht (T3 unten). |

Ohne diese Maßnahmen gemessen:

- **T1:** `sources` nennt den SHA-256 der Antwort, `external` den HTTP-Status.
- **T2:** Ein Link auf `/etc/passwd` des Containers zeigt Namen daraus als Befunde. Über einen Link auf
  `/proc/self/environ` erschienen eine übergebene Versionsnummer und der Anfang einer Zeile eines mehrzeiligen Werts im
  Befund; ein einzeiliger Wert ließ sich durch Raten bestätigen (Modul `citations`). `--config` und die Quellen von
  `pinsync` (laut [ADR-0113](0113-pinsync-modul.md), nicht nachgemessen) weisen Links ab; `targets`, `versions` und
  `citations` folgen ihnen.
- **T3:** In der Textausgabe stehen ESC, DEL, U+009B und U+202E roh. Bei Exit 2 steht die Meldung als Text auf
  `stderr`, auch mit `--json` oder `--yaml`: Ein Zeilenumbruch und ESC aus der Konfiguration und ein Zeilenumbruch aus
  einem Dateinamen bleiben roh. So beginnt eine eigene Zeile mit `::error::`.
- **Lesen außerhalb der Wurzel ohne Link:** `workflows.dir`, `reviews.done-dir`, `reviews.reviews-dir` und
  `metrics.plans-dir` nehmen `..` an. Mit einem zweiten eingehängten Verzeichnis standen so ein `uses:`-Wert aus einer
  dortigen Datei und Namen dortiger `slice-*.md` in der Ausgabe. Im Image selbst liegt keine Datei mit solchem Namen
  (`*.yml`, `*.yaml`, `slice-*.md`). `targets` und `scan.roots` weisen `..` ab.

## Entscheidung

Wir akzeptieren T1, T2 und T3.

1. **`d-check` traut dem geprüften Repository.** Konfiguration, Links und Inhalte gelten wie die eigenen des
   Aufrufers. Es gibt keinen Produktcode und keine neue Anforderung dagegen. Angenommen sind nur T1 bis T3 und die
   unten als hingenommen genannten Punkte; eine weitere Bedrohung braucht ihren eigenen Ausgang.
2. **Die Grenze ist der Aufruf.** Wer einem Repository nicht traut, setzt die Grenze selbst: `--network none` oder
   `--disable external --disable sources`; nur das Repository eingehängt, nur lesend; keine Umgebungsvariablen und
   keine Zugangsdaten, auch nicht unter `.git/` und nicht als `proxies` der Docker-Client-Konfiguration; eine
   Speicher-Obergrenze; eine eigene Konfiguration; `--json` für die Ausgabe.
3. **Diese Maßnahmen verkleinern den Schaden. Sie machen `d-check` nicht zu einem Prüfer für Repositorys, denen man
   nicht traut.**

**Wenn eine CI Änderungen Fremder prüft**, gilt zusätzlich:

- Der Aufruf muss von außerhalb der geprüften Änderung kommen. Stehen `Makefile`, `d-check.mk` oder der Workflow in der
  Änderung, setzt ihr Autor die Grenze selbst.
- **Eigene Konfiguration:** `--config` nimmt nur eine Datei innerhalb der Wurzel, keinen Link. Der gewählte Name muss
  ein Dateiname direkt in der Wurzel sein, ohne Verzeichnisanteil. Die CI löscht nach dem Checkout, was unter diesem
  Namen in der Wurzel liegt (`rm -rf`), kopiert ihre Datei von außerhalb dorthin und ruft `--config <name>` auf. Ohne
  das Löschen schreibt `cp` durch einen Link des Autors in eine vorhandene Datei außerhalb des Baums. Mit
  Verzeichnisanteil (`ci/own.yml`) folgen `rm -rf` und `cp` einem Link `ci` des Autors: Gemessen wurde eine
  gleichnamige Datei außerhalb des Baums gelöscht und durch die eigene ersetzt; erst `d-check` brach ab (Exit 2).
- Die eigene Datei nicht über `.d-check.yml` einhängen: Ist `.d-check.yml` im Repository ein Link, wird die eigene
  Datei nicht gelesen, und ohne Meldung gelten die Vorgaben (gemessen: Exit 0). Fehlt `.d-check.yml`, startet bei nur
  lesend eingehängtem Repository der Container nicht.
- Die Ausgabe ist fremder Text. Wer das Protokoll lesen darf, liest auch, was ein Link, eine Direktive oder die
  Konfiguration hineingezogen hat; das kann der Autor der Änderung sein.
- Ohne eigene Konfiguration sagt ein grüner Lauf nichts: Die Konfiguration der Änderung kann Prüfungen abschalten
  (gemessen: `modules: []` und `scan.ignore: ["**"]` geben bei kaputtem Link Exit 0).

Die Aufrufe aus `--print-mk` setzen `--network none` und hängen nur das Repository ein. `--json`, eine eigene
Konfiguration und eine Speicher-Obergrenze setzen sie nicht. Der erste Aufruf in `README.md` und Benutzerhandbuch läuft
mit Netz.

## Verglichene Alternativen

| Option | Pro | Contra |
|---|---|---|
| A — nichts tun | kein Aufwand | die Bedrohungen bleiben ohne Ausgang; wer `d-check` einsetzt, findet keine Aussage zur Grenze |
| B — im Produkt mindern (Netz-Module nur per Kommandozeile, Links an allen konfigurierten Pfaden abweisen, Steuerzeichen maskieren) | der Schutz hängt nicht am Aufrufer | neue Anforderungen, Code und Release; bricht Konfigurationen, die Netz-Module oder Links nutzen; vom Auftraggeber nicht gewählt |
| C — je Bedrohung ein offener Slice | nichts wird entschieden, was später anders sein soll | drei Slices ohne Termin |
| **D — akzeptieren, Grenze am Aufruf (gewählt)** | kein Code; die Grenze und ihre Lücken stehen an einem Ort | der Schutz liegt allein beim Aufrufer und ist unvollständig |

**Warum tragbar:** `d-check` ist ein einmaliger Lauf ohne Server-Modus. Ausgeliefert wird ein Image, und die
dokumentierten Aufrufe hängen nur das geprüfte Repository ein. Die Maßnahmen am Aufruf kosten keine Änderung am
Produkt.

## Konsequenzen

- Positiv: kein Eingriff ins Produkt; die Grenze ist benannt.
- Folgepflicht: keine.

**Hingenommen — davor schützt diese ADR nicht:**

1. Ohne die Maßnahme aus Punkt 2 der Entscheidung treten T1 bis T3 wie gemessen ein.
2. Auch mit „nur das Repository eingehängt“ liest ein Link das Dateisystem des Containers samt Umgebung und die von
   Docker eingehängten Dateien. Darin stehen Angaben über den Rechner (Pfade, Such-Domäne, je nach Einrichtung
   Nameserver und Proxy-Zugangsdaten).
3. `--json` deckt nicht DEL, U+009B und U+202E. Bei Exit 2 kommen Zeilenumbruch und ESC roh auf `stderr`, auch als
   Zeile mit `::error::`. Eine eigene Konfiguration schließt den Weg über Dateinamen nicht (mit `citations` gemessen).
   `--doctor` und `--trace` ohne `--json` geben roh aus. `--yaml` maskiert auf `stdout` mehr (ESC, DEL, U+009B),
   U+202E nicht.
4. In der Textausgabe erzeugt ein Dateiname mit Zeilenumbruch eine eigene Zeile, die mit `::` beginnt.
5. **Ohne Link:** Die Konfiguration kann jede Datei im Eingehängten nennen, auch unversionierte und solche unter
   `.git/`; Teile davon stehen in Befunden. Über die vier oben genannten Schlüssel liest sie mit `..` auch außerhalb
   der Wurzel.
6. **Speicher:** Ein Link auf `/dev/zero` ließ den Lauf bis zur Obergrenze von 256 MiB wachsen (Exit 137). Ohne
   Obergrenze ist nicht gemessen.
7. **Grünes Ergebnis:** Die Konfiguration des Repositorys bestimmt, was geprüft wird. Auch mit eigener Konfiguration
   kann der Inhalt Befunde unterdrücken (`d-check:ignore`).
8. **Ohne Container:** Das Benutzerhandbuch nennt den nativen Aufruf des Binarys aus dem Image als möglich, aber
   nicht als den unterstützten Weg. Dort gibt es keine Grenze durch Einhängungen; ein Link oder ein `..` aus Punkt 5
   liest das Dateisystem des Rechners. Nicht gemessen.
9. Das Benutzerhandbuch hat keinen Abschnitt zu dieser Vertrauensgrenze.

Die Punkte 5 bis 7 gehen über den Wortlaut von T1 bis T3 hinaus. Sie folgen aus demselben Satz („traut dem geprüften
Repository“) und sind erst mit der Annahme dieser ADR angenommen.

**Nicht gemessen:** ein `.git`, das als Link oder Verweis-Datei nach außen zeigt (Module `vcs`, `commits`, `tracked`,
`metrics`); die übrigen Leser konfigurierter Pfade, also auch, ob weitere Schlüssel `..` annehmen; die Ausgabe von
`--repair`; andere Netz-Arten als die Vorgabe und `none`; ob sich die von Docker eingehängten Dateien abschalten
lassen; `d-check:ignore` an `ids`, `versions` und `diagrams`; CI-Plattformen, die selbst Variablen oder Einhängungen
mitgeben; ob ein Terminal oder ein CI-System die rohen Zeichen und `::`-Zeilen ausführt.

## Fitness Function (falls maschinell prüfbar)

Kein Gate. Die Entscheidung ändert nichts am Code.

## Re-Evaluierungs-Trigger

- Ein natives Binary wird ausgeliefert, oder der native Aufruf wird ein unterstützter Weg (dann fehlt die Grenze
  „Container“).
- Ein dokumentierter Aufruf bekommt weitere Einhängungen oder Geheimnisse, oder `--print-mk` verliert
  `--network none`.
- Ein Lauf über Änderungen Fremder mit Netz-Modul oder Geheimnissen ist vorgesehen.
- Ein weiteres Modul geht ins Netz (dann reicht die `--disable`-Liste oben nicht).
- Ein Vorfall oder eine Meldung zu einer der hingenommenen Lücken liegt vor.

## Geschichte

| Datum | Ereignis | Verweis |
|---|---|---|
| 2026-11-30 | Proposed: nach der Entscheidung des Auftraggebers („akzeptieren“) zu T1 bis T3; die Schutzmaßnahmen am Image gemessen. Vorausgegangen ist das Architect-Verdikt vom selben Tag (unter `docs/reviews/`) | slice-302 <!-- d-check:status-provenance --> |
| 2026-11-30 | Weiter Proposed, berichtigt nach dem Review vom selben Tag (unter `docs/reviews/`): von Docker eingehängte Dateien und gesetzte Variablen, eigene Konfiguration als Maßnahme, rohe Zeilen bei Exit 2, Lesen außerhalb der Wurzel ohne Link; nachgemessen | slice-302 <!-- d-check:status-provenance --> |
| 2026-11-30 | Weiter Proposed, berichtigt nach der Verifikation vom selben Tag: Das Rezept für die eigene Konfiguration verlangt einen Dateinamen direkt in der Wurzel | slice-302 <!-- d-check:status-provenance --> |
| 2026-11-30 | `Accepted`: Der Auftraggeber hat die ADR in dieser Fassung angenommen, samt den als hingenommen genannten Punkten | slice-302 <!-- d-check:status-provenance --> |

Nach `Accepted` wird diese Datei **nicht mehr inhaltlich überschrieben**.
Spätere Korrekturen oder Schärfungen entstehen als neue ADR mit
`Supersedes ADR-NNNN` (Baseline-Regelwerk `modul-04-adrs.md`
§Hard Rule für Accepted-ADRs).
