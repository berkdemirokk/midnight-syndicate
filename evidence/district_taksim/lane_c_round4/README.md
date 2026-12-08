# Lane C round 4: Taksim gap 2 (a living street, not a race event)

Machine: Windows 11, RTX 5060 Ti 8 GB (desktop numbers, not iPhone numbers). Capture harness, `--audio-driver Dummy`.
day/premium-push 559594c2 is merged in. Every frame has `"lighting_valid": true` and errors=0; the sidecars are in `frames/`.

## Changes
- `taksim_street.gd`: the ropes are split. Each first-row block's door and each cafe terrace gets one open bay (a post, no chain): 208 gaps among 2038 bollards. The extra post-only MultiMesh costs about 1 draw per visible chunk.
- `taksim_crowd.gd`:
  - 30% of the standing cards now face the shop windows.
  - Cluster share went from 0.03 to 0.05, so more groups face each other.
  - Nobody stands inside a terrace.
- `taksim_dressing.gd` and `taksim_shop.gdshader`, bay glass:
  - Every first-row ground-floor bay (1218) gets a flush pane of the interior-mapped shop shader.
  - The shader is now instanceable: size and kind come from INSTANCE_CUSTOM.
  - The panes are drawn as one MultiMesh per 40 m, with a range of 70/60/40 m.
  - The kit's shop cards sat 0.72 m back, so their stone reveals read as dark bays down the street.
  - The bays are 40% cafe and 60% bookshop. Energy is 1.0 at night and 0.3 by day.
- `taksim_shops.gd`: 2 cafe terraces with 8 tables and 16 chairs, at s 668 (by the hero cafe) and s 300, both on the left side. They sit 1.2-3.4 m past the road edge.

## Budget (taksim at=1)
| Run | Primitives | Draw calls |
|---|---|---|
| High night | 381,772 | 394 |
| High night b2 | 376,934 | 392 |
| High night b3 | 377,809 | 392 |
| Low phone night | 188,764 | 204 |
| High day | 367,497 | 326 |

High worst case is 381,772 / 394, under the 420k / 500 limit. Low is 188,764 / 204, under the 230k / 250 limit.

## Tests
- Run with `--only=test_taksim_crowd,test_istanbul_taksim,test_district_taksim,test_taksim_square,test_detail_profile`: 25 tests, 0 failed. The new test, test_cafe_terraces_clear, finds 0 people among the tables.
- `asset_factory.py validate`: 1714 records, 0 failing.

## Sheet
`sheet_round4.jpg`:
- Top row: before (round 3).
- Middle row: after. Note that the facade spot moved from s 300 to s 284 so that it shows the terrace.
- Bottom row: the cafe terrace by the hero cafe, the day hero, the Low spot and the bow.

## Open
- "ARDEN COUTURE" is still visible on the shared kit's boutique atlas. It is not a Lane C file.
- The green start text and the exhaust flame in the hero frame come from day/premium-push.
- The cafe rooms still read a little flat next to the bookshops.
