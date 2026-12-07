# Day Low race frames, 8 Istanbul tracks (cloud lavapipe CPU render, 960x540, 2026-12-03)

`tod_tracks --preset=low --tods=day` on the real game code; frame times have no perf meaning, draw/primitive counts in
the json are renderer-independent. `taksim_day_low_before_road_fix.*` is before 754a957d (Low road lift removed), the
other files after it. Finding: on 7 of 8 tracks the dry day road reads pale grey on screen (about 130/255 sRGB next to
the car, close to the GPU frames of 2026-12-02 in evidence/screens/tod_tracks); Galata's cobbles read well.
