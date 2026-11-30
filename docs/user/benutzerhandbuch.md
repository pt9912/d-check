# Benutzerhandbuch: d-check

**Handbuch-Version:** 1.96 · **Software-Version:** [v0.94.0](../../version.md#v0.94.0) ·
**Stand:** 2026-11-30 · **Autor:** pt9912

Dieses Handbuch folgt dem
[Benutzerhandbuch-Standard](benutzerhandbuch-standard.md): aufgabenbasiert,
zielgruppenorientiert, eindeutig. Eine knappe Optionsreferenz steht
zusätzlich in [operations.md](operations.md). d-check ist ein
Kommandozeilen-Werkzeug; „Bedienen" heißt hier **Befehle ausführen**, die
Beispiele zeigen die echte **Terminal-Ausgabe**.

## Inhalt

- [1. Einleitung](#1-einleitung)
- [2. Installation und Zugriff](#2-installation-und-zugriff)
- [3. Erste Schritte](#3-erste-schritte)
- [4. Aufgaben](#4-aufgaben)
- [5. Konfiguration](#5-konfiguration)
- [6. Regelmodule](#6-regelmodule)
- [7. Fehlerbehebung](#7-fehlerbehebung)
- [8. FAQ](#8-faq)
- [9. Glossar](#9-glossar)
- [10. Support und Lizenz](#10-support-und-lizenz)
- [11. Änderungshistorie](#11-änderungshistorie)

## 1. Einleitung

### Zweck der Software

d-check prüft die **Markdown-Dokumentation** eines Repositorys auf kaputte
Referenzen: lokale Links und Bildverweise, Heading-Anker, die Linkpflicht
für Kennungen, die Referenzrichtung zwischen Dokumentklassen und weitere
Doku-Hygiene. Ein Werkzeug für die gesamte Doku-Prüfung: ein Image, ein
Update-Pfad, repo-spezifisches Verhalten per Konfiguration (`.d-check.yml`).

d-check ist ein **Lese-Werkzeug**: Es verändert das geprüfte Repository
nie und macht außer in den optionalen Modulen `external` und `sources`
(beide opt-in, nie im Default-Lauf) keine Netzwerkzugriffe. Gleiche
Eingabe liefert immer dieselbe Ausgabe.

### Zielgruppe

Dieses Handbuch richtet sich an:

- **Repo-Maintainer**, die ihre Doku lokal sauber halten wollen.
- **CI-Integratoren**, die d-check als Prüfschritt einbinden.
- **AI-Harness-Projekte und Automatisierung**, die einen verlässlichen,
  maschinenlesbaren Doku-Sensor brauchen.

Vorkenntnisse: Kommandozeile und Docker auf Grundniveau. Kein Go nötig.

### Voraussetzungen

- **Docker** (empfohlener Weg) oder die Fähigkeit, ein OCI-Image zu ziehen.
- Ein Repository mit Markdown-Dateien.
- Optional eine Konfigurationsdatei `.d-check.yml` in der Repo-Wurzel.

## 2. Installation und Zugriff

### Docker-Image (empfohlen)

d-check wird als Container-Image über die GitHub Container Registry (GHCR)
verteilt. Es braucht keine Installation — Sie ziehen und starten das Image:

```bash
docker pull ghcr.io/pt9912/d-check:v0.94.0
```

Das Image läuft als Nicht-root-Prozess; ein **read-only**-Mount des
Repositorys genügt, weil d-check nie schreibt.

**Plattformen.** Jeder Tag ist ein Multi-Plattform-Image für `linux/amd64` und
`linux/arm64`; Docker wählt die Variante Ihres Rechners selbst. Auf Apple Silicon
(Docker Desktop) und auf arm64-Linux läuft d-check damit ohne Emulation.

**Zweiter Bezugsweg — Docker Hub, seit v0.67.0.** Dasselbe
Bild wird zusätzlich als `docker.io/pt9912/d-check` gespiegelt — **kein zweiter
Bau**: der Spiegel ist eine Kopie, und der **Index**-Digest ist auf beiden
Registries gleich
([`DC-FA-DIST-002`](../../spec/lastenheft.md#dc-fa-dist-002--docker-hub-spiegel)).
Ein Digest-Pin gilt deshalb für beide Registries. GHCR bleibt die Quelle;
Docker Hub folgt ihr.

```bash
docker pull pt9912/d-check:v0.94.0
```

### Versionen und Tags

- `:v0.94.0` — eine feste Version (empfohlen für reproduzierbare Läufe; die jeweils
  aktuelle steht in [version.md](../../version.md#aktuell)).
- `:latest` — die jeweils neueste **stabile** Version. Vorabversionen
  (Prereleases, z. B. `v1.0.0-rc1`) erhalten **kein** `:latest`; für
  CI-Pipelines pinnen Sie ohnehin auf eine feste Version oder den Digest
  (Komfort-Einstieg, nicht für reproduzierbare Läufe).

Für vollständig reproduzierbare CI-Läufe pinnen Sie auf den Image-Digest
(in den Release-Notes je Version angegeben):

```bash
docker run --rm -v "$PWD:/repo:ro" \
  ghcr.io/pt9912/d-check@sha256:93734a1b3deb9c2c30195b84ba53e78a110e6b66de32cbdcc9b4f7968b49faf0
```

Welche Version ein Image trägt, zeigt die Option `--version`: eine Zeile
`d-check <version>` auf stdout, Exit-Code 0. Sie braucht keinen Mount und liest
das Repository nicht; bei einem Release ist `<version>` die Nummer des Tags ohne
führendes `v`.

### Native Nutzung

Das ausgelieferte Binary ist statisch und liegt im Image unter `/d-check`.
Der unterstützte und dokumentierte Weg ist der Container-Aufruf; ein
nativer Aufruf verhält sich byte-identisch (das wird vor jeder
Veröffentlichung je Plattform geprüft).

## 3. Erste Schritte

### Schneller Einstieg

Prüfen Sie das aktuelle Verzeichnis:

```bash
docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:v0.94.0
```

d-check mountet Ihr Repository nach `/repo` und prüft es. Eine typische
Ausgabe bei sauberer Doku:

```text
d-check: 42 Datei(en) geprüft, 0 Befund(e)
```

Bei kaputten Referenzen meldet d-check je einen Befund pro Zeile und endet
mit Exit-Code 1:

```text
docs/anleitung.md:12	fehlt.md	target-missing	Linkziel existiert nicht
d-check: 42 Datei(en) geprüft, 1 Befund(e)
```

Jede Befund-Zeile hat das Format `Datei:Zeile  Ziel  Grund-Code`. Trägt der
Befund eine **Erläuterung**, folgt sie als **vierte** tab-getrennte Spalte —
wie oben. Ein Befund bleibt dabei **eine** Zeile, und die ersten drei Felder
bleiben, wie sie waren: wer die Ausgabe auf Tab trennt und Feld 1–3 liest,
liest weiter dasselbe. Ein Befund ohne Erläuterung ist dreispaltig.

### Grundkonzepte

- **Regelmodule:** Die Prüfung ist in Module gegliedert. Standardmäßig
  laufen `links` und `anchors`; weitere Module schalten Sie bei Bedarf zu
  (siehe [Abschnitt 6](#6-regelmodule)).
- **Exit-Codes:** `0` = keine Befunde, `1` = mindestens ein Befund,
  `2` = Nutzungs- oder Umgebungsfehler. CI bricht bei `1` und `2` ab.
- **Ausgabe-Trennung:** Befunde stehen auf **stdout**, die Zusammenfassung
  und Meldungen auf **stderr**. So lassen sich Befunde sauber
  weiterverarbeiten.
- **Read-only:** d-check schreibt nie ins Repository. Selbst die
  Reparatur-Funktion gibt nur einen Patch aus, den Sie selbst anwenden.
- **Markdown-Grammatik (CommonMark/GFM):** d-check liest Ihre Dateien wie ein
  gängiger Renderer. Fenced-Code — Blöcke aus drei Backticks oder drei Tilden
  (`~~~`) — überspringen **alle** Module. Eine Feinheit von CommonMark: öffnet
  eine Backtick-Fence-Zeile ihren Block mit einer Infozeile, die selbst noch
  einen **Backtick** enthält, ist sie **kein** Block-Öffner, sondern Fließtext —
  Links und Kennungen darauf und dahinter werden geprüft. So bleibt ein
  erklärender Satz *über* einem Codeblock, der dessen Sprache in Backticks nennt,
  sichtbar. Für
  Tilden-Fences gilt die Ausnahme nicht.

## 4. Aufgaben

Jede Aufgabe nennt Ziel, Voraussetzung, Vorgehen und das erwartete
Ergebnis.

### 4.1 Die Dokumentation eines Repos prüfen

**Ziel:** kaputte lokale Links und Heading-Anker finden.
**Voraussetzung:** Docker; ein Repository im aktuellen Verzeichnis.

**Vorgehen:**

```bash
docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:v0.94.0
```

**Ergebnis:** Exit-Code 0 und „0 Befund(e)" bei sauberer Doku; sonst die
Befund-Zeilen und Exit-Code 1.

**Hinweise:** Geprüft werden standardmäßig `docs/`, `spec/` und alle
`*.md` direkt in der Repo-Wurzel. Build- und Fremdverzeichnisse (z. B.
`.git`, `node_modules`) werden immer übersprungen.

### 4.2 d-check in CI einbinden

**Ziel:** die Doku-Prüfung als CI-Schritt erzwingen.
**Voraussetzung:** eine CI, die Docker-Container ausführen kann.

**Vorgehen** (Beispiel als Shell-Schritt):

```bash
docker run --rm --network none -v "$PWD:/repo:ro" \
  ghcr.io/pt9912/d-check:v0.94.0
```

**Ergebnis:** Der Schritt ist grün bei Exit-Code 0 und rot bei 1 oder 2 —
die CI bricht bei kaputten Referenzen ab.

**Hinweise:** `--network none` ist sinnvoll, solange kein Netz-Modul
(`external` oder `sources`) aktiv ist (d-check braucht dann kein Netz). Pinnen Sie für
reproduzierbare Läufe auf den Image-Digest (siehe
[Abschnitt 2](#2-installation-und-zugriff)).

**Repositorys, denen Sie nicht trauen:** d-check traut dem geprüften
Repository und ist kein Prüfer dagegen. Dessen `.d-check.yml` kann die
Netz-Module einschalten; symbolische Links und konfigurierte Pfade können
Dateien außerhalb lesen lassen, Teile davon erscheinen in den Befunden; und
Steuerzeichen aus dem Repository erreichen die Ausgabe. **Ein grüner Lauf sagt
dort nichts:** Das Repository kann die Prüfung selbst abschalten. Wer ein fremdes
Repository trotzdem prüft, begrenzt den
Schaden über den Aufruf: `--network none`, nur das Repository und nur lesend
einhängen, keine Zugangsdaten in den Container geben (auch nicht unter
`.git/`), den Arbeitsspeicher begrenzen und die Ausgabe wie fremden Text
behandeln. Das verkleinert den Schaden, es schließt ihn nicht aus.

### 4.3 Eine Konfiguration anlegen

**Ziel:** eine `.d-check.yml` als Startgerüst erzeugen.
**Voraussetzung:** keine.

**Vorgehen:**

```bash
docker run --rm ghcr.io/pt9912/d-check:v0.94.0 --print-config > .d-check.yml
```

**Ergebnis:** Eine kommentierte `.d-check.yml` im aktuellen Verzeichnis.

**Hinweise:** `--print-config` liest das Repository **nicht** und schreibt
selbst nichts — es gibt nur das Gerüst auf stdout aus; die Umleitung
(`>`) legt die Datei an. Das Gerüst dokumentiert die verfügbaren Module
und Optionen als Kommentare.

### 4.4 Eine Konfiguration aus dem Repo vorschlagen lassen

**Ziel:** Kennungs-Muster (Modul `ids`) automatisch aus den Quellen
ableiten, in denen Kennungen definiert sind.
**Voraussetzung:** Dokumente, die Kennungen als Überschriften definieren.

**Vorgehen** (Quellen kommagetrennt):

```bash
docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:v0.94.0 \
  --suggest-config spec/,docs/plan/adr/ > .d-check.yml
```

**Ergebnis:** Ein vorgeschlagenes Gerüst auf stdout mit abgeleiteten
`ids`-Mustern und den opt-in-Modulen, die im Repo echtes Signal liefern.

**Hinweise:** Der Vorschlag ist beratend — prüfen und verengen Sie ihn.
d-check liest dabei nur, es schreibt nichts.

**Harness-Vorlage (`ai-harness` / `ai-harness-init`):** Für ein Repo nach
dem ai-harness-course-Standard liefern zwei reservierte Quellen ein fertiges
Gerüst — ohne die Quellen einzeln aufzulisten. Welche Sie nehmen, hängt von Ihrer
Ausgangslage ab:

- **Frisches Repo → `ai-harness-init`** (Voll-Kanon, alle Blöcke aktiv).
  Das ist Ihr Zielbild: legen Sie die Struktur an (`spec/`,
  `docs/plan/adr/`, …), dann läuft d-check.

  ```bash
  docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:v0.94.0 \
    --suggest-config ai-harness-init > .d-check.yml
  ```

- **Bestehendes Repo → `ai-harness`** (repo-bewusst): nur Pfade, die Ihr
  Repo schon hat, sind aktiv; fehlende erscheinen auskommentiert mit
  Hinweis (Ihre TODO-Liste). Läuft sofort.

  ```bash
  docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:v0.94.0 \
    --suggest-config ai-harness > .d-check.yml
  ```

Beide sind beratend und kombinierbar mit echten Quellen (z. B. `ai-harness`
zusätzlich zu `spec/lastenheft.md`).

Das Gerüst enthält die kanonischen `ids`-Muster, die `matrix`-Referenzrichtung
und das **fixe Standard-Modulset** (`links`, `anchors`, `ids`, `matrix`,
`codepaths`, `spans`, `hostpaths`) samt einem **repo-bewussten `planning`-Block**
(aktiv, sobald die Roadmap existiert). Situative Module ohne ableitbare
Konfiguration bleiben aus — `vcs`/`commits` (die eine Commit-Range brauchen)
liefert `--print-mk` als Makefile-Target, den Rest listet `--print-config`.

**Kennungs-Präfix (`--id-prefix`):** Das Anforderungs-`ids`-Muster ist
projektspezifisch — nur sein Präfix wechselt pro Repo (d-check: `DC`,
a-check: `AC`, …). Geben Sie es mit `--id-prefix` an:

```bash
docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:v0.94.0 \
  --suggest-config ai-harness-init --id-prefix AC > .d-check.yml
```

Im Modus `ai-harness` wird das Präfix **ohne** `--id-prefix` aus dem
vorhandenen `spec/lastenheft.md` abgeleitet (mehrere verschiedene Präfixe ⇒
Fehler — dann `--id-prefix` setzen). Ohne Angabe **und** ohne Ableitung
(typisch `ai-harness-init` im leeren Repo) erscheint ein markierter
Platzhalter `<PREFIX>` mit `# TODO` — **kein** stilles `DC-`; ersetzen Sie
ihn durch Ihr Projekt-Präfix.

**Randbedingungs-Kennungen (`-RB-`):** Führt Ihr Lastenheft neben
`-FA-`/`-QA-` auch eine dritte Kennungsreihe `<PREFIX>-RB-<NN>`
(Randbedingungen), erkennt der `ai-harness`-Modus (ohne `--id-prefix`) sie
bei der Präfix-Ableitung **und** nimmt sie ins erzeugte Anforderungs-Muster
auf — nur dann, sonst bleibt das Muster unverändert. Ein Repo ohne
`-RB-`-Kennung ist von dieser Erweiterung nicht betroffen; `--id-prefix`
und `ai-harness-init` lesen das Lastenheft dafür nicht.

### 4.5 Regelmodule zu- und abschalten

**Ziel:** ein Modul aktivieren oder deaktivieren.
**Voraussetzung:** keine.

**Vorgehen** (Optionen sind wiederholbar; Kommandozeile schlägt
Konfiguration):

```bash
docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:v0.94.0 \
  --enable ids --disable anchors
```

**Ergebnis:** Nur die gewünschten Module laufen.

**Hinweise:** Dauerhaft schalten Sie Module in der `.d-check.yml`
(`modules: [...]`). Ein unbekannter Modulname endet mit Exit-Code 2 und
einer Liste gültiger Namen.

### 4.6 Kennungs-Linkpflicht prüfen (Modul `ids`)

**Ziel:** sicherstellen, dass nackte Kennungen (z. B. ADR- oder
Anforderungs-Nummern) im Fließtext als Link auf ihre Definition
ausgeführt sind.
**Voraussetzung:** `ids` aktiv und Muster konfiguriert (siehe
[Abschnitt 5](#5-konfiguration)).

**Vorgehen:**

```bash
docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:v0.94.0 \
  --enable ids
```

**Ergebnis:** Jede nackte, unverlinkte Kennung wird als `id-unlinked`
gemeldet.

**Hinweise:** Ausnahmen steuern Sie je Muster über `exempt-paths` (Globs)
oder zeilenweise über den Marker `d-check:ignore` in einem
HTML-Kommentar.

### 4.7 Referenzrichtung prüfen (Modul `matrix`)

**Ziel:** erzwingen, dass Referenzen nur in erlaubter Richtung zwischen
Dokumentklassen zeigen (z. B. Spezifikation nicht „abwärts" auf
Architekturentscheidungen) und nicht auf abgelöste Dokumente.
**Voraussetzung:** `matrix` aktiv, Klassen und Regeln konfiguriert.

**Vorgehen:**

```bash
docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:v0.94.0 \
  --enable matrix
```

**Ergebnis:** Verbotene Klassen-Referenzen erscheinen als
`matrix-forbidden`, Referenzen auf Dokumente mit verbotenem Status (etwa
abgelöst) als `matrix-inactive`.

**Auch *innerhalb* einer Klasse eine Rangfolge erzwingen (`order`/`direction`).**
Manchmal sollen selbst Dokumente **derselben** Klasse nicht „abwärts" verweisen —
etwa das Lastenheft nicht auf Spezifikation oder Architektur, obwohl alle drei
die Klasse `spec` sind. Geben Sie der Klasse dazu eine Rangfolge `order`
(Pfad-Globs, **autoritativste Schicht zuerst**) und `direction: no-downward`:

```yaml
matrix:
  classes:
    - name: spec
      paths: [spec/lastenheft.md, spec/specification.md, spec/architecture.md]
      order: [spec/lastenheft.md, spec/specification.md, spec/architecture.md]
      direction: no-downward
```

d-check prüft dann auch klasseninterne Referenzen: der Rang einer Datei ist ihr
erster passender `order`-Glob; ein Verweis von einer höher- auf eine
niederrangige Datei (auch über mehrere Stufen) erscheint als `matrix-downward`
(Dateien ohne `order`-Treffer sind rangfrei und werden nicht geprüft). `order`
und `direction` gehören zusammen — eines ohne das andere (oder ein unbekannter
`direction`-Wert) ist ein Konfigurationsfehler (Exit 2), damit eine
Richtungsregel nie still wirkungslos ist. Ohne beide Felder verhält sich
`matrix` unverändert.

**Auch bare ID-Tokens im Fließtext als Referenz prüfen (`token`).** Eine Referenz
muss kein Markdown-Link sein — eine Slice-Kennung, die **roh** im Text eines ADR
steht, ist ebenso eine Referenz, die `matrix` standardmäßig aber nicht sieht.
Damit solche Tokens erfasst werden, geben Sie der Klasse ein `token`-Regex; für
eine **erlaubte** Ausnahme (etwa „verifiziert in slice-042" als reinen
Verifikations-Zeiger, keine Entscheidungsgrundlage) setzen Sie den Marker
`<!-- d-check:status-provenance -->` auf dieselbe Zeile:

```yaml
matrix:
  classes:
    - {name: adr, paths: ["docs/plan/adr/[0-9]*.md"]}
    - name: slice
      paths: ["docs/plan/planning/**/slice-*.md"]
      token: 'slice-\d{3}'                       # Slice-Kennung im Text erkennen
  rules:
    - {from: adr, to: slice, allow: false}       # ADR nennt Slice nur als Provenance
  exempt-paths: ["docs/plan/adr/0001-*.md"]      # Alt-Dateien ganz ausnehmen
```

`matrix` behandelt dann ein solches Token im Körper eines Dokuments einer
anderen Klasse als Referenz, auf die dieselbe Regel greift (Token in
Markdown-Links und Fenced-Code zählen nicht) — eine verbotene Kante meldet
`matrix-forbidden`. `exempt-paths` (Globs) nimmt **ganze Dateien** von der
`matrix`-Prüfung aus — nützlich, um unveränderliche Bestandsdokumente zu
grandfathern. Ein nicht kompilierbares `token`-Regex ist ein
Konfigurationsfehler (Exit 2); ohne `token` verhält sich `matrix` unverändert.

**Eine sonst verbotene Token-Referenz auf die eigene Instanz zulassen
(`allow-if-same-id`).** Manchmal ist eine verbotene Token-Referenz harmlos,
weil Quelle und Ziel **dieselbe Instanz** sind — ein Slice, der seinen
eigenen Review-Report zitiert (beide wandern gemeinsam ins selbe
Wellen-Archiv) —, während dieselbe Kante auf eine **fremde** Instanz (etwa
eine andere, ggf. bereits archivierte) ein reales Risiko bleibt. Setzen Sie
dazu `allow-if-same-id: true` auf der Regel:

```yaml
matrix:
  classes:
    - name: slice
      paths: ["docs/plan/planning/**/slice-*.md"]
      token: 'slice-(\d{3})'
    - name: review
      paths: ["docs/reviews/**/review-slice-*.md"]
      token: 'review-slice-(\d{3})'
  rules:
    - {from: slice, to: review, allow: false, allow-if-same-id: true}
```

d-check nutzt dann das **bereits vorhandene** `token`-Regex der beteiligten
Klassen zweifach: wie gewohnt gegen den Fließtext (Fund-Erkennung) und
zusätzlich gegen den repo-wurzel-relativen Pfad der Quelldatei
(Instanz-Ermittlung). Trägt das Regex genau eine Capture-Gruppe, ist ihr
Wert die Instanz-ID; stimmen Quell- und Ziel-ID überein (getrimmt,
case-sensitiv), wird der Fund ausgenommen. Die Ausnahme wirkt
**ausschließlich** auf die Token-Form von `matrix-forbidden` — Link-Referenzen
und `matrix-inactive` bleiben unberührt. Trägt eine beteiligte Klasse kein
`token` mit genau einer Capture-Gruppe, ist `allow-if-same-id: true` ein
Konfigurationsfehler (Exit 2); ohne das Feld verhält sich `matrix`
unverändert.

### 4.8 Externe Links prüfen (Modul `external`)

**Ziel:** die Erreichbarkeit externer (HTTP-)Links prüfen.
**Voraussetzung:** Netzwerkzugang; `external` ausdrücklich aktiviert.

**Vorgehen** (ohne `--network none`, da Netz gebraucht wird):

```bash
docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:v0.94.0 \
  --enable external
```

**Ergebnis:** Nicht erreichbare Links erscheinen als `external-status`,
Zeitüberschreitungen als `external-timeout`, zu viele Weiterleitungen als
`external-redirects`.

**Hinweise:** `external` und `sources` sind die **einzigen** Module, die
Netzwerkverbindungen öffnen (beide opt-in, nie im Default-Lauf; siehe
[Abschnitt 5](#5-konfiguration) zum Content-Pin `sources`). Ohne eines davon
bleibt d-check vollständig netzlos.

### 4.9 Befunde verstehen — Diagnose-Modus (`--doctor`)

**Ziel:** Befunde erklärt und nach Datei gruppiert lesen, mit konkreten
Fix-Vorschlägen.
**Voraussetzung:** keine.

**Vorgehen:**

```bash
docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:v0.94.0 \
  --enable ids --doctor
```

**Ergebnis:** Statt der knappen Befund-Zeilen erscheint eine Diagnose:

```text
d-check Diagnose — 1 Befund(e) in 1 Datei(en):

docs/anleitung.md
  Z. 12 · Kennung im Fließtext ohne Markdown-Link auf ihre Definition [ids]
      Stelle: ADR-0007
      Hinweis: Kennung ohne Link auf ihre Definition
      Fix-Kandidat: ADR-0007 → [`ADR-0007`](plan/adr)
        (Kennung als Markdown-Link auf ihre Definition (docs/plan/adr/) ausführen; Anker ggf. ergänzen)
```

**Hinweise:** Die `Hinweis:`-Zeile trägt die **Erläuterung** des Befunds — bei
den meisten Modulen eine feste Meldung, bei `structure` der selbst verfasste
`hint`. Sie ist die Gegengröße zum **Fix-Kandidaten**: jene ist geschrieben,
dieser abgeleitet. **Bei manchen Modulen deckt sie sich fast wörtlich mit dem
Grund-Klartext** — im Beispiel oben. Die knappe Befund-Zeile hat keinen
Klartext; dort ist die Erläuterung die einzige Erklärung. `--doctor` ist read-only und gibt nur auf stdout aus. Mit
zusätzlichem `--json` wird dieselbe Diagnose **maschinenlesbar**
ausgegeben (siehe unten). Nicht mit `--repair` kombinierbar (sonst
Exit-Code 2). Einen Fix-Kandidaten gibt es nur dort, wo er **eindeutig**
ableitbar ist.

**Maschinenlesbare Diagnose (`--doctor --json`):** Statt der Prosa ein
JSON-Dokument wie bei `--json` (Abschnitt 4.11),
dessen `findings` je Eintrag zusätzlich `reasonText` (Grund-Klartext) und
`fixCandidate` (`{original, replacement, note}` oder `null`) tragen:

```bash
docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:v0.94.0 \
  --enable ids --doctor --json
```

```json
{
  "findings": [
    {
      "file": "docs/anleitung.md",
      "line": 12,
      "rule": "ids",
      "target": "ADR-0007",
      "reason": "id-unlinked",
      "reasonText": "Kennung im Fließtext ohne Markdown-Link auf ihre Definition",
      "fixCandidate": {
        "original": "ADR-0007",
        "replacement": "[`ADR-0007`](plan/adr)",
        "note": "Kennung als Markdown-Link auf ihre Definition (docs/plan/adr/) ausführen; Anker ggf. ergänzen"
      }
    }
  ],
  "summary": { "filesChecked": 1, "findingCount": 1 },
  "exitCode": 1
}
```

`fixCandidate` ist `null`, wo kein Fix eindeutig ableitbar ist (nicht
weggelassen — das `null` ist die Aussage „kein eindeutiger Fix").

**Die drei Ausgaben im Vergleich:**

| Aufruf            | stdout                                                     | wofür                                        |
| ----------------- | ---------------------------------------------------------- | -------------------------------------------- |
| `--json`          | JSON: knappe Befunde (`findings`/`summary`/`exitCode`)     | CI/Maschine, reine Befundliste               |
| `--doctor`        | Prosa: gruppierte Diagnose mit Klartext + Fix-Kandidaten   | Mensch, zum Verstehen                        |
| `--doctor --json` | JSON: Befunde zusätzlich mit `reasonText` + `fixCandidate` | Maschine, die die Diagnose weiterverarbeitet |

Dieselben maschinenlesbaren Varianten gibt es als **YAML** (`--yaml` bzw.
`--doctor --yaml`) — gleiche Struktur, nur YAML statt JSON.

### 4.10 Befunde als Patch beheben (`--repair`)

**Ziel:** behebbare Befunde als anwendbaren Patch ausgeben.
**Voraussetzung:** `git` zum Anwenden des Patches.

**Vorgehen** (Patch erzeugen, sichten, anwenden, aufräumen):

```bash
docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:v0.94.0 \
  --enable ids --repair > fix.patch
# fix.patch sichten (besonders bei --repair-broad), dann anwenden:
git apply fix.patch
rm fix.patch
```

**Ergebnis:** Ein `git apply`-kompatibler unified diff auf stdout. d-check
selbst schreibt nichts — Sie wenden den Patch an.

**Was `--repair` behebt** (alle anderen Befundarten bleiben Befund):

| Befundart                                                                                                                                                                                                                     | Reparatur                                                                                                                                                                       | Stufe                    |
| ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------ |
| `id-unlinked`                                                                                                                                                                                                                 | nackte Kennung → Markdown-Link auf ihre Definition; nur **nackte Prosa**-Vorkommen (Inline-Code oder bereits verlinkt bleiben unangetastet)                                     | konservativ (`--repair`) |
| `target-missing`                                                                                                                                                                                                              | Link → **verschobene** Markdown-Datei gleichen, im Repo **eindeutigen** Namens; **keine** Umbenennung (anderer Name), keine Nicht-Markdown-Ziele, mehrdeutige Namen → kein Edit | breit (`--repair-broad`) |
| `anchor-missing`, `repo-escape`, `symlink`, `codepath-missing`, `matrix-inactive`, `matrix-forbidden`, `external-status`, `external-timeout`, `external-redirects`, `span-unclosed`, `span-nested-link`, `fence-unclosed`, `closure-note-placeholder`, `closure-note-ambiguous`, **jeder** `section-*`, `hostpath-forbidden` | — kein Auto-Fix, von Hand beheben                                                                                                                                               | —                        |

**Hinweise:**

- Best-Guess-Reparaturen der breiten Stufe (`--repair-broad`) sind
  **review-pflichtig**; ihre Markierung erscheint auf **stderr**, damit der
  Patch auf stdout `git apply`-rein bleibt. Lesen Sie den Patch vor dem
  Anwenden.
- Nicht reparierte Befundarten erscheinen weiter in der normalen Ausgabe
  bzw. unter `--doctor` (mit Klartext-Grund, aber ohne Fix-Kandidat) und
  sind von Hand zu beheben.
- Nicht mit `--json` oder `--doctor` kombinierbar.
- **`fix.patch` ist temporär:** nach dem Anwenden löschen
  (`rm fix.patch`) — sonst bleibt die Datei im Repo liegen und kann
  versehentlich mitcommittet werden. Die Pipe-Variante unten kommt ganz
  ohne Zwischendatei aus.
- **Einzeiler (Pipe):** Weil der Patch auf stdout und nur
  Markierung/Zusammenfassung auf stderr gehen, können Sie direkt pipen:

  ```bash
  docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:v0.94.0 \
    --enable ids --repair | git apply
  ```

  Das umgeht aber die Sichtprüfung. Bei `--repair-broad`
  (review-pflichtig) und in CI-Shells mit `set -o pipefail` — dort lässt
  der Befund-Exit-Code 1 die Pipe scheitern, obwohl `git apply` ok war —
  ist die Datei-Variante (oben) die bessere Wahl.

### 4.11 Maschinenlesbare Ausgabe (`--json` / `--yaml`)

**Ziel:** Befunde automatisiert weiterverarbeiten.
**Voraussetzung:** keine.

**Vorgehen:**

```bash
docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:v0.94.0 --json
```

**Ergebnis:** Ein JSON-Dokument auf stdout mit den Feldern `findings`,
`summary` und `exitCode`:

```json
{
  "findings": [
    { "file": "docs/anleitung.md", "line": 12, "target": "fehlt.md", "rule": "links", "reason": "target-missing", "message": "Linkziel existiert nicht" }
  ],
  "summary": { "filesChecked": 42, "findingCount": 1 },
  "exitCode": 1
}
```

**Dasselbe als YAML (`--yaml`):** identische Struktur, nur YAML statt JSON
(`--json` und `--yaml` schließen sich gegenseitig aus):

```bash
docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:v0.94.0 --yaml
```

<!-- d-check-test:not-config: --yaml-Ausgabe-Beispiel, kein .d-check.yml-Input -->
```yaml
findings:
  - file: docs/anleitung.md
    line: 12
    target: fehlt.md
    rule: links
    reason: target-missing
    message: Linkziel existiert nicht
summary:
  filesChecked: 42
  findingCount: 1
exitCode: 1
```

**Hinweise:** Mit `--json` oder `--yaml` enthält stdout ausschließlich das
Dokument. Auch `--doctor --json` bzw. `--doctor --yaml` geben die Diagnose
maschinenlesbar aus (je Eintrag zusätzlich `reasonText`/`fixCandidate`,
siehe Abschnitt 4.9).

### 4.12 Anforderungs-Abdeckung prüfen — Traceability-Matrix (`--trace`)

**Ziel:** sehen, welche Anforderung von welchen Architekturentscheidungen
(ADRs), Umsetzungs-Slices und kuratierten Coverage-Quellen referenziert wird —
und welche Anforderung niemand abdeckt (`WAISE`; die genaue Bedeutung steht
unten im Ergebnis).
**Voraussetzung:** ein Repo nach Harness-Konvention (Anforderungen im
Lastenheft, ADRs unter `docs/plan/adr/`, Slices unter `docs/plan/planning/`).

**Unterstützte Definitionssyntax:** Standardmäßig erkennt `--trace` eine
Anforderung aus einer ATX-Markdown-Überschrift (`#` bis `######`, außerhalb von
Fenced-Code-Blöcken). Die ID muss das **erste vollständige Token** der
Überschrift sein und als Ganzes auf `trace.requirements.id-pattern` passen:

```markdown
### F-1 — Repository-Struktur

Das Repository MUSS alle Hauptbestandteile enthalten.
```

Im Defaultformat `headings` gelten Tabellenzeilen, Listen, Fließtext und
Setext-Überschriften nicht als Anforderungsdefinition. Eine angepasste ID-Regex
ändert nur die zulässige Kennungsgestalt, **nicht** diese Dokumentgrammatik.
Beispielsweise definiert dieser verbreitete Brownfield-Bestand ohne weitere
Formatkonfiguration keine Anforderung:

```markdown
| ID  | Modalität | Anforderung                                      |
| --- | ---------- | ------------------------------------------------ |
| F-1 | Muss       | Das Repository enthält alle Hauptbestandteile. |
```

Ein tabellarisches Lastenheft (`format: table` mit Spalten-Bindung) und die
Sonderfälle der Tabellen-Grammatik (Tabellengrenze, Direktiven-Marker in einer
Zeile) sind **Konfiguration**; die Felder, Regeln und Fehlerbilder stehen in §5.

**Vorgehen:**

```bash
docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:v0.94.0 --trace
```

**Ergebnis:** eine Markdown-Tabelle auf stdout — je Anforderung Titel,
referenzierende ADRs, referenzierende Slices und eine Status-Spalte. `WAISE`
bedeutet exakt: **weder eine Slice- noch eine konfigurierte Coverage-Referenz**.
Eine ADR-Referenz allein verhindert den Waisenstatus nicht:

```text
# Requirements Traceability Matrix

| Anforderung   | Titel                            | ADRs | Slices    | Status |
| ------------- | -------------------------------- | ---- | --------- | ------ |
| DC-FA-CLI-009 | Requirements Traceability Matrix | —    | slice-036 | ok     |
| DC-FA-CLI-010 | Makefile-Fragment ausgeben       | —    | slice-038 | ok     |

2 Anforderung(en), 0 Waise(n).
```

**Hinweise:** `--trace` ist read-only und arbeitet nur auf der Doku
(Lastenheft/ADRs/Planning) — keine Code-Prüfung. Mit `--trace --json` bzw.
`--trace --yaml` kommt dieselbe Matrix maschinenlesbar (`requirements` mit
`id`/`title`/`adrs`/`slices`, konditional `coverage` und `modality`, sowie
`orphan`; auf Matrix-Ebene `total`/`orphans` und — bei aktivem
`trace.cross-consistency` **mit** Differenzen — `crossConsistency` mit
`requirement`/`artifact`/`direction`/`file`/`line`). Standardmäßig ist `--trace`
**advisory** (Exit 0, auch bei Waisen). Für ein **Gate** ergänzen Sie
`--require-complete`: Ohne aktive `modality` gatet jede Waise; mit aktiver
`modality` gaten nur Waisen der in `require-levels` gelisteten Stufen. Mindestens
eine so gatende Waise ergibt Exit 1 (die Matrix bleibt unverändert auf stdout).
Ohne `--trace` ist `--require-complete` ein Nutzungsfehler (Exit 2).

**Andere Repo-Konvention / tabellarisches Lastenheft.** Folgt Ihr Repo einer
anderen Kennungs-/Dateikonvention oder pflegt es ein tabellarisches Lastenheft,
passen Sie die Quell-Achsen (`trace.requirements` — auch als Liste mehrerer
Quellen für ein Lastenheft mit Überschriften **und** Tabellen —, `format: table`,
`table.*`, je Referenzklasse `adrs`/`slices`) in `.d-check.yml` an. Alle Felder,
Migrationswege und Fehlerbilder stehen in §5.

### 4.13 Abdeckung aus einer kuratierten Matrix mitzählen (`trace.coverage`)

**Ausgangslage:** Die Abdeckung mancher Anforderungen liegt nicht in ADRs oder
Slices, sondern in einer **kuratierten Matrix** (z. B. einer ausgelagerten
Traceability-Datei). Der Referenz-Scan kennt sie nicht und zählt diese
Anforderungen fälschlich als Waisen.
**Ziel:** die kuratierte Deckung als eigene Dimension mitzählen, damit nur
wirklich ungedeckte Anforderungen als Waise erscheinen.

**Vorgehen:** den opt-in `trace.coverage`-Block auf die kuratierte(n) Datei(en)
richten — er liest sie als **eigene Coverage-Spalte** ein (range-aware,
abschnitts-gescopt):

```yaml
trace:
  requirements:
    id-pattern: 'GG-[A-Z][A-Z0-9]*-\d{3}'
  coverage:
    - files: [docs/plan/traceability.md]   # EXPLIZITE Dateien (keine dir/pattern)
      label: Trace                          # Owner-Kennung in der Coverage-Spalte
      ranges: true                          # AAA..BBB + AAA/BBB expandieren
      exclude-sections: ["27.1.1 Anforderungen ohne Design-Artefakt"]  # voller Heading-Text!
```

**Ergebnis:** eine zusätzliche **Coverage**-Spalte in der RTM. Eine Anforderung
ist jetzt nur noch **Waise**, wenn sie **weder** ein Slice **noch** eine
Coverage-Quelle deckt; `--require-complete` gatet entsprechend. Ohne
`trace.coverage` bleibt die RTM byte-identisch. Die Felder, die zugesagten
Range-/Aufzählungs-Notationen und die Fehlerbilder (fehlende `files`-Datei,
leeres `label`, Sektion ohne Treffer, ungültige Range) stehen in §5.

### 4.14 Nur MUSS-Anforderungen als Gate erzwingen (`trace.requirements.modality`)

**Ausgangslage:** Ihre Anforderungen tragen RFC-2119-Modalität (MUSS/SOLLTE/KANN)
im Text, aber nicht jede unerfüllte Anforderung soll ein Gate brechen — eine
offene KANN-Anforderung ist kein Release-Blocker.
**Ziel:** nur Waisen der Stufe **MUSS** zum Fehler machen, SOLLTE/KANN advisory
lassen.

**Vorgehen:** den opt-in `modality`-Block aktivieren — er klassifiziert jede
Anforderung (DE+EN-Modalverb-Defaults) und zeigt die Stufe in einer eigenen
**Modality**-Spalte:

```yaml
trace:
  requirements:
    id-pattern: 'GG-[A-Z][A-Z0-9]*-\d{3}'
    modality: {}          # {} = Built-in DE+EN-Defaults; require-levels [must]
```

**Ergebnis:** eine eigene **Modality**-Spalte, und `--require-complete` bricht
**nur** bei Waisen der `require-levels`-Stufen (Default `[must]`) —
SOLLTE/KANN/`unknown` bleiben advisory. Ohne `modality` bleibt die RTM
byte-identisch. **Wichtig:** ein `unknown` unter `require-levels: [must]` gatet
**nicht** — ein echtes MUSS mit unaufgeführtem Verb entkäme so dem Gate; prüfen
Sie die Spalte und ergänzen ggf. `levels` oder setzen strikt
`require-levels: [must, unknown]`. Die Klassifikations-Mechanik (Trefferwahl,
Body- vs. Tabellenspalten-Quelle), die Keyword-Konfiguration und die weiteren
Fail-closed-Fälle stehen in §5.

### 4.15 Prüfen, ob Ihre RTM-Tabelle noch zum Design passt (`trace.cross-consistency`)

**Ausgangslage:** Sie pflegen Anforderung→Design an **zwei** Orten — einer
kuratierten RTM-Tabelle (je Anforderung die Design-Artefakte) und am Design
selbst (je Artefakt eine `Bezug`-Spalte mit seinen Anforderungen). Beide sollen
dasselbe sagen. Nach ein paar Monaten sagen sie es nicht mehr, und niemandem
fällt es auf.
**Ziel:** die Stellen finden, an denen die beiden auseinanderlaufen.

**Schritt 1 — die beiden Sichten benennen.** Sagen Sie d-check, wo sie stehen und
woran es Anforderungen und Artefakte erkennt:

```yaml
trace:
  requirements:
    id-pattern: 'GG-[A-Z]+-\d{3}'
  cross-consistency:
    forward:
      file: docs/traceability.md
      sections: ["27.1 Anforderung zu Design"]
      req-column: Anforderung
      design-column: Design-Artefakte
      design-pattern: 'GG-AR-[A-Z0-9-]+'
    backward:
      file: spec/architecture.md
      edge-column: Bezug
      req-pattern: 'GG-[A-Z]+-\d{3}'
    exclude-req: '^GG-SPEC-'
```

Die `Bezug`-Spalte allein macht eine Tabelle zur Rück-Sicht; die Artefakt-ID
nimmt d-check aus deren **erster** Spalte, weil die je Tabelle anders heißt
(`Komponente`, `Port-ID`, `Kennung`). `exclude-req` blendet Anforderungen aus,
auf die Rück-Kanten zeigen, die aber keine eigene RTM-Zeile haben (etwa eine
Spezifikations-Zwischenschicht).

**Schritt 2 — laufen lassen.** Als Gate mit `--require-complete`, sonst nur
`--trace` (dann meldet der Lauf, ändert aber den Exit-Code nicht):

```text
$ docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:v0.94.0 \
    --trace --require-complete
…
## Kreuzverweis-Konsistenz

| Anforderung | Artefakt | Richtung | Quelle |
|---|---|---|---|
| GG-ARCH-006 | GG-AR-COMP-CORE | in RTM, ohne Rück-Kante | docs/traceability.md:7 |
| GG-ARCH-006 | GG-AR-COMP-SCHED | Rück-Kante, ohne RTM-Eintrag | spec/architecture.md:7 |

2 Differenz(en).
d-check: 2 Kreuzverweis-Differenz(en) zwischen Vorwärts- und Rück-Sicht (--require-complete)
```

**Schritt 3 — die Befunde abarbeiten.** Jede Zeile nennt die Datei und Zeile, an
der Sie ansetzen, und die Richtung sagt Ihnen, **welche** Seite Sie anfassen:

- *„in RTM, ohne Rück-Kante"* — Ihre Tabelle behauptet ein Artefakt, das die
  Anforderung nicht (mehr) nennt. Meist ist die Tabelle veraltet.
- *„Rück-Kante, ohne RTM-Eintrag"* — das Design nennt die Anforderung, Ihre
  Tabelle kennt das Artefakt nicht. Meist fehlt die Tabellen-Zeile.

Im Zweifel gewinnt die **Rück-Kante**: sie steht dort, wo das Design gepflegt
wird, und wird beim Ändern mitgeführt. Die RTM-Tabelle ist der Spiegel — sie
driftet. Die `GG-SPEC-042`-Rück-Kante taucht übrigens nicht auf: sie fällt per `exclude-req` heraus. <!-- d-check:ignore -->

Die RTM oberhalb bleibt unverändert; der Abgleich ist eine **eigene** Ausgabe,
keine zusätzliche Spalte.

**Wenn Ihre Tabelle noch Prosa enthält.** Steht dort „alle Scheduler-Komponenten
(siehe Architektur)" statt konkreter IDs, meldet der Lauf schlicht *alle*
Rück-Kanten als „ohne RTM-Eintrag". Das ist kein Fehler, sondern Ihre
Arbeitsliste: Sie können die Tabelle daran entlang auf konkrete IDs umbauen.
Die vollständige Feld- und Fehlerliste steht in §5.

### 4.16 Ein Makefile-Fragment einbinden (`--print-mk`)

**Ziel:** d-check als `doc-check`-Schritt ins eigene Makefile einbinden, ohne
ein Recipe oder Skript zu kopieren — der Image-Pin bleibt bei d-check.
**Voraussetzung:** ein Projekt mit Makefile; eine eigene `.d-check.yml`.

**Vorgehen** (Fragment erzeugen, einbinden):

```bash
docker run --rm ghcr.io/pt9912/d-check:v0.94.0 --print-mk > d-check.mk
# im eigenen Makefile:  include d-check.mk
```

**Ergebnis:** ein include-bares `d-check.mk` auf stdout — eine überschreibbare
`DCHECK_IMAGE`-Variable (auf die ausgelieferte Release-Version gepinnt), die
Komfort-Variable `DCHECK_DIGEST` (sticht den Tag), `TRACE_FLAGS` und vierzehn
`##`-annotierte Targets (`doc-check`, `doc-trace`, `doc-complete`, `doc-doctor`,
`doc-repair`, `doc-immutable`, `doc-commits`, `doc-planning`, `doc-tracked`,
`doc-targets`, `doc-structure`, `doc-usage`, `doc-manual`, `doc-help`).

**Der Kopfkommentar nennt dieses Handbuch in zwei URL-Formen** — das Fragment liegt danach in Ihrem Repo, und der Kopf ist der einzige Ort, an dem die Zeiger dorthin mitfahren: die gerenderte GitHub-Seite zum Anklicken, dazu die rohe `raw.githubusercontent.com`-Form für Werkzeuge und Code-Agenten (kleinere Nutzlast, erhält Markdown-Linkziele). Beide stehen bewusst auf dem **Hauptzweig** statt auf einer Version: so können sie nicht veralten. **Der Preis gehört dazu:** pinnen Sie ein älteres Image, lesen Sie hier über Fähigkeiten, die Ihr Bild noch nicht hat — der Kopf dieses Handbuchs nennt deshalb die Software-Version, zu der es gehört.

<!-- d-check-test:not-replayable: abgekürzte Illustration (Elision mit # …), nicht die wörtliche --print-mk-Ausgabe -->
```text
# … Einbinden, Digest-Pin
#
# Benutzerhandbuch (aufgabenorientiert, deutsch):
#   https://github.com/pt9912/d-check/blob/main/docs/user/benutzerhandbuch.md
#   https://raw.githubusercontent.com/pt9912/d-check/refs/heads/main/docs/user/benutzerhandbuch.md  (roh, für Werkzeuge/Agenten)
DCHECK_IMAGE ?= ghcr.io/pt9912/d-check:v0.94.0
DCHECK_DIGEST ?=
TRACE_FLAGS ?=

ifeq ($(strip $(DCHECK_DIGEST)),)
DCHECK_REF := $(DCHECK_IMAGE)
else
DCHECK_REF := ghcr.io/pt9912/d-check@$(DCHECK_DIGEST)
endif

.PHONY: doc-check
doc-check: ## Doku-Referenzen prüfen (Befund-Gate)
	docker run --rm --network none -v "$(CURDIR):/repo:ro" $(DCHECK_REF)

.PHONY: doc-doctor
doc-doctor: ## erklärende Diagnose mit Fix-Kandidaten
	docker run --rm --network none -v "$(CURDIR):/repo:ro" $(DCHECK_REF) --doctor

.PHONY: doc-repair
doc-repair: ## Reparatur-Patch (unified diff) auf stdout, git-apply-rein
	@docker run --rm --network none -v "$(CURDIR):/repo:ro" $(DCHECK_REF) --repair

# … doc-trace, doc-complete (RTM/Gate, --trace[ --require-complete] $(TRACE_FLAGS))
# … doc-usage (--help des Werkzeugs, echo-unterdrückt, Ausgabe auf stderr)
# … doc-manual (--manual "$(MANUAL)": Handbuch und Spezifikation lesen, echo-unterdrückt, Ausgabe auf stdout)
# … doc-help (listet die doc-*-Targets über die ##-Annotationen)
```

**Hinweise:** `--print-mk` liest das Repository **nicht** und schreibt selbst
nichts (die Umleitung `>` legt die Datei an). Der eingebettete Image-Ref ist die
Version des aufrufenden d-check; für strikte Reproduzierbarkeit setzen Sie den
Digest aus den Release-Notes — `make doc-check DCHECK_DIGEST=sha256:<digest>`
(sticht den Tag) oder überschreiben den vollen `DCHECK_IMAGE`. `make doc-trace`
gibt die RTM advisory aus, `make doc-complete` als Gate (Waise ⇒ Exit 1); `make
doc-doctor` zeigt eine erklärende Diagnose, `make doc-repair > fix.patch` einen
`git apply`-reinen Reparatur-Patch, `make doc-help` listet die `doc-*`-Targets
und `make doc-usage` zeigt Aufruf und Optionen von `d-check` selbst. **Die Hilfe
erscheint dabei auf `stderr`, nicht auf stdout** — wie beim direkten Aufruf; ein
`make doc-usage > datei` fängt nichts ein und meldet trotzdem Erfolg.
`make doc-manual MANUAL=planning` gibt dagegen die Abschnitte von Handbuch und
Spezifikation des gepinnten Image, deren Überschrift „planning" nennt, auf
**stdout** aus (`--manual`, ohne Netz und ohne das Repository zu lesen) — eine
Umleitung `> datei` fängt sie. Ohne `MANUAL` endet das Target mit Exit 2: ein
leerer Begriff ist kein Treffer. Ein Begriff mit Leerzeichen bleibt einer
(`MANUAL="Closure-Notizen"`); Begriffe mit `"`, `$` oder Backtick gehören dem
Shell-Quoting von `make` — dafür rufen Sie `--manual` direkt auf.
Mit `TRACE_FLAGS=--json` werden die RTM-Targets maschinenlesbar.

### 4.17 Closure-Notizen auf Substanz prüfen (Modul `planning`)

**Ausgangslage:** Ihr Prozess verlangt zu jedem abgeschlossenen Arbeitspaket eine
Closure-Notiz. Niemand merkt, wenn eine davon ein zurückgelassenes
„_Ausstehend._" ist — der Audit-Record hat dann eine Lücke, die erst auffällt,
wenn jemand ihn braucht.

**Ziel:** ein Gate, das die **Struktur** dieser Notizen prüft: Abschnitt
vorhanden, genug Substanz, keine bekannte Floskel.
**Voraussetzung:** ein Verzeichnis mit abgeschlossenen Arbeitspaketen (Konvention
`docs/plan/planning/done/`) und eine Roadmap-Datei für das Modul `planning`.

**Vorgehen** (Prüf-Profil anlegen, Gate fahren):

```yaml
# .d-check.closure.yml
modules: []
planning:
  roadmap: docs/plan/planning/in-progress/roadmap.md
  closure:
    dir: docs/plan/planning/done
    boilerplate: ["wie geplant umgesetzt", "war ganz okay"]
```

```bash
docker run --rm --network none -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:v0.94.0 \
  --config .d-check.closure.yml --enable planning
```

**Ergebnis:** je abgeschlossenem Paket wird der erste Abschnitt geprüft, dessen
Überschrift auf `heading-pattern` passt (Default `^#{2,3} .*Closure-Notiz`) —
bis zur nächsten gleich- oder höherrangigen Überschrift:

<!-- d-check-test:not-replayable: illustrativer Befund an einem erfundenen Paket, nicht die wörtliche Ausgabe dieses Repos -->
```text
d-check: 301 Datei(en) geprüft, 1 Befund(e)
docs/plan/planning/done/slice-042-x.md:3	docs/plan/planning/done	closure-note-thin
```

Drei Grund-Codes, weil sie drei verschiedene Reparaturen verlangen:
`closure-note-missing` (Abschnitt schreiben), `closure-note-thin` (Substanz
ergänzen — Satzende-Zeichen **außerhalb** von Code-Blöcken, Schwelle
`min-sentences`, Default 4) und `closure-note-boilerplate` (Floskel ersetzen).
Davor steht ein Vorbehalt: passen **mehrere** Überschriften auf
`heading-pattern`, meldet `closure-note-ambiguous` (an der zweiten) und es wird
nicht gemessen — die Überschrift eindeutig machen.

**Was als Satz und als Floskel zählt:** Der Abschnitt wird
**einmal** bereinigt — Code-Blöcke **und** Inline-Code fallen weg —, und alle
Bedingungen lesen diesen einen Text. Ein Satzende zählt nur, wenn ihm ein
Leerzeichen oder das Zeilenende folgt; die Punkte in `0.56.0` und in einem
Link-Pfad sind damit keine Sätze mehr. Floskeln werden an **Wortgrenzen**
verglichen: `ok` trifft das eigenständige Wort, nicht *dokumentiert*. Damit sind
kurze Phrasen überhaupt erst benutzbar.

**Zwei Nebenwirkungen, die Sie kennen sollten.** Eine Floskel **in Backticks**
trifft nicht mehr — eine zitierte Floskel ist keine benutzte, aber die Regel
reicht weiter: geleert wird jeder Inline-Code-Span, auch ein unbeabsichtigter
aus zwei einzelnen Backticks im selben Absatz. Und als Wortzeichen gilt die
ASCII-Menge; ein Umlaut ist keines, eine Phrase mit angrenzendem Umlaut gilt
also als grenzständig und trifft.

Eine **vierte** Bedingung ist per Default aus und wird mit
`placeholder: true` zugeschaltet: `closure-note-placeholder` meldet den
**unausgefüllten Rumpf** einer Vorlage. Sie schließt eine Lücke, die die anderen
drei nicht sehen — `Ergebnis: <ergebnis>. Belege: <belege>.` ist syntaktisch
vollständig, erreicht die Schwelle und enthält keine Floskel.

Erkannt wird die Auszeichnungs-Form: eine öffnende Winkelklammer ohne
vorausgehendes Wortzeichen, deren Inneres **kein Whitespace** enthält — ein
Platzhalter ist ein Feldname, kein Satz. Damit bleibt technische Prosa grün:
Vergleichszeichen (`p95 < 1 s` ebenso wie die enge Form), Generics,
Winkelklammer-Linkziele, Autolinks, Adressen und HTML-Tags. **Inline-Code zählt
nicht** — dort wird Syntax gezeigt (`` `<PREFIX>` ``), und genau dort steht sie
absichtlich. Gemeldet wird der **erste** Treffer je Notiz, an seiner Zeile.

**Zwei Grenzen sollten Sie kennen:** ein mit vier Leerzeichen **eingerückter**
Code-Block ist in d-check nirgends modelliert — ein Platzhalter darin meldet.
Und eine ungerade Backtick-Zahl im Absatz verschiebt die Inline-Code-Paarung,
hier wie überall. Beides sind Eigenschaften der Markdown-Vorverarbeitung.

**Hinweise:** Das eigene Profil ist kein Zufall — der `closure`-Block gehört
**nicht** in Ihre reguläre `.d-check.yml`, sonst prüft jeder gewöhnliche Lauf
Ihre Closure-Notizen mit. Eine Closure-Frage gehört an den Abschluss, nicht in
den inneren Loop; `--config` (§5) trennt beide Profile.

Das Gate ist **fail-closed**: ein gesetztes, aber fehlendes Verzeichnis meldet
ebenso wie eines **ohne einen einzigen** Kandidaten — den Schlüssel zu setzen ist
die Behauptung, dass dort Notizen liegen, und ein leer laufendes Gate darf nicht
Erfolg melden. Ohne `closure.dir` ist die Fähigkeit inert und öffnet keine Datei.

Und es prüft **Struktur, nicht Bedeutung**: „war ganz okay, läuft jetzt" ist
syntaktisch ein vollständiger Satz. Grün heißt „Form erfüllt", nicht „Notizen
sind gut" — die inhaltliche Beurteilung bleibt einem Review vorbehalten.

### 4.18 Eine Tabellenspalte kurz und gefüllt halten (Modul `structure`)

**Ziel:** Ein Register-Dokument — ein ADR-Index, eine Modul-Tabelle, ein
Release-Register — hat eine Spalte, die *kurz* sein soll: ein Titel, ein
Status. Genau dort wächst der Text, weil niemand nachmisst. Aus einer Sicht,
die auf andere Dokumente **zeigen** soll, wird so eine zweite Quelle, die von
der ersten abdriftet.

**So geht es:**

```yaml
structure:
  - files: docs/plan/adr/README.md
    section: "# ADR-Index"
    table:
      column:                       # beliebig viele Spalten, EIN Selektor
        - name: Titel               # die Spalte über ihren KOPFZEILEN-Namen
          cell-max-chars: 200       # Obergrenze in Zeichen
          cell-min-chars: 10        # Untergrenze — sonst darf sie leer sein
        - name: Datum
          cell-min-chars: 10        # ISO-Datum, exakt zehn Zeichen
          cell-max-chars: 10
```

```bash
docker run --rm --network none -v "$PWD":/repo:ro \
  ghcr.io/pt9912/d-check:v0.94.0 --enable structure
```

**Ergebnis:** je zu langer oder zu kurzer Zelle ein Befund — auf **ihrer**
Zeile, nicht am Abschnittskopf:

<!-- d-check-test:not-replayable: gekürzte Illustration (Ziel-Spalte elidiert, Erläuterung gekürzt), nicht die wörtliche Ausgabe dieses Repos -->
```text
docs/plan/adr/README.md:41  …	section-cell-oversized	Zelle der Spalte "Titel" hat …
docs/plan/adr/README.md:64  …	section-column-missing	keine Tabelle des Abschnitts …
```

**Vier Dinge, die dabei zählen:**

- **Der Spaltenname, nicht die Position.** Wer `name: 2` schreiben
  könnte, hätte ein Gate, das nach dem Einfügen einer Spalte **still** die
  falsche misst. Über den Kopfzeilen-Namen fällt derselbe Umbau **laut** auf.
- **Ein Selektor, beliebig viele Spalten.** Jede weitere Spalte ist ein
  Listen-Eintrag, keine zweite Regel mit wiederholtem `files`/`section` — und
  dieselbe Spalte zweimal zu nennen ist ein Config-Fehler, kein Doppel-Gate.
- **Ohne `cell-min-chars` darf die Zelle leer sein** — null Zeichen liegen
  unter jeder Obergrenze. Wer „gefüllt" meint, muss es sagen.
- **Eine Zeile, die gar nicht bis zur Spalte reicht, meldet.** Das ist der Fall,
  den man sonst nie sieht: die vorderen Spalten stehen ja da.

**Eine Grenze:** gemessen wird die Zelle, **wie sie dasteht**, Markdown-Syntax
eingeschlossen. Auf eine Spalte voller Links angewandt misst die Bedingung
etwas anderes, als Sie meinen.

### 4.19 Workflow-Referenzen gepinnt und rechte-gedeckt halten (Modul `workflows`)

**Ausgangslage:** Ihre CI-Workflows rufen fremde Actions und eigene, lokale
Workflows auf. Beim Fremden ist ein beweglicher Tag eine Supply-Chain-Fläche —
er lässt sich umhängen. Beim Eigenen ist die Falle eine andere: ein
aufgerufener Workflow bekommt nur die Rechte, die der aufrufende **Job** selbst
führt. Verlangt er mehr, bricht der Lauf **vor dem ersten Job** ab — ohne Log,
ohne Job, ohne Hinweis darauf, welche Zeile schuld ist.

**Ziel:** Beide Zusagen als Gate, bevor ein Tag-Push sie prüft.

**So geht es:**

```yaml
modules: [workflows]
workflows:
  dir: .github/workflows        # Aktivierungs-Schalter; ohne ihn ist das Modul inert
  # exempt-paths: ["**/experimental-*.yml"]
```

```bash
docker run --rm --network none -v "$PWD":/repo:ro \
  ghcr.io/pt9912/d-check:v0.94.0 --enable workflows
```

**Ergebnis:** je Referenz ein Befund auf **ihrer** Zeile:

<!-- d-check-test:not-replayable: gekürzte Illustration, nicht die wörtliche Ausgabe dieses Repos -->
```text
.github/workflows/ci.yml:31       …	uses-pin-missing
.github/workflows/release.yml:268 …	uses-local-perms-undeclared
```

**Fünf Dinge, die dabei zählen:**

- **Die lokale Referenz braucht keinen Pin — und trotzdem eine Prüfung.** Sie
  löst auf denselben Commit auf wie ihr Aufrufer und ist damit *stärker*
  gebunden als ein SHA. An die Stelle des Pin-Checks treten die zwei Fragen,
  die dort Sinn ergeben: existiert das Ziel, und bekommt es seine Rechte?
- **Ein Job ohne eigenes `permissions:` ist der häufige Fall.** Er erbt den
  Workflow-Kopf — und wenn der `permissions: {}` führt, gibt er nichts weiter.
  Das meldet `uses-local-perms-undeclared`, **eine** Meldung je Referenz, weil
  die Reparatur eine ist: dem Job die Rechte deklarieren.
- **Ein Scope, den der Aufrufer nicht nennt, ist `none`** — nicht „egal".
  `read-all` und `write-all` setzen dagegen jeden Scope auf ihre Stufe.
- **Der Ort ist konfigurierbar, nicht verdrahtet.** `.github/workflows` ist
  eine GitHub-Konvention; ein festkodierter Pfad wäre für jede andere Ablage
  wertlos.
- **Derselbe SHA trägt überall denselben Tag-Kommentar — dateiübergreifend.**
  Steht ein SHA an zwei Stellen mit unterschiedlichem Kommentar (`# v4.2.0` an
  der einen, `# v3.6.0` an der anderen), meldet `uses-pin-tag-conflict` **jede**
  beteiligte Zeile, mit beiden Werten in der Meldung. Welcher stimmt, sagt die
  Prüfung nicht — das wäre die Gültigkeitsfrage von oben. **Benannte Grenze:**
  zwei *legitime* Tags auf demselben Commit (ein Major-Tag `v4` neben seinem
  Patch-Release `v4.2.0`) sehen textuell verschieden aus und lösen denselben
  Befund aus, obwohl beide wahr sind — diese Unterscheidung trifft die Prüfung
  nicht.

**Was das Modul nicht sagt:** ob der Workflow läuft. Es deckt **eine**
Deklarations-Klasse — ein grüner Lauf heißt „diese Klasse liegt nicht vor".

### 4.20 Erfundene Register-Kennungen finden (Modul `planning`)

**Ausgangslage:** Ihr Prozess führt ein Register — Beobachtungen, Risiken,
Entscheide —, dessen Zeilen eine Kennung tragen, und Ihre Dokumente zitieren
diese Kennungen. Wer eine Kennung zitiert, die es nicht gibt, erzeugt einen
Beleg, der ins Leere zeigt: die Zeile, die ihn tragen soll, existiert nicht.
Auffallen kann das nur jemandem, der beide Seiten von Hand vergleicht.

**Ziel:** ein Gate, das **eine** Richtung prüft — jede zitierte Kennung hat eine
Zeile im Register.
**Voraussetzung:** eine Registerdatei, deren Zeilen die Kennung in ihrer
**ersten Tabellenzelle** führen, und ein oder mehrere Verzeichnisse, deren
Markdown-Dateien zitieren.

**Vorgehen:**

```yaml
planning:
  observations:
    register: docs/plan/planning/observations.md
    dirs: [docs/plan/planning]
    # pattern: 'BEO-\d{3}'   # Default; eigene Kennungs-Gestalt hier setzen
```

```bash
docker run --rm -v "$PWD:/repo:ro" ghcr.io/pt9912/d-check:v0.94.0 \
  --enable planning
```

**Ergebnis:** je zitierter Kennung ohne Registerzeile ein Befund
`observation-unregistered` auf **ihrer** Zeile, mit der Kennung in der Meldung.
Ohne den Schlüssel `register` wird keine Datei geöffnet und Ihr Befundsatz
ändert sich nicht.

**Was zählt und was nicht — die wichtigste Eigenschaft dieser Prüfung.** Eine
Kennung in **Fließtext** und eine im **Linktext** (`[`BEO-024`](…)`) sind
Behauptungen und werden geprüft. Eine Kennung in einem reinen
**Inline-Code-Span** (`` `BEO-999` ``) ist ein **Beispiel** und wird
übergangen — genau so schreiben Sie eine erfundene Kennung, wenn Sie *über* die
Regel schreiben. Diese Trennlinie ist die Umkehrung dessen, was die
Platzhalter-Prüfung (§4.17) tut, und sie ist Absicht: Kennungen werden
üblicherweise **mit** Backticks im Linktext zitiert.

**Nur die erste Zelle deklariert.** Eine Kennung, die im Fließtext einer anderen
Registerzelle steht — etwa als Quer-Referenz —, deklariert **keine** Zeile.
Sonst deklarierte sich jedes Beispiel im Register selbst.

**Drei Ränder melden, statt still zu schweigen:** ein Register, das fehlt; ein
`dirs`-Eintrag, der kein lesbares Verzeichnis ist; ein `pattern`, das kein
gültiger Ausdruck ist. Besonders der zweite ist wichtig — ein Tippfehler im
Pfad ließe die Prüfung sonst leer laufen und **grün** melden.

**Was das Modul nicht sagt:** ob eine Registerzeile irgendwo zitiert **wird**.
Diese Umkehrung ist bewusst ausgeschlossen — in einem gewachsenen Register sind
die meisten Zeilen nirgends zitiert, und ein Gate, das sie einforderte, liefe
dauerhaft rot. Und es urteilt nicht, **ob** zwei Einträge dasselbe meinen; das
bleibt bei Ihnen.

**Verzeichnis-Register statt Tabellendatei (`observations.dir`).** Statt
einer Tabelle kann Ihr Register eine Ablage aus Verzeichnissen sein — je
Beobachtung ein Ordner `<KUERZEL>/<slug>/`, dessen `observation.md` die
Kennung trägt. „Deklariert" heißt hier: das Verzeichnis
`<observations.dir>/<zitierter-pfad>/observation.md` existiert.

```yaml
planning:
  observations:
    dir: docs/plan/planning/observations
    dirs: [docs/plan/planning]
    # pattern: 'BEO-[A-Z][A-Z0-9]*/[a-z][a-z0-9-]*'   # Default für diesen Modus
```

`register` und `dir` sind **mutually exclusive** — sind beide gesetzt, bricht
der Lauf mit Exit 2. Ohne beide bleibt die Fähigkeit inert. Die übrige
Prüf-Logik (Fließtext/Linktext zählen, Inline-Code-Beispiele nicht, nur die
erste Registerzelle bzw. das Verzeichnis selbst deklariert) ist in beiden
Modi identisch — nur die Frage „hat diese Kennung einen Nachweis?" wird
unterschiedlich beantwortet.

### 4.21 Eine Überschriften-Form innerhalb eines Abschnitts erzwingen (Modul `structure`)

**Ausgangslage:** Ein Abschnitt gliedert sich in Unterabschnitte, die alle
demselben Namensschema folgen sollen — jede Anforderung im Lastenheft trägt
eine `SPEC-NNN`-Überschrift, jeder Akzeptanzkriterien-Block eine `AC-NNN`. Wer
beim Einfügen einer neuen Überschrift das Schema verlässt, merkt es meist erst,
wenn ein Werkzeug oder ein Kollege das Muster **an anderer Stelle** erwartet.

**Ziel:** ein Befund **je** Überschrift, die vom Schema abweicht — auf ihrer
eigenen Zeile, nicht am Abschnittskopf.

**Vorgehen:**

```yaml
structure:
  - files: spec/lastenheft.md
    section: "## 2. Funktionale Anforderungen"
    headings-match: '^SPEC-[0-9]{3} '   # JEDE Überschrift im Abschnitt matcht dieses Muster
    # headings-level: 4                 # geprüfte ATX-Ebene (Default: Abschnitts-Ebene + 1)
```

```bash
docker run --rm --network none -v "$PWD":/repo:ro \
  ghcr.io/pt9912/d-check:v0.94.0 --enable structure
```

**Ergebnis:** je verletzender Überschrift ein Befund `section-heading-mismatch`
auf **ihrer** Zeile:

<!-- d-check-test:not-replayable: gekürzte Illustration, nicht die wörtliche Ausgabe dieses Repos -->
```text
spec/lastenheft.md:214   …	section-heading-mismatch	Überschrift „## Sonderfall Import" genügt nicht dem Muster …
```

**Drei Dinge, die dabei zählen:**

- **Geprüft wird der Text, nicht die `#`-Folge.** Das Muster sieht die
  Überschrift ohne ihre führenden `#`-Zeichen — `^SPEC-[0-9]{3} ` matcht
  unabhängig davon, ob die Überschrift `##` oder `###` trägt.
- **Die geprüfte Ebene ist konfigurierbar, nicht immer die nächsttiefere.**
  Ohne `headings-level` prüft die Regel die unmittelbaren Unterabschnitte
  (Abschnitts-Ebene + 1). Eine Ebene, die **flacher** ist als der Abschnitt
  selbst, kann in ihm nicht vorkommen — die Bedingung wäre dann wirkungslos
  wahr, und trägt der Abschnitt **keine** Überschrift der geprüften Ebene,
  gilt dasselbe.
- **Nicht zu verwechseln mit `planning.closure.heading-pattern`.** Jener
  Schlüssel ist ein **Selektor** (welcher Abschnitt wird geprüft), dieser eine
  **Bedingung** (welche Form müssen seine Unterabschnitte haben) — beide lösen
  unterschiedliche Fragen.

### 4.22 Offene Task-Items in einem Abschnitt begrenzen (Modul `structure`)

**Ausgangslage:** Ein Abschnitt führt eine Checkliste — DoD-Punkte, offene
Aufgaben —, und ein Übergang (etwa nach `done/`) soll erst zulässig sein, wenn
keine offenen Haken mehr stehen. Ein selbst geschriebenes `forbid-pattern: '-
\[ \]'` wirkt zunächst richtig, hat aber eine Lücke: Es liest den
**bereinigten** Text, und ein einzelner überzähliger Backtick irgendwo im
Absatz macht dort den Rest **unsichtbar** — derselbe offene Haken meldet dann
plötzlich nichts mehr.

**Ziel:** eine Obergrenze für offene Task-Items, die diese Lücke nicht hat.

**Vorgehen:**

```yaml
structure:
  - files: "docs/plan/planning/done/slice-*.md"
    section: "## 5. Definition of Done"
    max-open-tasks: 0   # offene Task-Items, ROH gezählt ⇒ je Item ein Befund auf SEINER Zeile
```

```bash
docker run --rm --network none -v "$PWD":/repo:ro \
  ghcr.io/pt9912/d-check:v0.94.0 --enable structure
```

**Ergebnis:** ein Befund `section-tasks-open` **je offenem Haken auf seiner
Zeile** — nicht einer für den ganzen Abschnitt:

<!-- d-check-test:not-replayable: gekürzte Illustration, nicht die wörtliche Ausgabe dieses Repos -->
```text
docs/plan/planning/done/slice-140-beispiel.md:88   …	section-tasks-open	offenes Task-Item …
```

**Vier Grenzen, damit Sie nicht überrascht werden:**

- **Der Fence bleibt außen vor.** Ein Haken **innerhalb** eines wohlgeformten
  Fenced-Blocks (eine Illustration, ein Beispiel-Diff) ist unsichtbar — das ist
  dieselbe Fence-Treue, die eine Illustration schützt.
- **Eine einzeilige Inline-Spanne meldet nicht, eine mehrzeilige schon.** Das
  ist der ausgewiesene Preis der **rohen** Lesung: `max-open-tasks` liest die
  Zeile, nicht den bereinigten Text.
- **Blockquote und Tabulator in der Box zählen für keine der beiden
  Bedingungen** (`max-tasks` und `max-open-tasks`) — das ist eine Eigenschaft
  der geteilten Lexik des Moduls, nicht dieser Bedingung allein.
- **Ein vergessener Schluss-Fence blendet alles Folgende aus** — die Bedingung
  meldet dann grün, ohne geprüft zu haben. `max-open-tasks` behebt das
  **nicht**: Wenn diese Regel bei Ihnen über einen Übergang entscheidet,
  schalten Sie im **selben Profil** das Modul `spans` dazu — `fence-unclosed`
  ist der Sensor, der die offene Fence meldet.

**Ohne den Schlüssel ist der Befundsatz byte-identisch.**

### 4.23 Offene Task-Items gegen eine Pflicht-Marke tolerieren (Modul `structure`)

**Ausgangslage:** [Aufgabe §4.22](#422-offene-task-items-in-einem-abschnitt-begrenzen-modul-structure)
zählt jeden offenen Haken als Befund — auch dann, wenn ein offener Haken
**legitim** ist, weil der Vorgang seinen Gegenstand nachweislich nicht liefert
(ein Slice, dessen Gegenstand ein anderer übernommen hat oder der ganz
entfallen ist, Baseline-Regelwerk Modul 5). Eine pauschale Ausnahme über
`tasks-ignore-pattern` oder `exempt-section-pattern` würde jeden offenen Haken
durchwinken — nicht nur den begründeten.

**Ziel:** offene Haken bleiben ein Befund, **außer** der Abschnitt trägt eine
verfasste Begründungs-Marke — und diese Marke darf in einem **anderen**
Abschnitt derselben Datei stehen als die gezählten Haken selbst.

**Vorgehen:**

```yaml
structure:
  - files: "docs/plan/planning/done/slice-*.md"
    section: "## 5. Definition of Done"
    max-open-tasks: 0
    open-tasks-require-marker: "Gegenstand"
    open-tasks-require-marker-section: '^#{1,3} [0-9]+\. Closure-Notiz'
```

```bash
docker run --rm --network none -v "$PWD":/repo:ro \
  ghcr.io/pt9912/d-check:v0.94.0 --enable structure
```

**Ergebnis:** Trägt der Abschnitt „## 7. Closure-Notiz" die Zeile
`**Gegenstand:** entfallen — Anforderung gestrichen`, tilgt das **alle**
`section-tasks-open`-Einzelbefunde der DoD. Fehlt die Marke, ersetzt **ein**
neuer Befund dieselben Einzelbefunde:

<!-- d-check-test:not-replayable: gekürzte Illustration, nicht die wörtliche Ausgabe dieses Repos -->
```text
docs/plan/planning/done/slice-140-beispiel.md:12   …	section-open-tasks-marker-missing	offene Task-Items ohne die geforderte Marke **Gegenstand:** …
```

**Drei Dinge, die dabei zählen:**

- **Die Kopplung ist einseitig.** `open-tasks-require-marker` wirkt **nur**,
  wenn `max-open-tasks` bereits einen Überschuss-Fund meldet — trägt der
  Abschnitt keinen offenen Haken über der Grenze, entscheidet die Marke
  nichts, und ihr Fehlen ist kein Befund.
- **Nie beide Befundarten zugleich.** Eine vorhandene Marke tilgt die
  Einzelbefunde vollständig (Erlaubnis); eine fehlende ersetzt sie durch
  **einen** `section-open-tasks-marker-missing` (Pflicht) — nicht durch beide
  nebeneinander.
- **`open-tasks-require-marker-section` verlegt nur die Suche, nicht die
  Zählung.** Die offenen Haken werden weiter im **gezählten** Abschnitt
  gesucht; nur die Marke selbst darf in einem anderen, über RE2 benannten
  Abschnitt derselben Datei stehen (geprüft gegen dieselbe rohe
  Überschriften-Zeile wie `section-pattern`). Trifft das Muster keinen
  Abschnitt, gilt die Marke als fehlend — nicht als Konfigurationsfehler.

**Fail-closed:** `open-tasks-require-marker` ohne `max-open-tasks` bzw.
`open-tasks-require-marker-section` ohne `open-tasks-require-marker` ⇒
Exit 2. Ohne die beiden Schlüssel ist der Befundsatz byte-identisch mit
[Aufgabe §4.22](#422-offene-task-items-in-einem-abschnitt-begrenzen-modul-structure).

### 4.24 Handbuch und Spezifikation ohne Netz lesen (`--manual`)

**Ausgangslage:** Ihr Repo arbeitet ohne Netz, etwa in einer abgeschotteten
CI. Welche Schlüssel ein Modul nimmt und wie es entscheidet, steht in diesem
Handbuch und in der Spezifikation — beide liegen im Netz.

**Ziel:** die passenden Abschnitte aus dem Werkzeug selbst lesen, in der
Fassung, die zum Image gehört.

**Vorgehen:**

```bash
docker run --rm --network none ghcr.io/pt9912/d-check:v0.94.0 --manual planning
docker run --rm --network none ghcr.io/pt9912/d-check:v0.94.0 --manual DC-FA-RVW-001
```

**Ergebnis:** Auf stdout stehen die Abschnitte von Handbuch und
Spezifikation, deren **Überschrift** den Begriff nennt — Groß- und
Kleinschreibung egal, jeweils samt Unterabschnitten. Jeder Abschnitt beginnt
mit einer Kopfzeile `==> <datei>:<zeile>`. Der Titel eines Dokuments
(`Benutzerhandbuch: d-check`, `Spezifikation — d-check`) liefert es ganz. Ein
Mount ist nicht nötig; der Modus liest das geprüfte Repo nicht.

**Worauf Sie achten sollten:**

- **Gesucht wird nur in Überschriften.** Ein Modul, das hier nur in einer
  Tabelle steht, findet `--manual <modul>` im Handbuch nicht; die Spezifikation
  führt jede Anforderung unter ihrer Kennung als Überschrift — die Kennung ist
  deshalb der zuverlässigste Begriff.
- **Kein Treffer, ein leerer Begriff oder ein weiterer Modus** (`--json`,
  `--trace`, `--print-config` …) enden mit Exit 2; bei keinem Treffer nennt die
  Meldung die beiden Titel.
- **Die Dokumente sind die des Images**, nicht die eines anderen Stands.

### 4.25 Überschriften und Tabellen einer Datei in einer RTM lesen (`trace.requirements` als Liste)

**Ausgangslage:** Ihr Lastenheft führt Anforderungen in zwei Formen in
**einer** Datei — die funktionalen als Überschriften (`#### X-FA-01 — Titel`),
die Qualitätsanforderungen als Zeilen einer Tabelle. `trace.requirements` als
Objekt nimmt genau eine Quelle mit genau einem `format`: die RTM (§4.12) zeigt
nur eine der beiden Gruppen. Das Lastenheft ist bindend und wird nicht umgeformt.

**Ziel:** beide Gruppen in **einer** Matrix, ohne ein zweites, erzeugtes
Dokument.

**Vorgehen:** Tragen Sie in `.d-check.yml` statt des Objekts eine Liste ein, je
Eintrag eine Quelle mit eigenem `id-pattern` und `format`:

```yaml
trace:
  requirements:
    - source: spec/lastenheft.md
      id-pattern: 'SFC-FA-\d{2}'
      format: headings
    - source: spec/lastenheft.md
      id-pattern: 'SFC-QA-\d{2}'
      format: table
      table:
        id-column: ID
        text-column: Anforderung
        modality-column: Priorität
```

Dann läuft `--trace` wie gewohnt (§4.12), auch mit `--require-complete`.

**Ergebnis:** Die Matrix führt die **Vereinigung** der Einträge in der
Reihenfolge der Liste — erst die Überschriften-, dann die Tabellen-Anforderungen —
und die Summenzeile zählt über beide. `--require-complete` wertet die Vereinigung
aus.

**Worauf Sie achten sollten:**

- **Eine Kennung darf in genau einem Eintrag stehen.** Erkennen zwei Einträge
  dieselbe Kennung (etwa weil ihre `id-pattern` sich überlappen), endet der Lauf
  mit Exit 2; die Meldung nennt Kennung und beide Einträge. Eine
  `first`/`last`-Politik über Einträge gibt es nicht.
- **Jeder Eintrag hat seinen eigenen Nullmengen-Guard.** Ein Eintrag, der nichts
  findet, endet mit Exit 2 und nennt seinen Index (`trace.requirements[1]: …`) —
  er verschwindet nicht in der Vereinigung.
- **`modality` gilt je Eintrag** und wird nicht vererbt; ein Eintrag ohne
  `modality` klassifiziert nicht, und seine Waisen gatet `--require-complete`
  alle.
- **Eine leere Liste** ist ein Konfigurationsfehler. Die bisherige Objekt-Form
  bleibt gültig und liefert dieselbe Ausgabe wie zuvor. Alle Felder und
  Fehlerbilder stehen in §5.

### 4.26 Die Kennzahl eines Plans gegen Formel und Messung aus git prüfen (Modul `metrics`)

**Ausgangslage:** Ihre Slice-Pläne tragen eine Größenmarke — eine Obergrenze für den
Änderungsumfang, abgeleitet aus einer Schätzung. Die Regel „bleibt unter der Marke" steht
als Prosa im Plan; ob die Marke stimmt und ob die Arbeit sie hält, prüft niemand.

**Ziel:** Drei Fragen als Gate beantworten: Entspricht die Marke der Formel? Liegt die
Zeilen-Summe aus git (Einfügungen plus Löschungen) auf oder unter der Marke — oder trägt
der Plan einen Ausnahme-Eintrag mit Grund? Ist jeder Ausnahme-Eintrag begründet?

**So geht es:** Der Plan trägt einen umzäunten Block (Info-String frei wählbar) mit einer
Zeile `schluessel: wert` je Eintrag, und **eine** Tabelle, aus der die Schätzung gezählt wird:

````markdown
```groessenmarke
path: src/
path: test/
base: 9a0efa5
estimate: 2310
limit: 3200
fakes: 1
cut-reason: Rechner und Treiber teilen das Format; kein Teil ist vorab abtrennbar.
exception: 3500 | Fix-Runden nach Review haben die Tests über die Marke wachsen lassen
```

| Nr. | Zusage | Klasse |
|---|---|---|
| 1 | Eine Zusage | nebenläufig |
| 2 | Eine andere | andere |
````

Die Konfiguration nennt Block, Formel und Tabellenformat; die Zahlen sind Ihre, das Modul
trägt keine:

```yaml
modules: [links, anchors]      # metrics ist opt-in: hier per --enable metrics zugeschaltet (alternativ modules: [..., metrics])
metrics:
  plans-dir: docs/plan/planning/in-progress   # slice-*.md unmittelbar darin, nicht rekursiv
  block: groessenmarke
  surcharge: {numerator: 135, denominator: 10000}   # Marke = rounding · ⌈numerator · Schätzung / denominator⌉
  rounding: 100
  cut-threshold: 300000                       # ab numerator · Schätzung > Schwelle ist cut-reason Pflicht
  estimate-inputs: {fakes: 200}               # Zahlenfelder des Blocks mit Faktor
  table:
    header: ["Nr.", "Zusage", "Klasse"]
    key-column: "Nr."
    class-column: "Klasse"
    classes: {nebenläufig: 85, andere: 80}    # Faktor je Zeile der Klasse
  excluded: [spec/vertraege/]                 # zählt die Messung nie
```

```bash
docker run --rm --network none -v "$PWD":/repo:ro \
  ghcr.io/pt9912/d-check:v0.94.0 --enable metrics
```

**Ergebnis:** je Verstoß ein Befund auf der Zeile des Feldes, Hinweise stehen auf stderr:

<!-- d-check-test:not-replayable: gekürzte Illustration, nicht die wörtliche Ausgabe dieses Repos -->
```text
plans/slice-1.md:7	limit	metrics-limit-mismatch	limit 3300 entspricht nicht der Formel (erwartet 3200)
plans/slice-1.md:9	limit	metrics-over-limit	Messung 3601 liegt über limit 3200 und kein Ausnahme-Eintrag deckt sie
```

**Sechs Dinge, die dabei zählen:**

- **Fünf Befunde, ein Fehlerweg.** `metrics-limit-mismatch` (Marke ≠ Formel),
  `metrics-estimate-mismatch` (Schätzung des Blocks ≠ Tabelle, nur solange die Messung 0 ist),
  `metrics-over-limit` (Messung über der Marke ohne deckenden Eintrag),
  `metrics-reason-empty` (Ausnahme-Eintrag ohne Grund — er deckt die Überschreitung
  trotzdem) und `metrics-cut-reason-missing` (Schwelle überschritten, Pflichtfeld fehlt).
  Alles andere — Block unvollständig, Zahl ungültig, Tabelle fehlt oder mehrdeutig, Basis
  nicht auflösbar, kein `.git` — ist ein **Eingabefehler**: Exit 2, der Lauf bricht beim
  ersten Plan ab, kein Befund erscheint.
- **Drei Zustände.** Ein Plan ohne Block ist „nicht gemessen" (Hinweis). Ein Block mit
  Pfad und Eingaben, aber ohne Basis, Schätzung und Marke, ist „Marke ausstehend": der
  Hinweis nennt die berechnete Schätzung und Marke, die Sie eintragen. Erst ein
  vollständiger Block wird gemessen.
- **Die Messung zählt wie `git diff --numstat --no-renames`** über `base..HEAD` und die
  Pfade des Blocks: Umbenennungen zählen als Löschung plus Einfügung, Binärdateien als 0
  (mit Hinweis), nicht eingecheckte Änderungen nicht. Pfade sind **literal** — kein Glob,
  ein Verzeichnis zählt rekursiv. Ein Pfad, der weder an der Basis noch an `HEAD` existiert,
  steht im Hinweis; ein Tippfehler liefert sonst still 0.
- **Messung 0 ist „vor dem ersten Code-Commit".** Nur dann ist eine abweichende Schätzung
  ein Befund; danach, wenn die Arbeit begonnen hat, bleibt sie ein Hinweis.
- **Das Modul braucht `.git` im Mount, aber kein git-Binary.** Es liest die Historie selbst
  und bleibt netzlos und lesend; ohne `.git` endet der Lauf mit Exit 2, nicht mit „0 Befunde".
- **Zaun und Tabelle lesen die gemeinsamen Leser des Werkzeugs:** ein Zaun mit Einrückung
  wird gelesen, eine Tabelle muss an Spalte 0 stehen; in einem Zitat, einer Liste oder
  einem HTML-Kommentar wird sie nicht gelesen.

**Was das Modul nicht sagt:** ob die Schätzung klug ist, und ob der Zeilen-Diff immer mit dem
von git übereinstimmt — bei verschobenen Blöcken kann die Bibliothek eine andere Summe
liefern; `.gitattributes` wertet sie nicht aus, ein Submodul zählt 0. Das Plan-Verzeichnis
ist ausdrücklich benannt und nicht auf `scan.roots` beschränkt.

### 4.27 Einen Wert an mehreren Stellen gleich halten (Modul `pinsync`)

**Ausgangslage:** Dieselbe Version steht an zwei Stellen — im `Dockerfile` als `ARG`, im
`Makefile` als Variable. Wer die eine hebt und die andere vergisst, merkt es erst, wenn ein
Bau auseinanderläuft.

**Ziel:** Ein benannter Wert muss an allen konfigurierten Stellen **gleich** sein. Geprüft
wird die Gleichheit mehrerer Dateien, nicht die Aktualität des Wertes.

**So geht es:** Ein **Pin** trägt einen Namen und mindestens **zwei Quellen**; eine Quelle
ist eine Datei und ein regulärer Ausdruck (RE2) mit **genau einer** Fanggruppe — der Text der
Gruppe ist der Wert.

```yaml
modules: [links, anchors]      # pinsync ist opt-in: hier per --enable pinsync zugeschaltet (alternativ modules: [..., pinsync])
pinsync:
  pins:
    - name: go-version
      sources:
        - {file: Dockerfile, pattern: '^ARG GO_VERSION=v?(\S+)'}
        - {file: Makefile, pattern: '^GO_VERSION\s*:?=\s*v?(\S+)'}
```

Das `v?` vor der Gruppe steuert der Ausdruck selbst: so ergeben `ARG GO_VERSION=v1.27.3` und
`GO_VERSION := 1.27.3` beide den Wert `1.27.3`. Einen Schalter dafür gibt es nicht; steht das
`v` **in** der Gruppe, sind beide Werte verschieden.

```bash
docker run --rm --network none -v "$PWD":/repo:ro \
  ghcr.io/pt9912/d-check:v0.94.0 --enable pinsync
```

**Ergebnis:** je abweichende Quelle ein Befund auf der Zeile ihres Treffers, die Meldung nennt
alle Quellen des Pins mit ihrem Wert; die Bezugsmenge steht auf stderr (unter `--json` und
`--yaml` in `summary.notes`):

<!-- d-check-test:not-replayable: gekürzte Illustration, nicht die wörtliche Ausgabe dieses Repos -->
```text
Makefile:12	go-version	pinsync-mismatch	Pin "go-version": Makefile hat "1.27.4", der Bezug Dockerfile hat "1.27.3" (Werte: Dockerfile=1.27.3, Makefile=1.27.4)
pinsync: 1 Pin(s) geprüft, 2 Quelle(n) gelesen
```

**Sieben Dinge, die dabei zählen:**

- **Drei Befunde, ein Fehlerweg.** `pinsync-mismatch` (ein Wert weicht ab), `pinsync-no-match`
  (der Ausdruck trifft keine Zeile, Zeile 1) und `pinsync-ambiguous` (er trifft mehr als eine
  Zeile; die Meldung nennt alle). Ein Wert wird nur verglichen, wenn seine Quelle **genau
  einen** Treffer hat; Bezug ist die **erste** solche Quelle in der Reihenfolge der
  Konfiguration. Alles andere ist ein **Eingabefehler**: Exit 2, kein Befund.
- **Eingabefehler:** kein Pin trotz aktivem Modul, ein Pin ohne Namen, mit doppeltem Namen
  oder mit weniger als zwei Quellen; ein Pfad, der leer, absolut, mit `..`, mit Glob- oder
  Steuerzeichen oder mit abschließendem `/` angegeben ist; dieselbe Datei **und** derselbe
  Ausdruck zweimal in einem Pin; ein Ausdruck, der nicht übersetzt oder nicht genau eine
  Fanggruppe trägt (benannte zählen, `(?:…)` nicht); eine Quelle, die fehlt, ein Verzeichnis
  ist, nicht lesbar ist oder — auch in einem Verzeichnis-Segment — ein **Symlink** ist.
- **Zeilenweise.** Der Ausdruck läuft je Zeile; `^` und `$` meinen Zeilenanfang und
  Zeilenende, ein `\r` am Zeilenende gehört nicht zur Zeile, eine letzte Zeile ohne
  Zeilenende zählt. Eine Zeile **trifft**, wenn die erste Passung des Ausdrucks eine nicht
  leere Gruppe hat; mehrere Vorkommen in einer Zeile zählen als eine Zeile. Werte über
  Zeilenfortsetzungen erreicht der Ausdruck nicht.
- **Textgleichheit.** Verglichen wird byte-genau: `1.27` und `1.27.0` sind ungleich.
- **Die Quellen liegen außerhalb der Scan-Menge.** `scan.roots`, `scan.ignore` und die
  Skip-Liste schränken sie nicht ein, und sie brauchen keine Markdown-Endung. Gelesen wird der
  Arbeitsbaum: eine nicht eingecheckte oder ignorierte Datei gilt wie jede andere.
- **Ein Symlink wird nicht gelesen,** weil das Modul ihm sonst still an eine Stelle folgte, die
  kein Scan sieht. Hardlinks und Bind-Mounts erfasst der Schutz nicht.
- **Hermetisch:** kein git, kein Netz, kein Programmstart, kein Schreiben; ohne
  `pinsync`-Konfiguration ist der Lauf unverändert. Ein `pinsync`-Block bei nicht aktivem
  Modul wird gelesen und geprüft, aber nicht ausgeführt.

**Was das Modul nicht sagt:** ob der Ausdruck die **richtige** Stelle meint — ein Treffer in
einer Kommentarzeile mit dem passenden Wortlaut ist ein Treffer; „genau ein Treffer" fängt nur
die Doppeldeutigkeit. Die Prüfung „dieselbe Stelle zweimal“ ist syntaktisch (gleiche Datei
**und** gleicher Ausdruck): zwei verschiedene, aber gleichwertige Ausdrücke derselben Datei
vergleichen dieselbe Zeile mit sich selbst, der Lauf ist grün und geprüft wurde eine Stelle.
Eine FIFO, eine Gerätedatei oder ein Socket als Quelle weist das Modul nicht ab — der Lauf
hängt beim Lesen, statt mit Exit 2 zu enden. Die Bezugsmenge sagt, was gelesen wurde, nicht, dass jeder Pin des Repos
erfasst ist.

### 4.28 Die Zeichen je Zeile in Markdown-Dateien begrenzen (Modul `linelength`)

**Ausgangslage:** Das Repo gibt für seine Markdown-Dateien eine Zeilenlänge vor — etwa,
damit Diffs lesbar bleiben. Ein eigener Linter brächte eine zweite Toolchain und eine zweite
Antwort auf die Frage, was Fenced-Code und was eine Tabellenzeile ist.

**Ziel:** Keine Zeile einer Markdown-Datei der Scan-Menge trägt mehr Zeichen, als
`linelength.max-chars` erlaubt. Gemessen wird die **Breite** einer Zeile, nicht die Höhe einer
Datei (`file`) oder eines Abschnitts (`structure`).

**So geht es:** Die Grenze ist Pflicht; die drei Ausnahmen stehen im Default auf
„ausgenommen“ und lassen sich einzeln ausschalten.

```yaml
modules: [links, anchors]      # linelength ist opt-in: hier per --enable linelength zugeschaltet (alternativ modules: [..., linelength])
linelength:
  max-chars: 120
  exempt-code-blocks: true     # Fenced-Code samt Zäunen nicht messen
  exempt-tables: true          # Zeilen mit | (bis drei Leerzeichen davor) nicht messen
  exempt-unbreakable: true     # Zeile mit einem Wort über der Grenze nicht melden
  exempt-paths: [CHANGELOG.md] # Dateien ganz ohne Prüfung (Glob wie scan.ignore)
```

```bash
docker run --rm --network none -v "$PWD":/repo:ro \
  ghcr.io/pt9912/d-check:v0.94.0 --enable linelength
```

**Ergebnis:** je überlange Zeile ein Befund mit Datei und Zeile, die Meldung nennt gemessene
Länge und Grenze; die Bezugsmenge steht auf stderr (unter `--json` und `--yaml` in
`summary.notes`):

<!-- d-check-test:not-replayable: gekürzte Illustration, nicht die wörtliche Ausgabe dieses Repos -->
```text
docs/a.md:12	max-chars=120	line-chars-exceeded	Zeile hat 131 Zeichen, erlaubt sind 120
linelength: 1 Datei(en), 40 Zeile(n) geprüft, 2 davon mit einem Wort über der Grenze ausgenommen
```

**Acht Dinge, die dabei zählen:**

- **Gezählt werden Codepunkte der rohen Zeile.** Ein Umlaut und ein Emoji zählen je ein Zeichen,
  ein Tab eines, eine ungültige UTF-8-Folge je Byte eines. Einrückung, Inline-Code, Link-Ziele,
  HTML und Kommentare zählen mit. Ein `\r` am Zeilenende gehört nicht zur Zeile. Eine Zeile
  **genau** auf der Grenze ist befundfrei.
- **Die drei Ausnahmen.** (a) `exempt-code-blocks`: Zeilen in Fenced-Code samt der Zäune. (b)
  `exempt-tables`: Zeilen außerhalb von Fenced-Code, die nach null bis drei Leerzeichen (U+0020)
  mit `|` beginnen — eine Trennzeile wird nicht verlangt. (c) `exempt-unbreakable`: eine überlange Zeile, die ein **Wort** trägt, das
  allein länger als die Grenze ist (eine lange URL, ein langer Pfad); ein Wort ist eine Folge
  ohne Space und Tab. Die ganze Zeile ist dann ausgenommen, auch mit umbrechbarem Text davor.
- **Fenced-Code kennt das Modul so, wie es die übrigen Module kennen.** Jede Zeile, die nach
  Einrückung mit ```` ``` ```` oder `~~~` beginnt, schaltet um — eine `~~~`-Zeile schließt
  deshalb auch einen Backtick-Block. Ein eingerückter Code-Block ohne Zaun und ein Zaun hinter
  `>` werden gemessen.
- **Eine Tabellenzeile fragt das Modul anders als `targets`, `planning.waves` und `structure`:**
  nicht „deklariert die Zeile etwas ab Spalte 0“, sondern „ist die Zeile Teil einer Tabelle und
  deshalb nicht umbrechbar“. Ausgenommen ist deshalb eine Zeile mit `|` in Spalte 0 und eine mit
  einem bis drei Leerzeichen (U+0020) davor, etwa die Tabelle unter einem Listenpunkt `1. `;
  jene drei Module lesen eine eingerückte Zeile weiter nicht als Tabellenzeile. **Gemessen
  werden:** eine Zeile mit vier und mehr Leerzeichen, mit einem Tab oder mit einem geschützten
  Leerzeichen (U+00A0) vor dem `|`, eine Zeile `> |`, eine Zeile ohne führende Pipe (`a | b`)
  und mit `exempt-code-blocks: false` eine `|`-Zeile im Zaun, auch eine eingerückte. Das Modul
  kennt keinen Listenkontext: eine Tabelle auf der Zeile der Listenmarke (`- | a | b |`) beginnt
  nicht mit Leerzeichen und `|`, und eine Tabelle unter einer Marke von vier Spalten (`10. `)
  oder in einer verschachtelten Liste steht mit vier und mehr Leerzeichen davor — beide werden
  gemessen. Eine Prosa-Zeile, die nach ein bis drei Leerzeichen mit `|` beginnt, ohne dass eine
  Tabelle dasteht, ist ausgenommen, wie in Spalte 0. Eine ausgenommene Zeile zählt nicht zu den
  geprüften Zeilen der Bezugsmenge.
- **Ein nie geschlossener Zaun nimmt den Rest der Datei aus.** Gemeldet wird er von `spans`
  (`fence-unclosed`), nicht von `linelength`.
- **Kein Zeilen-Marker.** `d-check:ignore` wirkt nicht; ein Marker-Kommentar verlängert seine
  Zeile und zählt mit. Für (c) ist er Text wie jeder andere: ist die Grenze kleiner als eines
  seiner Wörter (`d-check:ignore` hat 14 Zeichen), nimmt (c) die Zeile über dieses Wort aus.
  Die Ventile sind die drei Ausnahmen, `linelength.scope` und `linelength.exempt-paths`.
- **Eingabefehler sind Exit 2, kein Befund:** ein aktives Modul ohne `max-chars`; ein
  `max-chars`, das keine ganze Zahl (auch `80.0` nicht) oder kleiner als 1 ist; ein Schalter, der
  nicht `true` oder `false` ist; ein unbekannter Schlüssel; ein leeres oder ungültiges Glob in
  `exempt-paths`; ein `scope` ohne `roots`. Steht `max-chars` oder einer der drei Schalter ohne
  Wert da (`exempt-tables:` oder `~`), ist das Exit 2 — anders als bei `versions`, `planning` und
  `structure`. `scope:` und `exempt-paths:` ohne Wert gelten dagegen wie bei den übrigen Modulen als nicht
  gesetzt: gemessen wird die ganze Scan-Menge, ausgenommen wird keine Datei.
  Ein ungültiger Block ist Exit 2 auch ohne aktives Modul; ein gültiger Block bleibt ohne aktives
  Modul wirkungslos.
- **Eine leere Menge ist kein Fehler.** Ohne Markdown-Datei in der Eingabemenge meldet das
  Modul nichts, die Bezugsmenge nennt `0 Datei(en)`; eine explizit leere `linelength.scope.roots`
  prüft nichts.

**Was das Modul nicht sagt:** ob eine überlange Zeile sich umbrechen lässt. Eine ATX-Überschrift
lässt sich nicht umbrechen, und ein Listen- oder Zitat-Marker kann das erste Wort über die Grenze
schieben — beides ist ein Befund, dessen Reparatur Kürzen ist; eine gekürzte Überschrift ändert
ihren Anker, die Verweise darauf melden `links` und `anchors`. Gemessen werden nur Dateien mit
der Endung `.md` (nicht `.markdown`, nicht `.MD`), kein Symlink, und Front-Matter ist für das
Modul Text wie jeder andere. Die Bezugsmenge sagt, was gemessen wurde: ein grünes Ergebnis über
wenigen Zeilen behauptet nicht mehr als diese.

## 5. Konfiguration

Eine optionale `.d-check.yml` in der Repo-Wurzel passt d-check an. Ohne
Datei gelten die Standardwerte (Module `links` und `anchors`, Scan-Wurzeln
`docs/` und `spec/` plus Wurzel-`*.md`). Das vollständige, kommentierte
Schema liefert `--print-config` (siehe [Abschnitt 4.3](#4-aufgaben)).

**Eine andere Datei verwenden (`--config`).** `--config <datei>` **ersetzt** für
diesen Lauf die konventionelle `.d-check.yml` — der Pfad ist relativ zur
Scan-Wurzel und muss **innerhalb** von ihr liegen (im read-only-Mount ist alles
andere ohnehin unerreichbar). So fährt ein Repo mehrere **Prüf-Profile**, etwa
ein schnelles für den inneren Loop und ein engeres für den Abschluss
(Aufgabe §4.17). Die Datei ersetzt, sie ergänzt nicht: eine vorhandene
`.d-check.yml` wird dann **nicht** gelesen und nicht zusammengeführt.

Es gibt **keinen** stillen Rückfall. Fehlt die Datei, zeigt der Pfad auf ein
Verzeichnis, führt er über einen Symlink aus der Wurzel heraus oder ist der Wert
**leer** (klassisch: eine nicht expandierte Make-Variable), bricht der Lauf mit
Exit 2 ab — statt unbemerkt mit einem anderen Prüfumfang grün zu werden.

### Scan-Bereich

```yaml
scan:
  roots: ["docs", "spec"]      # zu prüfende Wurzeln
  ignore: ["docs/archiv/**"]   # zusätzliche Ignorier-Muster (Globs)
```

**Glob-Syntax.** Pro Pfad-Segment gilt Go-`path.Match` — `*` und `?` matchen
**nicht** über `/` hinweg; `**` steht für beliebig viele Segmente. Eine
**negierte** Zeichenklasse schreibt sich `[^…]` (Go), **nicht** `[!…]`
(Shell/fnmatch): `[!a]` matcht in d-check die Literale `!` und `a`, nicht
„alles außer `a`". Das gilt für alle Glob-Felder — `scan.ignore`,
`matrix.classes[].paths`/`.order`, `mentions.artifacts`/`.documents` und die
`exempt-paths` der Module.

**Eine Ausnahme, gemessen und benannt:** Die `exempt-paths` der Module
`workflows` und `reviews` werden mit **blankem** `path.Match` geprüft — dort
zählt nur die **Segmentzahl**, und `**` steht für genau ein Segment, wie `*`.
`workflows` liest sein Verzeichnis nicht rekursiv, seine Kandidaten liegen also
immer eine Ebene tief, und ein Muster der Form `<dir>/<datei>` trifft sie.
`reviews` liest mit `recursive: true` auch Unterverzeichnisse: Eine Ausnahme
für einen Slice in einem Unterverzeichnis nennt dessen Pfad ausgeschrieben,
samt Unterverzeichnis; die `**/`-Form vor dem Dateinamen
trifft nur eine Ebene unter `done/`, weder einen Slice direkt darin noch einen
tiefer. `scan.ignore`, `matrix` und `mentions` verwenden die volle Semantik
oben.

### Module wählen

```yaml
modules: [links, anchors, ids, matrix]  # Netz-Module external/sources separat zuschalten
```

### Kennungs-Muster (Modul `ids`)

```yaml
ids:
  patterns:
    - regex: 'ADR-\d{4}'
      target: docs/plan/adr/   # wo die Kennung definiert ist
      link-policy: always      # auch Inline-Code-Vorkommen linkpflichtig
      exempt-paths: [CHANGELOG.md]
```

### Referenzmatrix (Modul `matrix`)

```yaml
matrix:
  classes:
    - name: spec
      paths: [spec/lastenheft.md]
    - name: adr
      paths: ["docs/plan/adr/[0-9]*.md"]
  rules:
    - {from: spec, to: adr, allow: false}
  status:
    forbidden: [superseded, deprecated]
  exclude-sections: [Historie]
```

### Weitere Module

```yaml
codepaths:
  roots: [docs, spec]          # Pfade in Inline-Code prüfen
  exempt-paths: ["docs/reviews/**"] # Dateien ganz ausnehmen (Glob, wie ids)
  ignore-refs: ["tools/altes-skript.sh"] # Alias des geteilten ignore-refs (nur codepaths)
hostpaths:
  prefixes: [home, Users]       # Verzeichnisnamen OHNE / und ~ (sonst Exit 2)
  variables: [HOME]             # opt-in: $HOME/…, ${HOME}/… und "$HOME"/… gelten als Home-Verweis (Namen ohne $)
  exempt-targets: ["~/Library/**"] # Globs über den gemeldeten Pfad; beginnen mit /, ~ oder einer genannten Variablen ($HOME/…)
external:
  timeout-seconds: 10
diagrams:                      # Kennungen in Diagramm-Fences prüfen
  fences: [mermaid]            # zu öffnende Diagramm-Sprachen (Default mermaid)
  exempt-paths: ["docs/reviews/**"] # Dateien ganz ausnehmen (Glob, wie ids)
  patterns:
    - regex: 'ARC-\d{2}'
      defined-in: spec/architecture.md  # Token muss hier (außerhalb Fences) vorkommen
versions:                      # gepinnte Versions-Verweise gegen die aktuelle Version
  pin-pattern: 'ghcr\.io/[^\s:]+:(v\d+\.\d+\.\d+)'  # Version in Capture-Gruppe 1
  current-from: version.md#aktuell  # Datei#Anker (Span) mit der aktuellen Version
  exempt-paths: [CHANGELOG.md] # historische Pins ausnehmen (Glob)
  # ODER — mehrere Muster-Quellen-Paare statt eines; NICHT zusammen mit der
  # Kurzform oben (beides gesetzt ⇒ Exit 2), exempt-paths gilt je Paar:
  # patterns:
  #   - pin-pattern: 'ghcr\.io/[^\s:]+:(v\d+\.\d+\.\d+)'
  #     current-from: version.md#aktuell
  #     exempt-paths: [CHANGELOG.md]
  #   - pin-pattern: 'ai-harness-course/tree/(v\d+\.\d+\.\d+)'
  #     current-from: harness/conventions.md#baseline
vcs:                           # git-Diff-Immutabilität (opt-in; braucht .git + Range)
  paths: ["docs/plan/adr/[0-9]*.md"]    # geschützte Datei-Klasse (Glob)
  immutable-when: '^\*\*Status:\*\* Accepted'        # BASE immutabel ab dieser Zeile (nur außerhalb von Code-Blöcken)
  exclude-sections: [Geschichte]        # Abschnitte, die nicht zum Core zählen
  status-line: '^\*\*Status:\*\*'       # Kopf-Status-Zeile (aus dem Core gestrippt)
  head-allow: '^\*\*Status:\*\* (Accepted|Superseded by ADR-[0-9]{4})'  # erlaubter Status-Übergang
  # ignore-link-targets: true           # reiner Pfad-Nachzug einer umgezogenen Datei ist keine Drift
  # follow-renames: true                # Nachzug auf eine in der Range umbenannte Datei ist keine Drift
commits:                       # Traceability-Kennung in Commit-Messages (opt-in; git)
  id-patterns:                 # gültige Kennungen; eine Message ohne Match ⇒ commit-untraceable
    - 'ADR-\d{4}'
    - 'slice-\d+'
  exempt-pattern: '^(Merge |Revert )'   # kennungsfreier Betreff (Merge/Revert)
tracked:                       # Getrackt-Status von Link-Zielen (opt-in; git-Index, ohne Range)
  exempt-targets: ["build/**"] # absichtlich untrackte Ziele (Glob über den aufgelösten Pfad)
targets:                       # Deklarations-Konsistenz Doku ↔ Build-Targets (opt-in; hermetisch, kein git)
  makefiles: [Makefile, "harness/mk/*.mk"]  # Pfad oder Glob; Glob ohne Treffer ⇒ Exit 2
  doc-tables: [AGENTS.md]      # make-X-Tabellen (Richtung 1 ⇒ gate-phantom)
  authority: [AGENTS.md, harness/targets.md]  # Vollständigkeits-Quelle(n), Pfad oder Liste (Richtung 2 ⇒ gate-undocumented)
  authority-disjoint: true     # opt-in: ein Target, das zwei authority-Dateien in der ersten Zelle führen ⇒ gate-declared-twice
  exempt-targets: []           # Regelnamen EXAKT (kein Glob, anders als tracked) — Utility ohne Doku-Pflicht
trace:                         # konfigurierbare RTM-Quellen (KEIN Modul; steuert nur --trace)
  # requirements: darf auch eine Liste von Quellen sein (Überschriften UND Tabelle in einer Datei, siehe „Konfigurierbare RTM-Quellen")
  requirements:
    source: spec/lastenheft.md              # nichtleer explizit: fehlend/0 Treffer => Exit 2
    id-pattern: 'GG-[A-Z][A-Z0-9]*-\d{3}'  # Anforderungs-Kennung (Default: <PREFIX>-FA-…/-QA-…)
    format: headings                         # headings (Default) oder table
    # table:                                 # Pflicht bei format: table; exakte Header-Namen
    #   id-column: Kennung
    #   text-column: Anforderung
    #   # text-columns: [Anforderung, Akzeptanzkriterium] # alternativ zu text-column
    #   modality-column: Prioritaet          # optional; sonst Textspalte
    #   duplicate-ids: error                 # error (Default), first oder last
    modality: {}                          # RFC-2119-Stufe je Anforderung (eigene Spalte); {} = DE+EN-Defaults, require-levels [must]
  slices:
    file-pattern: '^(\d+)-.*\.md$'          # Slice-Dateiname NNN-titel.md (Capture 1 = Owner-Kennung)
  coverage:                                 # kuratierte Coverage-Quellen (eigene RTM-Spalte)
    - files: [docs/plan/traceability.md]    # EXPLIZITE Dateien (keine dir/pattern → keine ADR-Kontamination)
      label: Trace                          # Owner-Kennung in der Coverage-Spalte
      ranges: true                          # GG-QA-001..006 → alle sechs; gegen id-pattern validiert
      # sections: ["27.1 Anforderung zu Design"]                      # Whitelist (voller Heading-Text)
      # exclude-sections: ["27.1.1 Anforderungen ohne Design-Artefakt"]  # Blacklist (voller Heading-Text)
```

d-check kennt **vier** Ventil-Achsen, um eine Referenz von der Prüfung auszunehmen.
Sie greifen an unterschiedlichen Stellen und ergänzen sich — vom gröbsten zum
feinsten Schnitt:

- **`scan.ignore`** (Quelle, ganze Datei): eine Datei wird gar nicht erst gescannt,
  ihre Referenzen erreichen **kein** Modul. Der gröbste Schnitt.
- **`exempt-paths`** (ganze Datei, je Modul): nimmt **ganze Dateien** von der Prüfung
  **eines** Moduls aus — `ids` (je Muster), `versions` (je Muster-Quellen-Paar),
  `structure` (je Regel), `matrix`, `codepaths`, `diagrams`, `workflows`,
  `reviews`, `file` und `linelength` (jeweils modulweit); der Rest wird weiter gescannt.
  `hostpaths` und `tracked` führen statt dessen `exempt-targets` (Globs über das
  gemeldete Ziel). Die übrigen Module haben keinen der beiden Schlüssel.
- **`d-check:ignore`** (eine Zeile): der Marker nimmt **eine einzelne Zeile** aus —
  in `codepaths`, `ids`, `versions` und `diagrams`. Bei `ids` gilt er für nackte
  wie für Inline-Code-Vorkommen, unabhängig von der Link-Politik; bei `versions`
  nimmt er die Zeile **allen** Muster-Quellen-Paaren aus, während `exempt-paths`
  dort paar-lokal wirkt. **Die übrigen Module kennen ihn nicht** — ein
  `matrix`-Befund etwa wird behoben oder **strukturell** ausgenommen
  (`exclude-sections`, `allow-supersede-lineage`), nicht zeilenweise
  stummgeschaltet. Diese vier sind eine **benannte Liste, kein ableitbares
  Kriterium**: `matrix`, `structure` und `citations` melden ebenfalls auf
  Zeilen und tragen den Marker nicht — `citations` sogar keine der drei
  **feinen** Achsen (`exempt-paths`, `ignore-refs`, Marker), obwohl es
  dieselben Grund-Codes meldet wie das ventil-tragende `codepaths`. Die
  **grobe** Achse `scan.ignore` gilt dagegen für jedes Modul; ein modul-lokaler
  `scope` ist kein Ventil, sondern begrenzt die Scan-Menge des einen Moduls.
- **`ignore-refs`** (Ziel, querschnittlich): nimmt bestimmte **aufgelöste
  Ziel-Pfade** von der Existenz-/Anker-Prüfung aus — **referenz-weit** (datei- und
  zeilen-unabhängig) und geteilt von `links`, `anchors` und `codepaths`.

  **Wo der Marker wirkt — und wo er nur erwähnt ist.** Bei `codepaths` und `ids`
  zählt er nur **außerhalb** von Code-Blöcken **und außerhalb von Inline-Code**:
  in Backticks ist er eine **Erwähnung**, keine Direktive. Ohne das könnte diese
  Seite hier ihn nicht beschreiben, ohne sich selbst auszunehmen — genau das war
  im Lastenheft an fünf Stellen passiert. Bei `versions` und `diagrams` wird er
  weiterhin **roh** erkannt — aus zwei **verschiedenen** Gründen. Bei `diagrams`
  ist es strukturell: es liest die Zeilen **innerhalb** eines Fence und die
  Öffnungszeile, und dort ist ein Backtick literaler Inhalt. Bei `versions` ist
  es eine **benannte Grenze**: es liest **alle** Zeilen, also auch Prosa-Zeilen,
  und auf einer solchen antwortet `d-check` damit **zweifach** — `codepaths`
  meldet dort, wo `versions` schweigt. Wer eine Zeile mit einer Erwähnung in
  Backticks schreibt, muss das wissen.
  **Zwei Ränder, die aus der Absatz-Erkennung folgen:** eine Backtick-Spanne
  desselben Absatzes verschluckt auch einen **gesetzten** Marker (er wirkt dann
  nicht — Falsch-Rot), und ein **unpaariger** Backtick weiter oben kippt die
  Parität, sodass eine Erwähnung doch als Direktive wirkt (stilles Grün). Die
  Regel oben gilt also nur bei gerader Backtick-Parität des Absatzes.
  **Auch die Form folgt der Eingabe.** Bei `codepaths` und `ids` muss der
  Marker in einem **HTML-Kommentar** stehen — `<!-- d-check:ignore (Grund) -->`;
  eine **blanke** Erwähnung in Prosa wirkt nicht. Bei `versions` und `diagrams`
  ist er ein **Token**, weil dort kein Markdown-Kommentar die Lexik bildet — im
  `mermaid`-Fence versteckt ihn die Diagramm-Sprache (`%% d-check:ignore`).
  **Konservativ:** ein `>` im Kommentar vor dem Marker lässt ihn nicht gelten.
  **Der Preis:** wer den Marker setzt, muss wissen, für welches Modul.

**Im Modul `diagrams` ist der Marker ein Token, kein HTML-Kommentar** — und er
wirkt an genau **zwei** Orten, beide innerhalb eines Fence. Dort ist ein
HTML-Kommentar kein Kommentar, sondern Diagramm-Text; das Modul sucht deshalb
die **Zeichenfolge** selbst, unabhängig davon, was sie umgibt.

**Erster Ort — die Öffnungszeile des Fence.** Der Marker nimmt dort den
**ganzen** Block aus. Er steht im Infostring, ist also weder HTML- noch
Diagramm-Kommentar und braucht kein Kommentar-Zeichen:

```mermaid d-check:ignore (Beispiel-Diagramm, erfundene Kennungen)
flowchart LR
    A["ARC-42 Frontend"] --> B["ARC-43 Backend"]
```

**Zweiter Ort — eine einzelne Diagramm-Zeile.** Dort nimmt der Marker nur diese
eine Zeile aus, und dort ist er echter Diagramm-Inhalt: Sie müssen ihn vor dem
Renderer verstecken, in Mermaid als `%% d-check:ignore`. Die übrigen Zeilen
desselben Blocks bleiben geprüft.

**Auf der schließenden Fence-Zeile wirkt er nicht.** Sie ist keiner der beiden
Orte; wer den Marker dort symmetrisch zur Öffnungszeile setzt, bekommt den
Befund weiterhin. Ohne Marker bleibt für `diagrams` nur
`diagrams.exempt-paths` (ganze Datei), der modul-lokale `diagrams.scope` oder
`scan.ignore` — Schnitte, die mehr wegnehmen, als gemeint war.

`ignore-refs` ist das **Ziel-Achsen-Pendant** zu `scan.ignore` (Quell-Achse): jenes
entfernt eine ganze Datei vom Scan, dieses ein einzelnes **Ziel** von der Prüfung —
gleich, in welcher Datei die Referenz steht. Es steht als **Top-Level-Liste**; jeder
Eintrag trägt drei Felder:

```yaml
ignore-refs:
  - in: "lab/templates/**"                    # nur Referenzen AUS diesen Dateien (optional; ohne in = repo-weit)
    refs: ["lab/templates/**"]                # diese aufgelösten Ziele ignorieren (Template-Platzhalter)
    keep: ["lab/templates/**/*.template.md"]  # aber diese echten Verweise scharf lassen
```

- **`refs`** (Pflicht): Globs auf den **aufgelösten** Ziel-Pfad. Leer/fehlend ⇒ der
  Eintrag ignoriert nichts.
- **`keep`** (optional): Ausnahmen — ein von `refs` getroffenes Ziel bleibt geprüft,
  wenn ein `keep`-Glob es trifft. `keep` gewinnt **reihenfolge-unabhängig**.
- **`in`** (optional): Quell-Skopus — ein Glob auf die **Quelldatei**. Gesetzt, gilt
  der Eintrag nur für Referenzen in passenden Dateien.

Zwei typische Fälle. Ein **Template-Verzeichnis**, dessen Platzhalter-Pfade erst im
Ziel-Repo auflösen: `in` skopiert auf die Templates, `refs` ignoriert die Platzhalter,
`keep` hält die echten (Kurs-/Template-internen) Verweise scharf — so wird das ganze
Verzeichnis geprüft, ohne die Platzhalter-Fehlalarme. Oder ein **Tombstone**: ein
bewusst entfernter Pfad, den immutable/historische Doku (z. B. eine akzeptierte ADR)
noch zitiert und der sonst als `codepath-missing` dangelte, ohne dass man die immutable
Doku editieren dürfte.

Bewusster Akt **mit Gate**: ohne passenden Eintrag meldet ein fehlendes Ziel weiter
(`target-missing`/`codepath-missing`/`anchor-missing`) — nichts verschwindet still.
Die Globs matchen den **aufgelösten, Wurzel-relativen** Pfad (bzw. die Quelldatei),
nicht die rohe `./`-/`../`-Schreibweise, die der Befund unter `Target` zeigt; tragen
Sie den Pfad also so ein, wie er von der Repo-Wurzel aus lautet. Die Symlink-Ablehnung
bleibt unberührt. Der frühere modul-lokale Schlüssel `codepaths.ignore-refs` bleibt als
**Alias** gültig (kein Config-Bruch): er wirkt wie ein `ignore-refs`-Eintrag ohne
`in`/`keep`, skopiert auf `codepaths`.

### Ortsfeste Verweise in Lifecycle-Verzeichnissen (`links.resolve-from`)

Wo Dateien per `git mv` zwischen Geschwister-Verzeichnissen **wandern** — ein
Planning-Lifecycle wie `open/ → in-progress/ → done/` ist der Anlassfall —, ist
ein relativer Nachbar-Verweis am Ist-Ort grün und bricht beim nächsten
Verzeichniswechsel. `links.resolve-from` meldet ihn **vor** dem Move: jede
Datei in einem wandernden Verzeichnis muss jedes relative Ziel von **jedem**
Ort ihrer Gruppe auflösen, und überall auf **dasselbe** Ziel.

```yaml
links:
  resolve-from:
    - dirs:                                # wandernde Geschwister-Orte (min. 2) — nur deren Dateien sind Quellen
        - docs/plan/planning/open
        - docs/plan/planning/in-progress
      fixed-dirs:                          # ortsfeste Ziele (z. B. Ruheort): zählen als Ort, prüfen aber nicht
        - docs/plan/planning/done
```

- **Quellen sind nur Dateien in `dirs`-Verzeichnissen** (exakter Verzeichnis-Treffer,
  keine Unterverzeichnisse). Dateien in `fixed-dirs` sind am Endzustand — ihre
  Verweise müssen nur vom Ist-Ort auflösen.
- **Befund ist `link-position-dependent`**, und die Reparatur ist das
  **Präfixieren des Pfads**, nicht das Anlegen des Ziels — am Ist-Ort ist nichts
  kaputt. Ein Ziel, das schon am Ist-Ort fehlt, meldet weiter nur
  `target-missing` (kein Doppelbefund).
- **Absichtlich ortsgebundene Verweise** nehmen Sie über das bestehende
  [`ignore-refs`](#weitere-module) aus — dasselbe Ventil, referenz-weit.
- **Fail-closed:** eine Gruppe, deren `dirs`-Orte **alle** fehlen, und ein Ort,
  der als **Datei** existiert, melden über denselben Code. Ein **einzelner**
  fehlender Ort meldet bewusst nicht — git überträgt leere Verzeichnisse nicht,
  ein legitim geleertes Lifecycle-Verzeichnis fehlt auf jedem frischen Klon.
- **Grenzen:** die Gruppen-Orte müssen im wirksamen Scan-Bereich liegen (eine
  nie gescannte Datei ist still keine Quelle), und wandert das **Ziel** statt
  der Quelle, meldet die Prüfung nichts. Config-Fehler (unter zwei `dirs`,
  absolute Pfade, ein Verzeichnis in zwei Gruppen) brechen mit Exit 2 ab.

Ohne den Block ist der Befundsatz byte-identisch.

### Zitate und Zeilen-Referenzen gegen ihre Quelle prüfen (`codepaths.check-lines` / Modul `citations`)

Zwei opt-in-Fähigkeiten prüfen `datei:zeile`-**Zitate**, die sonst still ins Leere
zeigen können (etwa nach einem Tag-Bump einer committet-vendored Baseline).

`codepaths.check-lines` (bool, Default `false`) verifiziert die **Zeilen-Referenz**
eines Inline-Code-Pfads: trägt `` `datei:<von>-<bis>` `` (oder `` `datei:<zeile>` ``)
einen Bereich, muss das Ziel existieren und mindestens `<bis>` Zeilen haben (sonst
`citation-out-of-range`), und `<von>` darf nicht größer als `<bis>` sein (sonst
`citation-inverted-range`). Ohne den Schalter wird das Zeilen-Suffix wie bisher
abgetrennt und verworfen — **byte-identisch** zum bisherigen Verhalten.

Das Modul `citations` (opt-in, `--enable citations`) prüft **wortgleiche Zitate**. Die
Direktive `<!-- d-check:cite <pfad>:<von>-<bis> -->` markiert das folgende Zitat — die
nächste nicht-leere Zeile als `>`-Blockquote **oder** den nächsten inline-Zitat-Span
(`„…"` bzw. `"…"`). Leerzeilen dazwischen sind unschädlich — gesucht wird der
nächste nicht-leere Kandidat. **Ein Code-Block dazwischen trennt dagegen:** dann
folgt der Direktive kein Zitat (fail-closed, Exit 2, siehe unten). Dasselbe gilt
innerhalb eines `>`-Blocks — ein Code-Block beendet ihn. Quell-Spanne und Zitattext werden
**whitespace-normalisiert** (jeder Umbruch-/Leerraum-Lauf zu einem Leerzeichen); das
Zitat muss ein zusammenhängender **Teilstring** der Quelle sein, sonst
`citation-mismatch`. So besteht ein re-wrapped, mitten in der Zeile beginnendes Zitat,
während jede echte Wort-Abweichung bricht. Zitate unter 16 Zeichen bleiben ungeprüft
(ein sehr kurzer Teilstring träfe zufällig). Ein Repo-Escape des Ziels ist ein Befund;
eine **malformte** Direktive oder ein **fehlendes** Zitat ist fail-closed (Exit 2) —
eine kaputte Direktive ist ein Autoren-Fehler, kein Schweigen.

**Wo die Direktive wirkt — und wo sie nur erwähnt ist.** Sie zählt nur
**außerhalb** von Code-Blöcken **und außerhalb von Inline-Code**: in Backticks
geschrieben ist sie eine **Erwähnung**, keine Direktive. Ohne das könnte diese
Seite hier ihre eigene Syntax nicht zeigen, ohne den Lauf abzubrechen. Trägt
eine Zeile beides, gilt die freie Direktive. **Drei Grenzen, die daraus folgen:**
die Erkennung wirkt **absatzweit**, eine freie Direktive wird also auch
verschluckt, wenn eine Backtick-Spanne des Absatzes sie umschließt (öffnet eine
Zeile vorher, schließt eine Zeile später); ein **Pfad** in Backticks fällt
fail-closed statt zu einem Befund mit leerem Ziel; und eine Backtick-Spanne
zwischen `<!--` und dem Marker verschwindet, kann eine Direktive also auch
**erzeugen**. Die **Ventil**-Direktive `d-check:ignore` folgt derselben Regel,
aber **nur bei zwei ihrer vier Konsumenten**: bei `codepaths` und `ids` zählt
sie ebenfalls nur außerhalb von Inline-Code (und muss dort
zusätzlich in einem HTML-Kommentar stehen), bei `versions` und `diagrams` wird
sie weiterhin auf der **rohen** Zeile erkannt und wirkt auch aus Backticks
heraus. Wer den Marker setzt, muss also wissen, für welches Modul — der
Ventil-Überblick weiter oben führt die Unterscheidung aus.

**Die zitierte Quelle ist nicht Teil des Scans.** Gelesen wird sie **roh und
typunabhängig**: sie muss weder Markdown sein noch in der Scan-Menge liegen.
`scan.ignore` und `citations.scope` skopieren die **prüfende** Datei, nicht das
Ziel — eine ausgeschlossene Datei kann also weiterhin zitiert werden.

```yaml
codepaths:
  check-lines: true       # datei:<von>-<bis>-Zeilen-Referenzen verifizieren
# citations wird über --enable citations bzw. modules: [..., citations] aktiviert
```

**Achtung, dieselben Grund-Codes — verschiedene Ventil-Lage.**
`citation-out-of-range` und `citation-inverted-range` können aus **beiden**
Fähigkeiten kommen, und der Grund-Code sagt Ihnen nicht, aus welcher. Für die
Reparatur ist das der entscheidende Unterschied:

| Ventil-Achse | `codepaths.check-lines` | Modul `citations` |
|---|---|---|
| Auslöser | `` `datei:<von>-<bis>` `` in Inline-Code | Direktive `<!-- d-check:cite … -->` |
| `scan.ignore` (Quelldatei) | ja | ja |
| modul-lokaler `scope` | ja (`codepaths.scope`) | ja (`citations.scope`) |
| `exempt-paths` (Datei, modulweit) | ja (`codepaths.exempt-paths`) | **nein** |
| `ignore-refs` (Ziel, querschnittlich) | ja | **nein** |
| Zeilen-Marker `d-check:ignore` | ja | **nein** |

Die beiden **groben** Achsen wirken also für beide: `scan.ignore` nimmt die
Quelldatei aus dem Scan, `citations.scope` (Wurzeln plus `ignore`) skopiert das
Modul modul-lokal. Was `citations` **nicht** hat, sind die **feinen** Achsen —
`exempt-paths`, das geteilte `ignore-refs` und den Zeilen-Marker. Ein
`citation-out-of-range` aus einer `d-check:cite`-Direktive lässt sich deshalb
nicht **einzeln** stummschalten: entweder Sie beheben ihn (Bereich korrigieren,
Direktive entfernen) oder Sie nehmen die **ganze Datei** heraus. Wer den Marker
an eine `d-check:cite`-Zeile schreibt, ändert nichts; derselbe Marker an einer
Inline-Code-Zeilen-Referenz wirkt sehr wohl.

Ein Wort zur Erwartungshaltung: dieser Unterschied ist eine **Eigenschaft des
heutigen Stands**, keine zugesagte Semantik — weder Lastenheft noch
Spezifikation begründen ihn. Verlassen Sie sich für die groben Achsen auf die
Tabelle, nicht auf eine Regel, die Sie sich daraus herleiten.

### Immutabilität über eine Commit-Range prüfen (Modul `vcs`)

Das Modul `vcs` vergleicht den **Core** einer immutablen Datei über zwei
git-Stände — es braucht daher eine **Commit-Range** und ist nie ein Default-Modul.
Aufruf über `--range <base>..<head>` (CI/Push) oder `--staged` (lokaler
pre-commit); ohne `.git`/Range bricht es ab (fail-closed). Das `--print-mk`-Target
`doc-immutable` verteilt diese Prüfung an eigene Repos (kein kopiertes Skript):

```bash
# Range aus dem CI; STAGED=1 für einen lokalen pre-commit-Lauf:
make doc-immutable RANGE="$BASE..$HEAD"
```

**Eine verlinkte Datei zieht um.** Ohne weitere Einstellung ist jeder geänderte
Link-Pfad in einer immutablen Datei Drift — auch wenn nur das Ziel einer
umgezogenen Datei nachgezogen wird. Mit `vcs.ignore-link-targets: true` normiert
das Modul vor dem Vergleich jedes Link-Ziel, das in BASE oder HEAD auf eine Datei
oder ein Verzeichnis auflöst, auf Dateiname und Anker; ein reiner Pfad-Nachzug
ergibt so denselben Core. Drift bleiben: ein Ziel auf eine Datei mit anderem
Namen (ohne `vcs.follow-renames`, siehe unten) oder auf keine existierende, eine
Anker-Änderung und jede Änderung am Linktext oder an der übrigen Zeile. Was ein
Link ist, liest `vcs` wie das Modul `links`; in Code, Zitaten und HTML-Blöcken
wird nichts normiert. **Grenze:** ohne `vcs.follow-renames` wird geprüft, dass
das neue Ziel existiert und denselben Namen trägt, nicht, dass es dieselbe Datei
ist. **Für den `--staged`-Lauf:** ziehen Sie die Verweise im selben Commit nach,
der die Datei verschiebt — in einem späteren Commit kennt der gestagte Vergleich
den alten Pfad nicht mehr, und das alte Ziel gilt als Drift.

**Eine verlinkte Datei wird umbenannt.** Wechselt die Datei beim Umzug ihren
Namen — etwa bei einer Layout-Migration —, hilft `vcs.ignore-link-targets`
nicht: das Werkzeug weiß nicht, ob der Link nachgezogen oder auf ein anderes
Dokument umgebogen wurde. Mit `vcs.follow-renames: true` beantwortet die
git-Historie der Range die Frage: ein Nachzug auf den **neuen Namen** einer in
der Range umbenannten Datei ist keine Drift. Der Schlüssel ist unabhängig von
`vcs.ignore-link-targets`; ohne ihn liest das Modul keinen Commit zwischen BASE
und HEAD, und die Ausgabe bleibt unverändert.

```yaml
vcs:
  paths: ["docs/plan/adr/[0-9]*.md"]
  immutable-when: '^\*\*Status:\*\* Accepted'
  follow-renames: true     # Nachzug auf eine in der Range umbenannte Datei folgt
```

Als Umbenennung gilt, was die Historie als **Inhalts-Gleichheit** zeigt: in
einem Commit verschwindet ein Pfad, und ein anderer erscheint mit demselben
Inhalt — gleiches Blob und gleiche Art (Datei oder Symlink; das Ausführbar-Bit
zählt nicht). Eine Ähnlichkeits-Schwelle gibt es nicht. Gelesen wird jeder
Commit der Range gegen seinen Eltern-Commit; Umbenennungen verketten sich
entlang der Abstammung (A → B, später B → C ergibt A → C), und ein Merge-Commit
trägt selbst keine bei. Der Move und der Nachzug dürfen im selben oder in
verschiedenen Commits liegen. Mit `--staged` ist der einzige Schritt HEAD gegen
den Index.

Was **nicht** folgt und Drift bleibt:

- die Umbenennung der **immutablen Datei selbst** — ihr Pfad ist stabil;
- Umbenennen und im selben Commit ändern, ebenso eine Umbenennung, bei der ein
  Werkzeug den Inhalt im selben Akt ersetzt; eine Inhaltsänderung in einem
  **späteren** Commit folgt dagegen — die Zusage ist Pfad-Identität entlang der
  Historie, nicht Inhalts-Identität des Ziels;
- Mehrdeutigkeit: tragen mehrere verschwundene oder mehrere neue Pfade eines
  Commits denselben Inhalt (Kopien, leere Dateien), führen die Linien der Range
  zu zwei Enden, oder verschwindet der Pfad auf einer Linie ohne Ende, hat die
  Quelle keine Umbenennung;
- ein Tausch zweier Namen und ein Name, den die Range freimacht und neu belegt:
  ein Ende, das schon in BASE lag, nimmt nicht teil, ebenso ein Ende, das auch
  Ende einer zweiten Quelle ist;
- ein Link auf ein umbenanntes **Verzeichnis** (ein Link auf eine Datei darin
  folgt deren eigener Umbenennung);
- mit `--staged` ein Move, der in einem früheren Commit liegt — dort sieht nur
  die Range beide Commits;
- eine Basis, die kein Vorfahr von HEAD ist: die Range trägt dann keine
  Umbenennung, das Modul urteilt wie ohne den Schlüssel, ohne Exit 2.

Ein **Umbiegen** auf eine andere, nicht umbenannte Datei, ein geänderter Anker
und jede Änderung am Linktext oder an der übrigen Zeile bleiben Drift. Mit
beiden Schlüsseln wird ein teilnehmendes Ziel wie mit `vcs.follow-renames`
allein gleichgesetzt und jedes andere wie mit `vcs.ignore-link-targets` allein
auf Dateiname und Anker normiert; ein Nachzug zwischen einem teilnehmenden und
einem nicht teilnehmenden Ziel bleibt Drift, auch bei gleichem Dateinamen.

**Was der Schlüssel liest.** Mit `vcs.follow-renames` liest `vcs` jeden Commit
der Range, die Bäume der Schritte und ihrer Eltern-Commits und die Teilbäume, die
sich darin unterscheiden — über die Scan-Menge und `vcs.paths` hinaus; eine
Umbenennung irgendwo im Repository zählt, und die Laufzeit wächst mit der Länge
der Range. Von einer Datei liest die Erkennung nur die Kennung ihres Inhalts.
Ein unlesbares Objekt, das die Erkennung braucht, ist **Exit 2** — auch wenn
BASE und HEAD lesbar sind. Ein Gitlink (Submodul) und ein Verzeichnis nehmen
nicht teil; ersetzt ein Gitlink eine immutable Datei an ihrem Pfad, meldet das
Modul `core-drift-vcs`.

**Grenze — Pack-Dateien ohne gültiges Hash-Suffix oder ohne passenden Index
sind unsichtbar.** `vcs` liest die Objektdatenbank über eine reine
Go-Bibliothek (kein `git`-Binary), und deren `DotGit`-Schicht findet einen
Pack primär unter git's kanonischem Namen `pack-<Hash-des-Packs>.{idx,pack}`.
Der Adapter löst zusätzlich jeden Pack auf, dessen Datei einen gültigen
SHA1/SHA256-Hash als Namens-Suffix trägt **und** eine passende `.idx`-Datei
hat — unabhängig vom Präfix. Der praktische Fall, den das abdeckt, ist
`git maintenance run --task=loose-objects`: Es schreibt `loose-<Hash>.pack`,
und Objekte, die danach nur noch dort liegen, sind für das Modul weiterhin
auffindbar. Unsichtbar bleibt nur ein Pack **ohne** gültiges Hash-Suffix oder
**ohne** passenden Index — etwa ein Garbage-Name oder ein Hash, der zu keiner
Idx-Datei passt.

Je nachdem, was ein solcher unauflösbarer Pack verschluckt, sehen Sie
`staged-Basis "HEAD" nicht auflösbar: reference not found`,
`Range-Spitze "<ref>" nicht auflösbar: nicht vollständig lesbarer Tree zu
"<ref>": nicht lesbarer Unterbaum "<name>": object not found` oder
`nicht lesbares Objekt zu "<pfad>" in "<ref>": file not found` — **alle mit
Exit 2**. Der Lauf verweigert die Aussage, statt fälschlich grün zu melden.
**Abhilfe:** `git repack -A -d` in Ihrem Repository — danach liegen alle
Objekte wieder unter dem kanonischen Namen. `git` selbst ist von der
Namensform nicht betroffen und arbeitet durchgehend normal; nur ein Pack ohne
gültiges Hash-Suffix oder ohne passenden Index betrifft diese Prüfung noch.

> **Wichtig, wenn Sie ein Image bis `v0.76.0` pinnen.** Dort meldete `vcs`
> einen unlesbaren Pack-Inhalt teils **nicht**: `0 Befunde`, Exit 0, obwohl der
> Core geändert war, oder fälschlich `core-drift-vcs` „gelöscht oder
> umbenannt“. Ab `v0.76.1` ist das behoben (Einzelheiten im
> [CHANGELOG](../../CHANGELOG.md)). Solange Sie `v0.76.0` oder älter pinnen,
> prüfen Sie einmalig mit `ls .git/objects/pack/`, dass jede `.pack`-Datei mit
> `pack-` beginnt.

**Eine leere Range ist kein grüner Lauf.** Löst die Range auf, enthält aber
keinen einzigen Commit — Basis und Spitze benennen denselben Commit, oder die
Spitze ist von der Basis aus schon erreichbar —, bricht `vcs` mit **Exit 2**
ab: `Range-Leerfall "<base>".."<head>" — … es wurde nichts geprüft`. „Nichts
geprüft" ist etwas anderes als „geprüft, nichts gefunden". Der typische Fall
ist ein CI-Checkout ohne volle Historie, in dem `HEAD..HEAD` auflöst und null
Commits zählt. Die Erreichbarkeits-Prüfung braucht die **volle Historie**: in
einem shallow-Klon bricht der Lauf auch bei nicht-leerer Range ab
(`Range-Basis-Vorfahren nicht lesbar`). **Abhilfe:** im CI mit
`fetch-depth: 0` auschecken. `--staged` ist davon nicht betroffen, und das
Modul `commits` behält sein bisheriges Range-Verhalten.

**`commits` (unten) war von dem stillen Fall nie betroffen** und bricht ab —
gemessen, nicht angenommen. **`tracked` ist gar nicht betroffen**, weil es den
git-Index liest statt der Objektdatenbank.

### Traceability-Kennungen in Commit-Messages prüfen (Modul `commits`)

Das Modul `commits` prüft, dass jede **Commit-Message** eine Traceability-Kennung
(`id-patterns`) trägt — die verteilbare Form der früheren `trace-check`-Prüfung. Es
liest die Messages über denselben git-Port wie `vcs` (kein git-Binary, kein Netz)
und kennt zwei Quellen: `--range <base>..<head>` (jede Nicht-Merge-Commit-Message
der Range, für CI/Push) und `--commit-msg <datei>` (eine einzelne Pending-Message,
für den commit-msg-Hook; `-` liest von stdin). Merge-/Revert-Betreffe nimmt
`exempt-pattern` aus. Das `--print-mk`-Target `doc-commits` verteilt die
Range-Prüfung an eigene Repos:

```bash
# Range aus dem CI (base..head):
make doc-commits RANGE="$BASE..$HEAD"
```

**Grenze — dieselbe Pack-Auflösung wie bei `vcs`, aber mit besserem
Ausgang.** Weil `commits` denselben git-Port benutzt, gilt hier dieselbe
Auflösung: ein Pack mit gültigem Hash-Suffix **und** passender `.idx`-Datei
wird unabhängig vom Präfix gelesen (Einzelheiten oben bei
[`vcs`](#immutabilität-über-eine-commit-range-prüfen-modul-vcs)). Unsichtbar
bleibt nur ein Pack ohne gültiges Hash-Suffix oder ohne passenden Index. Sie
sehen dann `Range-Basis "<base>" nicht auflösbar: reference not found` oder
`commit <sha> nicht lesbar: object not found`, jeweils mit **Exit 2**;
`git repack -A -d` behebt es.

**Dieses Modul war von dem stillen Fall nie betroffen**, den `vcs` in älteren
Images hatte — gemessen an einem unsichtbar gemachten Zwischen-Commit, der
den Lauf mit Exit 2 abbricht. Verlassen Sie sich trotzdem nicht darauf, dass
ein grüner Lauf des einen etwas über den anderen sagt: Die beiden lesen
dieselbe Objektdatenbank, treffen darin aber unterschiedliche Objekte.

### Planning-Lifecycle, Closure-Notizen und Wellen-Register prüfen (Modul `planning`)

Das Modul `planning` prüft **hermetisch** (nur der Arbeitsbaum, kein git) eine
Planning-Lifecycle-Invariante: die Roadmap trägt den Ruhe-Marker (`marker`, Default
„Keine aktive Welle") in ihrem `heading`-Block (Default `## Aktuelle Welle`) genau
dann, wenn **kein** `slice-*` (`slice-glob`) im Roadmap-Verzeichnis liegt — sonst
`planning-drift`. Bei fehlender oder **mehrdeutiger** (mehrfacher) Überschrift bzw.
fehlender Roadmap-Datei bricht es fail-closed ab. **Gezählt wird nur außerhalb
von Code-Blöcken:** eine Roadmap, die ihren eigenen Abschnitt als Beispiel zeigt,
gilt nicht als mehrdeutig, und eine Raute-Zeile in einem Beispiel-Block beendet
den Aktiv-Block nicht. Wo der Block endet, entscheidet dieselbe
Abschnitts-Mechanik wie bei den Closure-Notizen — auch eine **eingerückte** H2
und eine **H1** beenden ihn.

**Dritte Fähigkeit, opt-in über `waves.dir`: die Wellen-Register gegen die
Wellen-Dateien.** Dieselbe Invariante eine Ebene höher — vier Aussagen, vier
Grund-Codes: der Aktiv-Status-Abschnitt nennt eine Welle genau dann, wenn
unter den flachen Wellendokumenten **genau eine** Wellen-Kennung liegt
(`wave-drift`); eine Vorschau-Zeile
nennt keine Welle, die schon eine Datei hat (`wave-preview-exists`); jede Zeile
des Abschluss-Registers hat ihre **Ergebnisnotiz** (`wave-results-missing`) —
und jede Ergebnisnotiz ihre Zeile (`wave-unregistered`). Gelesen wird die
**erste Spalte** der Registerzeilen; Zeilen ohne Kennung sind erlaubt (geplante
Wellen tragen Namen), und die Trigger-Spalte darf andere Wellen nennen.
Fail-closed über `wave-drift`: ein unlesbares Wellen-Verzeichnis und eine
fehlende Register-Überschrift. **Setzen Sie beim Einführen den
konsument-gerechten `marker`** — ein fremder Ruhe-Marker erzeugt sonst einen
Artefakt-Befund; und rechnen Sie mit echten Rückständen, das ist der Zweck.

**Zwei Kardinalitäts-Modelle (`waves.mode: one | many`).** Die erste
Wellen-Aussage kennt zwei Betriebsarten. **`one`** (Default) ist das
Singleton-Prädikat oben — genau eine Welle oder Ruhe-Marker; ohne den
Schlüssel ist der Befundsatz byte-identisch. **`many`** deckt das
Offene-Wellen-Modell: der Aktiv-Abschnitt führt je offener Welle einen
Zeiger, mehrere sind legitim, und verglichen werden **Kennungs-Mengen** —
die im `heading`-Block genannten Wellen-Kennungen (Prosa-Zeilen; Fences
zählen nicht, Mehrfachnennung einmal, ob Liste oder Tabelle ist
gleichgültig) gegen die Kennungs-Menge der flachen Wellendokumente, in
beiden Richtungen. Vergleichsgröße sind in beiden Modi **Kennungen**, nicht
Dateien — zwei flache Dokumente derselben Kennung sind ein Element, auch für
das Singleton unter `one`. Das Befund-`target` ist die betroffene Kennung.
Der Ruhe-Marker geht **nicht** ein — er sagt unter diesem Modell etwas anderes (nichts ist beansprucht)
und bleibt Sache von `planning-drift`; der Zustand „Welle eröffnet, noch
nichts beansprucht" trägt Marker **und** Zeiger und ist unter `many` grün,
unter `one` absichtlich rot. **Beachten:** unter `many` zählt jede
Wellen-Kennung in der Abschnitts-Prosa als Zeiger — halten Sie erklärenden
Text dort kennungsfrei. Ein anderer Wert als `one`/`many` — auch der
explizit leere String — bricht mit Exit 2 ab.

**Namen mit `wave-<NN>`.** Die Defaults erwarten `welle-<NN>`. Ohne Glob sieht
die Wellen-Prüfung weder Dateien noch Registerzeilen mit `wave-`; den
`welle-`-Bestand prüft sie weiter. Ohne `welle-`-Bestand daneben ergibt das
0 Befunde (Exit 0) — unter `mode: one` nur, solange der Ruhe-Marker steht; fehlt
er, meldet sie `wave-drift`. Liegt unter `mode: one` genau ein offenes
`welle-`-Dokument daneben, ist es umgekehrt: mit Ruhe-Marker `wave-drift`, ohne
ihn nicht. Nur `waves.glob` oder nur `waves.results-glob` auf `wave-` bricht mit
Exit 2 ab (die Präfixe passen nicht zusammen). **Beide** (`'wave-*.md'` und
`'wave-*-results.md'`) prüfen `wave-` (`wave-drift`, `wave-results-missing` und
die übrigen Aussagen, bei Befund Exit 1), **den `welle-`-Bestand dann aber nicht
mehr** — weder Dateien noch Registerzeilen. Die Kennung braucht Ziffern:
`wave-cache-warmup` wird nicht erkannt.

Nur `roadmap` ist Pflicht;
`heading`/`marker`/`slice-glob` sind für abweichende Layouts überschreibbar:

```yaml
planning:
  roadmap: docs/plan/planning/in-progress/roadmap.md
```

Dasselbe Modul trägt eine **zweite Fähigkeit**, die die andere Seite derselben
Invariante prüft: die **Struktur** der Closure-Notizen abgeschlossener Pakete
(Aufgabe §4.17). Sie ist opt-in **innerhalb** des opt-in Moduls — ohne
`closure.dir` wird keine Paket-Datei geöffnet:

```yaml
planning:
  roadmap: docs/plan/planning/in-progress/roadmap.md
  closure:
    dir: docs/plan/planning/done       # Aktivierungs-Schalter; leer ⇒ inert
    # glob: '*.md'                     # eigener Kandidaten-Filter; WEGLASSEN ⇒ slice-glob
    heading-pattern: '^#{2,3} .*Closure-Notiz'  # RE2, Default
    min-sentences: 4                   # Satzende-Zeichen außerhalb Code, Default
    boilerplate: []                    # literale Floskeln, case-insensitiv; Default leer
    # placeholder: true                # unausgefüllte Vorlagen-Platzhalter melden; Default AUS
    # recursive: true                  # auch Unterverzeichnisse von dir lesen; Default AUS
    # skip-pattern: '(?m)^> \*\*ARCHIVIERT\*\* — Volltext:'  # RE2 gegen den Inhalt: Treffer ist keine Kandidatin
    # skip-allows-empty: true          # alle Kandidaten übersprungen ⇒ Ruhezustand, kein Befund; nur mit skip-pattern
```

`min-sentences` < 1, ein **explizit** leerer oder ungültiger `glob` und ein
leerer `boilerplate`-Eintrag brechen mit Exit 2 ab (jedes wäre eine Aussage, die
nie greift). Diese Schlüssel werden am Config-Rand geprüft, **auch wenn**
`closure.dir` fehlt und die Fähigkeit damit inert ist — sonst entstünde ein
stilles Grün für den Tag, an dem Sie `dir` setzen.

**Zum `glob`:** er ist der Kandidaten-Filter **dieser** Fähigkeit und getrennt
von `slice-glob`. Die beiden stellen verschiedene Fragen — `slice-glob` zählt,
was noch **in Arbeit** ist, `glob` prüft, was **abgeschlossen** ist. Lassen Sie
ihn weg, gilt `slice-glob`; das ist ein Verweis, kein kopierter Wert, und Sie
pflegen genau ein Muster. Setzen Sie ihn erst, wenn die beiden Mengen
auseinandergehen sollen — etwa weil in Ihrem Ruheort auch Wellen- oder
Etappen-Dokumente liegen. **`slice-glob` zu weiten ist dafür der falsche Knopf:**
liegt Ihre Roadmap-Datei selbst im gezählten Verzeichnis, meldet die
Lifecycle-Invariante danach dauerhaft falsch-rot. Die Floskel-Liste ist bewusst leer
vorbelegt: sie entscheidet über rot und grün, und mitgelieferte Phrasen wären in
einem anderssprachigen Repo entweder wirkungslos oder falsch. Nehmen Sie eine
Phrase nur auf, wenn sie im Bestand **null** Treffer hat — sonst färbt sie
Notizen rot, die sehr wohl tragen.

Das `--print-mk`-Target `doc-planning` (hermetisch, **ohne** Range) verteilt die
Prüfung an eigene Repos mit demselben Roadmap-Layout:

```bash
make doc-planning
```

### Getrackt-Status von Link-Zielen prüfen (Modul `tracked`)

Das Modul `tracked` prüft, dass jedes **auflösbare, existierende**
Link-/Bild-**Datei**-Ziel im **git-Index getrackt** ist — ein untracktes oder
gitignoriertes Ziel ist beim Erzeuger grün, wäre aber auf jedem frischen
Klon ein `target-missing`; der Befund `target-untracked` fängt diese
Umgebungs-Drift am Entstehungsort. Die Wahrheit ist der **Index**, nicht
die `.gitignore`-Syntax: eine frisch per `git add` gestagte Datei gilt als
getrackt. Fehlende Ziele bleiben Sache von `links` (kein Doppelbefund);
`exempt-targets` (Globs über den **aufgelösten** Zielpfad — dieselbe Form,
die auch der Befund nennt) nimmt absichtlich untrackte Ziele aus; die Globs
werden beim Laden segmentweise validiert (ungültig ⇒ Exit 2).
Verzeichnis-Ziele und Symlink-Referenzen prüft `tracked` nicht (Symlinks
meldet `links` ohnehin kategorisch). Braucht ein lesbares `.git` unter der
Scan-Wurzel (sonst Exit 2, fail-closed), aber **keine** Commit-Range:

```yaml
tracked:
  exempt-targets: []   # z. B. ["build/**"] für lokal generierte Ziele
```

Das `--print-mk`-Target `doc-tracked` (ohne Range; das `.git` liegt im
read-only-Mount) verteilt die Prüfung:

```bash
make doc-tracked
```

### Einen repo-internen Link-Inhalt gegen Drift pinnen (Modul `pins`)

Das Modul `pins` (opt-in) friert den **Inhalt** eines Link-Ziels **innerhalb des
Repos** auf einen `sha256` ein: ändert sich der Ziel-Span (die verlinkte Datei
bzw. die Heading-Section) nach dem Verlinken, meldet es `link-stale`. So bleibt
eine Referenz, deren Aussage vom zitierten Inhalt abhängt, an genau diesen Inhalt
gebunden. (Das Netz-Gegenstück für **externe** Quellen ist `sources`, s. u.)

Der Pin steht als HTML-Kommentar-Marker **unmittelbar hinter dem Link** derselben
Zeile; gehasht wird der whitespace-normalisierte **rohe** Ziel-Span (ganze Datei
ohne Anker, sonst die Heading-Section inkl. Fenced-Code) — reine Reflow-/Umbruch-
Änderungen absorbiert die Normalisierung.

**Welcher Anker gemeint ist, entscheidet dieselbe Antwort wie im Modul
`anchors`:** Heading-Slug samt Duplikat-Zähler (`#alt-1`), prozent-kodierte
Fragmente (`#a%20b`) und Inline-HTML-Anker — jeweils **außerhalb** von
Fenced- und Inline-Code, und **case-sensitiv**. Was `anchors` nicht als Anker
kennt, macht das Ziel unauflösbar; `pins` schweigt dann, und der fehlende Anker
erscheint als `anchor-missing` statt als stiller Verlust des Drift-Schutzes.

**Einen Pin anlegen — „einmal laufen, Hash kopieren".** Sie kennen den `sha256`
des Ziel-Spans zunächst nicht. Setzen Sie den Marker mit einem Platzhalter-Hash
unmittelbar hinter den Link:

```markdown
[Abschnitt](../spec/ziel.md#abschnitt) <!-- dpin: sha256:0000000000000000000000000000000000000000000000000000000000000000 -->
```

Dann in zwei Läufen:

1. `d-check --enable pins` laufen lassen. Der `link-stale`-Befund führt in seiner
   Meldung den **vollen** errechneten Hash: `errechnet sha256:<hex> (voller
   Ist-Hash zum Re-Pinnen)`.
2. Diesen `<hex>` in den Marker kopieren und erneut laufen lassen → **kein
   Befund**: der Pin ist gesetzt.

Danach schlägt jede inhaltliche Drift des Ziel-Spans als `link-stale` an, bis Sie
bewusst neu pinnen (denselben Weg). `pins` ist strikt opt-in und **netzlos** und
prüft nur repo-interne, auflösbare Ziele (ein struktureller Fehler bleibt
`links`/`anchors`, kein Doppelbefund); ohne aktives `pins` ist der Befundsatz
byte-identisch.

### Externe Quellen auf ihren Inhalt pinnen (Modul `sources`)

Das Modul `sources` (opt-in, **Netz**) ist die **zweite** Netz-Tür neben `external`
und prüft **Inhalt** statt bloßer Erreichbarkeit: eine auf einen `sha256` gepinnte
externe `http(s)`-Quelle wird geholt, gehasht und mit dem Pin verglichen. Weicht
der Hash ab, meldet es `source-drift` — die Meldung führt den **vollen errechneten
`sha256`** mit, sodass ein Re-Pin „einmal laufen, gemeldeten Hash kopieren" ist. Ist
die Quelle nicht materialisierbar (Netzfehler, HTTP-Status ≥ 400, Timeout,
Größenlimit **oder** unter `unpack: zip` kein gültiges Zip), meldet es
`source-unreachable` (getrennt von `source-drift`).

Der Pin wird auf **zwei** Wegen deklariert:

- **Marker** am Link — `[text](https://…) <!-- source-pin: sha256:<hex> -->` bindet
  an den unmittelbar vorausgehenden `http(s)`-Link derselben Zeile; für ein
  Archiv-Ziel trägt der Marker zusätzlich das Schlüsselwort `zip`
  (`<!-- source-pin: zip sha256:<hex> -->`).
- **Config** — ein Top-Level-Block `sources:` mit Einträgen
  `{url, sha256, unpack: none|zip}`.

Zwei Quelltypen: eine **Einzeldatei** (`unpack: none`, Default) wird über ihre rohen
Antwort-Bytes gehasht; ein **Archiv** (`unpack: zip`) über ein pfad-sortiertes
**Content-Manifest** — damit ist der Pin invariant gegen die Zip-Eintrags-Reihenfolge.
`sources` prüft **nur** absolute `http`/`https`-Ziele; repo-interne Verweise bleiben
Domäne von `links`/`pins` (kein Doppelbefund). Es gibt **kein** `sources.scope`: die
Marker greifen über den globalen Scan-Bereich (`scan.roots`/`scan.ignore`). Der
`sha256` wird case-insensitiv geführt; der Fetch ist größenbegrenzt (Body- und
Entpack-Obergrenze, Zip-Bomben-Schutz, begrenzte Redirects). Wie `external` öffnet
`sources` nur bei ausdrücklicher Aktivierung Netz und ist nie Default-Modul; ohne
aktives `sources` ist der Befundsatz byte-identisch. Eine malformte Direktive (kein
`sha256:<hex>`) oder ein ungültiger Config-Eintrag (fehlende `url`/`sha256`,
unbekanntes `unpack`) bricht fail-closed mit Exit 2 ab.

```yaml
sources:                                     # opt-in; NETZZUGRIFF, zweite Netz-Tür neben external
  - url: https://example.org/regelwerk.md    # Einzeldatei: Hash der Roh-Bytes
    sha256: 0000000000000000000000000000000000000000000000000000000000000000
  - url: https://example.org/bundle.zip      # Archiv: Hash des Content-Manifests
    sha256: 0000000000000000000000000000000000000000000000000000000000000000
    unpack: zip                              # none (Default) | zip
# aktiviert über --enable sources bzw. modules: [..., sources]
```

### Das Versions-Register `version.md` aufbauen (für Modul `versions`)

Das Modul `versions` liest die aktuelle Version aus `version.md#aktuell`
(Schlüssel `current-from`) und prüft damit gepinnte Versions-Verweise, etwa
`ghcr`-Image-Tags.
Diese Datei ist zugleich ein **auflösbares Link-Ziel** für Erwähnungen der
eigenen Releases. Ein eigenes Repo baut sie nach diesem Muster nach — zwei
Abschnitte und eine Anker-Mechanik:

- **`## Aktuell`** — eine Zeile, die die aktuelle Version nennt. Der
  Heading-Slug `#aktuell` ist der **stabile** Verweispunkt
  (`current-from: version.md#aktuell`); er zeigt immer auf die jeweils aktuelle
  Version, nie auf eine feste Nummer. Welcher Anker das ist, entscheidet
  dieselbe Antwort wie im Modul `anchors` — inklusive Duplikat-Zähler,
  Prozent-Dekodierung und **Groß-/Kleinschreibung**; ein Anker in einem
  Code-Block ist keiner, und `current-from` bricht dann fail-closed ab.
- **`## Verlauf`** — eine Tabelle mit einer Zeile pro Release (Version, Datum,
  Release-Link).
- **Der explizite HTML-Anker `<a id="vX.Y.Z"></a>`** — nur die **aktuelle**
  Versions-Zeile trägt ihn. Grund: der automatische Markdown-Slug verschluckt
  die Punkte einer Versionsnummer (`v1.2.0` → `v120`), sodass ein fester Pin
  `…#v1.2.0` sonst nicht auflöst; der explizite Anker macht die Version wörtlich
  (mit Punkten) verlinkbar.

**Die Anker-Wanderung ist Absicht:** Bei jedem Release wandert der `<a id>`-Anker
auf die neue aktuelle Version; die bisherige Zeile **verliert** ihn. Dadurch
**bricht** jeder feste Pin auf eine veraltete Version (`anchor-missing` über das
Modul `anchors`) — ein vergessener Versions-Bump fällt so auf, statt still auf
eine alte Version zu zeigen. Der zugehörige Release-Ablauf steht in
[releasing.md](../maintainer/releasing.md).

Minimales Muster zum Übernehmen:

```markdown
# <projekt> — Release-Register

## Aktuell

Aktuelle Version: [`vX.Y.Z`](#vX.Y.Z) — <datum>.

Aus anderen Dokumenten stabil referenzierbar als `version.md#aktuell`
(zeigt immer hierher, nie auf eine feste Nummer).

## Verlauf

| Version                      | Datum   | Release                     |
| ---------------------------- | ------- | --------------------------- |
| `vX.Y.Z` <a id="vX.Y.Z"></a> | <datum> | [Tag vX.Y.Z](<release-url>) |
| `vX.Y.W`                     | <datum> | [Tag vX.Y.W](<release-url>) |
```

Beim nächsten Release: die `## Aktuell`-Zeile auf die neue Version ziehen, eine
neue `## Verlauf`-Zeile einfügen und den `<a id>`-Anker von der bisherigen auf
die neue Version verschieben (die bisherige Zeile behält nur ihren Text).

### Modul-lokaler Scan-Bereich

Ein Modul kann einen eigenen, vom globalen abweichenden Scan-Bereich
bekommen:

```yaml
ids:
  scope:
    roots: [spec, docs/user]
```

### Konfigurierbare RTM-Quellen (`trace`)

Die Traceability-Matrix (`--trace`, siehe §4.12) erkennt Anforderungen und ihre
ADR-/Slice-Referenzen standardmäßig nach d-checks eigener Konvention (Kennungen
`<PREFIX>-FA-…`/`-QA-…` im Lastenheft, Slice-Dateien `slice-NNN-….md` oder
`slice-<name>.md`,
ADR-Dateien `NNNN-….md`). Folgt Ihr Repo einer anderen Konvention, überschreibt
der optionale `trace`-Block (oben im Beispiel) die Quell-Achsen:
`requirements` (`source`, `id-pattern`, `format` und bei Tabellen `table.*`)
sowie je Referenzklasse `adrs`/`slices`
(`dir` + `file-pattern` + `id-prefix`; die **Capture-Gruppe** der `file-pattern`
liefert die Owner-Kennung, der `id-prefix` wird ihr vorangestellt). Jedes Feld
ist optional; ein abwesendes fällt auf den Default zurück, und **ohne
`trace`-Block ist die RTM-Ausgabe byte-identisch** zum bisherigen Verhalten, solange
Ihre Slice-Dateien der Ziffern-Form `slice-NNN-….md` folgen (siehe unten). Ein
nicht kompilierbares Muster oder eine `file-pattern` ohne Capture-Gruppe ist ein
Konfigurationsfehler (Exit 2, fail-closed).

**Slices mit Namens-Kennung.** Ohne `slices.file-pattern` erkennt die RTM zuerst den
Ziffern-Fall (`slice-039-titel.md` → Kennung `slice-039`) und sonst den Namens-Fall:
`slice-qa-sicherheit.md` trägt die Kennung `slice-qa-sicherheit`, also den Basisnamen
ohne `.md` (nur Kleinbuchstaben, Ziffern und `-`). Dateien unter einem Verzeichnis
`observations` unterhalb von `slices.dir` — die Belege des Beobachtungs-Registers, die
`evidence/slice-<Kennung>.md` heißen — sind im Namens-Fall keine Slices; der Ziffern-Fall
gilt überall wie bisher. **Das ändert die RTM eines Repos mit Namens-Slices:** Anforderungen,
die bisher als `WAISE` standen, weil ihr Slice übersehen wurde, gelten nun als gedeckt, und
`--trace --require-complete` endet dafür mit Exit 0. Ein gesetztes `slices.file-pattern` gilt
unverändert und ohne den `observations`-Ausschluss. Ob eine Datei `slice-*.md` ein
Slice-Plan ist, entscheidet der Dateiname nicht: wer Notizen mit diesem Präfix im
Planning-Baum führt, setzt ein `file-pattern`.

`requirements.format` ist `headings` (Default) oder `table`. Bei `headings`
definiert nur eine ATX-Überschrift mit einer vollständig passenden ID im ersten
Token eine Anforderung. Bei `table` sind `table.id-column` und
genau eine von `table.text-column` oder der nichtleeren Alternativliste
`table.text-columns` Pflicht; jeder Listenwert muss quellweit mindestens einmal
gebunden werden. `table.modality-column` ist optional. Die Namen
werden nach Trimmen exakt an die Tabellen-Header gebunden. Fehlende, leere oder
doppelte konfigurierte Header, eine relevante Zeile mit falscher Zellenzahl und
doppelte IDs sind unter `table.duplicate-ids: error` (Default)
Konfigurationsfehler (Exit 2). `first` behält bei historischen Duplikaten die
erste, `last` die letzte Definition. Nur eine vollständig auf
`id-pattern` passende ID-Zelle definiert eine Anforderung. Escaped Pipes und
Pipes in einzeiligen, passend begrenzten Code-Spans bleiben Bestandteil der
Zelle; Tabellen in Code-Fences und mehrzeilige Zellen werden nicht gelesen.

Ein tabellarisches Lastenheft binden Sie mit `format: table` und den vorhandenen
ID-/Text-/Modalitätsheadern:

```yaml
trace:
  requirements:
    source: spec/lastenheft.md
    id-pattern: 'F-[0-9]+'
    format: table
    table:
      id-column: ID
      text-column: Anforderung
      modality-column: Modalität   # optional; sonst wird die Textspalte klassifiziert
      duplicate-ids: error         # Default; alternativ first oder last
```

Verwendet ein Lastenheft mehrere Text-Header für dieselbe Rolle, listen Sie sie
in `table.text-columns` explizit; historische Mehrfachdefinitionen brauchen eine
bewusste `duplicate-ids`-Politik (`duplicate-ids: error` ist der Default,
`first`/`last` sind die deterministischen Overrides). Eine ID-Regex allein migriert das Format
nicht; für native Tabellen müssen `format: table`, `table.id-column`, genau eine
von `table.text-column` oder `table.text-columns` und optional
`table.modality-column` konfiguriert sein. Für Tabellen außerhalb dieser
Pipe-Grammatik überführen Sie die Zeilen in Heading-plus-Body-Abschnitte (ID und
Titel in der Überschrift, der normative Text samt Modalverb im Body) oder
erzeugen daraus deterministisch ein separates Heading-Dokument, dessen Drift ein
eigener Konsistenzsensor gegen die autoritative Tabelle absichert. Mischt eine
Datei dagegen Überschriften **und** Pipe-Tabellen, ist keine dieser Umformungen
nötig: die Liste von Quellen unten bindet beide Formen in einem Lauf.

**Mehrere Quellen: eine Datei, zwei Formen.** Führt ein Lastenheft seine
Anforderungen teils als Überschriften, teils als Tabellenzeilen — etwa die
funktionalen in Überschriften und die Qualitätsanforderungen in einer Tabelle —,
braucht es keine Umformung: `trace.requirements` darf statt eines Objekts eine
**nichtleere Liste** solcher Objekte sein. Jeder Eintrag trägt dieselben Felder
(`source`, `id-pattern`, `format`, bei Tabellen `table.*`, `modality`) mit
derselben Bedeutung und denselben Fehlerbildern; dieselbe `source` darf in
mehreren Einträgen stehen:

```yaml
trace:
  requirements:
    - source: spec/lastenheft.md
      id-pattern: 'SFC-FA-\d{2}'
      format: headings
    - source: spec/lastenheft.md
      id-pattern: 'SFC-QA-\d{2}'
      format: table
      table:
        id-column: ID
        text-column: Anforderung
        modality-column: Priorität
```

Die RTM führt die **Vereinigung** in der Reihenfolge der Liste (innerhalb eines
Eintrags nach Kennung sortiert); die Summenzeile zählt über alle Einträge.
Erkennen zwei Einträge **dieselbe Kennung**, ist das ein Konfigurationsfehler
(Exit 2) — die Meldung nennt Kennung und beide Einträge und weist auf
überlappende `id-pattern` hin. Eine `first`/`last`-Politik über Einträge gibt es
nicht; `table.duplicate-ids` wirkt weiter nur innerhalb einer Tabelle. Eine leere
Liste ist ein Konfigurationsfehler. `modality` gilt **je Eintrag** und wird nicht
vererbt: ein Eintrag ohne `modality` klassifiziert nicht, und seine Waisen gatet
`--require-complete` alle; `require-levels` eines Eintrags betrifft nur dessen
Anforderungen. Die Referenzseite (ADR-/Slice-Scan, `trace.coverage`-Ranges,
`trace.cross-consistency`) erkennt eine Kennung, wenn sie auf das `id-pattern`
**mindestens eines** Eintrags passt. Die Objekt-Form und ein fehlender
`trace`-Block bleiben gültig und liefern dieselbe Ausgabe wie zuvor.

Zur Tabellen-Grammatik im Detail: die Trennzeile folgt GFM — **ein** Bindestrich
je Zelle genügt (`| - |`, `| :-: |`), Doppelpunkte für die Ausrichtung bleiben
erlaubt. Folgen zwei Tabellen ohne Leerzeile aufeinander, beendet der Beginn der
**zweiten** die erste, sofern deren Header eine konfigurierte Rolle bindet —
beide werden erkannt; ein Header ohne gebundene Rolle beendet nicht. Steht
d-checks eigene Ignore-Direktive `<!-- d-check:ignore … -->` hinter der letzten
Pipe einer Datenzeile, zählt die überzählige Kommentar-Zelle nicht als Spalte;
genau **eine** ganzzellige Kommentar-Zelle wird toleriert, zwei oder eine
Nicht-Kommentar-Zelle bleiben Exit 2.

Eine **nichtleer explizite** `requirements.source` oder `format: table`
aktiviert den Nullmengen-Guard: Fehlt die Quelldatei oder werden darin null
Anforderungen erkannt, endet `--trace` mit Exit 2 vor jeder RTM-Ausgabe.
`source: ""` gilt dagegen wie ein abwesendes Feld und hält den bisherigen
Default-Fallback einschließlich leerer RTM/Exit 0 kompatibel. In der Listen-Form
gilt der Guard **je Eintrag** und die Meldung nennt dessen Index
(`trace.requirements[1]: …`): ein Eintrag, der nichts findet, verschwindet nicht
in der Vereinigung. Für eine
zusätzliche Bestandsinvariante kann ein Konsument die erkannte Gesamtzahl gegen
seine erwartete Zahl plausibilisieren.

Der ADR-/Slice-Referenzscan läuft rekursiv über die gefundenen Dateien unter
dem jeweiligen `dir`. `file-pattern` wird gegen den **Basisdateinamen** und
nicht gegen den vollständigen Pfad geprüft. Dateien ohne Match werden
übersprungen; bei einem Match bildet Capture-Gruppe 1 zusammen mit
`id-prefix` die Owner-Kennung. Danach wird der gesamte Dateiinhalt nach
Treffern von `requirements.id-pattern` durchsucht (bei einer Liste: von
Treffern des Musters mindestens eines Eintrags). Owner je Requirement werden
dedupliziert und deterministisch sortiert.

Zusätzlich liest der opt-in **`trace.coverage`**-Block (eine **Liste** benannter
Quellen) **kuratierte Matrizen** als **eigene Coverage-Dimension** ein — für
Anforderungen, deren Abdeckung weder in ADRs noch Slices liegt (siehe §4.13). Je
Quelle: `files` (explizite Pfade — keine `dir`/`file-pattern`, gegen
ADR-Kontamination), `label` (Owner-Kennung in der eigenen Coverage-Spalte),
`ranges` (Default true; expandiert `<FAM>-AAA..BBB` und `<FAM>-AAA/BBB/CCC`
breiten-erhaltend, gegen `requirements.id-pattern` validiert — **auch wenn die
Kennung verlinkt ist**: `` [`GG-QA-001`](…)..006 `` wird wie `GG-QA-001..006`
gelesen, siehe unten) sowie `sections`
(Whitelist) / `exclude-sections` (Blacklist) — beide über die
`matrix.exclude-sections`-Span-Semantik, mit dem **vollen Heading-Klartext** als
Namen. Eine Anforderung ist dann **Waise** nur ohne Slice **und** ohne Coverage.
Fail-closed (Exit 2): fehlende `files`-Datei, leeres `label`, ein Sektionsname
ohne Heading-Treffer, eine ungültige Range (`AAA>BBB`/Breite). Ist **keine**
Coverage-Quelle konfiguriert, erscheint **keine** Coverage-Spalte und die RTM
bleibt byte-identisch.

**Range-Notation unter Linkpflicht.** Erzwingt Ihr Repo Links für Kennungen
(`ids` mit `link-policy: always`, siehe §4.6), steht die Kennung als
`` [`GG-QA-001`](…) `` — die Fortsetzung `..006` folgt ihr dann nicht mehr
unmittelbar. d-check überspringt deshalb **genau ein** Link-Suffix und liest die
Fortsetzung dahinter; verlinkt und unverlinkt ergeben dasselbe. Bewusst nur
eines: **nicht** übersprungen werden Whitespace, Emphasis, ein zweites
Link-Suffix oder Text zwischen `)` und der Fortsetzung — dort wird nicht
expandiert, statt die Absicht zu raten. Klammern **im Linkziel** sind dagegen
unproblematisch: das Ziel wird klammer-balanciert abgegrenzt, genau wie bei
`links`/`ids` — `` [`GG-QA-001`](https://x.org/A_(b))..003 `` expandiert. Gilt
gleichermaßen für `trace.cross-consistency`.

Genau zwei Expansionsformen sind zugesagt: die Range `<FAM>-AAA..BBB` und die
Aufzählung `<FAM>-AAA/BBB/CCC`. Eine **Komma-Kurzform** (`GG-SCN-001, 007`, auch
hinter einer Range wie `GG-SCN-001..005, 007`) ist **nicht** zugesagt und bricht
mit Exit 2 ab, statt `007` still fallen zu lassen; ein Komma **vor** einer
vollständigen Kennung ist erlaubt.

Der opt-in **`trace.requirements.modality`**-Block klassifiziert jede Anforderung
nach RFC-2119-Stufe (siehe §4.14). `levels` (Map Stufe → Modal-Verb-Keywords;
leer/`{}` ⇒ Built-in DE+EN-Defaults inkl. `DARF NICHT`→must, `MUSS NICHT`→may)
und `require-levels` (welche Stufen `--require-complete` gaten, Default `[must]`).
Ein gesetztes `levels` **ersetzt** die Defaults vollständig (kein Merge): wer
`levels` konfiguriert, muss **jede** gewünschte Stufe und **jedes** gewünschte
Verb selbst auflisten (auch die gewünschten Built-ins) — die vollständige
Default-Menge steht in `spec/specification.md` (Abschnitt
`trace.requirements.modality`).
Klassifiziert wird über den ersten (frühesten), bei Gleichstand **längsten**
Keyword-Treffer. Im Heading-Format ist die Quelle der **normalisierte**
Body-Abschnitt, im Tabellenformat exklusiv `table.modality-column`, sofern
konfiguriert, andernfalls die Textzelle (Emphasis raus, Whitespace/
Umbrüche zu einem Leerzeichen), case-insensitiv und wortgrenzen-genau (`\b` ist
ASCII — ein konfiguriertes Umlaut-Rand-Keyword träfe nicht); kein Treffer ⇒ Stufe
`unknown`. **Aktiv schon bei bloßer Präsenz** (`modality: {}`). Fail-closed
(Exit 2): leerer Stufen-Name/leeres Keyword, reservierter Name `unknown` in
`levels`, gleiches Keyword in zwei Stufen, ungültiges `require-levels`. Ohne
`modality` byte-identisch (keine Spalte, kein Feld, `--require-complete` gatet
alle Waisen).

Der opt-in **`trace.cross-consistency`**-Block vergleicht **zwei unabhängig
gepflegte Sichten derselben Anforderung→Design-Relation** (siehe §4.15): die
**Vorwärts**-Sicht (eine RTM-Tabelle: je Anforderung die Design-Artefaktmenge)
gegen die **Rückwärts**-Kanten (je Design-Artefakt seine Anforderungen — dort
authort, wo das Design lebt, und damit die **Quelle der Wahrheit**). Gemeldet
werden je Anforderung die beiden Mengendifferenzen mit Richtungslabel und
`Datei:Zeile`. Beide Sichten sind kuratierte Markdown-Tabellen und werden über
denselben header-gebundenen Reader gelesen wie `requirements.format: table`.

- **`forward`** (Pflicht): `file`, `req-column`, `design-column`,
  `design-pattern` (extrahiert die Artefakt-IDs aus der Design-Zelle); optional
  `req-pattern` (erkennt die Anforderungs-IDs der `req-column` — Default
  `requirements.id-pattern`, siehe **Scope-Falle** unten),
  `sections`/`exclude-sections` (Span-Semantik wie `trace.coverage`) und
  `ranges` (Default true, expandiert `<FAM>-AAA..BBB` in der ID-Spalte).
- **`backward`** (Pflicht): `file`, `edge-column` (z. B. `Bezug` — sie **allein**
  macht eine Tabelle relevant), `req-pattern` (erkennt die Anforderungs-IDs in
  der Kanten-Zelle); `artifact-id-column` ist der Sentinel `first` (Default:
  erste Spalte — für über die Tabellen **heterogene** ID-Header wie
  `Kennung`/`Port-ID`/`Komponente`) **oder** ein Header-Name, der dann je
  relevanter Tabelle genau einmal vorkommen muss; optional `sections`, `ranges`.
- **`mode`**: `equal` (Default; beide Differenzen gaten) oder `superset` (nur
  „Rück-Kante ohne RTM-Eintrag").
- **`exclude-req`**: Regex für **Ableitungssprünge** — Mittelschicht-IDs, die
  Rück-Kanten nennen, ohne eine eigene RTM-Zeile zu haben. Ein benanntes Ventil
  mit eigener Drift-Gefahr (wie `matrix.exclude-sections`), kein gelöstes Problem.

**Namensraum:** die Artefakt-IDs beider Sichten werden bewusst mit **demselben**
`forward.design-pattern` erkannt — nur so ist der Mengen-Diff bedeutungsvoll.

**Scope-Falle: der Vergleich ist nicht die RTM.** Welche Anforderungen verglichen
werden, entscheiden `forward.req-pattern` und `backward.req-pattern` — **nicht**,
ob eine Anforderung in Ihrer RTM steht. Beide fallen per Default auf
`requirements.id-pattern` zurück. Das ist bequem, solange beide Mengen
zusammenfallen — und eine Falle, sobald Sie Ihre RTM **bewusst scopen**:
Schließt `requirements.id-pattern` etwa Architektur-Meta aus (weil es keine
Anforderung ist), findet die Vorwärts-Sicht dort **nichts**, und **jede**
Rück-Kante dieser Familie wird als „Rück-Kante, ohne RTM-Eintrag" gemeldet —
während die echte Differenz in der Gegenrichtung *verschwindet*. Das sieht wie ein
Treffer aus und ist keiner. **Gegenmittel:** `forward.req-pattern` explizit auf die
Familien setzen, die verglichen werden sollen; die RTM bleibt davon unberührt.

Der Abgleich ist **advisory**: `--trace` bleibt Exit 0 und die RTM unverändert
(keine zusätzliche Spalte — die Differenzen erscheinen als eigener Abschnitt
darunter). Den Exit-Code ändert allein das globale `--require-complete`
(≥ 1 Differenz ⇒ Exit 1); einen block-lokalen Schalter gibt es nicht.

**Fail-closed (Exit 2):** fehlendes `forward`/`backward`, unbekannter `mode`,
nicht kompilierbares Regex, leeres Pflichtfeld, fehlende Sicht-Datei, ein
Sektionsname ohne Heading-Treffer, keine Tabelle mit den konfigurierten Headern,
ein mehrfach vorkommender Rollen-Header, eine relevante Zeile mit falscher
Zellenzahl — sowie ein **vakuumer Abgleich**: greifen die Muster am Inhalt vorbei
(beide Sichten kantenleer) oder verschluckt `exclude-req` jede Anforderung, dann
könnte der Lauf konstruktionsbedingt nie eine Differenz melden, und ein
`0 Differenz(en)` behauptete eine nie geprüfte Konsistenz. Dasselbe gilt für eine
kantenleere Rück-Sicht unter `mode: superset`. **Nicht** fail-closed ist eine
einseitig leere **Vorwärts**-Sicht bei gepflegten Rück-Kanten: das ist der
erwartete Zustand, solange die RTM-Tabelle noch nicht auf konkrete IDs
restrukturiert ist — sie meldet dann jede Rück-Kante laut. Ohne den Block ist die
RTM byte-identisch.

### Struktur-Invarianten in Dokumenten (Modul `structure`)

Das Modul prüft nicht Referenzen, sondern **Form**: ob ein Abschnitt existiert,
ob er Substanz trägt, ob eine Vorlage ausgefüllt wurde. Jede Regel benennt ihre
Dateien **selbst** — unabhängig von `scan.roots`, deshalb gibt es kein `scope`.

```yaml
structure:
  - files: "docs/plan/planning/done/slice-*.md"   # Pflicht; Glob, Wurzel-relativ
    section-pattern: '^#{2,3} .*Closure-Notiz'    # RE2 …
    # section: "## 9. Closure-Notiz"              # … oder Klartext, EXAKT inkl. #-Folge
    # sections: one                               # one (Default) | each
    non-empty: true
    # min-sentences: 4
    # max-lines: 180                               # Obergrenze der Zeilenumbrüche im BEREINIGTEN
    #                                             # Abschnittstext (dieselbe Grundmenge wie
    #                                             # min-sentences) ⇒ section-lines-exceeded
    # max-tasks: 0
    # tasks-ignore-pattern: '^\*\*Konstante:'   # Items, deren TEXT hinter der Checkbox
    #                                             # so BEGINNT, zählen nicht mit (nur mit max-tasks)
    # max-open-tasks: 0                           # OFFENE Task-Items, ROH gezählt ⇒ je Item
    #                                             # ein Befund auf SEINER Zeile; anders als
    #                                             # max-tasks kein Backtick-Ausfall
    # open-tasks-require-marker: "Gegenstand"     # nur mit max-open-tasks: eine VORHANDENE
    #                                             # Marke tilgt alle Einzelbefunde (Erlaubnis),
    #                                             # eine FEHLENDE ersetzt sie durch EINEN
    #                                             # section-open-tasks-marker-missing (Pflicht)
    # open-tasks-require-marker-section: '^#{1,3} [0-9]+\. Closure-Notiz'
    #                                             # nur mit open-tasks-require-marker: sucht die
    #                                             # Marke in einem ANDEREN, benannten Abschnitt
    #                                             # statt im gezählten selbst; kein Treffer ⇒
    #                                             # Marke gilt als fehlend
    # forbid-pattern: 'TODO'
    # require-pattern: 'Beleg'
    # require-all: ["Beleg", "Lernsignal"]
    # table:                                      # die beiden TABELLEN-Bedingungen unter einer Klammer
    #   order: desc                               # asc|desc: Chronologie-Monotonie der Schlüsselspalte
    #   order-column: 1                           # 1-basierte Schlüsselspalte (Default 1; nur mit order)
    #   column:                                   # Zellengrenzen je Spalte — beliebig viele, EIN Selektor
    #     - name: Titel                           # Spalte über ihren KOPFZEILEN-Namen (nicht Position)
    #       cell-max-chars: 200                   # Obergrenze in ZEICHEN
    #       cell-min-chars: 10                    # Untergrenze — ohne sie passiert die LEERE Zelle
    # headings-match: '^SPEC-[0-9]{3} '           # JEDE Überschrift im Abschnitt matcht dieses Muster
    # headings-level: 4                           # geprüfte ATX-Ebene (Default: Abschnitts-Ebene + 1);
    #                                             # MUSS tiefer als der Abschnitt liegen — eine gleiche
    #                                             # oder flachere Ebene kommt in ihm nicht vor, die
    #                                             # Bedingung wäre dann wirkungslos wahr
    # hint: "Haken setzen oder Slice zurückführen"   # VERFASSTE Erläuterung dieser Regel:
    #                                             # sie wird zur vierten Spalte des Befunds und
    #                                             # zur Hinweis-Zeile in --doctor. Explizit leer
    #                                             # ⇒ Exit 2
    # exempt-paths: []
    # exempt-section-pattern: '^### AC-0(0[1-9]|1[0-9])\b'   # Abschnitte, deren ROHE
    #                                             # Überschriften-Zeile (samt #-Folge!) so
    #                                             # matcht, prüft DIESE Regel nicht
    # exempt-expect-count: 19                     # ... und wenn diese Zahl stimmt, ist die
    #                                             # LEERE Restmenge kein Befund, sondern der
    #                                             # deklarierte Bestandszustand
```

**Acht Dinge, die überraschen können.** Erstens: eine Regel, die **keine** Datei
trifft, meldet `section-missing` — auch dann, wenn erst `exempt-paths` die Menge
geleert hat. Eine Regel zu schreiben ist die Behauptung, dass es die Dateien
gibt; ein leer laufendes Gate darf nicht Erfolg melden. Zweitens: bei `section`
gehört die **`#`-Folge** zum Vergleich, `## E` trifft also kein `### E`.
Drittens: eine Marke aus `require-all` zählt nur am **Zeilen-Anfang** als
hervorgehobener Textlauf (`- **Beleg:**`), nicht im Fließtext.

Viertens — und das entscheidet über Ihre Schwelle: der Abschnitt wird vor jeder
Bedingung **einmal bereinigt**, Fenced-Code entfernt **und Inline-Code geleert**,
genau wie beim Closure-Gate des Moduls `planning`. Ein `forbid-pattern` auf ein
Wort in Backticks trifft deshalb **nicht**, und `min-sentences` zählt nur
Satzende-Zeichen **vor Whitespace oder Zeilenende**: die Punkte in einer
Versionsnummer wie 0.57.0 oder in einem Dateipfad tragen keinen Satz und zählen
nicht mit. Dieselbe Bereinigung trägt `max-lines`: Es zählt die
Zeilenumbrüche im bereinigten Text, ein Abschnitt mit viel Beispielcode und
wenig Prosa erreicht die Schwelle deshalb nie — dafür eignet sich eher die
**dateiweite** Zeilenobergrenze des Moduls `file` (siehe unten).

Fünftens: die **Chronologie-Bedingung** (`table.order: asc|desc`) ist die eine
Ausnahme von dieser Bereinigung — sie liest die Zellen der Schlüsselspalte
(`table.order-column`, 1-basiert) **roh**, weil reale Schlüssel in Release-Registern
in Inline-Code stehen. Verglichen wird **typisiert** (ISO-Datum `JJJJ-MM-TT`
oder Punkt-Version wie `1.10`, segmentweise numerisch — `1.10` kommt **nach**
`1.9`) und **nicht-strikt** monoton je zusammenhängender Tabelle; Kopf- und
Trennzeile zählen nicht. Eine Zeile, die die Richtung bricht, meldet
`section-unordered`; eine Zelle ohne typisierbaren Schlüssel — oder mit
anderem Typ als ihr Vorgänger — meldet `section-cell-untyped` an **genau
dieser** Zeile, dahinter setzt der Vergleich neu auf. Ein Abschnitt ganz ohne
Tabellen-Datenzeile meldet den Leerlauf: die Bedingung zu setzen ist die
Behauptung, dass hier eine chronologische Tabelle steht.

Sechstens: die **Überschriften-Bedingung** (`headings-match`) ist die **zweite**
Ausnahme von der Bereinigung — sie liest nicht den Abschnitts-Text, sondern die
Überschriften selbst, mit **derselben** Erkennung, mit der das Modul den
Abschnitt findet (beliebig viel führender Weißraum, Leerzeichen **oder** Tab als
Trenner, außerhalb von Fenced-Code). Sie sagt positiv „**jede** Überschrift
dieses Abschnitts genügt diesem Muster", verglichen wird der Überschriften-**Text**
ohne die `#`-Folge, und gemeldet wird `section-heading-mismatch` **je**
verletzender Überschrift auf **ihrer** Zeile — nicht am Abschnittskopf, denn dort
steht die Reparatur nicht. Geprüft wird genau eine Ebene: `headings-level`, per
Default die Abschnitts-Ebene + 1 (die unmittelbaren Unterabschnitte). Zwei
Grenzen sind benannt, nicht geschlossen: trägt der Abschnitt **keine** Überschrift
der geprüften Ebene, ist die Bedingung wirkungslos wahr, und eine Ebene
**flacher** als der Abschnitt kann in ihm gar nicht vorkommen. Verwechseln Sie
den Schlüssel nicht mit `planning.closure.heading-pattern`: jener ist ein
**Selektor** (welcher Abschnitt), dieser eine **Bedingung** (welche Form).

Siebtens: die **Zellenlängen-Bedingung** (`table.column`, je Eintrag ein `name`
mit `cell-max-chars` und/oder `cell-min-chars`) begrenzt eine Tabellenspalte auf
eine Spanne in **Zeichen** — nicht Bytes, ein Umlaut ist ein Zeichen. Sie ist
die dritte Bedingung auf den rohen Abschnitts-Zeilen und die einzige, die ihre
Spalte über einen **Namen** adressiert: `name` nennt die
**Kopfzelle**, nicht eine Position. Das ist Absicht — eine eingefügte Spalte
verschöbe eine Positions-Angabe **still** auf die falsche Spalte, während ein
umbenannter Kopf **laut** meldet (`section-column-missing`).

**`column` ist eine Liste, und das ist der Punkt.** Mehrere Spalten desselben
Abschnitts sind Einträge unter **einem** Selektor — vorher kostete jede weitere
Spalte eine eigene Regel mit wiederholtem `files`/`section`. Dieselbe Spalte
zweimal zu nennen ist ein Config-Fehler (Exit 2): zwei Zusagen über dieselbe
Zelle trügen dasselbe Befund-Ziel.

Gebunden wird **je Tabelle**: trägt eine Tabelle des Abschnitts den Namen
nicht, ist sie für diese Bedingung irrelevant — eine Nebentabelle schaltet die
Messung der anderen nicht ab. Trägt eine Kopfzeile ihn **mehrfach**, reicht
eine Datenzeile nicht bis zur Spalte, oder bindet **keine** Tabelle sie, ist
das jeweils `section-column-missing`.

**Setzen Sie eine Untergrenze, wenn Sie „gefüllt" meinen.** Eine Obergrenze
allein lässt die **leere** Zelle passieren, denn null Zeichen liegen unter
jeder Schwelle. `cell-min-chars` schließt das, mit eigenem Grund-Code
`section-cell-undersized` — die Reparatur ist ausfüllen, nicht kürzen.

Eine Sache ist benannt, nicht geschlossen: gemessen wird die Zelle, **wie sie
dasteht** — eine Zelle aus einem einzigen langen Link ist lang, auch wenn ihr
sichtbarer Text kurz ist. Jede Spalte der Liste wird einzeln gemessen; zwei
Befunde derselben Zeile bleiben unterscheidbar, weil die Regel-Identität die
benannte Spalte mitträgt.

Achtens: eine Regel darf ihre **Grundmenge erklären**, und die zwei Schlüssel
dafür sehen **verschiedene** Zeichenketten. `tasks-ignore-pattern` nimmt
Task-Items aus der `max-tasks`-Zählung; verglichen wird der **Item-Text hinter
der Checkbox**, nicht die Zeile — deshalb bedeutet `^` hier „das Item beginnt
so". `exempt-section-pattern` nimmt **Abschnitte** aus der Regel; verglichen
wird die **rohe Überschriften-Zeile samt `#`-Folge**, also genau das, was auch
`section-pattern` sieht. Beide verkleinern nur; ohne sie ist das Verhalten
byte-identisch.

**Zwei Fallen, und beide sind gemessen — an einem realen Bestand von DoD-Items.**
Die erste: **verankern reicht nicht, das Muster muss auch auf den richtigen
Text zielen.** Ein freies Substring-Muster nimmt still Punkte mit, die die
Wendung nur **erwähnen**: das Beispiel-Muster eines Adopters traf 13 Items,
davon **zwei** echte Liefer-Zusagen. **Dasselbe** Muster verankert traf nur
noch **eines** — und auch das war eine. Erst ein Muster, das verankert ist
**und** auf Text zielt, der die Bereinigung überlebt, traf 26 Items ohne einen
falschen.

Die zweite erklärt die erste: **ein Muster auf einen Ausdruck in Backticks
trifft nichts.** Die Zählung liest den bereinigten Text (Viertens), Inline-Code
ist dort durch Leerzeichen ersetzt. Ein naheliegendes
`tasks-ignore-pattern: 'make gates'` trifft in diesem Repo **null** von 444
Items, weil die Wendung durchgängig als `` `make gates` `` geschrieben ist —
verankert oder nicht.

Die Diagnose dafür steht in der Meldung: ist ein Muster gesetzt, nennt
`section-oversized` die Zahl der ignorierten Items — *„Abschnitt trägt 4
Task-Items (3 ignoriert), erlaubt sind 3"* —, und **`(0 ignoriert)` heißt: Ihr
Muster wirkt nicht.**

Diese Sichtbarkeit hat **zwei** Grenzen, die dazugehören. Sie greift, **solange
die Regel meldet** — wer so breit ignoriert, dass die Schwelle nie fällt, sieht
nichts. Und ein **`hint`** an derselben Regel **ersetzt** die Meldung samt der
Zahl; wer die Überdeckung sehen will, lässt ihn dort weg.

Für `exempt-section-pattern` gibt es ein Netz: nimmt es **alle** Abschnitte,
meldet die Regel `section-missing` und nennt den Schlüssel — sie wird nicht
still grün, **auch nicht neben einem `hint`** (dort hat die Regel nicht
gemessen).

**Wenn Ihr Bestand gerade vollständig ausgenommen ist, sagen Sie das mit einer
Zahl.** `exempt-expect-count: 19` heißt: *„neunzehn sollen ausgenommen sein"*.
Stimmt es, ist die leere Restmenge **kein** Befund — die Regel wartet auf den
ersten Abschnitt, den die Aufzählung nicht deckt. Stimmt es nicht, meldet
`section-exempt-mismatch` mit beiden Zahlen. **Die Prüfung läuft in beide
Richtungen und immer**, nicht nur bei leerer Restmenge: wer die Aufzählung
erweitert, ohne die Zahl zu ziehen, hat dieselbe Lücke wie umgekehrt. **`0` ist
erlaubt und bedeutet etwas** — *„das Muster soll heute noch nichts treffen"*.
Und die Trennung, um die es geht, bleibt: trifft schon `section-pattern`
nichts, ist das ein Konfigurationsdefekt und bleibt `section-missing`, auch mit
gesetzter Zahl. **Der Preis gehört dazu:** die Zahl altert wie jeder andere
Autoren-Text, und wer sie blind mitzieht, hat einen Wächter, der nur noch sich
selbst bestätigt.

**Drei Dinge überraschen an dem Schlüssel, und alle drei sollten Sie vorher
wissen.** Er gilt **je Datei**: trifft Ihr `files`-Glob zehn Dateien, wird die
Zahl gegen jede einzeln gehalten, nicht gegen die Summe — für einen Bestand in
**einer** Datei ist er gedacht. Der Befund **bricht die Datei ab**: was hinter
dem Mismatch stünde, wird nicht mehr geprüft, eine falsche Zahl verdeckt also
den Rest, bis sie stimmt. Und er ist **fail-closed** — ohne
`exempt-section-pattern` ist er wirkungslos und der Lauf endet mit **Exit 2**
statt still zu ignorieren; ein negativer Wert ebenso.

Zwei weitere Eigenschaften, die überraschen können: die Ausnahme
läuft **vor** der Kardinalitäts-Prüfung, zwei Treffer minus einer ausgenommenen
sind bei `sections: one` also in Ordnung; und ein **gesetztes** Muster gehört
zur Regel-Identität — erst dadurch lassen sich zwei Regeln über denselben
Abschnitts-Selektor schreiben, von denen eine einen Bestand ausnimmt. Genau
diese Paarung braucht Grandfathering.

**Und die Treue-Zusagen sind für die beiden Muster verschieden.**
`tasks-ignore-pattern` liest den bereinigten Text, ist also fence- **und**
inline-code-treu. `exempt-section-pattern` ist **fence**-treu (eine Überschrift
im Fenced-Block ist keine), **sieht aber Inline-Code** — es teilt seine
Zeichenkette mit `section-pattern`, und das tut es auch.

**Wenn Ihre Zusage eine Vorbedingung trägt, nehmen Sie `max-open-tasks` statt
`max-tasks`.** Der Unterschied klingt klein und ist es nicht: `max-tasks` zählt
**alle** Task-Items auf dem **bereinigten** Text, `max-open-tasks` zählt die
**offenen** auf den **rohen** Zeilen. Weil die Inline-Code-Paarung
**absatzweise** ist, macht ein einzelner überzähliger Backtick irgendwo im
Absatz den Rest für die bereinigt lesenden Bedingungen unsichtbar — gemessen:
derselbe offene Haken meldet mit `forbid-pattern` **null** Befunde, sobald ein
Backtick davor und einer dahinter steht, und mit `max-open-tasks` meldet er.
Für Prosa ist dieser Preis richtig; für einen Wächter, der über einen Übergang
entscheidet, ist er es nicht.

Dazu zwei Bequemlichkeiten: **gezählt wird über die Lexik des Moduls**, also
alle vier Listen-Marker (`-`, `*`, `+`, geordnete Liste), eingerückt und mit
Tabulator — ein selbst geschriebenes `forbid-pattern: '- \[ \]'` deckt nur die
Form, an die sein Autor gedacht hat. Und Sie bekommen **einen Befund je Item
auf seiner Zeile** statt eines je Abschnitt; bei neun offenen Haken suchen Sie
sonst selbst.

**Vier Grenzen, damit Sie nicht überrascht werden.** Der **Fence** bleibt außen
vor — ein Dokument, das über Task-Items schreibt, darf sie im Codeblock zeigen.
Eine **einzeilige** Inline-Spanne (`` `- [ ] Beispiel` ``) meldet **nicht**, eine
**mehrzeilige** dagegen schon: das ist der ausgewiesene Preis der rohen Lesung.
Und ein Haken im **Blockquote** (`> - [ ]`) oder mit Tabulator in der Box zählt
für **keine** der beiden Bedingungen — das ist eine Eigenschaft der geteilten
Lexik, nicht dieser Bedingung.

**Die vierte Grenze ist still, und deshalb steht sie hier und nicht im
Kleingedruckten:** ein **vergessener Schluss-Fence** blendet alles Folgende aus.
Die Bedingung sieht dann nichts mehr und meldet grün — ohne geprüft zu haben.
`max-open-tasks` behebt das **nicht** und soll es nicht; es löst den
Backtick-Ausfall, nicht den Fence-Ausfall. Wenn diese Regel bei Ihnen über einen
Übergang entscheidet, schalten Sie im **selben Profil** das Modul `spans` dazu:
`fence-unclosed` ist der Sensor, der die offene Fence meldet. Ohne ihn haben Sie
einen Wächter, den ein einzelnes Zeichen abschaltet.

**Messen Sie, bevor Sie eine Regel aktivieren.** An einem realen Bestand hat genau das
eine Regel verhindert, die plausibel klang und falsch war: „abgeschlossener
Slice ohne offene Task-Boxen“ meldete vielfach — und jedes Mal zu Recht offen,
weil die **Welle** den Punkt einlöst, nicht der Slice.

## 6. Regelmodule

| Modul       | Standard      | Prüft                                                                                    | Grund-Codes                                                 |
| ----------- | ------------- | ---------------------------------------------------------------------------------------- | ----------------------------------------------------------- |
| `links`     | aktiv         | lokale Links/Bilder: Ziel existiert, innerhalb des Repos — auch bei Zieladresse hinter einem einzigen Zeilenumbruch nach `](` und bei Link-Referenz-Definitionen (`[label]: ziel`, unabhängig von ihrer Verwendung). **Opt-in** `resolve-from`: Dateien in wandernden Lifecycle-Verzeichnissen lösen jedes relative Ziel von **jedem** Ort ihrer Gruppe auf — überall auf dasselbe Ziel; fail-closed bei Gruppe ohne existenten Ort / Ort als Datei | `target-missing`, `repo-escape`, `symlink`, `link-position-dependent` |
| `anchors`   | aktiv         | Heading-Anker (GitHub-Slugs), inkl. Inline-HTML-Anker                                    | `anchor-missing`                                            |
| `ids`       | opt-in        | Linkpflicht für Kennungen im Fließtext                                                   | `id-unlinked`                                               |
| `matrix`    | opt-in        | erlaubte Referenzrichtung und -status zwischen Dokumentklassen                           | `matrix-forbidden`, `matrix-inactive`                       |
| `codepaths` | opt-in        | explizite Pfade in Inline-Code existieren; opt-in `check-lines`: `datei:<von>-<bis>`-Zeilen-Referenzen verifizieren | `codepath-missing`, `citation-out-of-range`, `citation-inverted-range` |
| `citations` | opt-in        | **keine feine Ventil-Achse** (kein `exempt-paths`, kein `ignore-refs`, kein Zeilen-Marker; grob wirken `scan.ignore` und `citations.scope`) — wortgleiche Zitate: `<!-- d-check:cite <pfad>:<von>-<bis> -->` markiert das folgende Zitat (`>`-Block oder inline `„…"`/`"…"`; Leerzeilen dazwischen sind unschädlich, ein Code-Block dazwischen trennt), das ein whitespace-normalisierter **Teilstring** der Quell-Spanne sein muss; fail-closed bei malformter Direktive | `citation-mismatch`, `citation-out-of-range`, `citation-inverted-range` |
| `spans`     | opt-in        | ungeschlossene Code-Spans, verschachtelte Links, unbalancierte Fences                    | `span-unclosed`, `span-nested-link`, `fence-unclosed`       |
| `hostpaths` | opt-in        | host-lokale absolute Pfade und Home-relative Pfade (Tilde vor einem Segment ohne führenden Punkt — `~/.config` u. ä. bleiben als Werkzeug-Konvention still), Maschinen-Layout-Leak. Optional `variables` (Namen von Shell-Variablen): `$HOME/…`, `${HOME}/…` und `"$HOME"/…` gelten dann als Home-Verweis, ohne den Schlüssel unverändert. Ventil `exempt-targets` (Globs über den gemeldeten Pfad, Unix-, Home-relative und Variablen-Funde; kein Zeilen-Marker) | `hostpath-forbidden`                                        |
| `diagrams`  | opt-in        | Kennungen in Diagramm-Fences (Default `mermaid`) existieren in ihrer `defined-in`-Quelle. **Beide Ventile** wie `ids`/`codepaths`: `exempt-paths` (datei-weit) und der Zeilen-Marker `d-check:ignore` — hier als **Token** statt HTML-Kommentar, und auf der **Öffnungszeile** des Fence für den ganzen Block | `diagram-id-undefined`                                      |
| `versions`  | opt-in        | gepinnte Versions-Verweise (etwa `ghcr`-Image-Tags) tragen die aktuelle Version (aus `version.md#aktuell`), auch in Fences. **Mehrere Muster-Quellen-Paare** über `versions.patterns` (eigenes Release **und** ein fremder gepinnter Stand); die Kurzform `pin-pattern`/`current-from` **ist** die einelementige Liste, beide Schreibweisen zugleich ⇒ Exit 2. Ausnahmen sind paar-lokal, der Zeilen-Marker ist es nicht | `version-stale`                                             |
| `pins`      | opt-in        | Content-Pin (`<!-- dpin: … -->`): Ziel-Span eines Links unverändert seit dem Verlinken | `link-stale`                                                |
| `immutable` | opt-in        | Immutabilitäts-Pin (`<!-- immutable: … -->`): normalisierter **Core** einer Datei (ohne Marker-Zeile + `exclude-sections`) unverändert seit dem Pinnen; hermetisch (kein git) | `core-drift`                                                |
| `vcs`       | opt-in (git)  | git-Diff-Immutabilität: **Core** einer immutablen Datei (`immutable-when`) unverändert über eine Commit-Range (`--range`/`--staged`); liest `.git` read-only (kein git-Binary, kein Netz). `immutable-when` und die Kopf-Status-Zeile gelten nur **außerhalb von Code-Blöcken** — eine Datei, die ihren eigenen Kopf als Beispiel zeigt, wird dadurch nicht immutabel. Mit `ignore-link-targets` ist ein reiner **Pfad-Nachzug** keine Drift: ein Link-Ziel, das in BASE oder HEAD auf eine Datei oder ein Verzeichnis auflöst, wird vor dem Vergleich auf Dateiname und Anker normiert — zieht eine verlinkte Datei um, darf die immutable Datei ihr folgen; ein Ziel auf eine Datei mit anderem Namen oder auf keine existierende, jede Änderung am Linktext oder an der übrigen Zeile bleiben Drift. Mit `follow-renames` folgt das Modul zusätzlich den Umbenennungen der Range aus der git-Historie (Inhalts-Gleichheit je Commit): ein Nachzug auf den neuen Namen einer umbenannten Datei ist keine Drift | `core-drift-vcs`                                            |
| `commits`   | opt-in (git)  | Traceability-Kennung (`id-patterns`) in jeder Commit-Message einer Range (`--range`) bzw. der Pending-Message (`--commit-msg`); liest `.git` read-only (kein git-Binary, kein Netz) | `commit-untraceable`                                        |
| `planning`  | opt-in        | Zwei Seiten derselben Lifecycle-Invariante. **Eintritt:** der Ruhe-Marker (`marker`) steht im `heading`-Block (Default `## Aktuelle Welle`) genau dann, wenn kein `slice-*` (`slice-glob`) im Verzeichnis liegt. **Austritt** (zusätzlich opt-in über `closure.dir`): die **Struktur** der Closure-Notizen abgeschlossener Pakete — Abschnitt vorhanden, genug Satzende-Zeichen außerhalb von Code-Blöcken, keine deklarierte Floskel und — opt-in über `placeholder` — kein unausgefüllter Vorlagen-Platzhalter. Mit `closure.recursive` auch aus den Unterverzeichnissen von `closure.dir`, mit `closure.skip-pattern` ohne Dateien, deren Inhalt das Muster trifft (etwa archivierte Stubs); leert das Muster die Menge, ist das nur mit `closure.skip-allows-empty: true` kein Befund — der Ruhezustand eines Repos, dessen Slices alle archiviert sind. **Hermetisch** (kein git), fail-closed bei fehlender/mehrdeutiger Überschrift, fehlendem Closure-Verzeichnis und bei null Kandidaten. Überschriften und Marker zählen nur **außerhalb von Code-Blöcken**; die Block-Grenze ist die geteilte Abschnittsgrenze. **Dritte Fähigkeit** (opt-in über `waves.dir`): die Wellen-Register der Roadmap gegen die Wellen-Dateien — Plan-Dokument flach ⟺ aktive Welle (`waves.mode: one`, Default) **oder** Kennungs-Bijektion Aktiv-Block ⟺ flache Dokumente, Marker außen vor (`waves.mode: many`); Vorschau ohne Datei, Abschluss-Register ⟺ Ergebnisnotizen (beidseitig). **Vierte Fähigkeit** (opt-in über `observations.register` **oder** `observations.dir`, mutually exclusive): eine **zitierte** Kennung hat einen Nachweis — im Tabellen-Modus (`register`) eine Zeile im Register, im Verzeichnis-Modus (`dir`) ein Ordner `<zitierter-pfad>/observation.md`; gezählt werden Prosa und Linktext, ein reines Inline-Code-Span nicht (Beispiel statt Behauptung); im Tabellen-Modus deklariert nur die **erste** Tabellenzelle; die Umkehrung („jede Kennung ist zitiert") bleibt in beiden Modi ausgeschlossen | `planning-drift`, `closure-note-missing`, `closure-note-thin`, `closure-note-boilerplate`, `closure-note-placeholder`, `closure-note-ambiguous`, `wave-drift`, `wave-preview-exists`, `wave-results-missing`, `wave-unregistered`, `observation-unregistered` |
| `tracked`   | opt-in (git)  | Getrackt-Status auflösbarer, **existierender** Link-/Bild-Ziele gegen den git-**Index** (gestagt = getrackt, keine `.gitignore`-Interpretation); liest `.git` read-only, **ohne** Range; fail-closed ohne `.git` | `target-untracked`                                          |
| `targets`   | opt-in        | Deklarations-Konsistenz Doku ↔ Build-Targets: jedes in einer Doku-**Tabellenzeile** behauptete `make X` ist eine Makefile-Regel (`makefiles`), und jede Regel steht in der Autoritäts-Doku (`authority` — ein Pfad oder eine **Liste** wörtlicher Pfade; eine Regel gilt als dokumentiert, wenn sie in mindestens einer davon steht, eine Doppelnennung ist dafür kein Befund, ein leerer oder Null-Listeneintrag ist Exit 2; opt-in prüft `authority-disjoint: true` die **Disjunktheit**: ein Target, das mehr als eine Autoritäts-Datei in der **ersten Zelle** einer Tabellenzeile führt, meldet `gate-declared-twice` an jeder späteren Datei — Erwähnungen in anderen Zellen zählen nicht, `exempt-targets` nimmt nicht aus, läuft auch ohne `makefiles`); **hermetisch** (kein git, kein Makefile-Ausführen), fail-closed bei fehlender Datei. `makefiles` nimmt auch **Glob-Muster** (`*`, `?`, `[`, `**`): ein Glob ohne Treffer ist Exit 2, eine mehrfach erfasste Datei zählt einmal, Symlinks werden nicht verfolgt (ein passender Symlink ist Exit 2 — wörtlich eintragen), fest übersprungene Verzeichnisse wie `build`/`vendor` unterhalb des festen Muster-Präfixes werden nicht betreten. Tabellenzeilen zählen nur **außerhalb von Code-Blöcken** — ein Beispiel-Block dokumentiert kein Target | `gate-phantom`, `gate-undocumented`, `gate-declared-twice` |
| `structure` | opt-in        | Struktur-Invarianten **innerhalb** eines Dokuments. Je Regel eine Dokumentklasse über **eigene** Globs (unabhängig vom Scan-Bereich, daher kein `scope`), ein Abschnitt (Klartext **oder** RE2) und bis zu **zwölf** Bedingungen mit je eigenem Grund-Code — die siebte ist die **Chronologie-Monotonie** (`table.order`/`table.order-column`): typisierte Schlüsselspalte (ISO-Datum, Punkt-Version), rohe Zellen, nicht-strikt je zusammenhängender Tabelle; die achte die **Überschriften-Form** (`headings-match`/`headings-level`): **jede** Überschrift der geprüften Ebene innerhalb des Abschnitts matcht das Muster, geprüft auf ihrem **Text**, gemeldet **je** Überschrift auf **ihrer** Zeile; die neunte die **Zellenlänge** (`table.column` je Eintrag `name` mit `cell-max-chars`/`cell-min-chars`): jede Zelle einer über ihren **Kopfzeilen-Namen** benannten Spalte liegt in einer Spanne aus **Zeichen**, gemeldet auf **ihrer** Zeile — eine Obergrenze allein ließe die leere Zelle passieren; die **zehnte** die **offenen Task-Items** (`max-open-tasks`): gezählt auf den **rohen** Abschnitts-Zeilen statt auf dem bereinigten Text, ein Befund je Item auf **seiner** Zeile ⇒ `section-tasks-open` — ein überzähliger Backtick im Absatz schaltet sie nicht ab, ein vergessener Schluss-Fence sehr wohl; die **elfte** eine **bedingte Pflicht-Marke** dazu (`open-tasks-require-marker`, nur wirksam, wenn die zehnte bereits einen Überschuss-Fund meldet): eine vorhandene Marke (`hasMarker`-Form wie bei den geforderten Marken) tilgt **alle** `section-tasks-open`-Einzelbefunde des Abschnitts, eine fehlende ersetzt sie durch **einen** `section-open-tasks-marker-missing` auf der Überschriftszeile — `open-tasks-require-marker-section` verlegt die Suche wahlweise in einen **anderen**, benannten Abschnitt derselben Datei (RE2 gegen dieselbe rohe Überschriften-Zeile wie `section-pattern`); trifft das Muster keinen Abschnitt, gilt die Marke als fehlend; die **zwölfte** ein **Zeilenbudget** (`max-lines`): die Zeilenumbrüche im **bereinigten** Abschnittstext (dieselbe Grundmenge wie `min-sentences`, Fenced-Code zählt also nicht mit) liegen bei oder unter der Schwelle ⇒ sonst `section-lines-exceeded` auf der Überschriftszeile; Untergrenze `1`, nicht `0` (ein Abschnitt hat so gut wie nie null bereinigte Zeilen). `sections: one` (Default) erwartet genau einen Treffer, `each` prüft jeden. **Hermetisch** (kein git), fail-closed bei leerer Kandidaten-Menge — auch wenn erst `exempt-paths` sie geleert hat; **einzige Ausnahme** ist die per `exempt-expect-count` **erklärte** Leermenge, deren Abweichung `section-exempt-mismatch` meldet. Je Regel nimmt `skip-pattern` eine Datei nach ihrem rohen Inhalt aus (etwa archivierte Stubs); den Leerlauf-Befund hebt das nur mit `skip-allows-empty: true` aus, das die so geleerte Menge zum Ruhezustand erklärt | `section-missing`, `section-ambiguous`, `section-empty`, `section-thin`, `section-oversized`, `section-forbidden`, `section-pattern-missing`, `section-marker-missing`, `section-unordered`, `section-cell-untyped`, `section-heading-mismatch`, `section-cell-oversized`, `section-cell-undersized`, `section-column-missing`, `section-exempt-mismatch`, `section-tasks-open`, `section-open-tasks-marker-missing`, `section-lines-exceeded` |
| `file`      | opt-in        | Zeilen-/Byte-Obergrenzen einer **ganzen** Datei, unabhängig von Dateiart und `scan.roots`/`scan.ignore` — eigenes Modul statt einer Erweiterung von `structure`, weil jenes den **bereinigten** Abschnittstext einer Markdown-Datei zählt und `file` die **rohe** Datei jeder Art. `max-lines` zählt wie `wc -l` plus eine unvollständige Schlusszeile (dieselbe Zählung wie `codepaths`/`citations`) ⇒ `file-lines-exceeded`; `max-bytes` die rohe Byte-Länge (Fenced-/Inline-Code zählt mit) ⇒ `file-bytes-exceeded`. Mindestens eine der beiden Schwellen ist Pflicht, sonst Exit 2. Kandidaten kommen aus **eigenen** `files`-Globs (kein `scope`, wie bei `structure`), abzüglich `exempt-paths`; keine Regel trifft eine Datei ⇒ `file-no-match`. **Hermetisch** (kein git), fail-closed bei unlesbarem Baum | `file-no-match`, `file-lines-exceeded`, `file-bytes-exceeded` |
| `metrics`   | opt-in        | Kennzahl eines Planungsdokuments (§4.26): die Marke im Block eines Plans gegen die konfigurierte ganzzahlige Formel, die Zeilen-Summe aus git (`numstat` ohne Rename-Erkennung, braucht `.git`) gegen die Marke, Ausnahme-Einträge auf einen nicht leeren Grund, Schätzung aus der Tabelle des Plans; das Plan-Verzeichnis ist ausdrücklich benannt: weder `scan.roots` noch `scan.ignore` noch die Skip-Liste gelten dafür |
| `pinsync`   | opt-in        | Gleichheit eines Wertes an mehreren Stellen (§4.27): ein Pin trägt einen Namen und mindestens zwei Quellen (Datei und RE2-Ausdruck mit genau einer Fanggruppe), gelesen zeilenweise; Befund bei ungleichen Werten, bei keinem und bei mehr als einem Treffer; Fehler der Konfiguration, eine fehlende Quelle und ein Symlink als Quelle sind Exit 2; **hermetisch** (kein git, kein Netz); die Quellen sind ausdrücklich benannt: weder `scan.roots` noch `scan.ignore` noch die Skip-Liste gelten dafür | `pinsync-mismatch`, `pinsync-no-match`, `pinsync-ambiguous` |
| `linelength` | opt-in      | Zeichen je Zeile in den Markdown-Dateien der Scan-Menge (§4.28; `linelength.scope`, `linelength.exempt-paths`): eine Zeile mit mehr Unicode-Codepunkten der rohen Zeile als `max-chars` ist ein Befund, genau auf der Grenze befundfrei; drei je einzeln schaltbare Ausnahmen, im Default an — Fenced-Code samt Zäunen, Zeilen, die nach null bis drei Leerzeichen mit `\|` beginnen, und eine Zeile mit einem Wort über der Grenze; **kein Zeilen-Marker**; ein fehlendes oder ungültiges `max-chars` ist Exit 2; **hermetisch** | `line-chars-exceeded` |
| `workflows` | opt-in        | Deklarations-Konsistenz der `uses:`-Referenzen von CI-Workflows unterhalb eines **konfigurierten** Verzeichnisses (`workflows.dir` — der Ort ist nicht verdrahtet, weil er CI-System-spezifisch ist). **Fremde** Referenz: voller 40-stelliger Commit-SHA plus Tag-Kommentar dahinter — ein Tag lässt sich umhängen, ein SHA nicht; geprüft wird die **Form**, nicht die **Gültigkeit** (das wäre Netz). **Derselbe SHA trägt dateiübergreifend überall denselben Tag-Kommentar** — ein Widerspruch meldet jede beteiligte Zeile, welcher Wert stimmt bleibt Netz. **Lokale** Referenz (`./…`): kein Pin nötig — sie löst auf denselben Commit auf wie ihr Aufrufer —, dafür zwei andere Fragen: **existiert** das Ziel, und **bekommt es die Rechte, die es verlangt?** Ein aufgerufener Workflow erhält nur, was der aufrufende **Job** selbst führt; ein Job ohne eigenes `permissions:` erbt zwar den Workflow-Kopf, kann aber nichts weitergeben, was er nicht deklariert. Stufen: `none` < `read` < `write`; ein nicht genannter Scope ist `none`, `read-all`/`write-all` setzen jeden. Die Referenzen kommen aus dem **YAML-Baum**, nicht aus einer Textsuche. **Hermetisch** (kein git, kein Netz, kein Ausführen), fail-closed bei leerer Prüfmenge und bei unlesbarem YAML. **Benannte Grenze:** das Modul liest die **Ziele** lokaler Referenzen, die es nicht scannt — dieselbe Parse-Zusage gilt dort —, und es deckt **eine** Deklarations-Klasse, nicht die Lauffähigkeit | `uses-pin-missing`, `uses-pin-untagged`, `uses-pin-tag-conflict`, `uses-local-missing`, `uses-local-perms-undeclared`, `uses-local-perms-narrow`, `workflow-unparsable` |
| `reviews`   | opt-in        | Review-Report-Deckung: jeder `done/`-Slice mit einer Review-Zusage braucht mindestens einen Report unter `reviews-dir`. **Zusage** ist ein Checkbox-Punkt (Haken-Zustand egal), auf den `promise-pattern` passt — Default: die Phrase „unabhängiger Review" **oder** die Vorlagen-Form „Review durchgeführt" am Anfang eines Punkt-Teils (hinter der Task-Box, `;` oder `,`, auch über einen Zeilenumbruch). **Zuordnung** über `match`: `id` (Default) über die `slice-<NNN>`-Kennung im Report-Namen — eine Zusage ohne lesbare Kennung im Slice-Namen ist selbst ein Befund —, `name` über den Basisnamen des Slice, gefolgt von einem Zeichen, das weder Buchstabe noch Ziffer ist (für Slug-Kennungen) — trägt der Report-Name auch einen längeren Slice-Basisnamen, der den kürzeren enthält, deckt er nur den längeren. `done-dir` wird unmittelbar gelesen, mit `recursive` auch die Unterverzeichnisse; `skip-pattern` nimmt eine Datei nach ihrem Inhalt aus (etwa archivierte Stubs). Fail-closed bei leerer Kandidatenmenge oder unlesbarem Verzeichnis — eine Menge, die erst `skip-pattern` leert, ist nur mit `skip-allows-empty: true` kein Befund; null Zusagen unter vorhandenen Kandidaten sind legitim, außer mit `require-promises` | `review-missing`                                             |
| `mentions`  | opt-in        | Erwähnungs-Deckung: jedes Mitglied einer über Pfad-Globs konfigurierten **Soll-Menge** (`artifacts`) muss in mindestens einem Dokument der ebenso konfigurierten **Ist-Menge** (`documents`) wörtlich vorkommen. Gesucht wird eine **eigenständige Nennung**: links blockiert Buchstabe, Ziffer, `-` und `.`, rechts nur Buchstabe und Ziffer — Satz-Schlusspunkt, Kompositum, Kursivierung und `../`-relative Verlinkung zählen damit. Preis: ein Unterstrich-Kompositum, eine angehängte Endung und ein fremdes Pfad-Präfix decken das Mitglied darunter. `match: path` (Default, Pfad ab der Scan-Wurzel) oder `basename` (nur der Dateiname) — für Dokumente, die **relativ** verlinken, ist `basename` die richtige Form; kollidierende Suchbegriffe prüft das Modul selbst und bricht ab (Exit 2), statt sie dem Konfigurierenden aufzugeben. **Ein Block ist EIN Paar** — die Ist-Menge wird als Vereinigung gelesen. Fail-closed: fehlende oder leer bleibende Menge und unlesbares Verzeichnis ⇒ Exit 2, nicht „0 Befunde". Die Zusammenfassung nennt die Bezugsmenge (`N von M`) | `artifact-unmentioned` |
| `external`  | opt-in (Netz) | Erreichbarkeit externer Links                                                            | `external-status`, `external-timeout`, `external-redirects` |
| `sources`   | opt-in (Netz) | Content-Pin externer Quellen gegen Upstream-Drift: eine auf `sha256` gepinnte `http(s)`-Quelle (Marker `<!-- source-pin: [zip] sha256:… -->` am Link **oder** Config-Block `sources:`; Einzeldatei oder Archiv `unpack: zip`) wird geholt, gehasht, verglichen — Meldung mit vollem Ist-Hash; **zweite** Netz-Tür neben `external`, nie im Default | `source-drift`, `source-unreachable`                        |

## 7. Fehlerbehebung

### Exit-Codes

| Code | Bedeutung                                                                        |
| ---- | -------------------------------------------------------------------------------- |
| `0`  | Prüfung gelaufen, keine Befunde                                                  |
| `1`  | Prüfung gelaufen, mindestens ein Befund                                          |
| `2`  | Nutzungs- oder Umgebungsfehler — die Prüfung lieferte keine verlässliche Aussage |

### Häufige Befunde

**`target-missing` — Linkziel existiert nicht.**
Ursache: Datei verschoben, umbenannt oder Tippfehler im Link.
Lösung: Pfad korrigieren. `--repair-broad` liefert einen Best-Guess-Patch
(review-pflichtig) **nur für Verschiebungen** — eine Markdown-Datei
gleichen, im Repo eindeutigen Namens an neuem Ort; bei **Umbenennung**
(anderer Name) gibt es keinen Vorschlag. `--doctor` zeigt die Diagnose
(für `target-missing` ohne Fix-Kandidat).

**`anchor-missing` — Anker entspricht keinem Heading.**
Ursache: Überschrift umbenannt oder falscher `#anker`.
Lösung: Anker an den (kleingeschriebenen, mit Bindestrichen
verbundenen) Heading-Slug anpassen.

**`id-unlinked` — Kennung ohne Link auf ihre Definition.**
Ursache: nackte Kennung im Fließtext.
Lösung: als Markdown-Link ausführen; `--repair` erzeugt den Fix
automatisch.

**`fence-unclosed` — Code-Block ohne Schluss bis zum Dateiende.**
Ursache: eine mit ``` oder ~~~ geöffnete Zeile findet keinen passenden
Schluss. Das ist mehr als ein Schönheitsfehler: **alles dahinter gilt als
Code**, und die Prüfungen, die darauf aufsetzen, überspringen es. Ein
kaputter Link hinter einem offenen Block wird nicht gemeldet — die Datei
sieht sauber aus, obwohl sie nicht geprüft wurde.

Lösung: den Block schließen. **Die gemeldete Zeile ist eine Fundstelle,
nicht zwingend die Reparaturstelle** — welche von mehreren Öffnungen den
Schluss vermissen lässt, ist grundsätzlich nicht entscheidbar. Sind alle
Blöcke gleich lang, zeigt der Befund auf die letzte Zeile, an der die
Zählung kippte; die fehlende Klammer kann davor liegen. Praktisch: ab der
gemeldeten Zeile rückwärts lesen, bis die Paare aufgehen.

Zwei Fälle sehen aus wie ein Fehlalarm und sind keiner: ein
Backtick-Block, den eine Tilden-Zeile „schließt" (verschiedene Zeichen
schließen einander nicht), und ein längerer Block, der eine kürzere
Fence-Zeile zeigt (die Zählung kippt, auch wenn CommonMark den Block für
geschlossen hält). In beiden Fällen liest mindestens eine Prüfung den
Rest der Datei als Code — der Befund ist berechtigt.

### Häufige Fehler (Exit-Code 2)

**„Scan-Wurzel nicht gefunden … wurde das Repository nach /repo
gemountet?"**
Ursache: kein (oder falscher) Mount.
Lösung: `-v "$PWD:/repo:ro"` ergänzen.

**Ungültige Konfiguration (mit Zeilenangabe).**
Ursache: Tippfehler oder unbekannter Schlüssel in `.d-check.yml`.
Lösung: gegen das Gerüst aus `--print-config` abgleichen.

**„… ergab 0 Anforderungen" — die konfigurierte RTM-Quelle ist leer.**
Ursache: `trace.requirements.source` ist explizit (nichtleer) gesetzt oder
`format: table` aktiv, aber d-check erkennt null Anforderungen. `--trace` endet
dann fail-closed mit Exit 2, statt eine leere Matrix zu behaupten:

```bash
# DCHECK_IMAGE auf v0.43.1 oder neuer pinnen.
docker run --rm -v "$PWD:/repo:ro" "$DCHECK_IMAGE" --trace --require-complete
```

```text
d-check: error: trace.requirements: Quelle "spec/lastenheft.md" im Format headings ergab 0 Anforderungen
```

Lösung: Quelldatei, `format` und `id-pattern` prüfen. `source: ""` gilt wie ein
abwesendes Feld und fällt auf die Default-Quelle zurück (leere Matrix, Exit 0).
Bei einer Liste von Quellen nennt die Meldung den Eintrag
(`trace.requirements[1]: …`); eine Kennung, die zwei Einträge erkennen, endet
mit Exit 2 und nennt beide Einträge.

## 8. FAQ

**Verändert d-check meine Dateien?**
Nein. d-check ist ein Lese-Werkzeug; selbst `--repair` gibt nur einen
Patch aus.

**Braucht d-check Netzwerk?**
Nein — außer eines der Netz-Module `external` oder `sources` ist aktiv (beide
opt-in). Sonst läuft es vollständig netzlos (`--network none`).

**Warum meldet d-check nichts in meinem `README`?**
Ohne Konfiguration werden `docs/`, `spec/` und Wurzel-`*.md` geprüft.
Andere Verzeichnisse nehmen Sie über `scan.roots` auf.

**Wie schalte ich eine einzelne Zeile von der `ids`-Prüfung frei?**
Setzen Sie den Marker `d-check:ignore` als HTML-Kommentar an die Zeile. Denselben
Marker honorieren `codepaths`, `versions` und `diagrams` — in `diagrams` als
**Token** (in einem Fence gibt es keine HTML-Kommentare), dort auch auf der
Öffnungszeile für den ganzen Block. Die übrigen Module kennen ihn nicht.

**Ist die Ausgabe stabil/wiederholbar?**
Ja. Gleiche Eingabe liefert byte-identische Ausgabe (stabile Sortierung).

## 9. Glossar

- **Befund:** eine einzelne Beanstandung (`Datei:Zeile  Ziel  Grund-Code`, plus
  eine vierte Spalte, wo eine Erläuterung vorliegt).
- **Grund-Code:** stabiler, maschinenlesbarer Code eines Befunds (z. B.
  `target-missing`).
- **Regelmodul:** ein zuschaltbarer Prüfbereich (z. B. `links`, `ids`).
- **Anker:** das `#fragment` eines Links, das auf eine Überschrift zeigt.
- **Kennung:** eine stabile ID (z. B. eine ADR- oder Anforderungs-Nummer).
- **Read-only-Mount:** ein Docker-Mount mit `:ro`; d-check braucht nicht
  mehr.

## 10. Support und Lizenz

- **Quellcode, Issues, Releases:** <https://github.com/pt9912/d-check>
- **Lizenz:** Code unter MIT, Texte unter CC BY 4.0.
- **Sicherheit:** d-check schreibt nie ins Repository und öffnet außer in
  den Modulen `external` und `sources` keine Netzwerkverbindungen; übergeben
  Sie keine Geheimnisse als Argumente.

## 11. Änderungshistorie

Die Software-Änderungen je Version stehen im
[Changelog](../../CHANGELOG.md). Dieses Handbuch ist an die
Software-Version gekoppelt und wird mit den Releases fortgeschrieben.

| Handbuch-Version | Software-Version | Stand      | Änderung                                                                                                                                                                                |
| ---------------- | ---------------- | ---------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1.0              | v0.12.0          | 2026-06-18 | Erstfassung: alle Use Cases inkl. `--doctor`/`--repair`                                                                                                                                 |
| 1.1              | v0.17.0          | 2026-06-19 | `--doctor --json`: maschinenlesbare Diagnose ergänzt (§4.9), Gegenüberstellung der drei Ausgaben                                                                                        |
| 1.2              | v0.18.0          | 2026-06-19 | `--suggest-config ai-harness`/`ai-harness-init`: Harness-Vorlage in zwei Modi ergänzt (§4.4)                                                                                            |
| 1.3              | v0.19.0          | 2026-06-20 | YAML-Ausgabe `--yaml` (auch `--doctor --yaml`): maschinenlesbare Ausgabe um YAML erweitert (§4.11)                                                                                      |
| 1.4              | v0.22.0          | 2026-06-22 | `--id-prefix` für `--suggest-config` (§4.4); Traceability-Matrix `--trace` (§4.12); Makefile-Fragment `--print-mk` (§4.16); `:latest` = neueste **stabile** Version (§2)                |
| 1.5              | v0.23.0          | 2026-06-22 | Modul `codepaths`: Datei-Ventil `exempt-paths` ergänzt (§5 Weitere Module) — ganze Dateien von der Inline-Code-Pfad-Prüfung ausnehmen, wie `ids`                                        |
| 1.6              | v0.24.0          | 2026-06-23 | `--print-mk`-Fragment um `doc-trace`/`doc-complete`-Targets + `TRACE_FLAGS` erweitert (§4.16); opt-in `--trace --require-complete` (Vollständigkeits-Gate, Waise ⇒ Exit 1, §4.12)       |
| 1.7              | v0.25.0          | 2026-06-23 | Modul `diagrams` (opt-in): Kennungs-Existenz in Diagramm-Fences (§5 Weitere Module) — `mermaid`-Diagramme auf undefinierte Kennungen prüfen (Befund `diagram-id-undefined`)             |
| 1.8              | v0.26.0          | 2026-06-23 | `--suggest-config ai-harness[-init]`: Kommentar-Hinweis auf die nicht aktivierten situativen opt-in-Module (`external`/`spans`/`hostpaths`/`diagrams`) mit Verweis auf `--print-config` |
| 1.9              | v0.27.0          | 2026-06-23 | `--print-mk`-Fragment (§4.16) um `doc-doctor`/`doc-repair`/`doc-help`-Targets + `DCHECK_DIGEST` (Digest-Override, sticht den Tag) erweitert; alle Targets `##`-annotiert                |
| 1.10             | v0.28.0          | 2026-06-24 | Modul `versions` (opt-in): Versions-Pin-Konsistenz (§5 Weitere Module, §6) — gepinnte `ghcr`-Image-Verweise müssen die aktuelle Version (aus `version.md#aktuell`) tragen, auch in Fences; Befund `version-stale`                |
| 1.11             | v0.29.0          | 2026-06-24 | Modul `pins` (opt-in): Content-Pin gegen inhaltlichen Drift (§6) — ein Link mit `<!-- dpin: sha256:… -->` wird gegen den Hash seines (whitespace-normalisierten, rohen) Ziel-Spans geprüft; Drift → `link-stale`                |
| 1.12             | v0.30.0          | 2026-06-28 | Modul `matrix`: klasseninterne Verweisrichtung (§4.7) — eine Klasse mit `order` (Glob-Rang, autoritativste Schicht zuerst) + `direction: no-downward` meldet klasseninterne Abwärtsverweise als `matrix-downward`                |
| 1.13             | v0.31.0          | 2026-06-28 | Modul `matrix`: token-basierte Referenz-Richtung (§4.7) — eine Klasse mit `token`-Regex fängt verbotene Referenzen auch als bare ID-Token im Körper (`matrix-forbidden`); Provenance-Marker `<!-- d-check:status-provenance -->` nimmt aus, `exempt-paths` grandfathered ganze Dateien                |
| 1.14             | v0.32.0          | 2026-06-28 | Neues opt-in-Modul `immutable` (§6): Immutabilitäts-Pin gegen Core-Drift — eine Datei mit `<!-- immutable: sha256:… -->` wird gegen den whitespace-normalisierten **Core** (Datei ohne Marker-Zeile + `immutable.exclude-sections`) gehasht; Abweichung → `core-drift`. Hermetisch (kein git, read-only-Arbeitsbaum), diagnose-only, opt-in pro Datei                |
| 1.15             | v0.33.0          | 2026-06-29 | Neues opt-in-Modul `vcs` (13., §5/§6): git-Diff-Immutabilität des Core über eine Commit-Range (`--range`/`--staged`, `core-drift-vcs`) — reine-Go-git im read-only `.git` (distroless bleibt, fail-closed, diagnose-only); löst die Skript-Mechanik des `adr-check`-Gates ab. `--print-mk`-Target `doc-immutable` verteilt die git-Garantie an Konsumenten                |
| 1.16             | v0.34.0          | 2026-06-29 | Modul `codepaths`: Referenz-Ventil `ignore-refs` (§5/§6) — bestimmte **aufgelöste Ziel-Pfade** referenz-weit (datei-/zeilen-unabhängig) von der Existenz-/Escape-/Anker-Prüfung ausnehmen, als Tombstone-Register bewusst entfernter Artefakte; löst die Frozen-Doc-Refactoring-Falle. Dritte Ventil-Achse neben `d-check:ignore` (Zeile) und `exempt-paths` (Datei)                |
| 1.17             | v0.35.0          | 2026-07-01 | Neues opt-in-Modul `commits` (14., §5/§6): Traceability-Kennung (`id-patterns`) in jeder Commit-Message über eine Range (`--range`) bzw. der Pending-Message (`--commit-msg`, commit-msg-Hook via stdin); Befund `commit-untraceable`, `exempt-pattern` nimmt Merge/Revert-Betreffe aus — reine-Go-git im read-only `.git` (distroless bleibt, fail-closed, diagnose-only); löst die Skript-Mechanik des `trace-check`-Gates ab. `--print-mk`-Target `doc-commits` verteilt die Range-Prüfung an Konsumenten                |
| 1.18             | v0.36.0          | 2026-07-01 | Neues opt-in-Modul `planning` (15., §5/§6): Roadmap-↔-in-progress-Lifecycle-Konsistenz — der Ruhe-Marker steht im `## Aktuelle Welle`-Block genau dann, wenn kein `slice-*` im Verzeichnis liegt (`planning-drift`); **hermetisch** (nur Roadmap + Verzeichnis-Listing, kein git), fail-closed bei fehlender/mehrdeutiger Überschrift, diagnose-only. Löst die Skript-Mechanik des `planning-check`-Gates ab (letztes Familien-Skript). `--print-mk`-Target `doc-planning` (hermetisch, ohne Range) verteilt die Prüfung                |
| 1.19             | v0.37.0          | 2026-07-03 | Neues opt-in-Modul `tracked` (16., §5/§6): Getrackt-Status auflösbarer, **existierender** Link-/Bild-Ziele gegen den git-**Index** (`target-untracked` — untracked/gitignoriertes Ziel fehlt auf jedem frischen Klon); Index-Wahrheit (gestagt = getrackt), kein Doppelbefund, Ventil `exempt-targets` (aufgelöster Zielpfad, segmentweise validiert), fail-closed ohne `.git`, **ohne** Commit-Range. `--print-mk`-Target `doc-tracked` (zehn Targets, §4.16) verteilt die Prüfung                |
| 1.20             | v0.37.1          | 2026-07-04 | Fix: `--doctor` zeigt für die sieben seit v0.25 hinzugekommenen Grund-Codes (`diagram-id-undefined`, `version-stale`, `link-stale`, `core-drift`, `core-drift-vcs`, `commit-untraceable`, `planning-drift`) den Klartext statt des rohen Codes — auch als `reasonText` in `--doctor --json`/`--yaml`; die Klartext-Liste ist testseitig beidseitig gegen die Grund-Code-Tabelle der Spezifikation verriegelt (fail-closed)                |
| 1.21             | v0.37.1          | 2026-07-04 | Anleitung „Das Versions-Register `version.md` aufbauen" (§5) — Aufbau (`## Aktuell`/`## Verlauf`), die `<a id="vX.Y.Z">`-Anker-Mechanik samt Anker-Wanderung beim Release und ein kopierbares Muster zum Nachbau in eigenen Repos                |
| 1.22             | v0.38.0          | 2026-07-05 | Neues opt-in-Modul `targets` (17., §5/§6): Deklarations-Konsistenz Doku ↔ Build-Targets — jedes in einer Doku-**Tabellenzeile** behauptete `make X` ist eine Makefile-Regel (`gate-phantom`), jede Regel steht in der Autoritäts-Doku (`gate-undocumented`); **hermetisch** (kein git, kein Makefile-Ausführen), fail-closed. Löst den Doku-↔-Makefile-Kern des `gate-consistency.sh`-Meta-Gates ab; `--print-mk`-Target `doc-targets` (elf Targets, §4.16) verteilt die Prüfung                |
| 1.23             | v0.39.0          | 2026-07-06 | `--suggest-config ai-harness[-init]` (§4.4): Vorlage an die **gelebte** Konvention angeglichen — `spans`/`hostpaths` ins fixe Standard-Modulset, repo-bewusster `planning`-Block; `vcs`/`commits` (Commit-Range) via `--print-mk`, `versions`/`targets` bewusst vertagt; kanonische Vorlage der Spezifikation deckt die emittierte Ausgabe 1:1                |
| 1.24             | v0.40.0          | 2026-07-11 | Requirements Traceability Matrix (`--trace`, §4.12) über einen opt-in `trace`-Block quell-/kennungs-konfigurierbar (§5): Anforderungs-Quelldatei + Kennungs-Regex sowie je Referenzklasse Verzeichnis + Dateimuster + Owner-Präfix; Default = Konvention ⇒ byte-identisch, fail-closed bei ungültiger Regex / Muster ohne Capture-Gruppe. Passt diese Quellachsen an abweichende Repo-Konventionen an; die Heading-basierte Definitionssyntax bleibt bestehen                |
| 1.25             | v0.41.0          | 2026-07-11 | Kuratierte Coverage-Quellen `trace.coverage` (§4.13/§5): eine Liste benannter `files` liest Deckungs-Matrizen als **eigene Coverage-Spalte** ein — `ranges` (`GG-QA-001..006` → alle sechs, `/`-Aufzählung), `sections`/`exclude-sections` (voller Heading-Text). Waise = ohne Slice **und** ohne Coverage; fail-closed (fehlende Datei / leeres label / Sektion ohne Treffer / ungültige Range ⇒ Exit 2); ohne Block byte-identisch                |
| 1.26             | v0.42.0          | 2026-07-11 | Modalitäts-Klassifikation `trace.requirements.modality` (§4.14/§5): aus konfigurierbaren Modalverb-Stichwörtern (DE+EN-Defaults, opt-in) klassifiziert die RTM jede Anforderung als MUSS/SOLLTE/KANN in einer **eigenen Modalitäts-Spalte** (längster Treffer, Wortgrenze, Markup-normalisiert); optional gatet `require-levels`, welche Stufen einen Waisen zum Exit-1-Fehler machen (Default: nur MUSS). Fail-closed bei leerem Level/Stichwort, reserviertem `unknown`, Stichwort in zwei Stufen, ungültigem `require-levels` ⇒ Exit 2; ohne Block byte-identisch                |
| 1.27             | v0.42.0          | 2026-07-14 | Trace-Präzisierung (§4.12/§5): Requirement-Definition nur als ATX-Heading mit ID im ersten Token; Tabellen-/Listen-/Fließtextgrenze, Body-only-Modalität, exakte Waisen- und Referenzscan-Semantik, Warnung vor leerer RTM mit Exit 0 sowie Brownfield-Migration für tabellarische Lastenhefte dokumentiert                |
| 1.28             | v0.43.1          | 2026-07-14 | Native Trace-Tabellenquellen (§4.12/§5): `trace.requirements.format: table` bindet ID-, alternative Text- und optionale Modalitätsspalten über exakte Header-Namen; Pipe-Escaping, deterministische Duplikatpolitiken und gemeinsames RTM-Modell. Nichtleer explizite Quelle oder Tabellenmodus endet bei fehlender Quelle, ungültiger Tabellenstruktur oder null Anforderungen fail-closed mit Exit 2; unkonfigurierter Heading-Default bleibt kompatibel                |
| 1.29             | v0.43.1          | 2026-07-15 | Keine inhaltliche Änderung — Software-Version auf v0.43.1 nachgezogen (die Zeile 1.28 wurde dabei von v0.43.0 auf v0.43.1 umgebogen). Zeile nachgetragen: der Kopf trug 1.29 seit dem v0.43.1-Release-Prep ohne eigenen Historien-Eintrag (Prosa-Currency-Lücke, kein Gate erfasst sie — siehe [releasing.md](../maintainer/releasing.md) §Release-Prep)                                        |
| 1.30             | v0.44.0          | 2026-07-17 | Kreuzverweis-Konsistenz `trace.cross-consistency` (§4.15/§5): der `--trace`-Lauf vergleicht die Vorwärts-RTM-Tabelle (Anforderung → Design) gegen die Rückwärts-`Bezug`-Kanten (Design → Anforderung) und meldet je Anforderung beide Mengendifferenzen mit Richtung und `Datei:Zeile`; Modi `equal`/`superset`, `exclude-req`-Ventil für Ableitungssprünge, `artifact-id-column: first` für heterogene ID-Header. Advisory unter `--trace`, gatend allein über `--require-complete`; fail-closed inkl. vakuumem Abgleich; ohne Block RTM byte-identisch |
| 1.31             | v0.44.1          | 2026-07-17 | Range-Notation unter Linkpflicht (§5): eine verlinkte Range/Enum-Fortsetzung (`` [`GG-QA-001`](…)..006 ``) wird wie die unverlinkte gelesen — d-check überspringt genau ein Link-Suffix. Bis v0.44.0 expandierte sie gar nicht und erzeugte in `trace.coverage` falsche Waisen; die eng gefasste Grenze (kein Whitespace/Emphasis/zweites Suffix) ist dokumentiert                          |
| 1.32             | v0.45.0          | 2026-07-17 | Scope-Trennung des Kreuzverweis-Abgleichs (§5): `forward.req-pattern` (Default `requirements.id-pattern`) erkennt die Anforderungs-IDs der Vorwärts-Sicht — welche Anforderungen verglichen werden, entscheidet das Muster, nicht die RTM-Mitgliedschaft. Die bis v0.44.1 stille Kopplung ist als **Scope-Falle** dokumentiert: bei bewusst gescopter RTM meldete sie jede Rück-Kante als Falschbefund, während die echte Gegenrichtung verschwand                                                    |
| 1.33             | v0.45.1          | 2026-07-17 | Richtigstellung zur Range-Notation unter Linkpflicht (§5): Klammern **im Linkziel** sind unproblematisch — das Ziel wird klammer-balanciert abgegrenzt wie bei `links`/`ids`. Die Fassung 1.31 behauptete das Gegenteil; tatsächlich expandierte v0.44.1/v0.45.0 dort Pfadsegmente als Enum und versteckte Waisen                                                                                             |
| 1.34             | v0.46.0          | 2026-07-17 | Komma-Kurzform in Coverage-Quellen dokumentiert (§5): `GG-SCN-001, 007` — und `GG-SCN-001..005, 007, 008` (hinter einer Range) — ist keine zugesagte Notation und bricht mit Exit 2 ab, statt `007` still fallen zu lassen. Zugesagt bleiben nur `..BBB` und `/BBB`; ein Komma **vor** einer vollständigen Kennung ist erlaubt                                                                                       |
| 1.35             | v0.47.0          | 2026-07-18 | Markdown-Lexik an CommonMark/GFM angeglichen (Grundkonzepte, §5): eine Tabellen-Trennzeile braucht nur **einen** Bindestrich (`\| - \|`), und eine Backtick-Fence-Zeile mit Backtick in der Infozeile ist Fließtext, kein Block-Öffner — d-check findet danach **mehr** (SemVer-Minor, ein grüner Konsumentenlauf kann rot werden)                                                                                       |
| 1.36             | v0.48.0          | 2026-07-18 | Tabellengrenze am relevanten Header (§5): eine irrelevante Tabelle verschluckt die unmittelbar folgende **relevante** nicht mehr still — ein Header, der eine konfigurierte Rolle bindet, beendet die laufende Tabelle. d-check findet danach **mehr** (SemVer-Minor, ein grüner Konsumentenlauf kann rot werden)                                                                                       |
| 1.37             | v0.48.1          | 2026-07-18 | Direktiven-Toleranz in Tabellenzeilen (§5): eine Datenzeile mit genau einer überzähligen, ganzzelligen HTML-Kommentar-Zelle (`<!-- d-check:ignore … -->` hinter der letzten Pipe) wird auf Header-Breite gelesen, statt fail-closed mit Exit 2 abzubrechen. Zwei Extra-Zellen oder Nicht-Kommentar bleiben Exit 2. Patch (rot→grün)                                                                                       |
| 1.38             | v0.49.0          | 2026-07-18 | Geteiltes Referenz-Ventil `ignore-refs` (§5): das bisher modul-lokale `codepaths.ignore-refs` wird zur **querschnittlichen** Top-Level-Fähigkeit, die `links`/`anchors`/`codepaths` gemeinsam honorieren. Neue Felder je Eintrag: `in` (Quell-Skopus, Glob auf die Quelldatei), `refs` (aufgelöste Ziele) und `keep` (Ausnahmen, reihenfolge-unabhängig). Ziel-Achsen-Pendant zu `scan.ignore`; löst die Template-Verzeichnis-Falle. `codepaths.ignore-refs` bleibt Alias (kein Config-Bruch), ohne Block byte-identisch; ungültiges Glob ⇒ Exit 2. Die vier Ventil-Achsen sind jetzt gegeneinander erklärt                                                                    |
| 1.39             | v0.50.0          | 2026-07-18 | Zitat-Verifikation (§5/§6): opt-in `codepaths.check-lines` verifiziert `datei:<von>-<bis>`-Zeilen-Referenzen (`citation-out-of-range`/`citation-inverted-range`), Default aus byte-identisch. Neues 18. Modul `citations` (opt-in): die Direktive `<!-- d-check:cite <pfad>:<von>-<bis> -->` markiert das folgende Zitat (`>`-Block oder inline `„…"`/`"…"`), das ein whitespace-normalisierter Teilstring der Quell-Spanne sein muss (`citation-mismatch`); Mindestlänge 16 Zeichen, malformte Direktive fail-closed. d-check findet danach **mehr** (SemVer-Minor)                                                                    |
| 1.40             | v0.51.0          | 2026-07-19 | Neues opt-in-Modul `sources` (19., **Netz**, §5/§6): Content-Pin externer Quellen gegen Upstream-Drift — eine auf einen `sha256` gepinnte `http(s)`-Quelle (Marker `<!-- source-pin: [zip] sha256:… -->` am Link **oder** Config-Block `sources:`) wird geholt, gehasht und verglichen; Abweichung → `source-drift` (Meldung mit vollem Ist-Hash zum Re-Pinnen), Netzfehler/HTTP ≥ 400/Timeout/Größenlimit/kein gültiges Zip → `source-unreachable`. Einzeldatei (Roh-Byte-Hash) oder Archiv (`unpack: zip`, reihenfolge-invariantes Content-Manifest). **Zweite Netz-Tür** neben `external` (beide opt-in, nie im Default-Lauf); malformte Direktive/ungültige Config fail-closed (Exit 2), ohne aktives `sources` byte-identisch                |
| 1.41             | v0.51.1          | 2026-07-19 | dpin-Ergonomie (§5, Modul `pins`): der `link-stale`-Befund führt jetzt den **vollen** errechneten `sha256` (statt nur `shortHash`) — damit ist dpin „einmal laufen, gemeldeten Hash in den `<!-- dpin: … -->`-Marker kopieren"-benutzbar. Neue Aufgaben-Sektion §5 „Einen repo-internen Link-Inhalt gegen Drift pinnen". Nur die nicht stabilitätsgarantierte Befund-Meldung, kein Verhaltens-/Grund-Code-Delta                |
| 1.42             | v0.51.1          | 2026-07-19 | §4 aufgabenorientiert nachgezogen (Benutzerhandbuch-Standard §2/§5): §4.7 (`order`/`direction`/`token`) auf die Lesersituation; der §4.12-`--trace`-Monolith in §4.12 RTM · §4.13 Coverage (`trace.coverage`) · §4.14 Modalität (`trace.requirements.modality`) · §4.15 Kreuzverweis (`trace.cross-consistency`) aufgetrennt, `--print-mk` → §4.16. Tabellen-Grammatik/Modalitäts-Mechanik → §5, „0 Anforderungen"-Fehlerbild → §7, verstreute Versions-Prosa entfernt (§11 führt die Historie), doppelte WAISE-Definition raus. Rein redaktionell, kein Verhaltens-/Grund-Code-Delta; beide Handbuch-Harnesse grün                |
| 1.43             | v0.52.0          | 2026-08-09 | **Closure-Notizen auf Substanz prüfen** — neue Aufgabe §4.17 (Modul `planning`, zweite Fähigkeit): opt-in über `closure.dir` wird je abgeschlossenem Paket der erste `heading-pattern`-Abschnitt strukturell geprüft — vorhanden (`closure-note-missing`), genug Satzende-Zeichen **außerhalb** von Code-Blöcken (`closure-note-thin`, `min-sentences` Default 4), keine deklarierte Floskel (`closure-note-boilerplate`, Liste Default leer). Fail-closed auch bei **null Kandidaten**; ohne `closure.dir` inert. Zugesagt ist **Struktur, nicht Bedeutung**. Dazu die neue Option **`--config <datei>`** (§5): sie ersetzt für den Lauf die konventionelle `.d-check.yml` (innerhalb der Scan-Wurzel, ersetzt statt ergänzt) und trennt damit Prüf-Profile — fehlende Datei, Verzeichnis-Ziel, Symlink-Ausbruch und **leerer Wert** brechen mit Exit 2 ab, kein stiller Rückfall. §5 und §6 nachgezogen |
| 1.44             | v0.53.0          | 2026-08-10 | **Unbalancierte Code-Blöcke melden** — dritte Artefakt-Klasse des Moduls `spans` (§6/§7): eine Fence-Öffnung ohne Schluss bis zum **Dateiende** meldet `fence-unclosed`. Anlass war ein stiller Grün-Pfad — hinter einem offenen Block übersprang d-check den Rest der Datei und meldete grün, ohne geprüft zu haben. Ausgewertet werden **beide** Schluss-Lesarten; ein Befund entsteht, sobald eine von beiden offen endet. Genau einer je Datei, an der Öffnungszeile — eine **Fundstelle**, nicht zwingend die Reparaturstelle. Kein neuer Schalter (`spans` ist als Ganzes opt-in). **Beachten:** die Fence-Erkennung trimmt jetzt überall gleich; am Closure-Gate des Moduls `planning` können dadurch Befunde wegfallen, die auf der abweichenden Trimmung beruhten |
| 1.45             | v0.54.0          | 2026-08-10 | **Eigener Kandidaten-Filter für Closure-Notizen** — neuer Schlüssel `planning.closure.glob` (§5): er entscheidet, welche Dateien im Ruheort auf ihre Notiz geprüft werden, getrennt von `slice-glob`. Weglassen ⇒ es gilt `slice-glob` (**Verweis**, kein kopierter Wert). Nötig wurde er, weil die beiden `planning`-Fähigkeiten verschiedene Fragen stellen und sich einen Knopf teilten: wer ihn weitet, verbiegt die jeweils andere — im Grenzfall zählt die Roadmap-Datei selbst als „Arbeit in Arbeit“. Explizit leerer/ungültiger Glob ⇒ Exit 2, geprüft auch bei inerter Fähigkeit. **Beachten:** zwei Meldungstexte haben sich geändert (der Glob steht in der Nullmengen-Meldung jetzt in Anführungszeichen, und der `--doctor`-Klartext sagt „Kandidat“ statt „Slice“); der Befundsatz selbst ist unverändert |
| 1.46             | v0.55.0          | 2026-08-10 | **Unausgefüllte Vorlagen-Platzhalter melden** — vierte, per Default **ausgeschaltete** Bedingung der Closure-Note-Struktur (§4.17/§5): `placeholder: true` meldet `closure-note-placeholder`, wenn eine Notiz noch einen Rumpf wie „Ergebnis: Feld-in-Winkelklammern“ trägt. Die drei bestehenden Bedingungen sehen ihn nicht: er ist syntaktisch vollständig. Erkannt wird die Auszeichnungs-Form, deren Inneres **kein Whitespace** enthält; **Inline-Code zählt nicht**, und Autolinks/Adressen, HTML-Tags sowie Winkelklammer-Linkziele sind ausgenommen. Erster Treffer je Notiz, an seiner Zeile. Zwei Grenzen sind benannt: eingerückte Code-Blöcke und ungerade Backtick-Parität |
| 1.47             | v0.56.0          | 2026-08-10 | **Was als Satz und als Floskel zählt** (§4.17): der Closure-Abschnitt wird **einmal** bereinigt (Code-Blöcke **und** Inline-Code), ein Satzende zählt nur vor Leerzeichen oder Zeilenende, und Floskeln werden an **Wortgrenzen** verglichen. **Drei Richtungen:** `closure-note-thin` findet **mehr** (Punkte aus Pfaden und Versionen sind keine Sätze mehr — ein grüner Lauf kann rot werden), `closure-note-boilerplate` findet **weniger** (Floskel in Backticks trifft nicht mehr; kurze Phrasen dafür überhaupt erst benutzbar). Anlass ist die Parität zu einem abzulösenden Prüfskript, belegt über 84 fremde Closure-Notizen. Behoben: bei CRLF zählte kein zeilenschließendes Satzende |
| 1.48             | v0.57.0          | 2026-08-15 | **Struktur-Invarianten prüfen** — neues opt-in-Modul `structure` (20., §5/§6): je Regel eine Dokumentklasse über **eigene** Globs, ein Abschnitt (Klartext oder RE2) und bis zu sechs Bedingungen mit je eigenem Grund-Code (leer · zu dünn · zu viele Task-Items · verbotenes bzw. gefordertes Muster · fehlende Marke). Fehlender Abschnitt und Mehrdeutigkeit sind eigene Codes; eine Regel, die **keine** Datei trifft, meldet ebenfalls — auch wenn erst `exempt-paths` die Menge geleert hat. Die Closure-Note-Struktur des Moduls `planning` ist ein **Preset** derselben Semantik und teilt die Mechanik. Dazu `closure-note-ambiguous` (mehrere Closure-Überschriften) und ein zwölftes `--print-mk`-Target `doc-structure` |
| 1.49             | v0.58.0          | 2026-08-16 | **Geteilte Lexik: fünf Module beantworten ihre Lexik-Fragen jetzt gleich** (§5/§6). Wer fragt „ist das eine Überschrift / ein Anker / derselbe Absatz“, bekommt überall dieselbe Antwort: `citations` trennt am **Code-Block** (Leerzeilen trennen weiterhin nicht) und bricht dann fail-closed ab; `versions`/`pins` lösen Anker so auf wie `anchors` — Duplikat-Slug, Prozent-Dekodierung, case-sensitiv, nur außerhalb von Code; `planning` zählt Überschriften und den Ruhe-Marker nur außerhalb von Fences und beendet den Aktiv-Block an der geteilten Abschnittsgrenze; `vcs` liest Status-Zeile und `immutable-when` nicht mehr aus einem Code-Beispiel; `targets` wertet nur Tabellenzeilen außerhalb von Fences. **Beachten — die Änderung wirkt in beide Richtungen:** sie findet **mehr** (fail-closed statt Zufalls-Paarung, zwei geschlossene stille Grün-Pfade in Gates) und **weniger** (ein Anker im Fence oder anders geschrieben löst nicht mehr auf, bei `pins` ohne Ausgabe; zwei `planning`-Falsch-Rot entfallen). Die Aufzählung ist offen. Am eigenen Bestand ist kein Fall betroffen. Dazu eine benannte Grenze: die Abschnitts-Maske von `vcs` läuft auf git-Blobs, die kein Wächter scannt |
| 1.50             | v0.59.0          | 2026-08-16 | **Wellen-Register gegen Wellen-Dateien** — dritte Fähigkeit des Moduls `planning` (§5/§6, opt-in über `planning.waves.dir`): die Lifecycle-Invariante eine Ebene höher, vier Aussagen mit je eigenem Grund-Code (`wave-drift` · `wave-preview-exists` · `wave-results-missing` · `wave-unregistered`). Das verpflichtende Artefakt einer geschlossenen Welle ist die **Ergebnisnotiz** — gemessen, nicht gesetzt: gegen das Plan-Dokument geprüft meldete die Aussage 19-mal über zwei reale Bäume. Die Vorschau-Aussage liest die **erste Spalte** und überspringt Zeilen ohne Kennung; Kopf- und Trennzeile zählen strukturell nicht. Fail-closed: unlesbare Wellen-Verzeichnisse und fehlende Register-Überschriften (je eigenes Befund-Ziel gegen die Deduplikation). **Beachten:** beim Einführen den konsument-gerechten `marker` setzen und mit echten Rückständen rechnen (im Schwester-Repo: elf) |
| 1.51             | v0.60.0          | 2026-08-16 | **Ortsfeste Verweise in Lifecycle-Verzeichnissen** — opt-in `links.resolve-from` (§5/§6): wo Dateien per `git mv` zwischen Geschwister-Verzeichnissen wandern, muss jede Datei eines `dirs`-Verzeichnisses jedes relative Ziel von **jedem** Ort ihrer Gruppe auflösen, und überall auf **dasselbe** Ziel — sonst `link-position-dependent`, gemeldet **vor** dem Move; die Reparatur ist das Präfixieren des Pfads, nicht das Anlegen des Ziels. `fixed-dirs` (etwa der Ruheort) zählen als Orte, prüfen aber nicht; ein am Ist-Ort fehlendes Ziel bleibt allein `target-missing` (kein Doppelbefund); absichtlich ortsgebundene Verweise über das bestehende `ignore-refs`. Fail-closed über denselben Code: eine Gruppe ohne einen einzigen existierenden `dirs`-Ort und ein Ort, der als Datei existiert — ein **einzelner** fehlender Ort meldet bewusst nicht (git überträgt leere Verzeichnisse nicht). Ohne den Block byte-identisch |
| 1.52             | v0.61.0          | 2026-08-21 | **Chronologische Tabellen auf Richtung prüfen** — siebte Bedingung des Moduls `structure` (§5/§6): `table-order` (`asc`/`desc`) mit `table-column` (1-basiert, Default 1) vergleicht die Schlüsselspalte jeder zusammenhängenden Tabelle des Abschnitts **typisiert** (ISO-Datum, Punkt-Version — `1.10` kommt nach `1.9`; ein zeichenweiser Vergleich meldete korrekt sortierte Tabellen rot) und **nicht-strikt** monoton. Die Zellen werden **roh** gelesen (einzige Ausnahme von der Abschnitts-Bereinigung — Release-Register führen ihre Schlüssel in Inline-Code); Kopf-/Trennzeile zählen nicht. Neue Grund-Codes `section-unordered` (Bruch-Zeile; auch Leerlauf ohne Datenzeile) und `section-cell-untyped` (untypisierbare Zelle/Typ-Mischung — Befund statt stillem Übersprung, Anker-Reset dahinter). Drei neue Exit-2-Config-Ränder. Ohne `table-order` byte-identisch |
| 1.53             | v0.62.0          | 2026-08-21 | **Kennungs-Bijektion für offene Wellen** — `planning.waves.mode: one`\|`many` (§5/§6, Lastenheft 0.62.0 auf **formalen Konsumenten-CR**): unter `many` vergleicht `wave-drift` die im `heading`-Block genannten Wellen-**Kennungen** gegen die flachen Wellendokumente (beide Richtungen, `target` = Kennung, Fences zählen nicht) statt Marker gegen Datei-Zahl — der Ruhe-Marker bleibt Sache von `planning-drift`, und der Zustand „Welle eröffnet, nichts beansprucht" (Marker **und** Zeiger) ist grün. `one` (Default) unverändert, ohne Schlüssel byte-identisch; unbekannter/explizit leerer Modus ⇒ Exit 2. **Beachten:** unter `many` zählt jede Kennung in der Abschnitts-Prosa als Zeiger — erklärenden Text dort kennungsfrei halten. Nebenbei präzisiert: die §6-planning-Zeile nennt den Eintritts-Block jetzt config-treu (`heading`, Default `## Aktuelle Welle`) |
| 1.54             | v0.62.0          | 2026-08-22 | Doku-Präzisierung ohne Software-Änderung (Lastenheft 0.62.1): die Wellen-Invariante vergleicht in **beiden** Modi Kennungs-Mengen — zwei flache Wellendokumente derselben Kennung sind ein Element, auch für das Singleton unter `one` (§6, Absatz „Zwei Kardinalitäts-Modelle"). Software-Version bleibt v0.62.0 |
| 1.55             | v0.62.0          | 2026-08-22 | Doku-Korrektur ohne Software-Änderung (§5 Ventil-Überblick): `exempt-paths` gibt es in **fünf** Modulen (`ids` je Muster, `matrix`, `codepaths`, `versions`, `structure` je Regel) — genannt waren drei; und die Abgrenzung des Zeilen-Markers `d-check:ignore` ist vollständig: er wirkt **nur** für `codepaths` und `ids`, alle übrigen Module kennen ihn nicht. Ausdrücklich benannt ist jetzt `diagrams`, das **weder** Datei- **noch** Zeilen-Ventil hat — dort schneidet nur `diagrams.scope` bzw. `scan.ignore`. Software-Version bleibt v0.62.0 |
| 1.56             | v0.63.0          | 2026-08-23 | **Drei Konfigurations-Flächen additiv geweitet** (Lastenheft 0.63.0/0.64.0/0.65.0). `versions.patterns`: eine **Liste** von Muster-Quellen-Paaren statt genau eines Paares — die Kurzform `pin-pattern`/`current-from` **ist** die einelementige Liste, beide Schreibweisen zugleich ⇒ Exit 2, Ausnahmen und Selbst-Ausnahme der Quell-Datei sind **paar-lokal**, und weil eine Befund-Adresse zwei Paare nicht unterscheidet, nennt **eine** Meldung alle Erwartungen mit ihrer Quelle (§5/§6). `structure.headings-match`/`headings-level`: achte Bedingung — **jede** Überschrift der Ebene innerhalb des Abschnitts matcht das Muster, **positiv** formuliert statt als Präfix-Negation, geprüft auf dem Überschriften-**Text** mit der Erkennung des Moduls, gemeldet **je** Überschrift auf **ihrer** Zeile; neuer Grund-Code `section-heading-mismatch`, Default-Ebene Abschnitts-Ebene + 1 (§5/§6). `diagrams.exempt-paths` **und** der Zeilen-Marker `d-check:ignore` — Ventil-Parität zu den übrigen Modulen; der Marker ist hier ein **Token** statt eines HTML-Kommentars und wirkt auf der **Öffnungszeile** für den ganzen Block (§5/§6). **Korrektur der Zeile 1.55:** der Zeilen-Marker wirkt in **vier** Modulen (`codepaths`, `ids`, `versions`, `diagrams`), nicht in zweien — `versions` honoriert ihn seit v0.30.0 —, und `exempt-paths` gibt es in **sechs** Modulen, nicht in fünf. Ohne die neuen Schlüssel ist der Befundsatz byte-identisch |
| 1.57             | v0.63.0          | 2026-08-23 | Doku-Korrektur ohne Software-Änderung, zwei Befunde. **(a) Ventil-Lage bei `citations` ausgesprochen (§5/§6):** `citation-out-of-range` und `citation-inverted-range` entstehen in **zwei** Fähigkeiten, und der Grund-Code sagt nicht, in welcher. Aus `codepaths.check-lines` sind sie über die **feinen** Achsen stummschaltbar (`exempt-paths`, das geteilte `ignore-refs`, der Zeilen-Marker `d-check:ignore`), aus dem Modul `citations` **nicht** — dessen Befund lässt sich nur über die **groben** Achsen loswerden (`scan.ignore`, modul-lokaler `citations.scope`), die für beide gelten. Gegenüberstellung als Tabelle über alle fünf Achsen, samt der ausdrücklichen Einschränkung, dass dieser Unterschied eine **Eigenschaft des heutigen Stands** ist und keine zugesagte Semantik: weder Lastenheft noch Spezifikation begründen ihn. **(b) §5-Abschnitt geschnitten:** *„Zitate und Zeilen-Referenzen gegen ihre Quelle prüfen"* trug **183 Zeilen** und **sechs** Module — `vcs`, `commits`, `planning` (drei Fähigkeiten) und `tracked` standen nicht in seiner Überschrift und waren dort nicht auffindbar. Jetzt fünf Abschnitte, jede Überschrift nennt ihren Inhalt; der Text ist **unverändert bewegt**, nicht umgeschrieben. Der Zensus über alle dreizehn §5-Abschnitte zeigte genau diesen einen Fall — Länge allein ist kein Defekt. Software-Version bleibt v0.63.0 |
| 1.58             | v0.64.0          | 2026-08-27 | **Der Zeilen-Marker `d-check:ignore` verengt sich — bei zwei seiner vier Konsumenten** (Lastenheft 0.68.0/0.69.0). Bei `codepaths` und `ids` zählt er nur noch **außerhalb von Inline-Code** und muss dort in einem **HTML-Kommentar** stehen; eine blanke oder in Backticks geschriebene Erwähnung wirkt nicht mehr. Bei `versions` und `diagrams` bleibt er ein roh gelesenes **Token** — bei `diagrams` strukturell (im Fence ist ein Backtick literaler Inhalt), bei `versions` als **benannte Grenze**. **Wer den Marker setzt, muss ab hier wissen, für welches Modul.** Ebenso verengt: das Modul `citations` erkennt seine Direktive `d-check:cite` nur außerhalb von Fences **und** Inline-Code (Lastenheft 0.67.0) — erst dadurch wurde es überhaupt aktivierbar. Dazu `matrix`: eine Klasse darf ihr `token`-Muster **ausschließlich** tragen, ohne Pfade (Lastenheft 0.66.0). **Ein nicht-kosmetischer Bestands-Effekt ohne Code-Änderung:** das Runtime-Basis-Image trägt einen neuen Bau desselben Tags und damit einen anderen **CA-Trust-Store** — 142 → 150 Wurzelzertifikate; wer `external` gegen HTTPS-Ziele fährt, vertraut ab diesem Image einer anderen Menge. **Korrektur der Zeile 1.57:** deren §5-Satz *„die Ventil-Direktive `d-check:ignore` folgt dieser Regel **nicht**"* galt bei ihrem Schreiben für alle vier Konsumenten und gilt jetzt nur noch für zwei — er stand unqualifiziert 145 Zeilen entfernt von der Stelle, die das Gegenteil sagte, und ist auf `versions`/`diagrams` eingeschränkt |
| 1.59             | v0.65.0          | 2026-08-28 | **Der Docker-Hub-Spiegel ist real, und ein neuer Sensor kam dazu.** §2 nennt den zweiten Bezugsweg jetzt als bestehend statt als angekündigt: `docker.io/pt9912/d-check` trägt dasselbe Bild, und die **Gleichheit ist der Config-Digest** — der **Manifest**-Digest ist registry-lokal, wer per Digest pinnt, nimmt den der Registry, aus der er zieht ([`DC-FA-DIST-002`](../../spec/lastenheft.md#dc-fa-dist-002--docker-hub-spiegel), Lastenheft 0.70.0/0.71.0). **Sicherheitsrelevant:** dieses Release behebt **vierzehn** CVEs mit verfügbarem Fix im ausgelieferten Image — neun in `golang.org/x/crypto`, vier in `golang.org/x/net`, eine in `github.com/go-git/go-git/v5`; gehoben auf `x/crypto` v0.53.0, `x/net` v0.56.0, `x/sys` v0.46.0, `go-git` v5.19.2. Wer auf einen älteren Digest gepinnt hat, zieht sie weiter. Gefunden hat sie der neue Nachtlauf-Sensor `make image-scan` (Trivy gegen die **publizierten** Images, digest-gepinnter Scanner, aktuelle Vuln-DB, außerhalb von `gates`) — kein Gate dieses Repos hätte sie je gemeldet, weil alle an einem Commit hängen und CVEs ohne Commit auftauchen. **Keine Software-Änderung am Prüf-Verhalten:** Modulsatz, Grund-Codes und Konfigurations-Fläche sind unverändert; der Befundsatz bleibt byte-identisch |
| 1.60             | v0.66.1          | 2026-08-29 | **Eine Tabellenspalte kurz und gefüllt halten — und die Tabellen-Schlüssel ziehen um** (Lastenheft 0.73.0). Neu ist die **neunte** `structure`-Bedingung (§4.18, §5, §6): jede Zelle einer über ihren **Kopfzeilen-Namen** benannten Spalte liegt in einer Spanne aus **Zeichen** (nicht Bytes), gemeldet auf **ihrer** Zeile statt am Abschnittskopf — `section-cell-oversized` (kürzen), `section-cell-undersized` (ausfüllen) und `section-column-missing` für die nicht adressierbare Spalte. Der Name statt der Position ist Absicht: eine eingefügte Spalte verschöbe eine Positions-Angabe **still**, ein umbenannter Kopf meldet **laut**. **Eine Obergrenze allein lässt die leere Zelle passieren** — null Zeichen liegen unter jeder Schwelle; wer „gefüllt" zusagt, setzt `cell-min-chars`. **Breaking, und es betrifft auch bestehende Konfigurationen:** die tabellenbezogenen Schlüssel stehen jetzt unter der Klammer `table` — `table-order` → `table.order`, `table-column` → `table.order-column`, und die Zellengrenzen leben als **Liste** in `table.column[]` (`name`, `cell-max-chars`, `cell-min-chars`). Mehrere Spalten desselben Abschnitts brauchen damit **keine** zweite Regel mit wiederholtem `files`/`section` mehr. Jeder der fünf alten Schlüssel bricht mit **Exit 2 und dem neuen Ort in der Meldung**; still ignoriert wird keiner. Kein Grund-Code und keine Befund-Form der bestehenden Bedingungen ändert sich |
| 1.61             | v0.67.0          | 2026-08-29 | **Neues Modul `workflows`: Workflow-Referenzen gepinnt und rechte-gedeckt halten** (Lastenheft 0.74.0, §4.19 als eigene Aufgabe, §5-Konfiguration, §6-Modul-Tabelle). Es prüft die `uses:`-Referenzen von CI-Workflows unterhalb eines **konfigurierten** Verzeichnisses (`workflows.dir` — der Ort ist nicht verdrahtet, weil er CI-System-spezifisch ist). Eine **fremde** Referenz nennt einen vollen 40-stelligen Commit-SHA (`uses-pin-missing`) mit Tag-Kommentar dahinter (`uses-pin-untagged`); geprüft wird die **Form**, nicht die Gültigkeit des SHA. Eine **lokale** Referenz (`./…`) braucht keinen Pin — sie löst auf denselben Commit auf wie ihr Aufrufer —, dafür zwei andere Zusagen: das Ziel existiert (`uses-local-missing`), **und** der aufrufende **Job** führt die Rechte, die es verlangt (`uses-local-perms-undeclared`, `uses-local-perms-narrow`). **Das ist kein theoretischer Fall:** ein Job ohne eigenes `permissions:` erbt den Workflow-Kopf und kann nichts weitergeben, was er nicht deklariert — genau daran brach ein Release dieses Projekts **vor dem ersten Job** ab, während das damalige Gate grün meldete. Stufen `none` < `read` < `write`; ein nicht genannter Scope ist `none`, `read-all`/`write-all` setzen jeden. Unlesbares YAML meldet (`workflow-unparsable`), statt übersprungen zu werden. **Hermetisch** (kein git, kein Netz, kein Ausführen), opt-in, fail-closed bei leerer Prüfmenge. **Benannte Grenze:** das Modul liest die **Ziele** lokaler Referenzen, die es nicht scannt — dieselbe Parse-Zusage gilt dort —, und es deckt **eine** Deklarations-Klasse, nicht die Lauffähigkeit eines Workflows |
| 1.62             | v0.68.0          | 2026-08-30 | **Ein Befund sagt jetzt auch, was zu tun ist — und eine `structure`-Regel darf ihre Grundmenge erklären** (Lastenheft 0.75.0 und 0.76.0). **Erstens erreicht die Erläuterung eines Befunds den Menschen** (§4.20, §5): das Feld `message` gab es seit jeher, gerendert wurde es aber nur in `--json`/`--yaml`. Es steht jetzt als **vierte** tab-getrennte Spalte der Befund-Zeile — **nur wenn gefüllt**, ein Befund ohne Erläuterung bleibt byte-identisch dreispaltig — und als eigene `Hinweis:`-Zeile in `--doctor`. Neu dazu `structure[].hint`: eine Regel **verfasst** ihre Erläuterung selbst und sagt damit, welche **Zusage** sie hütet, während der Grund-Code die **Art** des Defekts sagt. Ein `hint` mit Tab oder Zeilenumbruch wird **abgewiesen** (Exit 2), sonst wäre die Zusage „ein Befund pro Zeile" über fremden Text brechbar. **Abgegrenzt gegen den Fix-Kandidaten** (`--repair`): der ist abgeleitet, der Hinweis ist verfasst und wird nie angewendet. **Zweitens darf eine `structure`-Regel ihre geprüfte Menge erklären** (§5, zwei neue Schlüssel, beide opt-in, beide **verkleinern** nur, kein neuer Grund-Code): `tasks-ignore-pattern` nimmt Task-Items aus der `max-tasks`-Zählung, `exempt-section-pattern` nimmt **Abschnitte** aus der Regel — das Geschwister von `exempt-paths` eine Stufe tiefer, für Bestände **innerhalb einer Datei**. **Die beiden Muster sehen verschiedene Zeichenketten, und das ist Absicht:** das Abschnitts-Muster dieselbe rohe Überschriften-Zeile wie `section-pattern` (samt `#`-Folge — ein analog geschriebenes Muster soll nicht still danebengreifen), das Item-Muster den **Item-Text hinter der Checkbox** auf dem **bereinigten** Text, damit `^` „das Item beginnt so" bedeuten kann. **Zwei gemessene Fallen stehen im Handbuch, weil beide beim ersten Versuch zuschlagen:** ein freies Substring-Muster nimmt Punkte mit, die die Wendung nur erwähnen, und ein Muster auf einen Ausdruck in **Backticks** trifft Leerzeichen — die Zählung liest den bereinigten Text. Die Diagnose steht in der Meldung selbst: sie nennt die Zahl der ignorierten Items, **auch bei null**. Ohne beide Schlüssel ist der Befundsatz byte-identisch |
| 1.63             | v0.69.0          | 2026-08-30 | **Eine erklärte Teilmenge darf die geprüfte Menge leeren — wenn sie sagt, wie viele** (Lastenheft 0.77.0 und 0.78.0). Seit `v0.68.0` meldet eine `structure`-Regel `section-missing`, wenn `exempt-section-pattern` **alle** Treffer abzieht — und das warf **zwei** Zustände in einen Grund-Code: den Konfigurationsdefekt (der Selektor trifft nichts) und den Bestandszustand (die Ausnahme nimmt alle, *„noch nichts Neues zu prüfen"*). Der neue Schlüssel **`exempt-expect-count`** (§5, int ≥ 0, opt-in, nur mit dem Muster) **deklariert**, wie viele Abschnitte die Ausnahme nehmen soll: stimmt die Zahl, ist die geleerte Menge **kein** Befund; weicht sie ab, meldet der neue Grund-Code **`section-exempt-mismatch`** mit beiden Zahlen. **Der Konfigurationsdefekt bleibt `section-missing`**, auch mit gesetzter Zahl. Geprüft wird **in beide Richtungen und immer**, nicht nur bei geleerter Restmenge — eine erweiterte Aufzählung ohne nachgezogene Zahl ist dieselbe Lücke wie eine veraltete. **`0` ist erlaubt und bedeutet etwas** und bleibt von einem abwesenden Schlüssel unterscheidbar. **Drei Dinge überraschen und stehen deshalb beim Schlüssel:** er gilt **je Datei** (ein Glob über zehn Dateien hält die Zahl gegen jede einzeln), sein Befund **bricht die Datei ab**, und er ist **fail-closed** — ohne das Muster oder mit negativem Wert endet der Lauf mit Exit 2. **Der Preis steht dabei:** die Zahl altert wie jeder Autoren-Text, und wer sie blind mitzieht, hat einen Wächter, der nur noch sich selbst bestätigt. **Zweitens ist das Handbuch aus dem Werkzeug heraus auffindbar:** `--help` nennt seine URL, und das per `--print-mk` erzeugte Fragment trägt sie im **Kopfkommentar** — es reist in ein fremdes Repo, und sein Kopf ist der einzige Ort, an dem ein Zeiger dorthin dauerhaft mitfährt. Die URL zeigt auf den **Hauptzweig** ohne Versionsangabe: sie kann nicht veralten, zeigt aber auch nie auf den Stand eines gepinnten Images — wer die passende Fassung braucht, liest den Software-Versions-Stempel oben. Ohne den neuen Schlüssel ist der Befundsatz **byte-identisch** |
| 1.64             | v0.70.0          | 2026-08-30 | **Eine Bedingung zählt offene Task-Items auf dem ROHEN Abschnitt** (Lastenheft 0.79.0). Neu ist **`max-open-tasks`** (§5, int ≥ 0, opt-in): die Obergrenze der **offenen** Task-Items eines Abschnitts, gezählt auf den **rohen** Zeilen, mit dem eigenen Grund-Code **`section-tasks-open`** — ein Befund **je Haken auf seiner Zeile**, nicht einer je Abschnitt. **Der Unterschied zu `max-tasks` klingt klein und ist es nicht:** jenes liest den bereinigten Text, und weil die Inline-Code-Paarung **absatzweise** ist, macht ein einzelner überzähliger Backtick den Rest des Absatzes unsichtbar — gemessen fällt dieselbe Eingabe von einem Befund auf **null**. Für Prosa ist dieser Preis richtig; für einen Wächter, der über einen Übergang entscheidet, nicht. **Gezählt wird über die Lexik des Moduls:** alle vier Listen-Marker (`-`, `*`, `+`, geordnete Liste), eingerückt und mit Tabulator, verengt auf die leere Box — ein selbst geschriebenes `forbid-pattern: '- \[ \]'` deckt nur die Form, an die sein Autor gedacht hat. Die ersten `max-open-tasks` Items in Dokument-Reihenfolge sind erlaubt. **Vier Grenzen stehen im Handbuch, weil sie überraschen:** der Fence bleibt außen vor (ein Haken **im** wohlgeformten Fenced-Block ist damit unsichtbar); eine **einzeilige** Inline-Spanne meldet **nicht**, eine **mehrzeilige** zählt mit; Blockquote und Tabulator in der Box zählen für **keine** der beiden Bedingungen; und ein **vergessener** Schluss-Fence macht die Bedingung blind — wer sie als Vorbedingung fährt, schaltet `spans` im selben Profil dazu, dort meldet `fence-unclosed`. Ein negativer Wert ⇒ Exit 2. Ohne den Schlüssel ist der Befundsatz **byte-identisch** |
| 1.65             | v0.71.0          | 2026-08-31 | **Das `--print-mk`-Fragment trägt ein dreizehntes Target: `doc-usage`** (Lastenheft 0.80.0, §4.16). Es macht die Hilfe des Werkzeugs selbst zu einem Target — die Oberfläche des gepinnten Image ohne selbst gebauten `docker run`-Aufruf. Dieselbe Bauform wie `doc-doctor`/`doc-repair`: ein bestehender Modus bekommt eine Oberfläche, kein neues Verhalten, und **kein** Modul wird abgewählt. Recipe echo-unterdrückt wie bei `doc-repair`/`doc-help`; **die Hilfe erscheint auf `stderr`**, ein `make doc-usage > datei` fängt nichts ein und meldet trotzdem Erfolg. Abgegrenzt gegen `doc-help`: das ist die Make-Ebene, `doc-usage` die Werkzeug-Ebene |
| 1.66             | v0.71.1          | 2026-08-31 | **Der reine Rename einer immutablen Datei meldet jetzt auch über `--range`** (Modul `vcs`, §5). Die Zusage war modus-abhängig: `--staged` meldete, `--range` nicht — und `--range` ist der Modus der CI. **Für Sie heißt das: ein bisher grüner Lauf kann jetzt einen Befund melden**, wenn eine immutable Datei umbenannt oder verschoben wurde, ohne dass ihr Inhalt sich änderte. Genau dieser Fall war gemeint. Keine neue Option, kein neuer Grund-Code; der Range-Pfad misst dafür weiterhin keine Inhalts-Ähnlichkeit |
| 1.67             | v0.72.0          | 2026-09-02 | **Drei Fähigkeiten seit dem letzten Release.** Erstens erreicht §4.20 (**erfundene Register-Kennungen finden**, Modul `planning`) das gepinnte Image — die Vorschau-Markierung entfällt, die vierte `planning`-Fähigkeit ist jetzt scharf: eine zitierte Beobachtungs-Kennung ohne Registerzeile meldet `observation-unregistered`, gezählt werden Prosa und Linktext, ein reines Inline-Code-Beispiel nicht. Zweitens nennen `--help` und das `--print-mk`-Fragment jetzt **beide URL-Formen** für das Handbuch — die gerenderte GitHub-Seite und die rohe `raw.githubusercontent.com`-Form, letztere für Code-Agenten, die die gerenderte Seite siebenfach größer laden müssten und dabei Markdown-Linkziele verlieren. Drittens bekommt §4.19 (Modul `workflows`) eine **dritte Bedingung der Pin-Familie**: `uses-pin-tag-conflict` meldet, wenn derselbe SHA innerhalb der Scan-Menge — dateiübergreifend — mehr als einen Tag-Kommentar trägt; Wiederholung bleibt befundfrei, welcher Kommentar stimmt bleibt Netz. Keine Breaking Changes, kein Konfigurations-Bruch |
| 1.68             | v0.73.0          | 2026-09-03 | **Neues Modul `reviews`: Review-Report-Deckung für `done/`-Slices** (§6, Lastenheft 0.84.0). Ein `done/`-Slice mit einer Review-Zusage (ein DoD-Haken, dessen Zeile „unabhängiger Review" nennt, jede Bullet-Form, Haken-Zustand egal) braucht mindestens einen Report unter einem konfigurierten Verzeichnis (`reviews-dir`) mit derselben `slice-<NNN>`-Kennung im Dateinamen — Substring-Match, 1:N zulässig; Grund-Code `review-missing`. **Fail-closed bei leerer Kandidatenmenge oder unlesbarem `reviews-dir`**, **nicht** bei null gefundenen Zusagen unter vorhandenen Kandidaten (ein junger Bestand ohne jede Zusage ist legitim). Beide Verzeichnisse werden **nicht rekursiv** gescannt. **Anlass ist eine ausdrücklich benannte Lücke eines vorherigen `structure`-Wächters**, der nur den offenen DoD-Haken deckt, nicht die Deckung zweier Mengen zwischen zwei Verzeichnissen. Opt-in, keine Breaking Changes |
| 1.69             | v0.74.0          | 2026-09-04 | **Fünfte `planning`-Fähigkeit, additiv: Verzeichnis-Register für die Register-Deckung** (§4.19, [`DC-FA-PLAN-001`](../../spec/lastenheft.md#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in), Lastenheft 0.85.0). Statt einer Tabellen-Datei (`observations.register`) kann die Register-Deckung jetzt gegen eine **Verzeichnis-Ablage** prüfen (`observations.dir`): eine zitierte Kennung `<pfad>` gilt als nachgewiesen, wenn `<observations.dir>/<pfad>/observation.md` existiert. Beide Schlüssel schließen sich aus — sind beide gesetzt, bricht der Lauf mit Exit 2, bevor eine Datei geöffnet wird. **Anlass:** die adoptierte Harness-Baseline gestaltet ihr eigenes Beobachtungs-Register neu (Tabelle → Verzeichnis, Kennung wird Pfad, abgeleiteter statt gepflegter Zähler); `.register` bleibt für Rückwärtskompatibilität unverändert bestehen. Kein neuer Grund-Code — derselbe `observation-unregistered` wie im Tabellen-Modus. Opt-in, keine Breaking Changes |
| 1.70             | v0.74.1          | 2026-09-04 | **Sicherheitsrelevant:** dieses Release behebt zwei behebbare CVEs im ausgelieferten Image — `CVE-2026-56855` und `CVE-2026-78662` in `golang.org/x/crypto`, gehoben auf `v0.56.0` (laut `vuln.go.dev`/`osv.dev`). Gefunden über einen Fremd-Scanner (Docker Scout), bevor Trivys eigene Vuln-DB die Severity nachzog — `make image-scan` blieb deshalb zunächst grün, der Fund stand im Vollbericht mit Severity `UNKNOWN`, als Beobachtung festgehalten (`BEO-ALL/scanner-vendor-severity-lag`). **Keine Software-Änderung am Prüf-Verhalten:** Modulsatz, Grund-Codes und Konfigurations-Fläche sind unverändert; der Befundsatz bleibt byte-identisch |
| 1.71             | v0.75.0          | 2026-09-08 | **Neues Modul `mentions`: Erwähnungs-Deckung einer Artefakt-Menge** (§6, [`DC-FA-MENT-001`](../../spec/lastenheft.md#dc-fa-ment-001--erwähnungs-deckung-einer-artefakt-menge-modul-mentions-opt-in), Lastenheft 0.86.2). Eine über Pfad-Globs konfigurierte **Soll-Menge** (`artifacts`) wird gegen eine ebenso konfigurierte **Ist-Menge** von Dokumenten (`documents`) gehalten; jedes Mitglied, das in **keinem** Dokument vorkommt, meldet `artifact-unmentioned`. **Andere Achse als die RTM:** jene misst *verfolgt* über Kennungen, diese misst *erwähnt* über Pfade — schema-frei, für Artefakte ohne Kennungs-Konvention. **Ein Block ist EIN Paar:** die Ist-Menge ist eine Vereinigung, zwei unabhängige Invarianten in einem Block halten keine von beiden. **Zwei Eingaben, eine Scan-Zusage:** die Ist-Dokumente werden als Text gelesen, die Soll-Artefakte **nie geöffnet**; aufgesammelt wird aus dem ganzen Baum unter `scan.ignore`, **nicht** aus `scan.roots`. Gesucht wird eine **eigenständige** Nennung, keine Teilzeichenkette. **Fail-closed** bei fehlender oder leerer Menge und bei unlesbarem Verzeichnis (Exit 2, nicht „0 Befunde"). Die Zusammenfassung nennt die **Bezugsmenge** (`N von M`) — dafür trägt sie ab jetzt allgemein **Notiz-Zeilen** einzelner Module, auch in `--json`/`--yaml` als `summary.notes` ([`DC-FA-CLI-004`](../../spec/lastenheft.md#dc-fa-cli-004--ausgabeformate) lässt weitere Felder ausdrücklich zu); wer `summary` strikt gegen zwei Felder validiert, sieht ein zusätzliches. Opt-in, keine Breaking Changes |
| 1.72             | v0.76.0          | 2026-09-17 | **Eine bedingte Pflicht-Marke koppelt `max-open-tasks` an eine Marke** (§5, §6, [`DC-FA-STRUCT-001`](../../spec/lastenheft.md#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in), Lastenheft 0.87.1). Neu ist die **elfte** `structure`-Bedingung `open-tasks-require-marker`: trägt der Abschnitt Überschuss-Task-Items gegen `max-open-tasks`, tilgt eine vorhandene Marke (`hasMarker`-Form wie bei `require-all`) **alle** `section-tasks-open`-Einzelbefunde (Erlaubnis); fehlt sie, ersetzt **ein** neuer Grund-Code `section-open-tasks-marker-missing` dieselben Einzelbefunde (Pflicht) — nie beide zugleich. `open-tasks-require-marker-section` verlegt die Suche wahlweise in einen **anderen**, benannten Abschnitt derselben Datei (RE2 gegen dieselbe rohe Überschriften-Zeile wie `section-pattern`); kein Treffer ⇒ Marke gilt als fehlend. **Anlass ist ein eingehender CR** eines Adopters, der eine Pflichtzeile für Baseline-konforme Stilllegungs-Slices bittet — die Erlaubnis-Hälfte trägt zugleich den eigenen Bedarf dieses Repos. Ohne die Schlüssel byte-identisches Verhalten; `open-tasks-require-marker` ohne `max-open-tasks` bzw. `open-tasks-require-marker-section` ohne `open-tasks-require-marker` ⇒ Exit 2. **Drei neue §4-Aufgaben** schließen dabei eine bestehende Lücke: `headings-match` (v0.64.0) und `max-open-tasks` (v0.70.0) trugen bisher nur §5/§6, ohne eigenen aufgabenbasierten Einstieg — §4.21 (Überschriften-Form erzwingen), §4.22 (offene Task-Items begrenzen) und §4.23 (die neue Pflicht-Marke selbst) holen das für alle drei zugleich nach |
| 1.73             | v0.76.1          | 2026-09-17 | **`vcs` löst die geschützte Pfad-Menge jetzt direkt gegen beide git-Tree-Stände auf, statt einem Diff zu vertrauen** (Modul `vcs`, [`DC-FA-VCS-001`](../../spec/lastenheft.md#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in)). `v0.76.0` behob zwei der vier bekannten Ausprägungen eines Bibliotheks-Effekts (ein *unlesbares* Objekt meldet denselben Fehler wie eine *fehlende* Datei): das unsichtbare **Blob** einer Datei und ihr unsichtbares **Verzeichnis-Objekt mit Pendant** auf der Gegenseite. **Zwei blieben offen:** ein unsichtbares Verzeichnis-Objekt **ohne** Pendant (das ganze Verzeichnis gelöscht) meldete weiterhin `0 Befunde`/Exit 0, und ein unsichtbarer **HEAD**-Tree meldete **fälschlich** `core-drift-vcs` „gelöscht oder umbenannt" (Exit 1) statt eines Umgebungsfehlers — ein Tree-Diff verwandelt einen nicht ladbaren Unterbaum in ein stilles Ende der Aufzählung, statt einen Fehler zu melden. **Ab dieser Version sind alle vier behoben:** die geschützte Klasse (`vcs.paths`) wird jetzt vollständig gegen BASE **und** HEAD aufgelöst, nicht mehr über einen Diff hergeleitet; ein nicht ladbarer Unterbaum bricht diese Auflösung selbst fail-closed ab (Exit 2), bevor irgendein Pfad klassifiziert wird. Zwei Fehlermeldungen ändern sich dadurch (siehe [„Immutabilität über eine Commit-Range prüfen"](#immutabilität-über-eine-commit-range-prüfen-modul-vcs)); kein neuer Grund-Code, kein Konfigurations-Bruch, Befundsatz unverändert für jeden Bestand ohne die genannten Defekte |
| 1.74             | v0.76.2          | 2026-09-17 | **`vcs` (und jedes Modul, das denselben git-Port liest) löst einen Pack jetzt unabhängig von seinem Namens-Präfix auf** (Modul `vcs`, [`DC-FA-VCS-001`](../../spec/lastenheft.md#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in)). Bisher fand die Objekt-Auflösung einen Pack nur unter dem kanonischen Namen `pack-<Hash>.{idx,pack}` — etwa ein von `git maintenance run --task=loose-objects` als `loose-<Hash>.pack` geschriebener Pack blieb unsichtbar und brach den Lauf mit Exit 2 ab, obwohl seine Objekte gültig waren. **Jetzt** wird jeder Pack aufgelöst, dessen Datei einen gültigen SHA1/SHA256-Hash als Namens-Suffix trägt **und** eine passende `.idx`-Datei hat, unabhängig vom Präfix (siehe [„Immutabilität über eine Commit-Range prüfen"](#immutabilität-über-eine-commit-range-prüfen-modul-vcs)). Ein Pack ohne gültiges Hash-Suffix oder ohne passenden Index bleibt weiterhin unsichtbar, der fail-closed-Abbruch für eine wirklich unauflösbare Objekt-Menge ist unverändert. Kein neuer Grund-Code, kein Konfigurations-Bruch |
| 1.75             | v0.76.3          | 2026-09-17 | **`vcs` und `commits` lösen eine angegebene Range jetzt immer auf, auch ohne eigenen Klassen-Config-Block** ([`DC-FA-VCS-001`](../../spec/lastenheft.md#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in), [`DC-FA-COMMITS-001`](../../spec/lastenheft.md#dc-fa-commits-001--traceability-kennung-in-commit-messages-über-eine-commit-range-modul-commits-opt-in)). War `vcs.paths` bzw. `commits.id-patterns` leer (kein `vcs:`- bzw. `commits:`-Block in der Konfiguration), übersprang der Lauf bislang die Range-Auflösung ganz — eine syntaktisch gültige, aber unauflösbare Range (`--range deadbeef..cafebabe`, auch `--staged` ohne Klassen-Config) meldete `0 Befund(e)`, Exit 0, statt abzubrechen. **Jetzt** wird die Range immer über die Objektdatenbank aufgelöst; ist sie nicht auflösbar, bricht der Lauf mit Exit 2 ab — unabhängig davon, ob es etwas zu prüfen gibt. Eine auflösbare Range mit leerer Klassen-Config bleibt weiterhin befundfrei. Kein neuer Grund-Code, kein Konfigurations-Bruch |
| 1.76             | v0.77.0          | 2026-09-18 | **`matrix` bekommt eine Instanz-Identitäts-Ausnahme für die Token-Form** (§4.7, Modul `matrix`, [`DC-FA-MTX-003`](../../spec/lastenheft.md#dc-fa-mtx-003--token-basierte-referenz-richtung-mit-provenance-marker-modul-matrix), [ADR-0087](../plan/adr/0087-matrix-instanz-identitaets-ausnahme.md)). Neues Regel-Feld `matrix.rules[].allow-if-same-id`: nimmt eine sonst verbotene Token-Referenz aus, wenn Quell- und Ziel-Datei über das bereits vorhandene `token`-Regex dieselbe Instanz-ID tragen (z. B. ein Slice, der seinen eigenen Review-Report zitiert). Wirkt ausschließlich auf die Token-Form von `matrix-forbidden`; fail-closed am Config-Rand ohne `token` mit genau einer Capture-Gruppe auf beiden beteiligten Klassen (Exit 2). Ohne den Schlüssel byte-identisches Verhalten |
| 1.77             | v0.78.0          | 2026-09-27 | **Neues Modul `file`** (§6, [`DC-FA-FILE-001`](../../spec/lastenheft.md#dc-fa-file-001--zeilen--und-byte-obergrenzen-einer-ganzen-datei-modul-file-opt-in), [ADR-0088](../plan/adr/0088-file-modul-groessengrenzen.md)): Zeilen-/Byte-Obergrenzen einer **ganzen** Datei, unabhängig von Dateiart — `max-lines` (wie `wc -l`), `max-bytes` (roh), mindestens eine Pflicht. **`structure` bekommt eine zwölfte Bedingung `max-lines`** (§5, [`DC-FA-STRUCT-001`](../../spec/lastenheft.md#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in), [ADR-0089](../plan/adr/0089-structure-max-lines-zwoelfte-bedingung.md)): Zeilenbudget des **bereinigten** Abschnittstexts (Fenced-Code zählt nicht mit) ⇒ `section-lines-exceeded`; Abgrenzung zu `file.max-lines` (roh, ganze Datei). **`--suggest-config ai-harness` erkennt die Randbedingungs-Reihe `RB`** (§4.4, [`DC-FA-CLI-006`](../../spec/lastenheft.md#dc-fa-cli-006--konfigurations-vorschlag-aus-autoritäts-dokumenten), [ADR-0090](../plan/adr/0090-suggest-config-rb-bedingt.md)): `<PREFIX>-RB-<NN>` fließt in die Präfix-Ableitung ein und — nur bei tatsächlichem Fund im selben Ableitungs-Durchlauf — ins erzeugte Anforderungs-Muster; ohne `-RB-`-Kennung bleibt die Ausgabe byte-gleich |
| 1.78             | v0.79.0          | 2026-09-27 | **`links` erkennt zwei neue Formen, beide standardmäßig an** ([`DC-FA-LINK-001`](../../spec/lastenheft.md#dc-fa-link-001--lokale-link--und-bildreferenzen-modul-links)). Erstens: eine Zieladresse, die unmittelbar hinter `](` einen **einzigen** Zeilenumbruch trägt, wird erkannt — nur die Adress-Klammer darf um die Folgezeile verlängert werden, die Linktext-Klammer bleibt strikt zeilenlokal, damit kein unbalanciertes `[` in gewöhnlicher Prosa mit einer späteren, unabhängigen `](…)`-Sequenz zu einem erfundenen Link verschmilzt ([ADR-0092](../plan/adr/0092-links-zeilenumbruch-begrenzter-lookahead.md)). Zweitens: eine Link-Referenz-Definition (`[label]: ziel "titel"`) wird unabhängig davon geprüft, ob sie im Dokument verwendet wird — ein totes Ziel meldet `target-missing` auf der Definitions-Zeile, mit derselben Auflösung wie ein Inline-Link; das Modul `anchors` behandelt Definitionen nicht ([ADR-0095](../plan/adr/0095-links-referenz-definitionen-titel-delimiter-pflicht.md)). Beide Formen gelten für dieselben Module wie die gemeinsame Link-Extraktion (`links`, `links.resolve-from`, `matrix`, `external`, `tracked`; Definitionen zusätzlich mit Ausnahme `anchors`) |
| 1.79             | v0.80.0          | 2026-10-05 | **`hostpaths` erkennt Home-relative Pfade — eine Schärfung** ([`DC-FA-HOST-001`](../../spec/lastenheft.md#dc-fa-host-001--host-lokale-absolute-pfade-modul-hostpaths-opt-in), §6-Modultabelle, §5-Beispiel). Tilde, Schrägstrich und ein erstes Segment ohne führenden Punkt werden als `hostpath-forbidden` in voller Form gemeldet; Werkzeug-Konventionen wie `~/.config` bleiben still. Bisher traf das Modul eine solche Angabe nur, wenn ihr erstes Segment ein Präfix-Name war — und meldete dann den Rest ohne Tilde. **Ein bisher grüner Lauf kann rot werden**, wenn Prosa oder Inline-Code ein persönliches Verzeichnis-Layout unter dem Home-Verzeichnis nennt. Neues Ventil `hostpaths.exempt-targets` (Globs über den gemeldeten Pfad, nur Unix- und Home-relative Funde; beginnen mit `/` oder `~`); ein `prefixes`-Eintrag mit `~` ist Exit 2. Außerdem: **`vcs` bricht bei einer leeren Commit-Range mit Exit 2 ab** ([`DC-FA-VCS-002`](../../spec/lastenheft.md#dc-fa-vcs-002--leere-commit-range-im-modul-vcs-ist-laut-zu-melden-opt-in), siehe [„Immutabilität über eine Commit-Range prüfen"](#immutabilität-über-eine-commit-range-prüfen-modul-vcs)) — CI-Checkouts brauchen `fetch-depth: 0` |
| 1.80             | v0.81.0          | 2026-10-06 | **`targets.makefiles` nimmt Glob-Muster an** ([`DC-FA-TGT-001`](../../spec/lastenheft.md#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in), §5-Beispiel, §6-Modultabelle). Ein Eintrag mit `*`, `?` oder `[` expandiert gegen die Repo-Wurzel (`**` für beliebig viele Verzeichnisse); Befunde nennen die echte Fragment-Datei. Ein Glob ohne Treffer ist **Exit 2**, eine mehrfach erfasste Datei zählt einmal, ein symbolischer Link im Muster-Präfix oder als Treffer ist Exit 2. Wörtliche Einträge verhalten sich unverändert. `doc-tables` und `authority` bleiben wörtliche Pfade |
| 1.81             | v0.82.0          | 2026-10-06 | **`targets.authority` nimmt eine Liste an** ([`DC-FA-TGT-001`](../../spec/lastenheft.md#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in), §5-Beispiel, §6-Modultabelle). Neben einem Pfad eine Liste wörtlicher Pfade; `gate-undocumented` misst gegen die Vereinigung — eine Regel gilt als dokumentiert, wenn sie in mindestens einer Datei steht, eine Doppelnennung ist kein Befund. Eine fehlende Datei und ein leerer oder Null-Listeneintrag sind Exit 2; eine leere Liste lässt die Prüfung entfallen. Mit einer Datei unverändert, auch im Meldungstext; mit mehreren nennt die Meldung alle |
| 1.82             | v0.83.0          | 2026-10-07 | **`targets` prüft opt-in die Disjunktheit der Autoritäts-Dateien** ([`DC-FA-TGT-001`](../../spec/lastenheft.md#dc-fa-tgt-001--deklarations-konsistenz-zwischen-doku-und-build-targets-modul-targets-opt-in), §5-Beispiel, §6-Modultabelle). Mit `targets.authority-disjoint: true` meldet ein Target, das mehr als eine `authority`-Datei in der **ersten Zelle** einer Tabellenzeile führt, den neuen Grund-Code `gate-declared-twice` an jeder späteren Datei; die Meldung nennt die Datei der ersten Nennung. Erwähnungen in anderen Zellen (etwa „eingehängt in `make gates`") zählen nicht, `exempt-targets` nimmt nicht aus, die Prüfung läuft auch ohne `makefiles`. Ohne den Schalter unverändert. Anlass: die Baseline-Konvention führt seit `v6.16.0`, dass kein Target in zwei Teilen des Gate-Index steht |
| 1.83             | v0.84.0-rc.1     | 2026-10-07 | **Multi-Plattform-Image `linux/amd64` + `linux/arm64`** ([`DC-FA-DIST-001`](../../spec/lastenheft.md#dc-fa-dist-001--docker-image), [`DC-FA-DIST-002`](../../spec/lastenheft.md#dc-fa-dist-002--docker-hub-spiegel), §2). Jeder Tag ist ein Index beider Plattformen; Docker wählt die Variante des Rechners selbst, auf Apple Silicon und arm64-Linux ohne Emulation. Der Docker-Hub-Spiegel trägt denselben **Index**-Digest wie GHCR — ein Digest-Pin gilt für beide Registries. Die Identität zur nativen Ausführung wird vor der Veröffentlichung je Plattform geprüft. Vorabversion |
| 1.84             | v0.84.0          | 2026-10-07 | **Multi-Plattform-Image `linux/amd64` + `linux/arm64` als stabiles Release** ([`DC-FA-DIST-001`](../../spec/lastenheft.md#dc-fa-dist-001--docker-image), [`DC-FA-DIST-002`](../../spec/lastenheft.md#dc-fa-dist-002--docker-hub-spiegel), §2). Inhalt wie 1.83, jetzt auch unter `:latest`: jeder Tag ist ein Index beider Plattformen, Docker wählt die Variante des Rechners selbst; der Docker-Hub-Spiegel trägt denselben Index-Digest wie GHCR, ein Digest-Pin gilt für beide Registries |
| 1.85             | v0.85.0          | 2026-10-09 | **`reviews`, `planning` und `structure` sehen Unterverzeichnisse; `vcs` lässt einen reinen Pfad-Nachzug durch** (§6). `reviews` erkennt im Default zusätzlich die Vorlagen-Form „Review durchgeführt" und meldet eine Zusage ohne lesbare Kennung, statt sie zu überspringen — **nicht rein additiv**: ein Repo mit dieser Form und ohne Report wird rot; neu `promise-pattern`, `match: name` (für Slug-Kennungen), `require-promises`, `recursive`, `skip-pattern` ([`DC-FA-RVW-001`](../../spec/lastenheft.md#dc-fa-rvw-001--review-report-deckung-modul-reviews-opt-in)). `planning.closure.recursive`/`skip-pattern` und `structure[].skip-pattern` nehmen Unterverzeichnisse und archivierte Stubs auf ([`DC-FA-PLAN-001`](../../spec/lastenheft.md#dc-fa-plan-001--planning-lifecycle-konsistenz-modul-planning-opt-in), [`DC-FA-STRUCT-001`](../../spec/lastenheft.md#dc-fa-struct-001--struktur-invarianten-innerhalb-eines-dokuments-modul-structure-opt-in)). `vcs.ignore-link-targets` normiert ein auflösendes Link-Ziel auf Dateiname und Anker ([`DC-FA-VCS-001`](../../spec/lastenheft.md#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in)). Image mit Go 1.27.2 (zwei HIGH-CVEs der Standardbibliothek behoben) |
| 1.86             | v0.86.0          | 2026-10-09 | **Neu `--manual <begriff>`: Handbuch und Spezifikation ohne Netz aus dem Werkzeug** (§4.24, [`DC-FA-CLI-013`](../../spec/lastenheft.md#dc-fa-cli-013--handbuch-und-spezifikation-aus-dem-werkzeug-lesen)). Neu `skip-allows-empty` in `reviews`, `planning.closure` und je `structure`-Regel: eine Menge, die erst `skip-pattern` leert, ist damit der Ruhezustand eines archivierenden Repos statt ein Befund (§6). **Nicht rein additiv:** unter `reviews.match: name` deckt ein Report nur noch den längsten passenden Slice-Namen — ein Slice, den bisher nur der Report eines längeren Namens deckte, wird rot ([`DC-FA-RVW-001`](../../spec/lastenheft.md#dc-fa-rvw-001--review-report-deckung-modul-reviews-opt-in)). `--suggest-config ai-harness` schlägt `"8. Historie"` für `matrix.exclude-sections` mit vor |
| 1.87             | v0.86.1          | 2026-10-10 | **Sicherheits-Fix:** `golang.org/x/net` v0.60.0 behebt vier HTTP/2-CVEs im Image (CVE-2026-78663, -78659, -78660, -78669) und CVE-2026-97032. Keine Verhaltensänderung |
| 1.88             | v0.87.0          | 2026-10-20 | **`trace.requirements` darf eine Liste von Quellen sein** (§4.25/§5, [`DC-FA-REQ-001`](../../spec/lastenheft.md#dc-fa-req-001--anforderungsquellen-als-headings-oder-tabellen)): ein Lastenheft, das Anforderungen als Überschriften **und** als Tabellenzeilen führt, wird in einer RTM gelesen — Vereinigung in Listenreihenfolge, doppelte Kennung über Einträge und leere Liste Exit 2, Nullmengen-Guard und `modality` je Eintrag. Die Objekt-Form bleibt byte-identisch; `--print-config` erzeugt weiter die Objekt-Form |
| 1.89             | v0.87.1          | 2026-10-20 | **Abhängigkeiten gehoben:** `go-git` v5.19.3, `go-winio` v0.6.4, `golang.org/x/crypto` v0.58.0, `golang.org/x/net` v0.61.0, `golang.org/x/sys` v0.49.0 im Image. Keine Änderung der Konfiguration, der Grund-Codes oder der Ausgabe |
| 1.90             | v0.88.0          | 2026-10-30 | **Zwei geschlossene Erkennungslücken** ([`DC-FA-CLI-009`](../../spec/lastenheft.md#dc-fa-cli-009--requirements-traceability-matrix), [`DC-FA-HOST-001`](../../spec/lastenheft.md#dc-fa-host-001--host-lokale-absolute-pfade-modul-hostpaths-opt-in), §5, §6-Modultabelle). **`--trace` erkennt Slices mit Namens-Kennung** (`slice-<name>.md`, Kennung = Basisname) ohne `slices.file-pattern`; Belege unter `observations/` sind keine Slices — **nicht rein additiv:** ein Repo mit Namens-Slices bekommt eine andere RTM, bisherige `WAISE` werden `ok`; der Ziffern-Fall ist byte-identisch. **`hostpaths.variables`** (opt-in): `$HOME/…`, `${HOME}/…` und `"$HOME"/…` gelten als Home-Verweis; ohne den Schlüssel unverändert. Mit dem Schlüssel meldet ein Fund hinter `${HOME}/…` unter dem Variablen-Pfad, ein `exempt-targets`-Glob auf den Unix-Teil trifft dann nicht mehr |
| 1.91             | v0.89.0          | 2026-10-30 | **Das `--print-mk`-Fragment trägt ein vierzehntes Target: `doc-manual`** ([`DC-FA-CLI-010`](../../spec/lastenheft.md#dc-fa-cli-010--makefile-fragment-ausgeben), [`DC-FA-CLI-013`](../../spec/lastenheft.md#dc-fa-cli-013--handbuch-und-spezifikation-aus-dem-werkzeug-lesen), §4.16). `make doc-manual MANUAL=<begriff>` ruft `--manual` des gepinnten Image auf und gibt die Abschnitte von Handbuch und Spezifikation auf stdout aus; ohne `MANUAL` endet es mit Exit 2, ein Begriff mit `"`, `$` oder Backtick gehört dem Shell-Quoting von `make`. **Doku-Korrekturen ohne Software-Änderung:** der Widerspruch zu mehreren Spalten der Bedingung `table.column` (ein Selektor, eine Liste), die Liste der Module mit `exempt-paths` (§5), der Marker im Modul `diagrams`, der Grund-Code `closure-note-ambiguous` (§4.17), die Beschreibung des Moduls `versions` (nicht auf `ghcr` verengt); Chronik und Repo-Messwerte aus dem Fließtext genommen, die Beispiele nennen `:v…` statt `:latest` |
| 1.92             | v0.90.0          | 2026-10-30 | **Neues Modul `metrics`: Kennzahl eines Planungsdokuments gegen Messung aus git** (§4.26/§6, [`DC-FA-MET-001`](../../spec/lastenheft.md#dc-fa-met-001--kennzahl-eines-planungsdokuments-gegen-messung-aus-git-modul-metrics-opt-in), Lastenheft 0.110.3): ein Plan trägt einen Block (Pfade, Basis, Schätzung, Marke) und eine Tabelle; das Modul hält die Marke gegen die konfigurierte ganzzahlige Formel, die Zeilen-Summe aus git (`numstat` ohne Rename-Erkennung) gegen die Marke und jeden Ausnahme-Eintrag auf einen nicht leeren Grund. Fünf Befunde (`metrics-limit-mismatch`, `metrics-estimate-mismatch`, `metrics-over-limit`, `metrics-reason-empty`, `metrics-cut-reason-missing`); Eingabefehler sind Exit 2, ohne `.git` ebenfalls. Schlüssel `metrics.*`, opt-in über `--enable metrics`; ohne Konfiguration byte-identisch zu v0.89.0 |
| 1.93             | v0.91.0          | 2026-10-31 | **Neues Modul `pinsync`: gleiche Werte an mehreren Dateistellen gegeneinander prüfen** (§4.27/§6, [`DC-FA-PSYNC-001`](../../spec/lastenheft.md#dc-fa-psync-001--gleichheit-eines-wertes-an-mehreren-stellen-modul-pinsync-opt-in), Lastenheft 0.111.1): benannte Pins mit mindestens zwei Quellen (Datei und Ausdruck mit genau einer Fanggruppe), zeilenweise gelesen; die Gruppe muss je Quelle in genau einer Zeile einen nicht leeren Wert fangen, und alle Werte müssen gleich sein. Drei Grund-Codes: `pinsync-mismatch`, `pinsync-no-match`, `pinsync-ambiguous`. Eingabefehler (Pfad, Ausdruck, Symlink als Quelle, Quelle fehlt) sind Exit 2. Schlüssel `pinsync.*`, `--print-config` führt sie. Gleichheit, keine Aktualität; kein Schalter für ein führendes `v` (der Ausdruck trägt `v?`) |
| 1.94             | v0.92.0          | 2026-11-23 | **Neues Modul `linelength`: Zeichen je Zeile in Markdown-Dateien begrenzen** (§4.28/§6, [`DC-FA-LLEN-001`](../../spec/lastenheft.md#dc-fa-llen-001--zeilenlänge-in-markdown-dateien-modul-linelength-opt-in), Lastenheft 0.113.2): eine Zeile mit mehr Unicode-Codepunkten als `linelength.max-chars` ist ein Befund `line-chars-exceeded`; gezählt wird die rohe Zeile, ein `\r` am Zeilenende nicht. Drei einzeln abschaltbare Ausnahmen: Fenced-Code samt Zäunen, Zeilen, die mit `\|` beginnen, und Zeilen mit einem Wort, das allein länger als die Grenze ist. Kein Zeilen-Marker. Eingabefehler (Grenze fehlt oder ist keine ganze Zahl ≥ 1, Schalter ohne Wert, unbekannter Schlüssel) sind Exit 2, eine leere Menge nicht. Schlüssel `linelength.*`, `--print-config` führt sie; die Bezugsmenge nennt Dateien, Zeilen und die über ein Wort ausgenommenen Zeilen |
| 1.95             | v0.93.0          | 2026-11-24 | **`vcs` folgt einer Umbenennung (`vcs.follow-renames`); `linelength` nimmt eingerückte Tabellenzeilen aus** (Abschnitt „Immutabilität über eine Commit-Range prüfen“, §4.28/§6, [`DC-FA-VCS-001`](../../spec/lastenheft.md#dc-fa-vcs-001--git-diff-immutabilität-des-core-über-eine-commit-range-modul-vcs-opt-in), Lastenheft 0.114.3, und [`DC-FA-LLEN-001`](../../spec/lastenheft.md#dc-fa-llen-001--zeilenlänge-in-markdown-dateien-modul-linelength-opt-in), Lastenheft 0.115.1). Neuer Schlüssel `vcs.follow-renames` (Default aus): ein Link-Nachzug in einer `Accepted`-ADR auf den neuen Namen einer in der Range umbenannten Datei ist keine Drift; eine Umbenennung ist ein Pfad mit gleichem Inhalt (Blob-Kennung und Art) je Commit der Range, mehrdeutige Fälle bleiben Drift, die Umbenennung der immutablen Datei selbst ebenso; ohne den Schlüssel ändert sich nichts. **Geänderte Zusage, nicht rein additiv:** im gestagten Modus zählen nur Datei, ausführbare Datei und Symlink — ein Gitlink, der eine immutable Datei ersetzt, meldet jetzt `core-drift-vcs` statt Exit 2. `linelength.exempt-tables` nimmt zusätzlich eine `|`-Zeile aus, vor der höchstens drei Leerzeichen stehen — **ein Bestand mit solchen Zeilen wird grüner**; vier Leerzeichen, Tab und `> |` bleiben ein Befund |
| 1.96             | v0.94.0          | 2026-11-30 | **Neue Option `--version`** (§2, [`DC-FA-CLI-001`](../../spec/lastenheft.md#dc-fa-cli-001--aufruf-und-scan-wurzel)); `--print-config`/`--suggest-config` schlagen `spec/specification.md` vor; Wellen-Namen `wave-<NN>` (Modul `planning`); Hinweis zu Repositorys, denen man nicht traut (§4.2) |
