# Decision log

| Date | Decision | By |
|---|---|---|
| 2026-11-26 | Licensed CC0 / CC BY 4.0 models preferred over crude procedural ones; credits shown in game | Berk |
| 2026-11-28 | Name STREET EMPIRE | Berk |
| 2026-12-07 | 1.0 free with no IAP; cosmetic IAP in 1.1, no ads | Berk |
| 2026-12-07 | Realism over stylised; car model names are never Turkish words or real models | Berk |
| 2026-12-07 | No App Store release below an independent quality score of 90 | Berk |
| 2026-12-08 | No "Arden" visible to players; internal ids unchanged | Berk |
| 2026-12-12 | rc/v1.0 frozen at 89d60096 (CI, Windows, iOS build and career-bot green). Visual work moves to visual/aaa-overhaul | Berk |
| 2026-12-12 | Garage art direction: a hidden Istanbul underground workshop (concrete, steel, lift, tools, ÇAY OCAĞI, OTO SERVİS). Luxury loft and arched windows rejected | Berk |
| 2026-12-12 | Garage framing: the car fills 80-85 % of the free rect (max axis), solved from the real mesh silhouette, safe-area aware, regression-tested over 30 cars × 7 screens × 4 sizes | Berk / Claude |
| 2026-12-12 | Garage UI split into separate screens: root, modify hub, upgrades, paint, rims, collection, purchase. The right upgrade panel is removed from the root | Berk |
| 2026-12-12 | Accent changes from red to warm gold. Owner concept image docs/art/OWNER_TARGET_GARAGE_2026-12-12.png is a style reference, never shown as a game render | Berk |
| 2026-12-12 | Quality gates 1→5 are sequential. A failed gate blocks the next | Berk |
| 2026-12-12 | Board guard: wall boards that clash with HUD text fade out per view (measured) instead of being moved | Claude, open for review |
| 2026-12-12 | ChatGPT is creative/technical director and auditor. Claude does not invent its directives | Berk |
