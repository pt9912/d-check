# d-check — Release-Register

> Kanonischer, **auflösender** Link-Ziel-Ort für Erwähnungen **eigener**
> d-check-Releases — etwa [die jeweils aktuelle Version](#aktuell). **Nur die aktuelle Version**
> trägt einen expliziten HTML-Anker `#vX.Y.Z` (wörtlich, mit Punkten — der
> Heading-/Tabellen-Slug verschluckt sie). Beim Release **wandert** der Anker zur
> neuen aktuellen Version; die bisherige Zeile verliert ihn — dadurch *bricht*
> jeder feste Markdown-Link-Pin auf eine veraltete Version (`anchor-missing`),
> und ein vergessener Bump fällt auf (das ist der Zweck dieses Registers).
>
> **Kein Duplikat** der Detail-Changes — die stehen im
> [CHANGELOG](CHANGELOG.md). Hier nur Versions-Koordinaten (Datum, Tag).
> **Fremde** Versionen (Kurs-Baseline, semgrep, Go-Toolchain) gehören
> nicht hierher, sondern verlinken auf ihre eigene Quelle.
>
> Quelle der Liste: Git-Tags + CHANGELOG-Einträge (1:1). Dieses Register
> ist **noch nicht** als `ids`-Linkpflicht scharfgeschaltet — reines,
> bereitgestelltes Link-Ziel (siehe `idee-version-link-pflicht`).

## Aktuell

Aktuelle Version: [`v0.94.0`](#v0.94.0) — 2026-11-30.

Aus anderen Dokumenten stabil referenzierbar als `version.md#aktuell`
(zeigt immer hierher, nie auf eine feste Nummer). Pro Release sind genau
diese Zeile **und** eine neue Tabellen-Zeile im Verlauf nachzuziehen **und der
`<a id>`-Anker auf die neue Version zu verschieben** (die bisherige Zeile verliert
ihn, sonst bleiben veraltete feste Pins auflösbar und die Anker-Kaskade meldet den
vergessenen Bump nicht) — der einzige Bump-Punkt, analog zum README-Versions-Pin.

## Verlauf

| Version                        | Datum      | Release                                                               |
| ------------------------------ | ---------- | --------------------------------------------------------------------- |
| `v0.94.0` <a id="v0.94.0"></a> | 2026-11-30 | [Tag v0.94.0](https://github.com/pt9912/d-check/releases/tag/v0.94.0) |
| `v0.93.0` | 2026-11-24 | [Tag v0.93.0](https://github.com/pt9912/d-check/releases/tag/v0.93.0) |
| `v0.92.0` | 2026-11-23 | [Tag v0.92.0](https://github.com/pt9912/d-check/releases/tag/v0.92.0) |
| `v0.91.0` | 2026-10-31 | [Tag v0.91.0](https://github.com/pt9912/d-check/releases/tag/v0.91.0) |
| `v0.90.0` | 2026-10-30 | [Tag v0.90.0](https://github.com/pt9912/d-check/releases/tag/v0.90.0) |
| `v0.89.0` | 2026-10-30 | [Tag v0.89.0](https://github.com/pt9912/d-check/releases/tag/v0.89.0) |
| `v0.88.0` | 2026-10-30 | [Tag v0.88.0](https://github.com/pt9912/d-check/releases/tag/v0.88.0) |
| `v0.87.1` | 2026-10-20 | [Tag v0.87.1](https://github.com/pt9912/d-check/releases/tag/v0.87.1) |
| `v0.87.0` | 2026-10-20 | [Tag v0.87.0](https://github.com/pt9912/d-check/releases/tag/v0.87.0) |
| `v0.86.1` | 2026-10-10 | [Tag v0.86.1](https://github.com/pt9912/d-check/releases/tag/v0.86.1) |
| `v0.86.0` | 2026-10-09 | [Tag v0.86.0](https://github.com/pt9912/d-check/releases/tag/v0.86.0) |
| `v0.85.0` | 2026-10-09 | [Tag v0.85.0](https://github.com/pt9912/d-check/releases/tag/v0.85.0) |
| `v0.84.0` | 2026-10-07 | [Tag v0.84.0](https://github.com/pt9912/d-check/releases/tag/v0.84.0) |
| `v0.84.0-rc.1` | 2026-10-07 | [Tag v0.84.0-rc.1](https://github.com/pt9912/d-check/releases/tag/v0.84.0-rc.1) |
| `v0.83.0` | 2026-10-07 | [Tag v0.83.0](https://github.com/pt9912/d-check/releases/tag/v0.83.0) |
| `v0.82.0` | 2026-10-06 | [Tag v0.82.0](https://github.com/pt9912/d-check/releases/tag/v0.82.0) |
| `v0.81.0` | 2026-10-06 | [Tag v0.81.0](https://github.com/pt9912/d-check/releases/tag/v0.81.0) |
| `v0.80.0` | 2026-10-05 | [Tag v0.80.0](https://github.com/pt9912/d-check/releases/tag/v0.80.0) |
| `v0.79.0` | 2026-09-27 | [Tag v0.79.0](https://github.com/pt9912/d-check/releases/tag/v0.79.0) |
| `v0.78.0` | 2026-09-27 | [Tag v0.78.0](https://github.com/pt9912/d-check/releases/tag/v0.78.0) |
| `v0.77.0` | 2026-09-18 | [Tag v0.77.0](https://github.com/pt9912/d-check/releases/tag/v0.77.0) |
| `v0.76.3` | 2026-09-17 | [Tag v0.76.3](https://github.com/pt9912/d-check/releases/tag/v0.76.3) |
| `v0.76.2` | 2026-09-17 | [Tag v0.76.2](https://github.com/pt9912/d-check/releases/tag/v0.76.2) |
| `v0.76.1` | 2026-09-17 | [Tag v0.76.1](https://github.com/pt9912/d-check/releases/tag/v0.76.1) |
| `v0.76.0` | 2026-09-17 | [Tag v0.76.0](https://github.com/pt9912/d-check/releases/tag/v0.76.0) |
| `v0.75.0` | 2026-09-08 | [Tag v0.75.0](https://github.com/pt9912/d-check/releases/tag/v0.75.0) |
| `v0.74.1` | 2026-09-04 | [Tag v0.74.1](https://github.com/pt9912/d-check/releases/tag/v0.74.1) |
| `v0.74.0` | 2026-09-04 | [Tag v0.74.0](https://github.com/pt9912/d-check/releases/tag/v0.74.0) |
| `v0.73.0` | 2026-09-03 | [Tag v0.73.0](https://github.com/pt9912/d-check/releases/tag/v0.73.0) |
| `v0.72.0` | 2026-09-02 | [Tag v0.72.0](https://github.com/pt9912/d-check/releases/tag/v0.72.0) |
| `v0.71.1` | 2026-08-31 | [Tag v0.71.1](https://github.com/pt9912/d-check/releases/tag/v0.71.1) |
| `v0.71.0` | 2026-08-31 | [Tag v0.71.0](https://github.com/pt9912/d-check/releases/tag/v0.71.0) |
| `v0.70.0` | 2026-08-30 | [Tag v0.70.0](https://github.com/pt9912/d-check/releases/tag/v0.70.0) |
| `v0.69.0` | 2026-08-30 | [Tag v0.69.0](https://github.com/pt9912/d-check/releases/tag/v0.69.0) |
| `v0.68.0` | 2026-08-30 | [Tag v0.68.0](https://github.com/pt9912/d-check/releases/tag/v0.68.0) |
| `v0.67.0` | 2026-08-29 | [Tag v0.67.0](https://github.com/pt9912/d-check/releases/tag/v0.67.0) |
| `v0.66.1` | 2026-08-29 | [Tag v0.66.1](https://github.com/pt9912/d-check/releases/tag/v0.66.1) |
| `v0.65.0` | 2026-08-28 | [Tag v0.65.0](https://github.com/pt9912/d-check/releases/tag/v0.65.0) |
| `v0.64.0` | 2026-08-27 | [Tag v0.64.0](https://github.com/pt9912/d-check/releases/tag/v0.64.0) |
| `v0.63.0` | 2026-08-23 | [Tag v0.63.0](https://github.com/pt9912/d-check/releases/tag/v0.63.0) |
| `v0.62.0`                      | 2026-08-21 | [Tag v0.62.0](https://github.com/pt9912/d-check/releases/tag/v0.62.0) |
| `v0.61.0` | 2026-08-21 | [Tag v0.61.0](https://github.com/pt9912/d-check/releases/tag/v0.61.0) |
| `v0.60.0` | 2026-08-16 | [Tag v0.60.0](https://github.com/pt9912/d-check/releases/tag/v0.60.0) |
| `v0.59.0` | 2026-08-16 | [Tag v0.59.0](https://github.com/pt9912/d-check/releases/tag/v0.59.0) |
| `v0.58.0` | 2026-08-16 | [Tag v0.58.0](https://github.com/pt9912/d-check/releases/tag/v0.58.0) |
| `v0.57.0` | 2026-08-15 | [Tag v0.57.0](https://github.com/pt9912/d-check/releases/tag/v0.57.0) |
| `v0.56.0` | 2026-08-10 | [Tag v0.56.0](https://github.com/pt9912/d-check/releases/tag/v0.56.0) |
| `v0.55.0` | 2026-08-10 | [Tag v0.55.0](https://github.com/pt9912/d-check/releases/tag/v0.55.0) |
| `v0.54.0` | 2026-08-10 | [Tag v0.54.0](https://github.com/pt9912/d-check/releases/tag/v0.54.0) |
| `v0.53.0` | 2026-08-10 | [Tag v0.53.0](https://github.com/pt9912/d-check/releases/tag/v0.53.0) |
| `v0.52.0` | 2026-08-09 | [Tag v0.52.0](https://github.com/pt9912/d-check/releases/tag/v0.52.0) |
| `v0.51.1`                      | 2026-07-19 | [Tag v0.51.1](https://github.com/pt9912/d-check/releases/tag/v0.51.1) |
| `v0.51.0`                      | 2026-07-19 | [Tag v0.51.0](https://github.com/pt9912/d-check/releases/tag/v0.51.0) |
| `v0.50.0`                      | 2026-07-18 | [Tag v0.50.0](https://github.com/pt9912/d-check/releases/tag/v0.50.0) |
| `v0.49.0`                      | 2026-07-18 | [Tag v0.49.0](https://github.com/pt9912/d-check/releases/tag/v0.49.0) |
| `v0.48.1`                      | 2026-07-18 | [Tag v0.48.1](https://github.com/pt9912/d-check/releases/tag/v0.48.1) |
| `v0.48.0`                      | 2026-07-18 | [Tag v0.48.0](https://github.com/pt9912/d-check/releases/tag/v0.48.0) |
| `v0.47.0`                      | 2026-07-18 | [Tag v0.47.0](https://github.com/pt9912/d-check/releases/tag/v0.47.0) |
| `v0.46.0`                      | 2026-07-17 | [Tag v0.46.0](https://github.com/pt9912/d-check/releases/tag/v0.46.0) |
| `v0.45.1`                      | 2026-07-17 | [Tag v0.45.1](https://github.com/pt9912/d-check/releases/tag/v0.45.1) |
| `v0.45.0`                      | 2026-07-17 | [Tag v0.45.0](https://github.com/pt9912/d-check/releases/tag/v0.45.0) |
| `v0.44.1`                      | 2026-07-17 | [Tag v0.44.1](https://github.com/pt9912/d-check/releases/tag/v0.44.1) |
| `v0.44.0`                      | 2026-07-17 | [Tag v0.44.0](https://github.com/pt9912/d-check/releases/tag/v0.44.0) |
| `v0.43.1`                      | 2026-07-15 | [Tag v0.43.1](https://github.com/pt9912/d-check/releases/tag/v0.43.1) |
| `v0.43.0`                      | 2026-07-14 | [Tag v0.43.0](https://github.com/pt9912/d-check/releases/tag/v0.43.0) |
| `v0.42.0`                      | 2026-07-11 | [Tag v0.42.0](https://github.com/pt9912/d-check/releases/tag/v0.42.0) |
| `v0.41.0`                      | 2026-07-11 | [Tag v0.41.0](https://github.com/pt9912/d-check/releases/tag/v0.41.0) |
| `v0.40.0`                      | 2026-07-11 | [Tag v0.40.0](https://github.com/pt9912/d-check/releases/tag/v0.40.0) |
| `v0.39.0`                      | 2026-07-06 | [Tag v0.39.0](https://github.com/pt9912/d-check/releases/tag/v0.39.0) |
| `v0.38.0`                      | 2026-07-05 | [Tag v0.38.0](https://github.com/pt9912/d-check/releases/tag/v0.38.0) |
| `v0.37.1`                      | 2026-07-04 | [Tag v0.37.1](https://github.com/pt9912/d-check/releases/tag/v0.37.1) |
| `v0.37.0`                      | 2026-07-03 | [Tag v0.37.0](https://github.com/pt9912/d-check/releases/tag/v0.37.0) |
| `v0.36.0`                      | 2026-07-01 | [Tag v0.36.0](https://github.com/pt9912/d-check/releases/tag/v0.36.0) |
| `v0.35.0`                      | 2026-07-01 | [Tag v0.35.0](https://github.com/pt9912/d-check/releases/tag/v0.35.0) |
| `v0.34.0`                      | 2026-06-29 | [Tag v0.34.0](https://github.com/pt9912/d-check/releases/tag/v0.34.0) |
| `v0.33.0`                      | 2026-06-29 | [Tag v0.33.0](https://github.com/pt9912/d-check/releases/tag/v0.33.0) |
| `v0.32.0`                      | 2026-06-28 | [Tag v0.32.0](https://github.com/pt9912/d-check/releases/tag/v0.32.0) |
| `v0.31.0`                      | 2026-06-28 | [Tag v0.31.0](https://github.com/pt9912/d-check/releases/tag/v0.31.0) |
| `v0.30.0`                      | 2026-06-28 | [Tag v0.30.0](https://github.com/pt9912/d-check/releases/tag/v0.30.0) |
| `v0.29.0`                      | 2026-06-24 | [Tag v0.29.0](https://github.com/pt9912/d-check/releases/tag/v0.29.0) |
| `v0.28.0`                      | 2026-06-24 | [Tag v0.28.0](https://github.com/pt9912/d-check/releases/tag/v0.28.0) |
| `v0.27.0`                      | 2026-06-23 | [Tag v0.27.0](https://github.com/pt9912/d-check/releases/tag/v0.27.0) |
| `v0.26.0`                      | 2026-06-23 | [Tag v0.26.0](https://github.com/pt9912/d-check/releases/tag/v0.26.0) |
| `v0.25.0`                      | 2026-06-23 | [Tag v0.25.0](https://github.com/pt9912/d-check/releases/tag/v0.25.0) |
| `v0.24.0`                      | 2026-06-23 | [Tag v0.24.0](https://github.com/pt9912/d-check/releases/tag/v0.24.0) |
| `v0.23.0`                      | 2026-06-22 | [Tag v0.23.0](https://github.com/pt9912/d-check/releases/tag/v0.23.0) |
| `v0.22.0`                      | 2026-06-22 | [Tag v0.22.0](https://github.com/pt9912/d-check/releases/tag/v0.22.0) |
| `v0.19.0`                      | 2026-06-20 | [Tag v0.19.0](https://github.com/pt9912/d-check/releases/tag/v0.19.0) |
| `v0.18.0`                      | 2026-06-19 | [Tag v0.18.0](https://github.com/pt9912/d-check/releases/tag/v0.18.0) |
| `v0.17.0`                      | 2026-06-19 | [Tag v0.17.0](https://github.com/pt9912/d-check/releases/tag/v0.17.0) |
| `v0.12.0`                      | 2026-06-18 | [Tag v0.12.0](https://github.com/pt9912/d-check/releases/tag/v0.12.0) |
| `v0.11.0`                      | 2026-06-17 | [Tag v0.11.0](https://github.com/pt9912/d-check/releases/tag/v0.11.0) |
| `v0.10.0`                      | 2026-06-16 | [Tag v0.10.0](https://github.com/pt9912/d-check/releases/tag/v0.10.0) |
| `v0.9.0`                       | 2026-06-15 | [Tag v0.9.0](https://github.com/pt9912/d-check/releases/tag/v0.9.0)   |
| `v0.8.0`                       | 2026-06-13 | [Tag v0.8.0](https://github.com/pt9912/d-check/releases/tag/v0.8.0)   |
| `v0.7.0`                       | 2026-06-13 | [Tag v0.7.0](https://github.com/pt9912/d-check/releases/tag/v0.7.0)   |
| `v0.6.0`                       | 2026-06-13 | [Tag v0.6.0](https://github.com/pt9912/d-check/releases/tag/v0.6.0)   |
| `v0.5.0`                       | 2026-06-13 | [Tag v0.5.0](https://github.com/pt9912/d-check/releases/tag/v0.5.0)   |
| `v0.4.0`                       | 2026-06-13 | [Tag v0.4.0](https://github.com/pt9912/d-check/releases/tag/v0.4.0)   |
| `v0.3.0`                       | 2026-06-12 | [Tag v0.3.0](https://github.com/pt9912/d-check/releases/tag/v0.3.0)   |
| `v0.2.1`                       | 2026-06-12 | [Tag v0.2.1](https://github.com/pt9912/d-check/releases/tag/v0.2.1)   |
| `v0.2.0`                       | 2026-06-12 | [Tag v0.2.0](https://github.com/pt9912/d-check/releases/tag/v0.2.0)   |
| `v0.1.0`                       | 2026-06-11 | [Tag v0.1.0](https://github.com/pt9912/d-check/releases/tag/v0.1.0)   |
