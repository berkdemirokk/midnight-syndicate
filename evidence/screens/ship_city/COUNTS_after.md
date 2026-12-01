# Ship city lane B fix stage: frame counts (tod_tracks, 1920x1080, RTX 5060 Ti dev PC, not an iPhone)

Same capture as evidence/screens/final_r3/COUNTS.md (10 s after GO, HUD on). Value (ref). OVER = above ref in this capture.

| track/time | high draws | high prims | low draws | low prims |
|---|---|---|---|---|
| city/day | 237 (237) | 296458 (296458) | 183 (184) | 223093 (221329) OVER |
| city/sunset | 247 (241) OVER | 294258 (295939) | 180 (182) | 216785 (218757) |
| city/night | 251 (251) | 297218 (297218) | 183 (185) | 217403 (219375) |
| maslak/day | 177 (177) | 253422 (253542) | 157 (157) | 188640 (188760) |
| maslak/sunset | 186 (186) | 250902 (251054) | 155 (155) | 186130 (186250) |
| maslak/night | 190 (190) | 254064 (254216) | 157 (157) | 186940 (187124) |
| bogaz/day | 249 (251) | 416626 (419037) | 208 (212) | 300859 (303438) |
| bogaz/sunset | 267 (267) | 416404 (418591) | 213 (212) OVER | 301861 (300248) OVER |
| bogaz/night | 270 (270) | 419678 (421865) | 215 (216) | 303171 (303486) |
| galata/day | 275 (275) | 420642 (420642) | 204 (204) | 322829 (322829) |
| galata/sunset | 282 (285) | 419160 (419197) | 201 (202) | 320479 (320503) |
| galata/night | 286 (290) | 422034 (423200) | 204 (204) | 321487 (321069) OVER |

Frames over ref are race-timing noise, not content: one build measured bogaz/sunset Low at 292172 and 301861 prims in two captures, and city/day Low is above ref with the port hidden (it is not drawn beyond 430 m).
Content trims in this stage: bridge truss on 24 m panels, Galata cumba share 0.012.
