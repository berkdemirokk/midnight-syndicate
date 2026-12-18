# Flagship cars: final visual round, before and after (14 December 2026)

Directives #031, #032 and #035 ask for the four flagship cars from the front, the side, the rear and three quarters,
with the same camera and resolution, before and after.

| Car | id | studio sheet | garage sheet |
|---|---|---|---|
| Aurelion | `bosfor_yildirim` | `aurelion_studio.jpg` | `aurelion_garage.jpg` |
| Kagero | `noctra_sable` | `kagero_studio.jpg` | `kagero_garage.jpg` |
| Lumessa | `kestrel_vanta` | `lumessa_studio.jpg` | `lumessa_garage.jpg` |
| Vantaro | `kestrel_revenant` | `vantaro_studio.jpg` | `vantaro_garage.jpg` |

Left column: before, 15a390d9f (the tree before today's car work). Right column: after, 477c6c1ad. Both columns come
from the capture harness on the same machine (RTX 5060 Ti, 1920x1080, High preset):

- studio: `--capture=car_audit --car=<id> --views=review --factory-paint` (front, front 3/4, side, rear 3/4, rear; the
  sheet shows the centre crop of each frame);
- garage: `--capture=garage_aaa --mode=desktop --cars=bosfor_yildirim,noctra_sable,kestrel_vanta,kestrel_revenant`
  (overview, front, side, rear 3/4, as the player sees them).

Because "before" is the tree before all of today's car work, the sheets show the sum of today's changes: the Lumessa
body revision and its three short fixes, the Aurelion front end, the Kagero roof panel, the rims and the garage light.
The race paint change (adaf3ae37) is not in these sheets: the garage and the studio do not use the race paint shader.

Other files:

- `kagero_roof_and_thumbnails.jpg`: the Kagero roof panel edge in the garage, before and after (see
  `../garage_final/NOTES.md`), and the collection thumbnails, shipped until today against re-rendered.
- `thumbnails_all_new.jpg`: all thirty re-rendered collection thumbnails (3dcecd0d6).
- `race_frames_rims_and_paint_merged.jpg`: Vantaro and Kagero in a race, day and night close-up, on the merged tree
  (adaf3ae37): the satin rims and the race paint in a race frame.

## What the lead saw in the sheets

- Aurelion: the grey patches on the bonnet and the white strip along the bumper are gone; slanted lamp units with
  three LEDs and a grilled lower bumper. Side and rear body unchanged. In the garage the navy no longer floods white.
- Kagero: the bonnet in the garage is navy with soft highlights instead of a grey-white sheet; the carbon roof ends in
  a straight line at the rear header; the gunmetal spokes can be read.
- Lumessa: two side windows with painted pillars, thin slit lamps, a bonnet shut line, a slim lower intake.
- Vantaro: body unchanged, as decided. The rims are satin instead of mirror chrome.

## Flaws that are still there

- Aurelion: the exhaust tips read black in the studio rear view (they were visible before); the lower intakes are black
  on black in the garage front view; the front still reads slightly toy-like.
- Lumessa: the lamps are weak on white paint, the wheel reads as a flat disc, the roof panel is still dark.
- Kagero: the hook in the door crease, a hot spot on the rear window.
- Garage: the REAR 3/4 tab is nearly the side view for the long cars (Aurelion, Vantaro): the fit picks the yaw per
  car. From a low front corner the lower door of a dark car mirrors the studio floor as a pale grey panel.
- Some thumbnails carry a white key light patch on the roof or the bonnet.
- No phone has rendered any of this.
