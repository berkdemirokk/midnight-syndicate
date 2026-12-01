# Store preview video

`street_empire_preview_1080p.mp4`: 26 s, 1920x1080, 30 fps, H.264 (yuv420p), no audio track, about 45 MB.
Two real races from the game, recorded on 2026-11-29 on the dev PC (Windows 11, RTX 5060 Ti; not an iPhone capture),
High preset, autopilot player in the Noctra Sable R against five mixed catalogue rivals:

| part | time | race |
|---|---|---|
| 1 | 0-13 s | Ortakoy coast (istanbul_bogaz), sunset, from 1 s after GO |
| 2 | 13-26 s | Karakoy - Galata (istanbul_galata), night, from 1 s after GO |

No UI mockups: the HUD is the game's own race HUD (Turkish, the language of the PC's settings file).

## How it was made

The frames come from the engine's movie writer, so the clip is frame-exact whatever the machine speed.

```
godot --path game --audio-driver Dummy --resolution 1920x1080 --position 20000,0 --fixed-fps 30 ^
  --write-movie <scratch>/clip_bogaz/f.png res://devtools/capture_boot.tscn -- ^
  --capture=preview_clip --track=bogaz --tod=sunset --seconds=13 --lead=1 --preset=high --timeout=3000
godot ... --write-movie <scratch>/clip_galata/f.png ... -- --capture=preview_clip --track=galata --tod=night --seconds=13 --lead=1 --preset=high --timeout=3000
```

Each run prints `PREVIEW_CLIP first=<n> last=<n>`: the movie frame numbers of the race part (both runs: 165 to 555;
the frames before are loading, the grid and the countdown). The harness reports `shots=0 ... exit=1` for this
scenario because it takes no still shot; that is expected. The PNG frames (about 1.4 GB a clip) stay in the scratch
folder and are not in the repository.

```
ffmpeg -framerate 30 -start_number 165 -i clip_bogaz/f%08d.png -framerate 30 -start_number 165 -i clip_galata/f%08d.png ^
  -filter_complex "[0:v]trim=end_frame=390,setpts=PTS-STARTPTS[a];[1:v]trim=end_frame=390,setpts=PTS-STARTPTS[b];[a][b]concat=n=2:v=1:a=0,format=yuv420p[v]" ^
  -map "[v]" -c:v libx264 -preset slow -crf 25 -r 30 -movflags +faststart -an street_empire_preview_1080p.mp4
```

ffmpeg 8.1 was already installed on the PC (winget, Gyan.FFmpeg); nothing was downloaded.

## Before upload (owner)

- App Store previews have their own size and length rules per device; this file is the 16:9 master, not a
  device-sized export. Check Apple's current list and re-run the ffmpeg step with a `scale`/`crop` filter if needed.
- There is no sound: nobody has listened to the game audio yet, so none was put in. The movie writer also wrote
  `f.wav` beside the frames; add it with `-i clip_x/f.wav` once the audio is approved.
- The owner approves the video like the screenshots (RELEASE_CHECKLIST step 43).
