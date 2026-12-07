# AI texture spec (owner decision 2026-12-07: limited use)

AI textures have a narrow job. Real 3D geometry and CC0 photo-scanned PBR materials carry the realism; an AI texture is
used only where no honest CC0 / CC BY source exists, and only after it beats the real-material version in a Godot
before/after capture. AI pictures are never a backdrop over the scene, and the owner's concept frames are never textures.

## Where AI textures may go

| Slot | Example | Why AI |
|---|---|---|
| Shopfront dressing atlas | sign boards, awning prints, window posters, menu boards (our own invented names, Turkish) | no CC0 source for Turkish shop signage |
| Impostor variety | far-hill apartment rows (Yildirim, Galata hill, Bosphorus shore) baked onto impostor cards | gives far-layer variety; the near layer stays real 3D |
| Facade detail sheet | ornament panels, tile friezes, stone carvings, used as a decal on 3D geometry | ornament is expensive to model; geometry keeps the depth |

Not allowed: whole facades with baked light, skies, road surfaces, car textures, anything seen up close as the main surface.

## How the owner generates them (ChatGPT, free; no paid API)

Every prompt starts with this block, unchanged:

> Orthographic front elevation, perfectly flat, camera exactly perpendicular, no perspective, no vanishing point.
> Flat even lighting, overcast, no shadows, no sun, no specular highlights, no reflections, no people, no cars, no sky.
> Seamless edges where stated. Photorealistic material detail. 2048 x 1024. No real brand names or logos.

Then one line for the content, for example:
- Ortakoy: "a 4 x 2 grid of Turkish seaside cafe and fish restaurant sign boards and awning fronts, invented names, warm
  wood and red canvas, each cell separate on a neutral grey background".
- Ortakoy impostor: "a row of five Bosphorus-shore Ottoman timber and stone houses, front elevation, seamless left and
  right edges, windows dark".
- Night mask: the same prompt plus "pure black image, only the window panes and sign letters filled pure white".

Save as PNG in `assets_src/ai_generated/owner_v2/<district>/` with the same name for the day image and `_night_mask`.

## What the pipeline does with them

1. Check: flat lighting (luminance gradient test), no perspective (line straightness), size, tileable edges if stated.
2. Derive normal and roughness from luminance only as a light detail layer; depth comes from geometry.
3. Pack into the district material library atlas, ASTC/ETC2 compressed for iPhone.
4. Record in ASSET_MANIFEST.json as `generated:ai` with the prompt.
5. Godot capture before (real material) and after (AI texture); kept only if it looks better.
