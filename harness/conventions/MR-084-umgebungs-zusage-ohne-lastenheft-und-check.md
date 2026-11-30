# MR-084 — Die Umgebungs-Zusage steht nicht im Lastenheft, ein Tool-/Versions-Check wird nicht geführt

- **Datum:** 2026-11-30
- **Geltungsbereich:** der Docker-/make-Weg dieses Repos ([`AGENTS.md`](../../AGENTS.md) §3.1), Host und CI-Runner
- **Ersetzt-Baseline-Regel:**
  [`modul-14-docker-harness.md` §Die Umgebungs-Zusage](../../.harness/baseline/v7.0.0/regelwerk/modul-14-docker-harness.md#die-umgebungs-zusage--anforderung-vor-träger)
  — dort steht die Zusage als Qualitäts-Anforderung im Lastenheft, mit dem Sensor als Messmethode.
- **Adaption:** Die Zusage trägt hier Docker mit digest-gepinnten Images
  ([`ADR-0011`](../../docs/plan/adr/0011-digest-pins-build-gate-images.md)); `pinsync` vergleicht nur die in
  `.d-check.yml` genannten Pins. Es gibt keine Anforderung im Lastenheft und keinen Tool-/Versions-Check.
- **Begründung:** Entscheid des Auftraggebers vom 2026-11-30: Aufwand vor Nutzen. Er ersetzt seinen Entscheid vom
  2026-11-27 zur größeren Fassung. Das Lastenheft beschreibt das Produkt, nicht dieses Harness.
- **Auflösungs-Trigger:** ein Lauf scheitert oder täuscht, weil ein Werkzeug am Host, auf dem Runner oder im Image
  nicht die erwartete Version hatte, oder der Auftraggeber beauftragt den Check.

**Grenzen.** Werkzeuge am Host (auch Docker selbst) und der CI-Runner (`ubuntu-latest`) sind ungepinnt und
ungeprüft. Ob in einem gepinnten Image die erwartete Version steckt, prüft nichts.
