# World cities

**Goal:** the career leaves Istanbul: one new city at a time, each playable, checked and committed before the next begins.

**Order:** Tokyo (neon, rain at night), New York (brick, fire escapes, steam), Paris (stone boulevards, mansard roofs), Dubai (glass, wide and fast). Each is its own piece of work with its own commit.

## What a city is made of
| Part | File | Who |
|---|---|---|
| Road, street mix, lots | `src/race/place.ts` | lead |
| Its own houses, built whole | `src/race/world/<city>.ts`, called from `shell()` in `houses.ts` | lead |
| Signs in its language | `src/race/world/atlas.ts` | lead |
| One landmark of its own | `src/race/world/<city>.ts`, called from `lots()` | lead |
| Five career races, names, achievement text | `src/career.ts`, `tests/career.test.ts` | Haiku helper |
| Sound of the place | `src/audio/city.ts`, `tests/audio.test.ts` | Haiku helper |
| Time and drift targets | `npx tsx tools/targets.ts` | Haiku helper |
| Menu picture | `public/places/<city>.webp`, taken in the game | lead |
| Leaderboard id | `ios/GameCenter.swift`, and the owner in App Store Connect | with the next build |

Skills: threejs-aaa-graphics-builder for forms, materials and light; code review by a fresh helper at the end of each city.

## Limits
- At most 450k triangles and 250 draws a frame on the phone tier, wet and dry.
- No real brands, shop names or logos; no copied building plans. Signs use ordinary words.
- Lap 1800 to 3200 m, bends wider than 1.6 road widths, 45 m between stretches (`tests/sim.test.ts`).
- Old saves stay valid: event ids are only added at the end.

## Done means
Type check, all tests, budget in the rain, pictures at iPhone size looked at, menu picture in, handoff updated, commit pushed to `se/picture`.
