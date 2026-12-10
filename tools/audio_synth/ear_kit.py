#!/usr/bin/env python3
"""Owner ear-check kit (release plan Track E1): numbered MP3s of every shipped sound plus a playlist.

Engine items are the game's band crossfade rendered offline (engine_sweep_demo.py) from the loops the game ships
(engine_real/ for i4, v6, v8; engine/ for hy, see AudioLib.REAL_OVERRIDES). Loops play three times in a row so a
seam click is audible. Music is cut to the first 45 s with a 3 s fade. No game run, no GPU.

Run: py -3.10 tools/audio_synth/ear_kit.py
Writes evidence/audio/ear_check/NN_<name>.mp3 and ear_check.m3u (double-click to play in order).
"""
import glob
import os
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
A = os.path.join(ROOT, "game", "assets", "audio")
OUT = os.path.join(ROOT, "evidence", "audio", "ear_check")

# (name, source relative to game/assets/audio or "sweep:<eng>", kind) kind: one | loop | music
ITEMS = [
    ("engine_v8_sweep", "sweep:v8", "one"),
    ("engine_i4_sweep", "sweep:i4", "one"),
    ("engine_v6_sweep", "sweep:v6", "one"),
    ("engine_hy_sweep", "sweep:hy", "one"),
    ("shift_clunk", "sfx/shift_clunk.wav", "one"),
    ("blowoff", "sfx/blowoff.wav", "one"),
    ("backfire_1", "sfx/backfire_1.wav", "one"),
    ("backfire_2", "sfx/backfire_2.wav", "one"),
    ("backfire_3", "sfx/backfire_3.wav", "one"),
    ("turbo_whistle_loop", "sfx/turbo_whistle_loop.wav", "loop"),
    ("turbo_whoosh", "sfx/turbo_whoosh.wav", "one"),
    ("nitro_ignite", "sfx/nitro_ignite.wav", "one"),
    ("nitro_loop", "sfx/nitro_loop.wav", "loop"),
    ("tyre_squeal_loop", "sfx/tyre_squeal_loop.wav", "loop"),
    ("tyre_scrub_loop", "sfx/tyre_scrub_loop.wav", "loop"),
    ("tyre_hiss_wet_loop", "sfx/tyre_hiss_wet_loop.wav", "loop"),
    ("road_noise_loop", "sfx/road_noise_loop.wav", "loop"),
    ("wind_loop", "sfx/wind_loop.ogg", "loop"),
    ("rain_loop", "sfx/rain_loop.wav", "loop"),
    ("impact_light", "sfx/impact_light.wav", "one"),
    ("impact_heavy", "sfx/impact_heavy.wav", "one"),
    ("scrape_loop", "sfx/scrape_loop.wav", "loop"),
    ("police_siren", "cc0/police_siren_wail.ogg", "loop"),
    ("ui_click", "ui/ui_click.wav", "one"),
    ("ui_confirm", "ui/ui_confirm.wav", "one"),
    ("ui_back", "ui/ui_back.wav", "one"),
    ("cash_tick", "ui/cash_tick.wav", "one"),
    ("countdown_beep", "ui/countdown_beep.wav", "one"),
    ("countdown_go", "ui/countdown_go.wav", "one"),
    ("race_finish_sting", "ui/race_finish_sting.wav", "one"),
    ("music_menu_loop", "music/music_menu_loop.wav", "music"),
    ("music_race_pure_raceway", "music/race_pure_raceway.ogg", "music"),
    ("music_race_pure_raceway_climax", "music/race_pure_raceway_climax.ogg", "music"),
    ("music_race_next_to_you", "music/race_next_to_you.ogg", "music"),
    ("music_race_cyberpunk_moonlight", "music/race_cyberpunk_moonlight_sonata.ogg", "music"),
    ("music_pursuit_battle_theme_a", "music/pursuit_battle_theme_a.ogg", "music"),
]


def ff(args):
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y"] + args, check=True)


def main():
    tmp = tempfile.mkdtemp()
    loops = os.path.join(tmp, "loops")
    os.makedirs(loops)
    for f in glob.glob(os.path.join(A, "engine", "hy_*.wav")) + glob.glob(os.path.join(A, "engine_real", "*.wav")):
        shutil.copy(f, loops)
    sweep_dir = os.path.join(tmp, "sweep")
    subprocess.run([sys.executable, os.path.join(os.path.dirname(__file__), "engine_sweep_demo.py"), sweep_dir,
                    "--loops", loops, "--tag", "shipped"], check=True, stdout=subprocess.DEVNULL)
    if os.path.isdir(OUT):
        for f in glob.glob(os.path.join(OUT, "*.mp3")):
            os.remove(f)
    os.makedirs(OUT, exist_ok=True)
    names = []
    for i, (name, src, kind) in enumerate(ITEMS, 1):
        path = os.path.join(sweep_dir, "shipped_%s_sweep.wav" % src[6:]) if src.startswith("sweep:") else os.path.join(A, src)
        assert os.path.isfile(path), path
        out = "%02d_%s.mp3" % (i, name)
        pre = ["-stream_loop", "2"] if kind == "loop" else []
        post = ["-t", "45", "-af", "afade=t=out:st=42:d=3"] if kind == "music" else []
        ff(pre + ["-i", path] + post + ["-ac", "2", "-b:a", "160k", os.path.join(OUT, out)])
        names.append(out)
    with open(os.path.join(OUT, "ear_check.m3u"), "w", encoding="utf-8") as f:
        f.write("#EXTM3U\n" + "\n".join(names) + "\n")
    shutil.rmtree(tmp)
    print("wrote %d files to %s" % (len(names), OUT))


if __name__ == "__main__":
    main()
