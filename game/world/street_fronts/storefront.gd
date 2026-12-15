class_name Storefront
extends RefCounted
## A 3D ground-floor shop front for one building of a photo row (PhotoFronts). It replaces the shop band of the facade
## picture, which read as a flat, blurred, glowing poster at the chase camera: stone pilasters at both ends, a cornice,
## a protruding sign fascia that keeps the picture's own sign strip, a window opening recessed into the wall with stone
## reveals, a stall riser and sill, a glazed door, metal frames and mullions, and recessed glass with a room behind it
## (storefront_glass.gdshader shows the picture's shop interior as the back wall of that room).
## Built in house space as PhotoFronts._house_mesh: street face at z = 0 facing -Z, the body toward +Z, +X on the
## viewer's left. All sizes are metres after the slot scale; xf places the house in the row.

const PILASTER_W: float = 0.34
const PILASTER_OUT: float = 0.08
const CORNICE_H: float = 0.16
const CORNICE_OUT: float = 0.2
const FASCIA_OUT: float = 0.07
const RECESS: float = 0.45  ## glass this far behind the wall face (the reveal reads at the chase angle)
const RISER_H: float = 0.5
const BAR: float = 0.06  ## frame and mullion width
const MULLION_MAX_GAP: float = 1.7
const STONE_UV_M: float = 1.6
const SIGN_ALPHA: float = 0.8  ## vertex alpha of an illuminated sign board: textured like the street face (>= 0.75), told apart in the shader (< 0.95)
const SIGN_Y0: float = 0.5  ## sign board bottom above the shop band top, m (the picture's own blank board sits at 0.6 to 1.3 m)
const SIGN_H: float = 0.95
const SIGN_OUT: float = 0.06
const SIGN_ROW_DIV: float = 16.0  ## the sign row is stored as row / 16 in the vertex red
const BLADE_ALPHA: float = 0.9  ## vertex alpha of a hanging blade sign (a sign for the shader, 0.85 to 0.95)
const BLADE_M: float = 1.25  ## side of the square blade board (1.0 m could not be read past the second house)
const BLADE_OFF: float = 0.66  ## inner edge of the blade board off the wall: clear of the next house's bays and balconies (0.6), which cut the name in half at 0.16
const BLADE_Y0: float = 1.55  ## blade bottom above the shop band top: beside the first-floor windows, clear of the fascia sign
const BAY_SIDE: Color = Color(1.0, 1.0, 0.0, 1.0)  ## vertex blue 0 on a bay's side and cap quads: photo_facade draws them flat (no recess, no relief map), their picture strips are stretched across the bay depth and the window parallax smeared them
const BAY_OUT: float = 0.55  ## how far a bay window (cumba) of the picture stands out of the wall
const BALCONY_OUT: float = 0.6
const AWNING_OUT: float = 1.05
const AWNING_DROP: float = 0.76  ## the awning falls this far from the wall to its front edge
const VALANCE_H: float = 0.24
const RAIL: Color = Color(1.0, 0.0, 1.0, 1.0)  ## vertex colour of a balcony parapet quad (photo_facade.gdshader: green 0 = railing; blue runs 1 at the handrail to 0 at the slab)
const METALS: Array[Color] = [Color(0.035, 0.032, 0.03), Color(0.06, 0.045, 0.03), Color(0.025, 0.06, 0.045), Color(0.1, 0.028, 0.026), Color(0.11, 0.11, 0.115)]


