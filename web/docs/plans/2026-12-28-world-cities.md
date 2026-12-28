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

## Changed the same day, on the owner's word

- Order of cities: Naples, then Como, then New York, Paris, Dubai.
- Languages: Italian, German, French, Spanish beside Turkish and English (`src/lang/`).
- Cars: a shared detail kit for all; three new cars of our own in the spirit of a sixties racing GT (`corsaro`), a fifties open racer and a modern open hybrid. No real make, badge or signature part.
- Interface, after the languages land. What makes it look childish now: every control is a glossy pill, gold gradients with inner shines, everything round and raised at the same weight, boxes inside boxes, stars and dots as decoration, three type styles on one screen. Direction: flat near-black surfaces, 4 px corners, hairlines instead of raised glass, one flat accent used once a screen, large condensed numerals, lists set as tables with aligned columns, more of the car and less panel. No change to what the buttons do.
