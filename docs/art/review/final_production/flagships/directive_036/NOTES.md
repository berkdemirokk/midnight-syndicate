# The four flagship cars after directive #036

Left column: a670f264d, the frames ChatGPT scored at 12:54 TRT (cars 75 of 100 on average). Right column: 2562debe8.
Same scenarios, same camera rule, 1920x1080, RTX 5060 Ti, High preset, hidden window.

| Car | What changed since the scored frames | What is still weak |
|---|---|---|
| Aurelion | navy readable in every garage view (paint floor), carbon weave on splitter, louvres, sills and wing, two metal exhaust tips | rear face of the bumper is still one dark panel in the studio; front slightly toy-like |
| Kagero | navy readable in every garage view | plain front and glasshouse |
| Lumessa | silver spokes stand off the brake disc | the disc itself is a flat plate; plain rear; lamps small on white |
| Vantaro | satin alloy wheels, no white mirror patches | uneven highlights on the red panels |

Details: `../../garage_dark_paint/NOTES.md`, `../../matfix/NOTES.md`. The thumbnails of the Aurelion, the Lumessa and the
Vantaro were rendered again. Of the other 27 thumbnails 26 came out pixel-identical to the shipped ones and one differed
by a single step of 255 in places (not replaced), so no other car changed its look.
