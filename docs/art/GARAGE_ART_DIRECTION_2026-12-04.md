# Garage art direction: premium automotive showroom (owner, 2026-12-04)

Source: the owner's review sheet "GARAGE / PREMIUM AUTOMOTIVE SHOWROOM" (11_GARAGE_ART_DIRECTION). The target picture on
that sheet is a concept illustration, not a game render, not a licensed model and not a source of gameplay statistics.
Implement it with original project assets and verified rights. Do not copy a real car.

## What the owner said about the two earlier garages
1. Old left (cyan "Syndicate" garage): light and a real space are visible, but cyan overlays and competing shapes clutter it.
2. Old right (black studio): the brand direction is cleaner, but the room and floor are almost black and the car looks
   undersized.
3. Avoid both extremes: keep the functional controls, show the vehicle and a convincing physical environment.

## Target
1. Hero car: a clear three-quarter front view filling the middle of the screen, continuous highlights along the body,
   believable glass, wheels with visible rims and brake discs, readable body seams.
2. Architecture: a real showroom, not a void. Layered concrete walls, a mezzanine/upper level with a railing, tall windows
   onto the Istanbul night skyline, ceiling softboxes (long rectangular light panels), a satin round stage with a thin red
   light ring at its edge, a glossy dark floor with soft reflections, and a clear separation of warm (interior lamps,
   wood/brass) and cool (window, night sky) light. A large "STREET EMPIRE" wall sign behind the car.
3. UI hierarchy: restrained black panels with red accents; nothing covers the car.
   - Top left: back button, small "GARAJ" label, car name large (italic), class badge ("S", "Sokak Sınıfı").
   - Left column: four stat rows (top speed, 0-100, grip, nitro) with icon, value and a thin red bar.
   - Right column: wallet (₺), tabs BOYA / JANT / YÜKSELTME, a colour swatch grid, hue and gloss sliders, and a large
     red YARIŞ button at the bottom of the panel.
   - Bottom: "ARAÇ KOLEKSİYONU" strip of car cards (thumbnail, name, class, price or "Sahip"), the selected card outlined
     in red, arrows at both ends.
   - Top bar: logo left, wallet, notifications and settings right.

## Acceptance
Real Godot frames from the capture harness (GPU, lighting_valid true) for desktop 16:9 and phone 19.5:9, High and Low,
compared side by side with the current garage. The car must be bigger and better lit than in the black studio, the room
must read as a physical showroom, and no panel may cover the car. Low keeps the same layout with cheaper lighting.

The original review sheets and reference images are in docs/art/reference_pack_2026-12-04/ (11_GARAGE_ART_DIRECTION.jpg, 04_premium_garage_concept.png, details/09_target_showroom_architecture.png, details/08_target_car_paint_and_contact.png). Race direction: 10_RACE_ART_DIRECTION.jpg, 01_old_night_race_owner_reference.png, details/06_old_night_facades_bridge.png.