## Adds one shop front. trim: stone and metal surface; glass: the glass surface of this picture; face: the picture surface
## (the fascia front carries the picture's sign strip). u0/u1: the house columns in the picture, frac: the shop band
## height as a share of the picture height, h: the house height in metres (picture height after the slot scale).
static func build(trim: SurfaceTool, glass: SurfaceTool, face: SurfaceTool, xf: Transform3D, w: float, h: float,
		u0: float, u1: float, frac: float, rng: RandomNumberGenerator, stone: Color, sign_row: int = -1) -> void:
	var sh: float = frac * h
	var hw: float = w / 2.0
	var fh: float = clampf(sh * 0.22, 0.45, 1.1)
	var top_open: float = sh - CORNICE_H - fh  # top of the window opening
	var ox: float = hw - PILASTER_W  # opening half width
	var metal: Color = METALS[rng.randi() % METALS.size()]
	var st_c := Color(stone, 1.0)
	var mt_c := Color(metal, 0.0)
	# pilasters: front and the two outer faces (the inner faces are the reveals below)
	for s: float in [1.0, -1.0]:
		var xa: float = s * hw
		var xb: float = s * ox
		_box(trim, xf, Vector3(minf(xa, xb), 0.0, -PILASTER_OUT), Vector3(maxf(xa, xb), sh - CORNICE_H, 0.0), st_c, [true, true, true, false, false, false])
	# cornice: a ledge along the whole house
	_box(trim, xf, Vector3(-hw - 0.05, sh - CORNICE_H, -CORNICE_OUT), Vector3(hw + 0.05, sh, 0.0), st_c, [true, true, true, true, true, false])
	# fascia: the sign board; its front is the picture's sign strip
	var vf_top: float = 1.0 - frac
	var vf_bot: float = 1.0 - frac + frac * ((CORNICE_H + fh) / sh)
	_box(trim, xf, Vector3(-ox, top_open, -FASCIA_OUT), Vector3(ox, top_open + fh, 0.0), mt_c, [false, true, true, true, false, false])
	var fu0: float = lerpf(u0, u1, (hw - ox) / w)
	var fu1: float = lerpf(u0, u1, (hw + ox) / w)
	_quad(face, xf, [Vector3(ox, top_open + fh, -FASCIA_OUT), Vector3(-ox, top_open + fh, -FASCIA_OUT), Vector3(-ox, top_open, -FASCIA_OUT), Vector3(ox, top_open, -FASCIA_OUT)],
			[Vector2(fu0, vf_top + frac * (CORNICE_H / sh)), Vector2(fu1, vf_top + frac * (CORNICE_H / sh)), Vector2(fu1, vf_bot), Vector2(fu0, vf_bot)],
			Vector3(0.0, 0.0, -1.0), Color.WHITE)
	if sign_row >= 0:
		# an original illuminated shop sign (shop_signs.png row sign_row) on the picture's blank sign board above the awning: vertex alpha SIGN_ALPHA marks it for
		# photo_facade.gdshader, UV2 = position on the board (the shader reads it back as the sign row and uv; the sign is a plain quad, 2 triangles)
		var sx0: float = hw - 0.2
		var sy0: float = sh + SIGN_Y0
		var spts: Array = [Vector3(sx0, sy0 + SIGN_H, -SIGN_OUT), Vector3(-sx0, sy0 + SIGN_H, -SIGN_OUT), Vector3(-sx0, sy0, -SIGN_OUT), Vector3(sx0, sy0, -SIGN_OUT)]
		var sc := Color(float(sign_row) / SIGN_ROW_DIV, 0.0, 0.0, SIGN_ALPHA)
		var sn: Vector3 = (xf.basis * Vector3(0.0, 0.0, -1.0)).normalized()
		var suv: Array = [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)]
		for i: int in [0, 1, 2, 0, 2, 3]:
			face.set_normal(sn)
			face.set_color(sc)
			face.set_uv(Vector2.ZERO)
			face.set_uv2(suv[i])
			face.add_vertex(xf * (spts[i] as Vector3))
		face.set_uv2(Vector2.ZERO)
	# reveals: the opening's inner faces from the wall face back to the glass, stone
	_quad(trim, xf, [Vector3(ox, top_open, 0.0), Vector3(ox, top_open, RECESS), Vector3(ox, 0.0, RECESS), Vector3(ox, 0.0, 0.0)], _suv_z([Vector3(ox, top_open, 0.0), Vector3(ox, top_open, RECESS), Vector3(ox, 0.0, RECESS), Vector3(ox, 0.0, 0.0)]), Vector3(-1.0, 0.0, 0.0), st_c)
	_quad(trim, xf, [Vector3(-ox, top_open, RECESS), Vector3(-ox, top_open, 0.0), Vector3(-ox, 0.0, 0.0), Vector3(-ox, 0.0, RECESS)], _suv_z([Vector3(-ox, top_open, RECESS), Vector3(-ox, top_open, 0.0), Vector3(-ox, 0.0, 0.0), Vector3(-ox, 0.0, RECESS)]), Vector3(1.0, 0.0, 0.0), st_c)
	var soffit: Array = [Vector3(ox, top_open, 0.0), Vector3(-ox, top_open, 0.0), Vector3(-ox, top_open, RECESS), Vector3(ox, top_open, RECESS)]
	_quad(trim, xf, soffit, _suv_y(soffit), Vector3(0.0, -1.0, 0.0), Color(stone * 0.7, 1.0))
	# a stone step at the foot of the opening: the shop front sits on something
	_box(trim, xf, Vector3(-ox, 0.0, RECESS - 0.5), Vector3(ox, 0.12, RECESS - 0.1), Color(stone * 0.8, 1.0), [true, true, true, true, false, false])
	# door on one side, the rest is the display window over a stall riser
	var open_w: float = 2.0 * ox
	var dw: float = clampf(open_w * 0.3, 0.9, 1.2)
	var has_door: bool = open_w > 2.2
	var door_left: bool = rng.randf() < 0.5
	var dx0: float = (ox - dw) if door_left else -ox  # door x range (house space, +X = viewer left)
	var dx1: float = ox if door_left else (-ox + dw)
	var wx0: float = -ox  # display window x range
	var wx1: float = ox
	if has_door:
		if door_left:
			wx1 = dx0
		else:
			wx0 = dx1
	# stall riser and sill under the window
	_box(trim, xf, Vector3(wx0, 0.0, RECESS - 0.12), Vector3(wx1, RISER_H, RECESS), st_c, [true, true, false, false, false, false])
	# glass: one window frame for the whole opening, so the room behind spans door and window
	var gsize := Vector2(open_w, top_open)
	var col := Color(u0, u1, 1.0 - frac + frac * ((CORNICE_H + fh) / sh), 1.0 - frac * 0.03)
	_glass_quad(glass, xf, wx0, wx1, RISER_H, top_open, ox, gsize, col)
	if has_door:
		_glass_quad(glass, xf, dx0, dx1, 0.0, top_open, ox, gsize, col)
	# frames: around the opening, the door, a transom and mullions, in front of the glass
	var zf: float = RECESS - 0.03
	_bar_h(trim, xf, -ox, ox, top_open - BAR, top_open, zf, mt_c)
	_bar_h(trim, xf, wx0, wx1, RISER_H, RISER_H + BAR, zf, mt_c)
	_bar_v(trim, xf, ox - BAR, ox, 0.0, top_open, zf, mt_c)
	_bar_v(trim, xf, -ox, -ox + BAR, 0.0, top_open, zf, mt_c)
	var transom: float = minf(top_open - 0.45, 2.3)
	if transom > RISER_H + 1.0:
		_bar_h(trim, xf, -ox, ox, transom - BAR * 0.5, transom + BAR * 0.5, zf, mt_c)
	if has_door:
		var jamb: float = dx0 if door_left else dx1
		_bar_v(trim, xf, jamb - BAR, jamb + BAR, 0.0, top_open, zf - 0.01, mt_c)
		var mid: float = (dx0 + dx1) / 2.0  # double-door meeting stiles and a push bar
		_bar_v(trim, xf, mid - BAR * 0.5, mid + BAR * 0.5, 0.0, transom, zf - 0.01, mt_c)
		_bar_h(trim, xf, dx0 + BAR, dx1 - BAR, 1.0, 1.04, zf - 0.04, Color(0.55, 0.52, 0.45, 0.0))
	var span: float = wx1 - wx0
	var n: int = maxi(1, ceili(span / MULLION_MAX_GAP))
	for i: int in range(1, n):
		var mx: float = wx0 + span * float(i) / float(n)
		_bar_v(trim, xf, mx - BAR * 0.5, mx + BAR * 0.5, RISER_H, top_open, zf, mt_c)


