# Wave 11 district identity captures (night)

Real in-game captures of all seven Istanbul districts after the per-district identity pass
(material values, light energies, fog and sky identity; no geometry added).

| District | Identity |
|---|---|
| `taksim_night.png` | Bright commercial neon: warm ambient, strong bloom, open fog |
| `nisantasi_night.png` | Elegant light stone and boutiques: cool restrained glow, high threshold |
| `dolapdere_night.png` | Dense industrial and murky: green-grey ambient, dim lamps, short fog |
| `yildirim_night.png` | Warm hillside residential: warm ambient, lifted roofs, awnings and tanks |
| `galata_night.png` | Warm old market: first material set for this track, terracotta and timber |
| `maslak_night.png` | Corporate glass: cool blue identity, crisp glow, empty offices |
| `bogaz_night.png` | Waterfront village: warm plaster and wood, lamps and shop interiors |

Captured with `tools/ui_capture.py tod_tracks --only=<district>:night` on the RTX 5060 Ti.
All seven captures exited 0. Judging them by eye is still pending a side-by-side review; the
per-district tests (`test_istanbul_*`, 51 tests) pass.
