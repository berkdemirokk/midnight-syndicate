# Street Empire 1.0 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox markers for tracking.

**Goal** — Ship a reliable offline racer with accurate, recoverable one-time purchases.
**Architecture** — Godot scenes use Router and loading workers. GameState persists entitlements. StoreKit supplies product information through IAPService.
**Tech Stack** — Godot 4.7.2, GDScript, StoreKit, Windows Vulkan, GitHub macOS signing.

## Global constraints
Free game, five approved single purchases. Preserve saves and thresholds. No live purchase in tests. No App Review submission without the requested physical recording. Maintain manual release.

## Review focus
Cold loading before idle preload, partial localized prices, late restore events, interrupted disk writes and dashboard obstruction in a turn.

### Task 1. Menu to race
- [x] Reproduce test_flow_e2e alone. Check game/core/router.gd and game/tests/test_flow_e2e.gd for stale work and real loading time. Repeat three cold runs at fixed 60 Hz with original 1200-frame limit.
### Task 2. Purchases
- [x] Add failing tests for missing prices, lock timeout, duplicate grants and failed saves. Fix game/store/iap_service.gd and game/core/game_state.gd. Verify test_iap and persistence.
- [x] Verify game/ui/menus/store_menu.gd partial catalog and owned cars with mock products. Check both screen sizes and localized prices.
### Task 3. Driving and presentation
- [x] Verify the player sees dashboard, road, passing notices and distinct rivals. Capture cockpit_probe and ortakoy_benchmark. Inspect PNGs and obtain independent review.
### Task 4. Verification and release
- [ ] Run game/tests/run_tests.gd in isolated profiles, merge all four reports, check every failure, tools/restart_check.py and package boot. Compare with GitHub CI.
- [ ] Stage reviewed files only. Push separate branch, check CI, use fresh ios-release tag and verify TestFlight status. Update real product text and approved prices. Complete Apple notes, seven answers, screenshots and physical recording before resubmission. No automatic release.

### Task 5. Player experience after specialist review
- [x] First race. Allow a retry after exiting the opening hint. Keep explicit skip, finish, and replay behavior.
- [x] Results. At 50 reputation and 5,000 cash show an affordable unlock. Show a real shortfall if none can be bought.
- [x] Store. Check remaining paints and the specific missing Premium car with localized strings for four languages, preserving prices and grants. Turkish screenshots reviewed with mock prices. Inspect both screen sizes.
- [x] Maslak. Separate player resets from rival pileups. Change geometry only for a reproducible track fault.
- [ ] Require tests on the final revision and a physical iPhone session before claiming mobile performance or competitive parity.
