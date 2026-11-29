# `make freshness-go` u. a. — meldet, ob upstream ein neuerer Stand existiert als der gepinnte

## Vertrag

**Acht Versions-Achsen über _einen_** parametrierten Sensor
([`pin-freshness.sh`](../../tools/harness/pin-freshness.sh)): die
Toolchain-Version gegen eine **Sonderquelle** — golang/go publiziert keine
Release-Objekte, der `releases/latest`-Pfad liefe ins Leere —, dazu
`GOLANGCI_LINT_VERSION`, `SEMGREP_VERSION`, `A_CHECK_VERSION` und
`TRIVY_VERSION` gegen den `releases/latest`-Redirect. `freshness-frontend`,
`freshness-buildkit` und `freshness-binfmt` lesen die **git-Tags** der Reihe:
`moby/buildkit` und `tonistiigi/binfmt` führen mehrere Reihen in einem Repo,
die `releases/latest` nicht trennt. Die drei Action-Pins derselben Mechanik
beschreibt [`checkout-pin-freshness`](checkout-pin-freshness.md).

Quellen, Reihen, Pin-Herkunft, Präfix-Behandlung, Vergleich (Gleich/Ungleich),
fail-open und Exit legt
[`SPEC-098`](../../spec/specification.md#7-festlegungen-der-harness-werkzeuge)
fest; diese Datei führt sie nicht ein zweites Mal.

## Grenze — was das Grün nicht abdeckt

1. **Fail-open mit Zeitgrenzen** — jede fremde Störung endet als `SKIP` mit
   Exit 0. Ein Sensor, der bei fremder Störung rot wird, wird abgeschaltet.
2. **Eine Versions-Achse sagt nichts über den Digest** — derselbe Tag kann neu
   gebaut sein; das ist die Frage der Digest-Achsen
   ([`runtime-base-digest`](runtime-base-digest.md)), und dass sie eine andere
   ist, ist **gemessen**, nicht vermutet.
3. **Gemeldet wird, nicht gehoben** — die Hebung bleibt ein bewusster Akt, und
   bei einer Toolchain-Hebung zieht das `golangci`-Pendant mit. `VERALTET` heißt
   dabei „ungleich“, nicht „upstream ist neuer“: Auch ein Pin oberhalb des
   Upstream-Stands meldet so — vor der Hebung beide Werte der Meldung ansehen.
4. **`freshness-trivy` läuft nicht im Nachtlauf** — `upstream-drift.yml` führt
   die anderen sieben Achsen; der Scanner-Pin wird nur gemeldet, wenn jemand die
   Achse selbst ruft.
5. **Gelesen wird der git-Tag, nicht das Image** — ein Tag kann vor dem Image
   erscheinen; die Achse meldet dann, bevor es etwas zu ziehen gibt.
6. **Gezählt wird nur, was die Reihe zählt** — beim Frontend die Minor-Reihe
   `X.Y`, bei binfmt die QEMU-Version `X.Y.Z` ohne Build-Nummer. Ein neuer Patch
   oder Build bleibt hier unsichtbar; zieht er den gepinnten Image-Tag mit,
   meldet ihn die Digest-Achse. Jeder **andere** Anhang am gepinnten Tag gehört
   zum Pin-Wert: Mit Vorabversion oder Variante (`-rc1`, `-rootless`, `-labs`)
   gepinnt, meldet die Achse nie `ok`, sondern `VERALTET` — auch bei einer
   aktuellen Variante.
7. **Der Pin kommt aus einer Textextraktion** — bei BuildKit und binfmt aus der
   ersten Stelle in `release.yml` außerhalb einer Kommentarzeile, die Tag
   **und** Digest nennt; ohne eine solche Stelle oder bei einem Tag ohne
   Versionsform endet die Achse als `SKIP`.
8. **`git` läuft mit der Konfiguration des Hosts** (`url.*.insteadOf`,
   Anmelde-Helfer); `sort -V` und `timeout` sind auf einem BSD-Host nicht
   gemessen — scheitert eines davon, ist das ein `SKIP`, kein Befund.
9. **`distroless` hat keine Versions-Achse** — Grund und Grenze stehen bei
   [`runtime-base-digest`](runtime-base-digest.md).

**Netzlos prüfbar** ist der Vergleich über `--compare <name> <gepinnt>
<upstream>` — die Präfix-Behandlung der Quell-Zweige nicht, sie gehört zu
`--github`/`--godev`/`--git-tags`; ohne diesen
Einstieg wäre der Vergleich nur mit Netz zu prüfen und damit gar nicht.

## Bindung

kein Gate, bewusst **nicht** in `gates`; Netz, gerufen vom Nachtlauf
(außer `freshness-trivy`, Grenze 4).
[`SPEC-098`](../../spec/specification.md#7-festlegungen-der-harness-werkzeuge)
