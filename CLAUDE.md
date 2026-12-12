# STREET EMPIRE — session instructions

Renamed from Midnight Syndicate on 2026-11-29. Do not change the iOS bundle id `com.berkdemirok.midnightsyndicate` (game/export_presets.cfg:75) or the save-dir pin `Godot/app_userdata/Midnight Syndicate` (game/project.godot:11).

Original cinematic 3D arcade street racing game. Godot 4.7.2 stable, GDScript, Mobile renderer,
iOS first, offline. Goal: a commercially shippable game, not a demo.

## Start of every session
1. Read PROGRESS.md (where we are), BLOCKERS.md (what is stuck), ROADMAP.md (what is next).
2. Read ARCHITECTURE.md before touching code, the art briefs in docs/art/ before touching assets.
3. Do not redo finished work. Research lives in docs/research/ and REA_ANALYSIS.md: reuse it.
4. Run the tests before and after changes (command below).

## Environment (Windows 11, RTX 5060 Ti 8 GB)
- Godot: `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe` (outside the repo)
- Blender 5.3: `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`
- Python: `py -3.10` (no pip installs without the owner's approval)
- Godot project root is `game/`. Assets are authored in `assets_src/` and shipped to `game/assets/`.

## Commands
```
# import (after adding class_name scripts or assets)
godot --headless --path game --import
# logic tests (exit code 0 = pass, results in evidence/test_results.json)
godot --headless --fixed-fps 60 --path game -s res://tests/run_tests.gd [-- --only=test_x]
# real screenshots (the only screenshots that count as evidence)
godot --path game --audio-driver Dummy --resolution 1920x1080 --position 20000,0 res://devtools/capture_boot.tscn -- --capture=<scenario> [--timeout=420]
# (opens off-screen, never takes focus, silent; add --show-window / --with-audio after -- to watch / hear it)
# asset manifest
py -3.10 tools/asset_factory.py validate
# cloud (no GPU) look frames: CPU renderer, GALLIVM_PERF=nopt is required or directional lights lose their diffuse term
# (the harness then prints [CAPTURE] !!! UNLIT FRAMES and writes "lighting_valid": false in the sidecar)
GALLIVM_PERF=nopt VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1280x720x24" godot --path game --audio-driver Dummy --resolution 960x540 res://devtools/capture_boot.tscn -- --capture=<scenario>
# golden frame comparison: side-by-sides + tripwire metrics (exit 1 = range broken, candidate missing or unlit)
godot --headless --path game -s res://devtools/golden_compare.gd -- --manifest=evidence/golden/manifest.json --candidate=<dir> [--out=<dir>]
```

## Model routing
- Lead (Fable): architecture, contracts, art direction, critical graphics judgement, final review.
- Subagents default to Haiku. Every delegated task names the files it owns and its acceptance
  criteria, and is followed by an independent review before the lead accepts it.
- Limited parallelism, disjoint file ownership. `game/project.godot`, `game/tests/run_tests.gd`
  and the contract files are lead-owned.

## Rules that do not bend
- Clean-room: public sources only. Never decompile, extract or copy another game's code, art,
  audio, names or brands. Everything in the game is original (makers "Noctra", "Kestrel", "Bosfor", "Blackridge"; setting: Istanbul districts).
  Owner 2026-12-08: the old "Arden" city and brand name is removed from everything a player sees.
- Graphics first. No primitive-box cars or cities as final assets, no flat-colour-only final
  materials, no screenshot that did not come from the capture harness, no "done" without a real
  render that was looked at.
- Look reviews follow docs/quality/GOLDEN_FRAMES.md: review on the preset and detail profile the player gets, compare
  with the golden frame (evidence/golden/manifest.json), never only with the previous frame, and let the picture
  decide. Quote the sidecar's "render" block with every frame; a frame with "lighting_valid": false is not evidence.
- Evidence over claims: performance numbers are measured and name the machine; desktop numbers are
  never reported as iPhone numbers; "App Store ready" is not said before a real Xcode build and a
  real iPhone test.
- Zero extra cost: no paid APIs, assets, hosting or build services. Third-party assets are CC0, or
  CC BY 4.0 with the credit line kept (owner decision 2026-11-26: licensed ready-made models are
  preferred over crude procedural ones). Fonts may also be SIL OFL-1.1, credited (owner decision
  2026-12-12: Anton, Manrope, Chakra Petch, Inter stay). No real car makes, no logos, no NC/ND/SA or unclear licences.
  Every download is recorded in ASSET_MANIFEST.json and THIRD_PARTY_LICENSES.md, and CC BY credits
  are shown in the game (game/ui/credits_third_party.txt).
- Ask the owner before anything that spends money, accepts an agreement, publishes, sends a
  message, deletes, or downloads large files.
- Secrets and signing files never enter the repository.

## Project memory files
ROADMAP.md, PROGRESS.md, ARCHITECTURE.md, GAME_DESIGN_DOCUMENT.md, REA_ANALYSIS.md,
COMPETITOR_ANALYSIS.md, ASSET_MANIFEST.json, GRAPHICS_BENCHMARK.md, TEST_RESULTS.md, BLOCKERS.md,
THIRD_PARTY_LICENSES.md, RELEASE_CHECKLIST.md, AGENTS.md, docs/quality/GOLDEN_FRAMES.md,
evidence/golden/manifest.json. Update PROGRESS.md at the end of every
session with what really changed, the test evidence and the commit SHAs.
