# Lane "town": what changed on the streets (2026-12-14)

Frames: `town_before_after.jpg` (left 3d73a46b1 or the lead's first race frame, right this branch).

1. People: one photo card per person instead of faceless low-poly figures in Taksim, Yildirim and Nisantasi. The new
   atlas (`build_crowd_variants.py`) has sixteen people; sixteen neighbours in one batch are all different. A spectator
   group deals its people, no one stands twice. The seated mannequins of Yildirim are hidden, the tables stay free.
2. Bogaz bridge: its near end and cable now run into a wooded hill with houses (`bridge_hill.gd`, one mesh, one draw).
   Galata: the skyline tower stands 30 m lower, roofs hide its foot. Yildirim by day: mosque and bridge in the haze.
3. Lilac boxes beside the Ortakoy mosque: six second-row impostors with nothing in front of them across the bay. They
   are photo row houses now at every hour (`open_back_s` in `photo_fronts.gd`).
4. Shop signs: a name keeps 80 m to its twin (`sign_spacing.gd`, also Taksim, Nisantasi, Galata, Yildirim). Blade signs
   hang 0.66 m off the wall on an iron arm, clear of the next house's bay that cut them in half.
5. Tram rails: Galata 7 cm lower, dark worn steel there and in Taksim. Nisantasi and Yildirim: the dark roadside wall is
   drawn at kerb height like Galata; its collider keeps the full height.
6. Night: a soft light pool on the road ahead of the player's car, one quad, no light.

Cost of the 10 s frame on the desktop, draws before -> after (primitives): Bogaz day 164 -> 169 (235k -> 247k), sunset 189
(244k), night 180 -> 192, Bogaz day Low 129 -> 138 (166k -> 177k); Taksim day 243 -> 210-228; Yildirim day 272 -> 254; Galata
228 -> 229; Nisantasi 208 -> 195. Not measured on an iPhone.

Still weak
- The second atlas is recoloured copies of the same eleven photographed people: across two batches a face can come back.
- The Yildirim cafe tables have standing people only; nobody sits.
- The houses on the bridge hill are simple boxes with roofs; they hold at 350 m, not nearer.
- Dropped shop boards leave some Taksim fascias blank.
