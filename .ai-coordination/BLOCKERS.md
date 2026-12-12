# Blockers

| # | Blocker | Since | Who can unblock |
|---|---|---|---|
| B1 | No real iPhone test. Every iPhone performance, thermal and touch check is **NOT RUN**. Desktop numbers are proxies only. | 2026-11 | Berk (device + Xcode run) |
| B2 | TestFlight upload not done. Needs owner approval; the build-ios workflow exists with upload=false. | 2026-12-07 | Berk |
| B3 | No direct ChatGPT link. Directives arrive only by hand. | 2026-12-12 | Berk |
| B4 | Competitor evidence is thin. Store screenshots did not load and wikis were blocked. The bar in docs/research/COMPETITOR_BAR_2026-12-12.md rests on principles. A 60 s phone recording of each competitor would firm it up. | 2026-12-12 | Berk (record on own phone) |
| B5 | The PC power-resets under parallel GPU load. All GPU runs are serialised through one locked runner. This limits throughput. | 2026-12-09 | hardware |
| B6 | Repo is public, because private Actions billing blocks CI. Temporary. | 2026-11 | Berk |
