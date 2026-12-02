# iOS readiness, 2026-12-02 (cloud sprint)

**Verdict: not App Store ready.** Nothing in this sprint ran on an iPhone, in a simulator or in Xcode. No signed build was
made: signing credentials are not available to the cloud session, and none were requested.

## What exists

| item | state | evidence |
|---|---|---|
| iOS build path | GitHub Actions cloud Mac builds, signs and uploads on an owner-pushed `ios-release-N` tag (`.github/workflows/build-ios.yml`) | BLOCKERS B1; build 1 (`ios-release-1`, 0428c35) reached TestFlight on 2026-11-27 |
| Bundle id | `com.berkdemirok.midnightsyndicate` (kept through the rename, CLAUDE.md) | `game/export_presets.cfg` |
| Privacy policy / support URLs | published on GitHub Pages (EN/TR) | B22 |
| StoreKit | five products in code (StoreKit 1 plugin, local receipts, no server) | B24, B26 |
| Barcelona pack | `in_development`, not purchasable; `test_city_registry` checks it | B27 |
| Mobile renderer, phone layouts | 19.5:9 safe-area garage and HUD layouts tested on desktop captures | fq/garage evidence `evidence/screens/garage_q85/` |

## What blocks the App Store (owner actions)

1. **Device session** (B2): FPS, heat, memory, load time and touch latency on a real iPhone, plus one 4 GB iPhone. No
   iOS performance number exists; desktop numbers must not be quoted as iPhone numbers.
2. **New TestFlight build** from the integrated candidate: the owner pushes `ios-release-2` on the final PR head after the
   GPU validation package passes. The TestFlight build is from 2026-11-27 and predates the city packs, garage and AO work.
3. **App Store Connect**: IAP products, tiers and review screenshot; App Privacy and age rating answered again (B24).
4. **Trademark clearance** of the maker and model names (B18): web checks only so far.
5. **Owner balance decisions**: B34 defence queue and B32 Barcelona cash scale (docs/design/BALANCE_PROPOSAL_2026-12-02.md),
   B20 boss balance, B33 two hard events (human play test).
6. **Human play test** of a full career on device. The bot's evidence (166 races, 85/85 events, 0 blocked) is not a human result.

## Risks to check on the first device run

- Memory: the six new road AO maps are lossless L8 with mipmaps. 2048² (Taksim, Dolapdere) is about 5.6 MB each in VRAM;
  the others are 2.8 MB. If memory is tight, switch their import to VRAM compression.
- Retry without warm-up (feel lane): watch for shader-compile hitches after RETRY on device, where compiles are slower.
- Low preset parked-car and far-shore cuts: estimates only, until the GPU validation run.
