# Acceptance gates

A checked item needs an evidence path and exact commit. Mark unavailable checks NOT RUN; do not mark them passed. The following are proposed targets and checks, not measured results.

## P0 — playable benchmark and regression
- [ ] Current source SHA and clean baseline recorded; existing unpublished work preserved.
- [ ] A full race completed by a human, with actual controls, countdown, start, corners, drift, nitro, finish and results; separate bot run recorded.
- [ ] Steering corrections at 120/180/240 km/h, drift entry/exit, brake and wall glances checked on identical inputs; no unexpected auto-steer or spin.
- [ ] At least one hero, one light car, one muscle car and one hypercar checked for distinct handling and regressions after approved rollout.
- [ ] Touch controls readable, responsive and reachable; no overlap or stuck inputs after pause/resume.
- [ ] Engine-family A/B audio and in-game audio accepted by owner, not merely spectral metrics; check clipping, seams, shift timing, Doppler and reverb.
- [ ] No new gameplay crashes, script errors, unintended teleports, blocked events or save loss; full career-bot run with recovery counts after integration.

## P0 — mobile performance
- [ ] Clean current SHA measured on local GPU, Low/phone and High/phone: launch and chase within project primitive/draw budgets. Compare same conditions; verify all affected tracks.
- [ ] Day/night High and Low look accepted, no visible degradation from performance changes.
- [ ] Actual iPhone build: record device, OS, build, preset, target FPS, actual frame-time percentiles, memory, heat and battery observations. Proposed target: 60 FPS mode mean >=55 FPS; p95 frame time <=20 ms; p99 <=33.3 ms. A consistent 30 FPS mode is a fallback, not a claim of 60 FPS.
- [ ] Three 15-minute real-device sessions, loading/retry and background/foreground tested; no crash or progressive degradation beyond agreed limits. Desktop measurements are not device evidence.

## P1 — visual quality
- [ ] Old night visual character recovered using matched in-engine comparisons, not recolored photos.
- [ ] Day road natural, nonrepetitive, readable markings; night wet response believable.
- [ ] Vehicle body and contact shadows believable from all required garage/race angles, no distracting highlight breakup.
- [ ] Garage concept adapted using original project identity and assets; car fully visible, controls legible, no empty void or duplicate skyline features.
- [ ] Low/phone profile is attractive, not merely technically functional; facade relief and car paint readable at race distance.
- [ ] Interface tested at desktop and real phone aspect/safe area; touch targets aim for >=44 pt where applicable.

## Release checkpoint
- [ ] Full regression tests, asset/license validation, current Windows artifact and exact build SHA linked.
- [ ] iOS candidate signed and tested when authorized; real purchase/restore and privacy/store metadata verified before release.
- [ ] No unauthorized publishing, main changes, destructive cleanup or historical reference replacement.
- [ ] Owner approves the actual playing, listening and viewing experience. Do not claim a numerical quality score as a substitute.
