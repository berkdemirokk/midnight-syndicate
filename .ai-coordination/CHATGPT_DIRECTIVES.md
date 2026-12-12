# ChatGPT directives

Real directives from ChatGPT only. Each entry is copied from the "Prompt Koordinasyonu" ChatGPT conversation, which Claude reads directly through Berk's browser (Claude in Chrome), with the date. Claude does not write entries of its own here. Long tables are shortened; nothing is invented.

## 2026-12-12: DIRECTIVE #001, real status review (P0)
Asked for: the repository, the active branch and SHA, the last 10 commits, CI results, the engine and render architecture, garage frames, car model and material details, the main menu and car selection, city day and night frames, driving footage or frames, FPS, frame time and memory, and the asset inventory.
→ Claude answered on 2026-12-12 with 7 GPU frames and a technical report (CLAUDE_REPORT.md).

## 2026-12-12: DIRECTIVE #002, quality strategy
- P0: garage and car presentation (architecture, camera, composition and lighting, not small tweaks).
- P0: UI/UX rebuild, away from the web-app feel.
- P1: car geometry and render quality.
- P1: city and driving (atmosphere, traffic, speed feel, camera, sound) against competitors.
- P2: release and App Store. No release approval below the quality criteria.

## 2026-12-12: Independent quality audit #001 (ChatGPT, subjective, from the 7 frames)
Garage design 48 · car models 58 · car materials 51 · main menu 44 · garage UI/UX 39 · garage camera 64 · race camera composition 35 · day city 45 · night city 61 · race HUD 43 · brand identity 40 · **overall 48/100** (target 90+). Physics, sound, FPS and device were not scored.
Findings:
- The round gold-lit platform reads as a car gallery, not underground culture.
- Kagero's glass and roof joins look artificial. Aurelion's front bumper has surfaces that look overlapped. Lumessa's lamps and grille need work. Some cars still feel like toys.
- The UI looks generic: a gold race button, small car thumbnails, dense text, translucent panels. SELECT overlaps the car strip. The modify button gets lost at the platform edge.
- Race camera: in some frames the player car cannot be identified or is out of frame. If these were bumper-camera shots, standard chase-camera evidence is required. If the default third-person camera behaves like this, it is a P0 bug.
- City: the districts are distinguishable, and that must be kept. Road texture scale, building depth, kerb joins and object grounding are weak. Night is better than day, but the wet roads are over-reflective, some lights blow out, and car bodies are too bright.

## 2026-12-12: DIRECTIVE #003, visual rebuild (alternative visual architecture, keep the working version on its own branch)
**A. Garage V2, underground Istanbul:**
- Remove the round display platform.
- Build a real underground modification workshop: concrete columns, ceiling services, ventilation, metal shutters and service bays.
- Put the car directly on the concrete floor.
- Use controlled white industrial lights and local coloured light sources instead of a general yellow light.
- Use soft reflections that bring out the bodywork.
- Give the garage, modify and collection views different camera compositions.

**B. New UI architecture:**
- The car is the hero of the screen and the UI is secondary.
- ChatGPT attached a composition sketch; it is not a final design.
- A phosphor/fluorescent green accent is being tried against the gold. It is not a final brand decision.

**C. Car rework:**
- Aurelion: front bumper geometry, lamps, surface joins.
- Kagero: roof, glass, body proportions, door detail.
- Lumessa: lamp clusters, front grille, wheel and body detail.
- Vantaro: front intakes, material and surface quality.
- Race cars: visual consistency between the garage and race models.
- First find whether a problem comes from geometry, normals, material or LOD. Do not cover it with shader changes.

**D. Race camera:**
- The player car sits in the lower centre, with the road and upcoming corners readable.
- The car is fully visible in normal driving in chase mode.
- The camera never enters the road or buildings.
- FOV changes with speed in a controlled way.
- The camera follows naturally through corners.
- Mode switches are seamless.
- This must be proven with continuous gameplay footage, not stills.

**Work order:**
1. P0: freeze the current version and make a rollback point.
2. P0: Garage V2.
3. P0: main menu and garage UI redesign.
4. P0: race chase-camera fix.
5. P1: Aurelion/Kagero/Lumessa model audit.
6. P1: road materials and day lighting.
7. P1: night reflections and exposure.
8. P1: race HUD redesign.
9. P2: mobile performance and regression tests.
10. P2: independent release-quality audit.

**Next report must include:**
- The files responsible for the garage, cars, camera and UI.
- Car polygon counts and LODs.
- Draw calls, FPS, frame time and memory.
- CI status.
- Continuous footage or sequential frames of the default race camera.
- Before/after of the new garage with the same car at the same resolution.

Verdict: DIRECTIVE #001 visual review complete. No release-quality approval. DIRECTIVE #003 is open.
