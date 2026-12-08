# Lane C round 3: Taksim gaps 1 (facades) and 3 (tram catenary)

Machine: Windows 11, RTX 5060 Ti 8 GB (desktop numbers, not iPhone numbers). Capture harness, `--audio-driver Dummy`.
All frames have `"lighting_valid": true` and errors=0 (sidecars in `frames/`).

## Changes
- Gap 1, facades (`taksim_dressing.gd`):
  - Each block gets one of 4 lit-window levels (emission × 0.45/0.8/1.15/1.6).
  - Warm uplight wash on floors 1-2 (stone `wash_strength` 1.6).
  - 997 instanced flower boxes, hung on the kit's balcony ironwork cards (35% of balconies). Each 40 m chunk uses 3 MultiMeshes, with a visibility range of 55/45/30 m.
  - Balcony flags went from 2 to 8.
- Gap 3, tram (`taksim_tram.gd`, `build_tram.py`):
  - Contact wire at 5.5 m with a 0.2 m stagger.
  - Span wires every 30 m to facade rosettes at 7 m, built as one mesh.
  - The collector bow rises to 5.28 m and meets the wire.
  - Route boards at both ends read "3 TAKSİM – TÜNEL": place names and our own number only, with no operator mark.

## Budget (taksim night/day at=1)
| Run | Primitives | Draw calls |
|---|---|---|
| High night | 384,959 | 395 |
| High night b2 | 386,284 | 395 |
| High night b3 | 389,906 | 403 |
| Low phone night | 203,538 | 205 |
| High day | 373,923 | 335 |

High worst case is 389,906 / 403, under the 420k / 500 limit. Low is 203,538 / 205, under the 230k / 250 limit.

## Tests
- Run with `--only=test_taksim_crowd,test_istanbul_taksim,test_district_taksim,test_taksim_square,test_detail_profile`: 24 tests, 0 failed.
- `asset_factory.py validate`: 1714 records, 0 failing.

## Sheet
`sheet_round3.jpg`:
- Top row: before (r4a).
- Middle row: after, High night: hero, head-on, bow under the wire.
- Bottom row: the facade at night, with boxes hung on the rails (final box height), and the facade by day (box height before the final lowering). Then Low phone night and High day.

Note: the boutique sign "ARDEN COUTURE" comes from the shared Beyoglu kit atlas, not from Lane C files. It is still visible, which conflicts with the "no Arden anywhere" rule.
