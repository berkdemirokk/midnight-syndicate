# Garage room and light (sprint 2026-12-14, R2-GAR-01..03)

Sheet: `garage_before_after.jpg` (phone profile, High, left = build 3d73a46b1, right = this lane).

What changed on screen
- The wall behind the car has a soft light gradient and one slim light line, so a dark car no longer melts into a black wall.
- The floor mirrors the car, the window and the wall light on Medium and High. Low keeps the plain floor.
- Side and rear views get more rim light. Dark paint also gets more fill; white paint does not, because it went flat.
- Black trim (tail panel, skirts) stays dark but shows its shape. This is done on the garage's own copy of the material only.
- The window shows a blurred night city instead of flat blue with yellow squares.
- Gone: the car on the lift, the cut-off signs, the torn stickers, the locker, the wall lamps and the status LEDs.
- Yellow and black stripes are much less saturated. One small shop sign stays, clear of the HUD text.
- Upgrade gain is green. SELECT is an outline next to the solid RACE button. No view tab is underlined while the player orbits.
- Reputation is grouped like money (1.339 in Turkish, 1 339 elsewhere).

Cost (RTX 5060 Ti, phone profile, High; not iPhone numbers)
- Overview 279 -> 220 draws, 266k -> 217k primitives. Rear 3/4 157 -> 149 draws. Side 174 -> 162 draws.
- No new light, no new pass, no new shader. One new 86 KB texture.

Still weak
- The room is a set of simple shapes: walls and shelves are plain up close.
- The sign is small and grey on a phone, and the car roof covers part of the wall behind it.
- A pure black car keeps large black areas between its highlights.
- The side of the car is lit evenly, without the long light strip reflections of the best showrooms.
- Not checked on a real iPhone. Medium was not rendered; Low and High were.
