## 13 December 2026 · Production update through 8aa02f5d

Branch production/asta3-2026-12-13 from 96e98e38. This entry supersedes earlier status below. No main or RC changes. No TestFlight upload.

No physical iPhone available for sustained performance, touch, audio and memory validation. Vulkan shutdown still reports seven texture RIDs. One reflection probe reproduces it, shadow-only and glow-only controls do not. Six sequential probes return to the same allocation after each release. This does not establish a per-race leak or prove a driver cause. Keep reflections and the 6 GiB watchdog enabled.

---

## 13 December 2026 · ASTA 3 follow-up

Seven texture RIDs still reported on garage and race shutdown, absent in flat, box, sky, single-car and empty controls. Origin unresolved. Verbose Vulkan logs note missing Steam layer manifests. Physical iPhone not tested. Garage board overlaps remain diagnostic issues. Static road reflections and orange lighting, Kagero sill, Lumessa body and bright Aurelion splitter need review. No release approval.

<!-- prior checkpoint -->
## ASTA 3 · 2026-12-13 · production/asta3-2026-12-13

Base 96e98e38 (game matches b0a3134a). Integration 85442ec75772d0cbb75a7a62ad19d4f05ad083d2.

No iPhone test. No TestFlight upload. Desktop shutdown reported 7 texture RIDs, plus 4 ObjectDB instances and 2 resources after the mixed series. City freed textures 494.4 → 506.2 MiB on revisit. Initial lens compensation failed 236 collection views. The revised solver passed the targeted sweep. Board diagnostics still list HUD overlaps. No release sign-off.

<!-- earlier -->
# Blockers

| # | Blocker | Since | Who can unblock |
|---|---|---|---|
| B1 | No real iPhone test. Every iPhone performance, thermal and touch check is **NOT RUN**. Desktop numbers are proxies only. | 2026-11 | Berk (device + Xcode run) |
| B2 | TestFlight upload not done. Needs owner approval; the build-ios workflow exists with upload=false. | 2026-12-07 | Berk |
| B3 | No direct ChatGPT link. Directives arrive only by hand. | 2026-12-12 | Berk |
| B4 | Competitor evidence is thin. Store screenshots did not load and wikis were blocked. The bar in docs/research/COMPETITOR_BAR_2026-12-12.md rests on principles. A 60 s phone recording of each competitor would firm it up. | 2026-12-12 | Berk (record on own phone) |
| B5 | The PC power-resets under parallel GPU load. All GPU runs are serialised through one locked runner. This limits throughput. | 2026-12-09 | hardware |
| B6 | Repo is public, because private Actions billing blocks CI. Temporary. | 2026-11 | Berk |


## 2026-12-12
- CI-only failure: test_garage_view_clear (18 preset poses) on 2501869e; passes locally. Fix in progress (aaa/camera).
- Real iPhone test NOT RUN (needs owner device). TestFlight upload of the final RC needs owner approval.
- Open risk: ten different tracks in one desktop process reach a 6.0 GB working set.