## Real depth on the upper floors of a photo row house (Bogaz): stone string courses over the shop band, under the
## eave and on some floors, and a seeded balcony or bay window. Merged into the row's trim surface (same stone material,
## no new draw call). House space as build(): street face at z = 0 facing -Z, +X on the viewer's left. h: the wall top.
static func build_depth(trim: SurfaceTool, xf: Transform3D, w: float, h: float, shop_h: float, storeys: int,
		rng: RandomNumberGenerator, stone: Color, ledge_out: float, cornice_out: float) -> void:
	var hw: float = w / 2.0
	var tone: float = 0.86 + 0.28 * rng.randf()  ## a slightly different stone per house, no extra triangle
	var st_c := Color(stone * tone, 1.0)
	var shade := Color(stone * tone * 0.62, 1.0)
	var storey_h: float = maxf((h - shop_h) / float(storeys), 0.5)
	# the eave cornice on every house (the shop band already has the storefront's own stone cornice)
	_ledge(trim, xf, hw + 0.04, h - 0.34, cornice_out, st_c * 1.06)
	# one string course on most houses, on a storey line (never across a window)
	var mid: int = 1 + int(rng.randf() * float(maxi(storeys - 1, 1)))
	if rng.randf() < 0.65 and shop_h + storey_h * float(mid) < h - 1.0:
		_ledge(trim, xf, hw, shop_h + storey_h * float(mid), ledge_out * 0.8, st_c)
	# balcony or bay window on the first floor, seeded so a row varies house by house
	var kind: float = rng.randf()
	var floor_y: float = minf(shop_h + storey_h, h - 2.2)
	if kind < 0.2:
		_balcony(trim, xf, minf(hw * 0.62, 1.25), floor_y, st_c, shade)
	elif kind < 0.38:
		_bay(trim, xf, minf(hw * 0.4, 0.8), floor_y + storey_h * 0.4, st_c, shade)


