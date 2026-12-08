# Shop sign rename: ARDEN COUTURE to VERA COUTURE (Beyoglu kit, Taksim)

What changed:
- `assets_src/world/istanbul_nisantasi/belle_epoque/ns_family.py` SHOP_NAMES now reads "VERA COUTURE".
- `ship_kit.py` and `ship_beyoglu.py` were both rebuilt with Blender 5.3. The fascia lettering is geometry: LOD0 only, no texture atlas.

What the rebuild produced:
- Four Taksim GLBs changed: ns_by_{a,b,d,e}_lod0.glb, each 84 tris fewer (one letter fewer). Name order, layout, size and UVs are unchanged, because SHOP_NAMES is sampled by index.
- The Nisantasi blocks (kit.json, ns_<v>_lod0.glb) rebuilt byte-identical, so no Nisantasi block carries this sign.
- The rebuild also re-rendered the impostor textures and emission peaks with render noise only. Those were restored to the committed versions: impostors carry no lettering.

Checks:
- kit_beyoglu.json: lod0_tris and lod1_ratio updated for the 4 variants.
- ASSET_MANIFEST.json: bytes and sha256 updated for the 4 GLBs. Validate: 1714 records, 0 failing.
- Tests, run with --only for 5 Taksim and 3 Nisantasi tests: 36 tests, 0 failed.

Proof frames (Taksim s 300 facade spot, High, RTX 5060 Ti):
- `taksim_night_spot300.jpg` and `taksim_day_spot300.jpg`.
- `lighting_valid: true`, errors 0; the sidecars are next to the frames.
- `crop_sign_night_day.png` shows the sign close up.
