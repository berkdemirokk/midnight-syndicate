# STREET EMPIRE: session instructions

Arcade street racing game for iPhone, landscape, Three.js + TypeScript. Everything is in `web/`; the iOS shell is `web/ios`.
The old Godot game was removed on 2026-12-28; it can still be read in the history at commit 79c944e7a.

## Start of a session
Read `web/docs/HANDOFF.md`, then the newest file in `web/docs/plans/`. Do not redo finished work.

## Commands (in web/)
```
npm install
npm run dev      # the game in a browser
npm run build    # type check and build
npm test         # all tests
npm run bake     # rebuild public/cars/*.bin after changing a car
npx tsx tools/targets.ts                    # after any change to driving or a road
node tools/budget.mjs phone <place>         # triangles and draws a frame
```

## Rules that do not bend
- Clean-room: learn from public sources, never copy another game's code, art, audio, names or brands. No real car makes or logos.
- Third-party assets only CC0 or CC BY 4.0 with the credit kept; record them in `web/CREDITS.md`.
- No paid services. Secrets and signing files never enter the repository.
- Pictures are looked at before anything is called done. Desktop numbers are never reported as iPhone numbers.
- Phone budget: 450k triangles and 250 draws a frame. One GPU browser run at a time, through `tools/browser.mjs`.
- Every word a player sees goes through `src/lang` in all six languages. Old saves stay valid, event ids never move.
- Ask the owner before anything that spends money, accepts an agreement, publishes, uploads to TestFlight, sends a message or deletes.
