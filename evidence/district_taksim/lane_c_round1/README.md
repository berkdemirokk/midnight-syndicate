# Taksim lane C, round 1 (2026-12-08)

RTX 5060 Ti desktop, Windows, Mobile renderer. Every sidecar `render.lighting_valid: true`. Not iPhone numbers.

Capture: `--capture=tod_tracks --only=taksim:night --at=1 --spot=638:-2.4:1.2:0.3:40:3.0,640:3.5:1.6:-1.5:12:1.8,660:3.5:1.6:-9:6:2.2,668:-3:1.6:9:11:2.2,600:0.8:1.2:0:30:0.4`
(High desktop; Low with `--preset=low --phone-profile`). Spot 0 is the tram hero camera of 85731e50.

| run | primitives | draws |
|---|---|---|
| High night chase at=1, run 1 / 2 / 3 | 394,969 / 407,134 / 392,593 | 384 / 391 / 380 |
| Low phone night chase at=1 | 203,568 | 206 |
| High night tram hero (spot 0) | 196,012 | 250 |

Budgets: High <= 420k / 500, Low phone <= 230k / 250: met.

Sheet: `sheet_round1_night.jpg` (before 85731e50 vs after). The owner's concept 03 is not embedded (reference only).
