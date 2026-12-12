# Performance report: final RC (2026-12-12)

**Machine:** the dev PC (Windows 11, RTX 5060 Ti 8 GB, preset high, profile desktop, Vulkan Mobile renderer, 1920x1080). **These are desktop numbers. They are not iPhone numbers.** The iPhone frame rate and memory are **NOT RUN**.

| Source | Result |
|---|---|
| `ortakoy_benchmark` (a9326ab2), valid rows | street day: 406 fps, p99 4.99 ms; gameplay day: 331 fps, p99 4.45 ms; mosque day: 597 fps, p99 2.64 ms |
| `ortakoy_benchmark`, invalid rows | day hero, day car34, night hero, night car34, night street captured the loading card (scenario settles 40 frames, has no wait argument). Not used. |
| Runner peak, benchmark | 3,210,460 KB working set |
| 330 s continuous Bogaz race (item 5) | Completed, 2641 frames recorded; no crash, no stall |
| Load time per track (race_mem_probe, 2501869e) | 7.5 to 11.9 s windowed on this PC (taksim slowest) |
| Per-track peak working set, day+night (item 6, after the texture fix) | 4.47 to 5.52 GB; every run under the 6 GB watchdog |

The iOS build has a perf-card option (`build-ios` input `perf_card`) for an on-device readout. Using it needs the owner's TestFlight install.
