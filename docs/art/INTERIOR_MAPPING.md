# Interior mapping for shop windows (S2)

A shop window shows a lit room behind the glass. The room is not a photo and not AI art. It is a small
atlas rendered in Blender from simple modelled rooms, sampled by a parallax ray, with the glass reflection
added on top.

## Files

| File | What |
|---|---|
| `game/shaders/interior_mapping.gdshader` | The shader: parallax ray into a box, one atlas read, glass Fresnel |
| `game/assets/world/interiors/<room>.png` | Eight 512 px room atlases (cafe, boutique, bakery, workshop, office_lobby, kiosk, barber, florist) |
| `assets_src/world/interiors/make_room_atlases.py` | Blender 5.3 headless script that renders the atlases |
| `game/world/street_fronts/photo_fronts.gd` | Hookup: a picture group with `"room": "<name>"` uses this shader for its glass |
| `game/tests/test_day_road_interior.gd` | Compile, read-budget and atlas-presence checks |

## Atlas layout

Each atlas is 512 x 512 with four 256 px tiles (PNG, y-down). Each tile holds a 240 px face inside an 8 px
gutter of repeated edge pixels, so mip levels do not bleed across faces:

| Quadrant | Face | Tile origin |
|---|---|---|
| top-left | ceiling | (0.0, 0.0) |
| top-right | side wall | (0.5, 0.0) |
| bottom-left | back wall | (0.0, 0.5) |
| bottom-right | floor | (0.5, 0.5) |

Each face is a 90 degree view from the room centre of a 4 x 3.2 x 6 m room, warm lamps, a few props.
The shader's `OFF_*` constants must match this table if an atlas is re-laid out. The `.import` files have
`mipmaps/generate=true`.

## Using it on a window

The window mesh needs the same vertex contract as `storefront_glass.gdshader`:

- `UV` = position on the window, 0..1 (x from the viewer's left, y from the floor)
- `UV2` = window size in metres (width, height)
- `COLOR` is not used by this shader (the storefront picture crop is).

Material:

```
var gl := ShaderMaterial.new()
gl.shader = preload("res://shaders/interior_mapping.gdshader")
gl.set_shader_parameter("room_atlas", load("res://assets/world/interiors/cafe.png"))
gl.set_shader_parameter("room_depth_m", 2.6)          # metres behind the glass
gl.set_shader_parameter("parallax", 1.0)              # High; 0.0 on Low (flat read, same cost in texture reads)
gl.set_shader_parameter("night", 1.0)                 # 0 day .. 1 night
gl.set_shader_parameter("lit", 1.0)                   # 0 = shutter down
```

Parameters that a lane may tune: `room_depth_m` (0.5 to 8), `night_light`, `day_light`, `lit`,
`mirror_strength` (street reflection on the glass), `glass_roughness`.

## Cost

- One `texture()` read per fragment in High and Low. No loop, no ray march on Low.
- Each atlas is 1 MB as RGBA8 before mips (about 1.3 MB with mips). Keep the number of rooms loaded at once small on iPhone.

## Known limits

- The room is a box the size of the window. A shop deeper than `room_depth_m` shows the back wall at that depth.
- The atlases are simple boxes and props. They read well at a grazing chase camera, not as close-up interiors.
- The mirror of the street on the glass is the storefront's own approximation.
- Parallax is the only depth cue; there is no per-room stereo or dynamic light.
- Not yet proven on iPhone. Desktop numbers are not iPhone numbers.
