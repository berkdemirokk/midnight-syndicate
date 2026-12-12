# RC final visual QA (HEAD 4b9009be, rc/v1.0, Low preset, RTX 5060 Ti desktop, 1920x1061)
All 14 district shots and 30 car audits captured, 0 capture failures (all rc=0, errors=0). Reviewed every frame. No dev watermark, no magenta/missing texture, no placeholder boxes, no HUD overlap seen.
Frames: evidence/rc_final_qa/districts/<track>_<tod>_low.png, cars: evidence/rc_final_qa/cars/<id>_{front34,side,rear34,top}.png, sheets: evidence/rc_final_qa/sheets/.

## Systemic
| item | verdict | what exactly is wrong | frame path |
|---|---|---|---|
| Player car in chase shot (all 14) | DEFECT | Player car is never visible at 10 s after GO; camera sits at road-surface height (~0.3 m), view is road + rivals only. Looks like a low bumper/ground cam, no car in frame. Confirm this is the intended race camera, else the chase view is broken. | evidence/rc_final_qa/districts/maslak_day_low.png (same in all) |

## Districts (concept = Gorseller/0N_*.png)
| item | verdict | what exactly is wrong | frame path |
|---|---|---|---|
| Maslak day | MINOR | Flat grey road, no overpass, trees or wet look from concept; shopfront textures blurry (photo-like, stretched); signs tiny | evidence/rc_final_qa/districts/maslak_day_low.png |
| Maslak night | OK | Lit towers, red-edge tower, gantry signs read well; no overpass/tower-on-hill from concept | evidence/rc_final_qa/districts/maslak_night_low.png |
| Bogaz day | MINOR | Mosque, bridge, yali read well; no sea/water visible, no trees; rival cut at left edge | evidence/rc_final_qa/districts/bogaz_day_low.png |
| Bogaz night | OK | Lit mosque, red bridge, wet reflections good; sea not in view | evidence/rc_final_qa/districts/bogaz_night_low.png |
| Galata day | OK | Tower, cobbles, shopfronts good | evidence/rc_final_qa/districts/galata_day_low.png |
| Galata night | OK | Lit tower, warm windows, wet cobbles good; no vines/flowers of concept | evidence/rc_final_qa/districts/galata_night_low.png |
| Taksim day | MINOR | Tram rails are thick flat blue ribbons; no tram; lights garland ok | evidence/rc_final_qa/districts/taksim_day_low.png |
| Taksim night | MINOR | Black pointed blob on road at left edge (x0-190,y700-740), cause unknown (shadow/hole); rails thick | evidence/rc_final_qa/districts/taksim_night_low.png |
| Nisantasi day | MINOR | Rival car body shows crinkled faceted shading + blank black plate; no marble pavement | evidence/rc_final_qa/districts/nisantasi_day_low.png |
| Nisantasi night | MINOR | Same rival faceting; good lit trees/storefronts | evidence/rc_final_qa/districts/nisantasi_night_low.png |
| Dolapdere day | MINOR | Rival faceted shading; right sign "VEDEK PARCA" runs behind timer HUD; road flat | evidence/rc_final_qa/districts/dolapdere_day_low.png |
| Dolapdere night | MINOR | White speckle/dither noise along right building cornice (upper right); no puddles from concept | evidence/rc_final_qa/districts/dolapdere_night_low.png |
| Yildirim day | MINOR | Rival rear 1.5 m from camera: faceted/dented body shading, blank black plate; laundry flags are flat tinted quads | evidence/rc_final_qa/districts/yildirim_day_low.png |
| Yildirim night | MINOR | Same rival faceting and blank plate; otherwise lit and warm | evidence/rc_final_qa/districts/yildirim_night_low.png |

## Cars (car_audit, 4 angles each; stage paint red)
Nothing broken: no holes, z-fighting, black faces, floating wheels, clipped glass or real logos in any of the 30. Own Noctra hood badge only.
| item | verdict | what exactly is wrong | frame path |
|---|---|---|---|
| noctra_sable, atmaca_modified, noctra_vela, bosfor_kivilcim, bosfor_serce, bosfor_sahil, arden_bruiser, arden_havoc, arden_ramjet, arden_shaker, kestrel_gtr, kestrel_vanta, noctra_meridian, noctra_sovereign, noctra_volta, noctra_azure, kestrel_strike, kestrel_apex, bosfor_yildirim, kestrel_revenant | OK | none | evidence/rc_final_qa/cars/<id>_front34.png etc.; sheets evidence/rc_final_qa/sheets/car_<id>.jpg |
| bosfor_kartal | MINOR | Radiator grille shows rainbow (blue/green/magenta) moire shimmer | evidence/rc_final_qa/cars/bosfor_kartal_front34.png |
| bosfor_lale | MINOR | Same grille rainbow moire | evidence/rc_final_qa/cars/bosfor_lale_front34.png |
| bosfor_galata | MINOR | Same grille rainbow moire | evidence/rc_final_qa/cars/bosfor_galata_front34.png |
| bosfor_moda | MINOR | Same grille rainbow moire | evidence/rc_final_qa/cars/bosfor_moda_front34.png |
| bosfor_pera | MINOR | Grille slightly moire (less than the others) | evidence/rc_final_qa/cars/bosfor_pera_front34.png |
| kestrel_marten | MINOR | Silhouette very close to a real 911-type coupe (no logo) | evidence/rc_final_qa/cars/kestrel_marten_front34.png |
| noctra_regent | MINOR | Large twin kidney grille reads as a real luxury sedan | evidence/rc_final_qa/cars/noctra_regent_front34.png |
| bosfor_vali | MINOR | Face/rear reads as a real muscle sedan (Charger-like), no logo | evidence/rc_final_qa/cars/bosfor_vali_front34.png |
| kestrel_lynx | MINOR | Reads as a real sports coupe (Supra-like), no logo | evidence/rc_final_qa/cars/kestrel_lynx_front34.png |
| noctra_titan | MINOR | SUV body in "super" class, Cayenne-like front; shape not logo | evidence/rc_final_qa/cars/noctra_titan_front34.png |
Note: rival low-LOD cars in race frames (see districts) show faceted shading; the LOD0 audit renders do not.

## Sidecar perf (Low preset budget 230 draws / 230k prims; draw_calls = sidecar value, min in brackets)
| shot | draws | prims | verdict |
|---|---|---|---|
| bogaz_day_low | 148 (137) | 234568 | OVER prims |
| bogaz_night_low | 157 (147) | 235677 | OVER prims |
| dolapdere_day_low | 221 (215) | 200825 | OK |
| dolapdere_night_low | 223 (217) | 197837 | OK |
| galata_day_low | 189 (177) | 162516 | OK |
| galata_night_low | 191 (179) | 161246 | OK |
| maslak_day_low | 128 (120) | 152311 | OK |
| maslak_night_low | 130 (122) | 150457 | OK |
| nisantasi_day_low | 175 (166) | 209205 | OK |
| nisantasi_night_low | 198 (188) | 213319 | OK |
| taksim_day_low | 180 (176) | 235228 | OVER prims |
| taksim_night_low | 179 (170) | 219547 | OK |
| yildirim_day_low | 216 (207) | 208509 | OK |
| yildirim_night_low | 219 (213) | 204880 | OK |

Over budget: bogaz_day (234,568), bogaz_night (235,677), taksim_day (235,228) primitives, by 2 to 2.5 percent. Draws all under 230 (max 223). Desktop numbers only, not iPhone. Run log COUNTS draws differ from sidecar (e.g. maslak 109 vs 128).
