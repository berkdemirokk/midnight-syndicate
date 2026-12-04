# STREET EMPIRE — PREMIUM PLAYER EXPERIENCE

You are the game director for the existing STREET EMPIRE Godot project. Read every file in this reference pack, actually open all original visual references and the two review sheets, then implement improvements in the existing repository.

Repository: https://github.com/berkdemirokk/midnight-syndicate
Last inspected production branch: `prod/premium-slice`
Last inspected SHA: `e44ca75dc40ed4fea5644d1dc349c708a7fc29dd` (historical inspection, NOT necessarily current).
Fetch the current branch and read existing project rules, agent definitions and latest evidence before changing anything. Protect unpublished work; no resets, forced pushes, direct changes to main or unauthorized publication.

The owner has played the game and reported weak driving, graphics and audio. This is the primary requirement, not a numerical quality score. Keep Godot and the existing content, saves, career and purchases. Use existing specialist agents for physics, audio, art, gameplay and independent QA. Work on the local RTX 5060 Ti; one GPU capture process at a time and isolated test user data. Do not re-create infrastructure or add cities, cars or modes.

## Execute in this order
1. **Baseline.** Playable Boğaz / current hero car: record same-camera day/night High and phone-profile Low frames, handling telemetry, actual in-game audio and a full race. Identify the five highest-impact visible/audible/playability defects. Match historical reference conditions before drawing conclusions. Historical night photo and Low-day grid are not a controlled A/B pair.
2. **Driving.** Preserve the latest useful drift and steering work, including recovered Codex fixes. Make steering responsive, drift controllable, weight transfer legible, collisions believable and race starts fair. Tune one existing hero car first; verify a muscle, light car and hypercar afterward. Avoid over-assist, arbitrary boosts and excessive rubber-banding. Verify high-speed corrections and touch behavior.
3. **Audio.** Listen to the current engine-v3 comparisons and actual gameplay where audio playback is possible. Improve the highest-impact audible weaknesses, not just spectral metrics. Use distinct engine/load character, gear changes, turbo only for appropriate cars, tyre slip, road, wind, impacts and spatial rival audio. Prefer verified commercially usable original/CC0/CC BY recordings or synthesis. If listening is unavailable, record clean A/B samples for owner approval and mark perception unverified.
4. **Visuals.** Follow 10_RACE_ART_DIRECTION.jpg and 11_GARAGE_ART_DIRECTION.jpg. Recover the rich historical night identity; do not copy the old rendering indiscriminately. Preserve a credible day view. Improve real architectural depth and lighting, coherent car reflections and contact, original garage scene, restrained HUD, and camera framing. The concept is an art-direction target, not a render that already exists or a demand to copy a real car. Make actual Godot asset/code changes, not static overlays or fabricated images.
5. **Performance.** Reproduce earlier Boğaz launch budget regression on the exact clean current SHA. Use profiling, culling, batching, reflection masks, LOD and shader warmup as appropriate. Do not reduce visible quality without matched comparisons. Preserve good High and mobile Low visuals. Test all affected tracks after integration.
6. **Playable benchmark.** Produce a complete uninterrupted playable race, start to finish, with in-game audio, High and phone-profile Low recordings, same-condition screenshots and evidence metadata. The owner must play and listen before broad rollout. Autopilot is useful regression evidence but not human approval.
7. **Integration.** Verify targeted tests during development and run full regression at the candidate milestone. Review rescue/codex-street-player-experience only for still-unintegrated valuable changes, avoiding duplicate or outdated fixes. Commit and push verified improvements in focused steps. Keep the known-good baseline. Deliver a new Windows build and prepare an iOS candidate without publishing unless authorized.

## Required output
Actual changes to code/assets, exact commit SHA(s), evidence paths, before/after comparisons, regression results, list of remaining defects and a short owner play-test checklist. Do not claim target quality, iPhone performance, human enjoyment or audio realism without evidence. If a change fails the visual, audio or driving gate, revert only that change and try a better approach. Do not rewrite historical reference images or weaken test assertions.

Start implementation now. Prioritize the player experience. No more feature expansion, endless audits or subjective score chasing.