## The relief of one house of a facade picture as real geometry, textured with the picture itself (face surface, so no
## new draw call): the bay windows stand BAY_OUT out of the wall (flat-fronted boxes or canted three-sided bays), the
## balconies get a slab (stone surface, may be null) and a parapet carrying the picture's railing (vertex green 0: the
## shader shows the wall behind between the iron bars), the shop gets a cloth
## awning in the picture's own awning cloth, and a square blade sign hangs at right angles to the wall so the name reads
## head-on from the road (blade_row < 0: none). feats and awning: facade_relief.json. w, h: the picture's size on this
## house in metres; u0 / u1: its columns in the picture; id: the house id (UV2.x); shop_top: top of the 3D shop band.
static func build_relief(face: SurfaceTool, stone_st: SurfaceTool, xf: Transform3D, w: float, h: float, u0: float, u1: float,
		feats: Array, awning: Array, id: float, shop_top: float, stone: Color, blade_row: int, blade_left: bool) -> void:
	var hw: float = w / 2.0
	var du: float = u1 - u0
	for v: Variant in feats:
		var f: Array = v
		var xa: float = hw - float(f[1]) * w
		var xb: float = hw - float(f[2]) * w
		var ua: float = u0 + float(f[1]) * du
		var ub: float = u0 + float(f[2]) * du
		if String(f[0]) == "balc":
			var yr: float = h * (1.0 - float(f[3]))
			var ys: float = h * (1.0 - float(f[4]))
			var zo: float = -BALCONY_OUT
			var vr: float = float(f[3])
			var vs: float = float(f[4])
			if stone_st != null:
				_box(stone_st, xf, Vector3(xb, ys - 0.12, zo), Vector3(xa, ys, 0.0), Color(stone * 0.8, 1.0), [true, false, false, false, true, false])
			_pic_quad(face, xf, [Vector3(xa, yr, zo), Vector3(xb, yr, zo), Vector3(xb, ys, zo), Vector3(xa, ys, zo)],
					[Vector2(ua, vr), Vector2(ub, vr), Vector2(ub, vs), Vector2(ua, vs)], Vector3(0.0, 0.0, -1.0), id, RAIL)
			var strip: float = 0.08 * du  # the returns repeat the first strip of the railing
			_pic_quad(face, xf, [Vector3(xa, yr, 0.0), Vector3(xa, yr, zo), Vector3(xa, ys, zo), Vector3(xa, ys, 0.0)],
					[Vector2(ua + strip, vr), Vector2(ua, vr), Vector2(ua, vs), Vector2(ua + strip, vs)], Vector3(1.0, 0.0, 0.0), id, RAIL)
			_pic_quad(face, xf, [Vector3(xb, yr, zo), Vector3(xb, yr, 0.0), Vector3(xb, ys, 0.0), Vector3(xb, ys, zo)],
					[Vector2(ub, vr), Vector2(ub - strip, vr), Vector2(ub - strip, vs), Vector2(ub, vs)], Vector3(-1.0, 0.0, 0.0), id, RAIL)
			continue
		var box: bool = String(f[0]) == "box"
		var yt: float = h * (1.0 - float(f[3]))
		var yb: float = h * (1.0 - float(f[4]))
		var vt: float = float(f[3])
		var vb: float = float(f[4])
		var xfa: float = hw - float(f[5]) * w  # the front facet
		var xfb: float = hw - float(f[6]) * w
		var ufa: float = u0 + float(f[5]) * du
		var ufb: float = u0 + float(f[6]) * du
		var z: float = -BAY_OUT
		# a canted bay's sides are in the picture; a box bay's sides repeat its centre post (its corners sit under open shutters)
		var um: float = (ua + ub) / 2.0
		var sa0: float = um - 0.015 * du if box else ua
		var sa1: float = um + 0.015 * du if box else ufa
		var sb0: float = um - 0.015 * du if box else ufb
		var sb1: float = um + 0.015 * du if box else ub
		_pic_quad(face, xf, [Vector3(xfa, yt, z), Vector3(xfb, yt, z), Vector3(xfb, yb, z), Vector3(xfa, yb, z)],
				[Vector2(ufa, vt), Vector2(ufb, vt), Vector2(ufb, vb), Vector2(ufa, vb)], Vector3(0.0, 0.0, -1.0), id)
		_pic_quad(face, xf, [Vector3(xa, yt, 0.0), Vector3(xfa, yt, z), Vector3(xfa, yb, z), Vector3(xa, yb, 0.0)],
				[Vector2(sa0, vt), Vector2(sa1, vt), Vector2(sa1, vb), Vector2(sa0, vb)], Vector3(BAY_OUT, 0.0, xfa - xa).normalized(), id, BAY_SIDE)
		_pic_quad(face, xf, [Vector3(xfb, yt, z), Vector3(xb, yt, 0.0), Vector3(xb, yb, 0.0), Vector3(xfb, yb, z)],
				[Vector2(sb0, vt), Vector2(sb1, vt), Vector2(sb1, vb), Vector2(sb0, vb)], Vector3(-BAY_OUT, 0.0, xb - xfb).normalized(), id, BAY_SIDE)
		# caps: the top takes the bay's own top moulding, the underside the shaded strip below it
		_pic_quad(face, xf, [Vector3(xa, yt, 0.0), Vector3(xb, yt, 0.0), Vector3(xfb, yt, z), Vector3(xfa, yt, z)],
				[Vector2(ua, vt), Vector2(ub, vt), Vector2(ufb, vt + 0.006), Vector2(ufa, vt + 0.006)], Vector3(0.0, 1.0, 0.0), id, BAY_SIDE)
		_pic_quad(face, xf, [Vector3(xfa, yb, z), Vector3(xfb, yb, z), Vector3(xb, yb, 0.0), Vector3(xa, yb, 0.0)],
				[Vector2(ufa, vb), Vector2(ufb, vb), Vector2(ub, vb + 0.012), Vector2(ua, vb + 0.012)], Vector3(0.0, -1.0, 0.0), id, BAY_SIDE)
	if awning.size() >= 4 and shop_top > 1.0:
		var x0: float = hw - float(awning[0]) * w
		var x1: float = hw - float(awning[1]) * w
		var a0: float = u0 + float(awning[0]) * du
		var a1: float = u0 + float(awning[1]) * du
		var v0: float = float(awning[2])
		var v1: float = float(awning[3])
		var vm: float = lerpf(v0, v1, 0.72)  # cloth above, scalloped valance below
		var y0: float = shop_top + 0.46  # just under the sign board
		var y1: float = y0 - AWNING_DROP
		var zo: float = -AWNING_OUT
		_pic_quad(face, xf, [Vector3(x0, y0, -0.03), Vector3(x1, y0, -0.03), Vector3(x1, y1, zo), Vector3(x0, y1, zo)],
				[Vector2(a0, v0), Vector2(a1, v0), Vector2(a1, vm), Vector2(a0, vm)], Vector3(0.0, AWNING_OUT, -AWNING_DROP).normalized(), id)
		_pic_quad(face, xf, [Vector3(x0, y1, zo), Vector3(x1, y1, zo), Vector3(x1, y1 - VALANCE_H, zo), Vector3(x0, y1 - VALANCE_H, zo)],
				[Vector2(a0, vm), Vector2(a1, vm), Vector2(a1, v1), Vector2(a0, v1)], Vector3(0.0, 0.0, -1.0), id)
		for s: float in [1.0, -1.0]:  # cloth cheeks
			var x: float = x0 if s > 0.0 else x1
			var au: float = a0 if s > 0.0 else a1
			var n: Vector3 = (xf.basis * Vector3(s, 0.0, 0.0)).normalized()
			var pts: Array = [Vector3(x, y0, -0.03), Vector3(x, y1, zo), Vector3(x, y1, -0.03)]
			var uvs: Array = [Vector2(au - s * 0.04 * du, v0), Vector2(au, vm), Vector2(au - s * 0.04 * du, vm)]
			for i: int in 3:
				face.set_normal(n)
				face.set_color(Color.WHITE)
				face.set_uv(uvs[i])
				face.set_uv2(Vector2(id, 0.0))
				face.add_vertex(xf * (pts[i] as Vector3))
	if blade_row >= 0:
		var bs: float = 1.0 if blade_left else -1.0
		var bx: float = bs * (hw - 0.14)
		var by: float = shop_top + BLADE_Y0
		var bc := Color(float(blade_row) / SIGN_ROW_DIV, 0.0, 0.0, BLADE_ALPHA)
		if stone_st != null:
			# A two-sided strip vanished when seen from the road below. Close the
			# underside and brace the exposed span between wall and hanging board.
			var mount := xf.translated_local(Vector3(bx, by + BLADE_M, 0.0))
			var iron: Color = METALS[0]
			_box(stone_st, mount, Vector3(-0.045, 0.0, -BLADE_OFF - BLADE_M), Vector3(0.045, 0.09, 0.03), iron, [true, true, true, true, true, false])
			_box(stone_st, mount, Vector3(-0.09, -0.68, -0.055), Vector3(0.09, 0.16, 0.04), iron, [true, true, true, true, true, false])
			var brace := mount.translated_local(Vector3(0.0, -0.58, 0.0)).rotated_local(Vector3.RIGHT, PI / 4.0)
			_box(stone_st, brace, Vector3(-0.035, -0.035, -0.87), Vector3(0.035, 0.035, 0.0), iron, [false, true, true, true, true, false])
		for s: float in [1.0, -1.0]:  # two boards back to back: the name reads the right way round from both directions
			var x: float = bx + s * 0.02
			var zn: float = -BLADE_OFF if s > 0.0 else -BLADE_OFF - BLADE_M  # the board's left edge as its reader sees it
			var zf: float = -BLADE_OFF - BLADE_M if s > 0.0 else -BLADE_OFF
			var pts: Array = [Vector3(x, by + BLADE_M, zn), Vector3(x, by + BLADE_M, zf), Vector3(x, by, zf), Vector3(x, by, zn)]
			var suv: Array = [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)]
			var n: Vector3 = (xf.basis * Vector3(s, 0.0, 0.0)).normalized()
			for i: int in [0, 1, 2, 0, 2, 3]:
				face.set_normal(n)
				face.set_color(bc)
				face.set_uv(suv[i] * 0.01)  # a real UV footprint: generate_tangents() needs one
				face.set_uv2(suv[i])
				face.add_vertex(xf * (pts[i] as Vector3))
	face.set_uv2(Vector2.ZERO)


