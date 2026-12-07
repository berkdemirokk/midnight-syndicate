# Ear check (release plan Track E1), 2026-12-07

About 8 minutes. Headphones, normal volume. Double-click `ear_check.m3u` to play everything in order, or open
any single MP3. Built by `py -3.10 tools/audio_synth/ear_kit.py` from the files the game ships today.

Write **keep** or **fix: <what is wrong>** per number in the table in `BLOCKERS.md` (section "Audio ear check").

| # | File | What it is | Listen for |
|---|---|---|---|
| 1-4 | `01_engine_v8_sweep` ... `04_engine_hy_sweep` | 25 s drive per engine family (v8 hero car, i4 small cars, v6 turbo, hy fastest cars): 0-2 s idle, 2-3 s rev blip, 3.8-17 s full throttle with upshifts up to redline, 17-19.5 s lift-off, 19.5-22.5 s downshifts, then idle | Real engine or synthesizer? Clicks or steps between layers? Too buzzy or hissy at high rpm? |
| 5 | `05_shift_clunk` | gear change | too loud, too soft, fake? |
| 6-9 | `06_blowoff`, `07-09_backfire_*` | turbo blow-off on lift, exhaust pops | pops sound like pops, not clicks? |
| 10-13 | turbo whistle loop, turbo whoosh, nitro ignite, nitro loop | | loops: a click each time the loop restarts (it plays 3 times) |
| 14-17 | tyre squeal, tyre scrub, wet tyre hiss, road noise (loops x3) | | annoying? seam clicks? |
| 18-19 | wind loop, rain loop | city ambience (the game has no separate street ambience bed; say if you miss one) | seam clicks? |
| 20-22 | impact light, impact heavy, scrape loop | wall hit and wall scrape | does a hit feel heavy enough? |
| 23 | police siren (loop x3) | pursuit | |
| 24-30 | UI click, confirm, back, cash tick, countdown beep, countdown GO, finish sting | menus and race start/finish | too loud, cheap, or fine? |
| 31-36 | menu music, four race tracks, pursuit track (first 45 s each) | music | fits the game? any track to drop? |

Not covered here (needs the game running): the mix of all of these together, music ducking under the finish sting,
volume while racing next to rivals. Those are checked in-game after this list, on the owner's PC or phone.
The engine sweeps are the game's crossfade rendered offline; the in-game engine adds turbo, blow-off and pops on top.
