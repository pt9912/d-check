**Vorgang:** slice-299
**Fund:** Der Architect hat den Widerspruch bei der Annahme von [ADR-0118](../../../../../adr/0118-image-hash-lokaler-beleg-ohne-ci-gate.md) gemeldet und nicht aufgelöst: Der Index führt [ADR-0002](../../../../../adr/0002-distribution-ghcr-image.md) als teil-superseded, ihre Datei sagt nur `Accepted`, schon seit [ADR-0014](../../../../../adr/0014-latest-tag-fuer-stabile-releases.md).

**Gemessene Form** (2026-11-29, Stand `370473d8`): Index-Zeile, deren Status-Zelle `superseded` nennt, und die Zeile `**Status:**` der verlinkten Datei nennt keine Ablösung. Zehn Dateien: 0002, 0004, 0005, 0012, 0013, 0016, 0017, 0024, 0061, 0114 (Nummern der ADRs). Daneben ein Fall mit anderer Abweichung: Bei 0064 sagt der Index teil-superseded, die Datei `Superseded`.

**Nicht getan:** Weder ein Status noch der Kopf des Index ist geändert. Wer entscheidet, ist offen (Architect).