## A quad of the face surface that shows a part of the facade picture (vertex alpha 1, UV2.x = the house id).
static func _pic_quad(st: SurfaceTool, xf: Transform3D, p: Array, uv: Array, normal: Vector3, id: float, colour: Color = Color.WHITE) -> void:
	var n: Vector3 = (xf.basis * normal).normalized()
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(n)
		st.set_color(Color(1.0, 0.0, 1.0 if i < 2 else 0.0, 1.0) if colour == RAIL else colour)  # p[0], p[1] are the top edge
		st.set_uv(uv[i])
		st.set_uv2(Vector2(id, 0.0))
		st.add_vertex(xf * (p[i] as Vector3))


static func _ledge(trim: SurfaceTool, xf: Transform3D, hw: float, y: float, out: float, c: Color) -> void:
	_box(trim, xf, Vector3(-hw, y - 0.12, -out), Vector3(hw, y, 0.0), c, [true, false, false, false, true, false])


## A stone balcony: slab (front and underside) and a parapet with its two returns.
static func _balcony(trim: SurfaceTool, xf: Transform3D, half: float, y: float, c: Color, shade: Color) -> void:
	_box(trim, xf, Vector3(-half, y - 0.14, -0.58), Vector3(half, y, 0.0), shade, [true, false, false, false, true, false])
	_box(trim, xf, Vector3(-half, y, -0.58), Vector3(half, y + 0.52, -0.5), c, [true, false, false, true, false, false])
	for s: float in [1.0, -1.0]:
		_quad(trim, xf, [Vector3(s * half, y + 0.52, -0.5), Vector3(s * half, y + 0.52, -0.58), Vector3(s * half, y, -0.58), Vector3(s * half, y, -0.5)],
				_suv_z([Vector3(s * half, y + 0.52, -0.5), Vector3(s * half, y + 0.52, -0.58), Vector3(s * half, y, -0.58), Vector3(s * half, y, -0.5)]), Vector3(-s, 0.0, 0.0), c * 0.9)


