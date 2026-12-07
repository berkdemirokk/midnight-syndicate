# Yildirim p10 final: hero terraces with seated guests in the race view + kerb bakery vitrines - 2026-12-08, RTX 5060 Ti, desktop numbers

tod_tracks, 10 s after GO (car near s 52), 1920x1061, lighting_valid true on every frame. Low frames use --phone-profile.

| frame | primitives | draws | cap |
|---|---|---|---|
| night high | 313,761 | 358 | 420k target (450k cap) |
| day high | 374,881 | 329 | 420k target |
| night low | 211,537 | 159 | 230k |
| day low | 207,237 | 162 | 230k |

First Low night run was 238,842 (over): Low cafe range 40 -> 25 m and two terrace spill lights on Low brought it to 211,537.
Day frames were captured before the bakery glow was toned down (self-lit share only; no triangle change).
Changes: hero terraces moved to s 84/98/110 (right, left, right), cafe set decimated 3k -> 1.1k (CC0, own file),
High cafe range 80 m, seated guests use LOD1 (260 tris) on 75 % of chairs, new FIRIN front at s 72, 3D bread vitrine at
kerb level in front of every bakery window, bakery window glow 1.0 -> 0.5.
