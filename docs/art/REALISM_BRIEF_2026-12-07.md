# Realism brief, 2026-12-07

The owner said the city is not believable and sent three street photos as the target. The photos are kept outside git
(`docs/art/refs_local/`, excluded) because they are third-party pictures; this brief describes what to take from them.
Clean-room still holds: no real shop brands (the photo shows luxury labels; use our own invented names), no IETT logos.

## Gap list (our captures vs the photos)

| Photo | What makes it real | What our capture has |
|---|---|---|
| Taksim, Istiklal at night | wet cobblestone with long streaked reflections, embedded tram rails, overhead string-light motifs across the street, a red heritage tram, crowds on both sides, neoclassical facades with lit arched shop windows, a street clock, depth fading into glow | smooth asphalt, painted lane lines, no overhead lights, no people, boxy facades, uniform sharpness to the horizon |
| Nisantasi, blue hour | cream stone belle-epoque blocks with uplit facades, iron balconies, a rounded corner building, ornate curved twin-arm lamp posts, black bollards, young street trees, lit shop windows with mannequins, parked cars, people with shopping bags, blue-hour sky | clean facades, plain lamps, few props, no people |
| Dolapdere / back street, day | worn, peeling, multi-colour plaster, damp stains at the base, window bars, laundry lines and sheets across the street, tangled cables, satellite dishes, a sloped and patched road, a parked car, a shopkeeper on a chair, bins and buckets | clean plaster, no clutter, flat road |

## Work, ranked by visible gain per cost (iPhone Mobile renderer budgets hold)

1. Atmosphere: distance haze/fog tuned per time of day, light glow (bloom) on lamps and windows. Cheapest, biggest.
2. Road surfaces: Taksim cobblestone (CC0 PBR) with tram rails; asphalt patches, manholes, cracks, damp edges elsewhere.
3. Overhead elements: string-light motifs (emissive, instanced) in Taksim; laundry lines, sheets, cables, dishes in Dolapdere.
4. Weathering: a grime/damp/peel layer on kit plaster (vertex mask or detail texture), base damp stains, colour variety.
5. Street dressing: Nisantasi twin-arm ornate lamps, bollards, trees; parked cars (existing traffic models, static); bins.
6. People: sidewalk crowds as cheap instanced figures (CC0 low-poly or impostor cards), idle, off the racing line.
7. Landmarks: a red heritage tram (own model, original livery) parked on Taksim; a street clock.
8. Facade lighting: uplights on Nisantasi stone blocks at night and blue hour.

Every item is judged on a real capture-harness frame, before and after, on High and Low.