## A bay window (cumba): a five-sided box on the wall with a dark glazed front.
static func _bay(trim: SurfaceTool, xf: Transform3D, half: float, y: float, c: Color, shade: Color) -> void:
	var y1: float = y + 1.4
	_box(trim, xf, Vector3(-half, y, -0.6), Vector3(half, y1, 0.0), c, [true, true, true, true, true, false])
	var glass := Color(0.025, 0.028, 0.035, 0.0)
	_quad(trim, xf, [Vector3(half * 0.78, y1 - 0.16, -0.61), Vector3(-half * 0.78, y1 - 0.16, -0.61), Vector3(-half * 0.78, y + 0.14, -0.61), Vector3(half * 0.78, y + 0.14, -0.61)],
			_suv_xy([Vector3(half * 0.78, y1 - 0.16, -0.61), Vector3(-half * 0.78, y1 - 0.16, -0.61), Vector3(-half * 0.78, y + 0.14, -0.61), Vector3(half * 0.78, y + 0.14, -0.61)]), Vector3(0.0, 0.0, -1.0), glass)
	_box(trim, xf, Vector3(-half - 0.04, y - 0.1, -0.64), Vector3(half + 0.04, y + 0.02, -0.58), shade, [true, false, false, true, false, false])


static func _glass_quad(glass: SurfaceTool, xf: Transform3D, x0: float, x1: float, y0: float, y1: float, ox: float, size: Vector2, col: Color) -> void:
	var pts: Array = [Vector3(x1, y1, RECESS), Vector3(x0, y1, RECESS), Vector3(x0, y0, RECESS), Vector3(x1, y0, RECESS)]
	var nrm: Vector3 = xf.basis * Vector3(0.0, 0.0, -1.0)
	for i: int in [0, 1, 2, 0, 2, 3]:
		var p: Vector3 = pts[i]
		glass.set_normal(nrm)
		glass.set_color(col)
		glass.set_uv(Vector2((ox - p.x) / size.x, p.y / size.y))
		glass.set_uv2(size)
		glass.add_vertex(xf * p)


static func _bar_v(st: SurfaceTool, xf: Transform3D, x0: float, x1: float, y0: float, y1: float, z: float, c: Color) -> void:
	_box(st, xf, Vector3(x0, y0, z - 0.05), Vector3(x1, y1, z), c, [true, true, true, false, false, false])


static func _bar_h(st: SurfaceTool, xf: Transform3D, x0: float, x1: float, y0: float, y1: float, z: float, c: Color) -> void:
	# front only: the 5 cm top and underside of a horizontal bar never show from the road (4 triangles a bar saved)
	_box(st, xf, Vector3(x0, y0, z - 0.05), Vector3(x1, y1, z), c, [true, false, false, false, false, false])


## An axis-aligned box in house space; faces = [front -Z, +X, -X, top, bottom, back +Z].
static func _box(st: SurfaceTool, xf: Transform3D, a: Vector3, b: Vector3, c: Color, faces: Array) -> void:
	if faces[0]:
		var f: Array = [Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z), Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z)]
		_quad(st, xf, f, _suv_xy(f), Vector3(0.0, 0.0, -1.0), c)
	if faces[1]:
		var r: Array = [Vector3(b.x, b.y, b.z), Vector3(b.x, b.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z)]
		_quad(st, xf, r, _suv_z(r), Vector3(1.0, 0.0, 0.0), c)
	if faces[2]:
		var l: Array = [Vector3(a.x, b.y, a.z), Vector3(a.x, b.y, b.z), Vector3(a.x, a.y, b.z), Vector3(a.x, a.y, a.z)]
		_quad(st, xf, l, _suv_z(l), Vector3(-1.0, 0.0, 0.0), c)
	if faces[3]:
		var t: Array = [Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z), Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z)]
		_quad(st, xf, t, _suv_y(t), Vector3(0.0, 1.0, 0.0), c)
	if faces[4]:
		var u: Array = [Vector3(b.x, a.y, a.z), Vector3(a.x, a.y, a.z), Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z)]
		_quad(st, xf, u, _suv_y(u), Vector3(0.0, -1.0, 0.0), c)


static func _suv_xy(p: Array) -> Array:
	return p.map(func(v: Vector3) -> Vector2: return Vector2(-v.x, -v.y) / STONE_UV_M)


static func _suv_z(p: Array) -> Array:
	return p.map(func(v: Vector3) -> Vector2: return Vector2(v.z, -v.y) / STONE_UV_M)


static func _suv_y(p: Array) -> Array:
	return p.map(func(v: Vector3) -> Vector2: return Vector2(-v.x, v.z) / STONE_UV_M)


static func _quad(st: SurfaceTool, xf: Transform3D, p: Array, uv: Array, normal: Vector3, colour: Color) -> void:
	var n: Vector3 = (xf.basis * normal).normalized()
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(n)
		st.set_color(colour)
		st.set_uv(uv[i])
		st.add_vertex(xf * (p[i] as Vector3))
