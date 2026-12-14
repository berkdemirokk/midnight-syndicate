"""Builds the seven fictional car-maker identities: <id>_emblem.svg and <id>_wordmark.svg.

Run:  py -3.10 assets_src/branding/brands/build_brands.py
Colours come from game/vehicles/car_brands.gd. Wordmarks are glyph PATHS (no <text>): outlines from the OFL fonts in
game/assets/branding/fonts via fontTools, plus hand-drawn stroke letters for Shinryu and Lodos.
All shapes are original; no real maker's badge is imitated.
"""
import math
import pathlib
import re

from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont

ROOT = pathlib.Path(__file__).resolve().parents[3]
OUT = ROOT / "game/assets/branding/brands"
FONTS = ROOT / "game/assets/branding/fonts"
LIGHT = "#F1EEE6"


# ---------------------------------------------------------------- brand table
def load_brands():
    src = (ROOT / "game/vehicles/car_brands.gd").read_text(encoding="utf-8")
    out = {}
    for m in re.finditer(r'"(\w+)": \{"name": "(\w+)".*?"paint": Color\(([\d., ]+)\), "accent": Color\(([\d., ]+)\)', src):
        p = [float(v) for v in m.group(3).split(",")]
        a = [float(v) for v in m.group(4).split(",")]
        out[m.group(1)] = {"name": m.group(2), "paint": p, "accent": a}
    return out


def hexc(c, k=1.0):
    return "#%02X%02X%02X" % tuple(max(0, min(255, round(v * k * 255))) for v in c[:3])


def fmt(v):
    return ("%.1f" % v).rstrip("0").rstrip(".")


# ---------------------------------------------------------------- shared svg bits
CHROME = ('<linearGradient id="ch" x1="0" y1="0" x2="0" y2="1">'
          '<stop offset="0" stop-color="#FAFBFC"/><stop offset=".42" stop-color="#B3BAC3"/>'
          '<stop offset=".5" stop-color="#5E666F"/><stop offset=".58" stop-color="#939BA5"/>'
          '<stop offset="1" stop-color="#E6EAEE"/></linearGradient>'
          '<linearGradient id="chd" x1="0" y1="0" x2="1" y2="1">'
          '<stop offset="0" stop-color="#FFFFFF"/><stop offset=".5" stop-color="#9AA2AC"/>'
          '<stop offset="1" stop-color="#E9EDF0"/></linearGradient>')
GOLD = ('<linearGradient id="go" x1="0" y1="0" x2="0" y2="1">'
        '<stop offset="0" stop-color="#FFF3C4"/><stop offset=".4" stop-color="#EBBC4E"/>'
        '<stop offset=".5" stop-color="#A9751F"/><stop offset=".62" stop-color="#DDAA43"/>'
        '<stop offset="1" stop-color="#FBE59A"/></linearGradient>')
GLOSS = ('<linearGradient id="gl" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".38"/>'
         '<stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient>')


def field(gid, c, top=1.45, bot=0.5):
    return ('<linearGradient id="%s" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="%s"/>'
            '<stop offset="1" stop-color="%s"/></linearGradient>' % (gid, hexc(c, top), hexc(c, bot)))


def svg(defs, body, vb="0 0 512 512"):
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="%s" width="%s" height="%s"><defs>%s</defs>%s</svg>\n'
            % (vb, vb.split()[2], vb.split()[3], defs, body))


def scaled(path_d, s, cx=256, cy=256):
    """Transform attribute that scales a shape about (cx, cy)."""
    return 'transform="translate(%s %s) scale(%s) translate(%s %s)"' % (cx, cy, s, -cx, -cy)


# ================================================================ EMBLEMS
def emblem_ardore(b):
    # Italian scudo (peaked top, pointed base): red field, gold flame (ardore = ardour).
    shield = "M62 74 Q160 74 256 40 Q352 74 450 74 V250 C450 382 362 458 256 496 C150 458 62 382 62 250 Z"
    flame = ("M256 118 C292 176 344 214 338 292 C333 352 298 388 256 400 C214 388 179 352 174 292 "
             "C170 258 190 232 212 208 C214 232 228 244 242 244 C226 196 232 154 256 118 Z")
    core = ("M256 252 C282 284 298 308 292 338 C287 360 272 372 256 376 C240 372 225 360 220 338 "
            "C214 308 230 284 256 252 Z")
    d = CHROME + GOLD + field("f", b["paint"], 1.5, .45) + field("fl", b["paint"], 1.2, .35) + GLOSS
    d += '<clipPath id="c"><path d="%s" %s/></clipPath>' % (shield, scaled(0, .9, 256, 280))
    body = ('<path d="%s" transform="translate(0 7)" fill="#000" opacity=".35"/>' % shield
            + '<path d="%s" fill="url(#ch)"/>' % shield
            + '<path d="%s" fill="url(#go)" %s/>' % (shield, scaled(0, .945, 256, 280))
            + '<path d="%s" fill="url(#f)" %s/>' % (shield, scaled(0, .915, 256, 280))
            + '<path d="%s" fill="none" stroke="url(#go)" stroke-width="3" %s/>' % (shield, scaled(0, .85, 256, 280))
            + '<g clip-path="url(#c)"><path d="M0 0H512V230C400 200 112 200 0 230Z" fill="url(#gl)"/></g>'
            + '<path d="%s" transform="translate(0 6)" fill="#000" opacity=".3"/>' % flame
            + '<path d="%s" fill="url(#go)"/>' % flame
            + '<path d="%s" fill="url(#fl)"/>' % core
            + '<path d="M196 430 H316" stroke="url(#go)" stroke-width="7" stroke-linecap="round"/>'
            + '<path d="M214 448 H298" stroke="url(#go)" stroke-width="5" stroke-linecap="round" opacity=".8"/>')
    return svg(d, body)


def emblem_ashcombe(b):
    # Pointed-oval cartouche in racing green, gold ash leaf (ash + combe).
    oval = ("M256 22 C404 112 446 252 404 382 C382 444 322 482 256 498 C190 482 130 444 108 382 "
            "C66 252 108 112 256 22 Z")
    leaves = ""
    for i, (y, sz) in enumerate([(176, 1.0), (232, 1.05), (290, .98), (346, .88)]):
        for sgn in (-1, 1):
            leaves += ('<ellipse cx="%d" cy="%d" rx="%s" ry="%s" transform="rotate(%d %d %d)" fill="url(#go)"/>'
                       % (256 + sgn * 46 * sz, y - 14, fmt(62 * sz), fmt(19 * sz), sgn * 38, 256 + sgn * 46 * sz, y - 14))
    top = '<ellipse cx="256" cy="116" rx="19" ry="52" fill="url(#go)"/>'
    stem = '<path d="M256 112 V428" stroke="url(#go)" stroke-width="9" stroke-linecap="round"/>'
    veins = ""
    d = CHROME + GOLD + field("f", b["paint"], 2.0, .6) + GLOSS
    d += '<clipPath id="c"><path d="%s" %s/></clipPath>' % (oval, scaled(0, .9, 256, 260))
    body = ('<path d="%s" transform="translate(0 7)" fill="#000" opacity=".35"/>' % oval
            + '<path d="%s" fill="url(#ch)"/>' % oval
            + '<path d="%s" fill="url(#go)" %s/>' % (oval, scaled(0, .95, 256, 260))
            + '<path d="%s" fill="url(#f)" %s/>' % (oval, scaled(0, .925, 256, 260))
            + '<path d="%s" fill="none" stroke="url(#go)" stroke-width="2.5" %s/>' % (oval, scaled(0, .86, 256, 260))
            + '<g clip-path="url(#c)"><path d="M0 0H512V250C400 220 112 220 0 250Z" fill="url(#gl)"/></g>'
            + '<g transform="translate(0 5)" opacity=".3" fill="#000">' + leaves + top + '</g>'
            + stem + leaves + top + veins
            + '<path d="M214 452 H298" stroke="url(#go)" stroke-width="6" stroke-linecap="round"/>')
    return svg(d, body)


def emblem_gallatin(b):
    # Heavy home-plate badge, blocky chrome G over double red chevrons.
    plate = "M92 46 H420 L462 88 V304 L256 496 L50 304 V88 Z"
    g = "M366 112 H146 V300 H366 V204 H252 V240 H322 V262 H192 V150 H366 Z"
    d = CHROME + GOLD + field("f", b["paint"], 1.6, .55) + field("r", b["accent"], 1.25, .7) + GLOSS
    d += '<clipPath id="c"><path d="%s" %s/></clipPath>' % (plate, scaled(0, .9, 256, 270))
    chev = ('<path d="M60 318 L256 442 L452 318 V372 L256 496 L60 372 Z" fill="url(#r)"/>'
            '<path d="M60 388 L256 512 L452 388 V420 L256 544 L60 420 Z" fill="url(#ch)" opacity=".9"/>')
    body = ('<path d="%s" transform="translate(0 7)" fill="#000" opacity=".35"/>' % plate
            + '<path d="%s" fill="url(#ch)"/>' % plate
            + '<path d="%s" fill="url(#f)" %s/>' % (plate, scaled(0, .9, 256, 270))
            + '<g clip-path="url(#c)">' + chev
            + '<path d="M0 0H512V230C400 215 112 215 0 230Z" fill="url(#gl)"/></g>'
            + '<path d="%s" transform="translate(5 7)" fill="#000" opacity=".4"/>' % g
            + '<path d="%s" fill="url(#ch)"/>' % g)
    return svg(d, body)


def emblem_shinryu(b):
    # Roundel with three dragon-claw slashes (shin-ryu = divine dragon).
    blade = "M336 98 C272 186 252 292 276 414 C212 300 226 186 336 98 Z"
    d = CHROME + field("f", [.10, .11, .13], 2.2, .6) + field("r", b["accent"], 1.3, .65) + GLOSS
    d += '<clipPath id="c"><circle cx="256" cy="256" r="196"/></clipPath>'
    body = ('<circle cx="256" cy="262" r="238" fill="#000" opacity=".35"/>'
            + '<circle cx="256" cy="256" r="238" fill="url(#ch)"/>'
            + '<circle cx="256" cy="256" r="214" fill="#0B0C0E"/>'
            + '<circle cx="256" cy="256" r="204" fill="url(#r)"/>'
            + '<circle cx="256" cy="256" r="192" fill="url(#f)"/>'
            + '<g clip-path="url(#c)"><g transform="rotate(-6 256 256)">'
            + '<path d="%s" transform="translate(-84 10) scale(.94)" fill="url(#ch)"/>' % blade
            + '<path d="%s" transform="translate(-6 -6) scale(1.02)" fill="url(#r)"/>' % blade
            + '<path d="%s" transform="translate(74 14) scale(.94)" fill="url(#ch)"/>' % blade
            + '</g><ellipse cx="256" cy="120" rx="240" ry="150" fill="url(#gl)"/></g>')
    return svg(d, body)


def emblem_marigny(b):
    # Squircle, blue, rounded yellow double-arch m with a sun.
    d = CHROME + GOLD + field("f", b["paint"], 1.45, .55) + GLOSS
    d += '<clipPath id="c"><rect x="64" y="64" width="384" height="384" rx="116"/></clipPath>'
    arches = "M132 372 V246 A62 62 0 0 1 256 246 V372 M256 246 A62 62 0 0 1 380 246 V372"
    body = ('<rect x="38" y="46" width="436" height="436" rx="134" fill="#000" opacity=".35"/>'
            + '<rect x="38" y="38" width="436" height="436" rx="134" fill="url(#ch)"/>'
            + '<rect x="52" y="52" width="408" height="408" rx="122" fill="url(#go)"/>'
            + '<rect x="58" y="58" width="396" height="396" rx="116" fill="url(#f)"/>'
            + '<g clip-path="url(#c)"><ellipse cx="256" cy="130" rx="300" ry="170" fill="url(#gl)"/></g>'
            + '<path d="%s" transform="translate(0 7)" fill="none" stroke="#000" stroke-opacity=".3" stroke-width="46" stroke-linecap="round" stroke-linejoin="round"/>' % arches
            + '<path d="%s" fill="none" stroke="url(#go)" stroke-width="46" stroke-linecap="round" stroke-linejoin="round"/>' % arches
            + '<path d="M118 420 H394" stroke="url(#go)" stroke-width="7" stroke-linecap="round" opacity=".85"/>')
    return svg(d, body)


def emblem_vossberg(b):
    # Strict hexagon, slate field, chrome V with a blue summit (berg = mountain).
    def hexpts(r, cy=262):
        return " ".join("%s,%s" % (fmt(256 + r * math.cos(math.radians(-90 + 60 * k))),
                                    fmt(cy + r * math.sin(math.radians(-90 + 60 * k)))) for k in range(6))
    d = (CHROME + field("f", [.30, .32, .36], 1.4, .45) + field("b", b["accent"], 1.35, .7) + GLOSS
         + '<clipPath id="c"><polygon points="%s"/></clipPath>' % hexpts(212))
    v = "112,150 198,150 256,300 314,150 400,150 292,404 220,404"
    body = ('<polygon points="%s" transform="translate(0 7)" fill="#000" opacity=".35"/>' % hexpts(238)
            + '<polygon points="%s" fill="url(#ch)"/>' % hexpts(238)
            + '<polygon points="%s" fill="#0C0D10"/>' % hexpts(220)
            + '<polygon points="%s" fill="url(#f)"/>' % hexpts(212)
            + '<g clip-path="url(#c)"><ellipse cx="256" cy="130" rx="260" ry="170" fill="url(#gl)"/>'
            + '<polygon points="86,408 426,408 426,470 86,470" fill="url(#b)"/></g>'
            + '<polygon points="%s" transform="translate(0 8)" fill="#000" opacity=".4"/>' % v
            + '<polygon points="%s" fill="url(#ch)"/>' % v
            + '<polygon points="208,150 304,150 256,252" fill="url(#b)"/>')
    return svg(d, body)


def emblem_lodos(b):
    # Art-deco arch (the lodos wind), crimson field, gold sunburst fan.
    arch = "M66 484 V236 A190 190 0 0 1 446 236 V484 Z"
    inner = "M86 466 V236 A170 170 0 0 1 426 236 V466 Z"
    rays = ""
    for i in range(9):
        a0, a1 = -84 + 21 * i, -84 + 21 * i + 9
        pts = []
        for r, a in ((68, a0), (232, a0 - 1.5), (232, a1 + 1.5), (68, a1)):
            t = math.radians(a - 90)
            pts.append("%s,%s" % (fmt(256 + r * math.cos(t)), fmt(438 + r * math.sin(t))))
        rays += '<polygon points="%s" fill="url(#go)"/>' % " ".join(pts)
    d = (CHROME + GOLD + field("f", b["accent"], 1.35, .55) + GLOSS
         + '<clipPath id="c"><path d="%s"/></clipPath>' % inner)
    body = ('<path d="%s" transform="translate(0 7)" fill="#000" opacity=".35"/>' % arch
            + '<path d="%s" fill="url(#go)"/>' % arch
            + '<path d="%s" fill="#3A0A0C"/>' % "M76 476 V236 A180 180 0 0 1 436 236 V476 Z"
            + '<path d="%s" fill="url(#f)"/>' % inner
            + '<g clip-path="url(#c)">' + rays
            + '<path d="M0 0H512V240C400 215 112 215 0 240Z" fill="url(#gl)"/>'
            + '<circle cx="256" cy="438" r="86" fill="url(#f)"/>'
            + '<path d="M170 438 A86 86 0 0 1 342 438" fill="none" stroke="url(#go)" stroke-width="7"/>'
            + '<path d="M196 438 A60 60 0 0 1 316 438 Z" fill="url(#go)"/>'
            + '<rect x="60" y="438" width="392" height="46" fill="url(#go)"/>'
            + '<rect x="60" y="452" width="392" height="5" fill="#3A0A0C"/>'
            + '<rect x="60" y="464" width="392" height="3" fill="#3A0A0C"/></g>')
    return svg(d, body)


# --- wave 10: the premium identity set (VEXRON ... NIGHTFORGE)
def emblem_vexron(b):
    # Angular shield with a chrome V chevron: aggressive hypercar geometry.
    shield = "M256 30 L444 96 V250 C444 372 366 448 256 490 C146 448 68 372 68 250 V96 Z"
    vee = "M140 150 L256 330 L372 150 L330 150 L256 270 L182 150 Z"
    d = (CHROME + field("f", b["paint"], 1.35, .40) + GLOSS
         + '<clipPath id="c"><path d="%s" %s/></clipPath>' % (shield, scaled(0, .9, 256, 260)))
    body = ('<path d="%s" transform="translate(0 7)" fill="#000" opacity=".35"/>' % shield
            + '<path d="%s" fill="url(#ch)"/>' % shield
            + '<path d="%s" fill="url(#f)" %s/>' % (shield, scaled(0, .93, 256, 260))
            + '<path d="%s" fill="none" stroke="url(#chd)" stroke-width="3" %s/>' % (shield, scaled(0, .86, 256, 260))
            + '<g clip-path="url(#c)"><path d="M0 0H512V230C400 200 112 200 0 230Z" fill="url(#gl)"/></g>'
            + '<path d="%s" transform="translate(0 6)" fill="#000" opacity=".3"/>' % vee
            + '<path d="%s" fill="url(#ch)"/>' % vee
            + '<path d="M150 398 H362" stroke="%s" stroke-width="6" stroke-linecap="round" opacity=".85"/>' % hexc(b["accent"]))
    return svg(d, body)


def emblem_blackridge(b):
    # Round muscle badge: a dark ridge line over a red sun.
    ring = "M256 26 A230 230 0 1 1 255.9 26 Z"
    ridge = "M70 338 L166 206 L226 280 L306 168 L392 300 L442 338 Z"
    d = (CHROME + field("f", b["paint"], 1.35, .45) + GLOSS
         + '<clipPath id="c"><circle cx="256" cy="256" r="204"/></clipPath>')
    body = ('<circle cx="256" cy="263" r="230" fill="#000" opacity=".35"/>'
            + '<circle cx="256" cy="256" r="230" fill="url(#ch)"/>'
            + '<circle cx="256" cy="256" r="206" fill="url(#f)"/>'
            + '<g clip-path="url(#c)">'
            + '<circle cx="330" cy="196" r="86" fill="%s"/>' % hexc(b["accent"])
            + '<path d="%s" fill="#10141C"/>' % ridge
            + '<path d="%s" fill="none" stroke="url(#chd)" stroke-width="4"/>' % ridge
            + '<path d="M0 0H512V240C400 215 112 215 0 240Z" fill="url(#gl)"/></g>'
            + '<circle cx="256" cy="256" r="206" fill="none" stroke="url(#chd)" stroke-width="3"/>'
            + '<path d="M156 420 H356" stroke="url(#ch)" stroke-width="6" stroke-linecap="round"/>')
    return svg(d, body)


def emblem_aerovane(b):
    # Winged vane in a roundel: the European exotic.
    wing = ("M104 252 Q176 226 256 262 Q336 226 408 252 Q336 288 256 280 Q176 288 104 252 Z")
    vane = "M256 118 L292 268 L256 244 L220 268 Z"
    d = (CHROME + GOLD + field("f", b["paint"], 1.4, .45) + GLOSS
         + '<clipPath id="c"><circle cx="256" cy="256" r="200"/></clipPath>')
    body = ('<circle cx="256" cy="263" r="226" fill="#000" opacity=".35"/>'
            + '<circle cx="256" cy="256" r="226" fill="url(#ch)"/>'
            + '<circle cx="256" cy="256" r="202" fill="url(#f)"/>'
            + '<g clip-path="url(#c)">'
            + '<path d="%s" transform="translate(0 6)" fill="#000" opacity=".28"/>' % wing
            + '<path d="%s" fill="url(#go)"/>' % wing
            + '<path d="%s" transform="translate(0 5)" fill="#000" opacity=".28"/>' % vane
            + '<path d="%s" fill="url(#ch)"/>' % vane
            + '<path d="M0 0H512V240C400 215 112 215 0 240Z" fill="url(#gl)"/></g>'
            + '<circle cx="256" cy="256" r="202" fill="none" stroke="url(#go)" stroke-width="3"/>')
    return svg(d, body)


def emblem_kairova(b):
    # Hexagon with a katana blade and a red disc: Japanese-inspired performance.
    hexa = "M256 34 L442 142 V370 L256 478 L70 370 V142 Z"
    blade = "M120 396 L348 110 L380 136 L152 422 Z"
    d = (CHROME + field("f", [0.92, 0.92, 0.90], 1.1, .55) + field("r", b["accent"], 1.35, .45) + GLOSS
         + '<clipPath id="hx"><path d="%s"/></clipPath>' % hexa)
    body = ('<path d="%s" transform="translate(0 7)" fill="#000" opacity=".35"/>' % hexa
            + '<path d="%s" fill="url(#ch)"/>' % hexa
            + '<path d="%s" fill="url(#f)" %s/>' % (hexa, scaled(0, .93, 256, 256))
            + '<circle cx="256" cy="256" r="118" fill="url(#r)" opacity=".9"/>'
            + '<path d="%s" transform="translate(0 6)" fill="#000" opacity=".3"/>' % blade
            + '<path d="%s" fill="url(#ch)"/>' % blade
            + '<path d="M96 420 L180 448 L196 414 L112 386 Z" fill="#15151A"/>'
            + '<g clip-path="url(#hx)"><path d="M0 0H512V230C400 200 112 200 0 230Z" fill="url(#gl)"/></g>')
    return svg(d, body)


def emblem_ravenholt(b):
    # Classic shield with a raven head: precision and luxury.
    shield = "M256 28 L448 88 V252 C448 382 360 460 256 492 C152 460 64 382 64 252 V88 Z"
    raven = ("M164 352 Q176 268 236 236 Q268 220 300 230 L344 206 L330 248 "
             "Q352 292 314 330 Q284 356 240 356 Z")
    beak = "M300 230 L344 206 L330 248 Z"
    eye = '<circle cx="262" cy="262" r="10" fill="%s"/>' % hexc(b["accent"])
    d = (CHROME + field("f", b["paint"], 1.35, .40) + GLOSS
         + '<clipPath id="c"><path d="%s" %s/></clipPath>' % (shield, scaled(0, .9, 256, 260)))
    body = ('<path d="%s" transform="translate(0 7)" fill="#000" opacity=".35"/>' % shield
            + '<path d="%s" fill="url(#ch)"/>' % shield
            + '<path d="%s" fill="url(#f)" %s/>' % (shield, scaled(0, .93, 256, 260))
            + '<g clip-path="url(#c)">'
            + '<path d="%s" transform="translate(0 5)" fill="#000" opacity=".3"/>' % raven
            + '<path d="%s" fill="url(#chd)"/>' % raven
            + '<path d="%s" fill="url(#ch)"/>' % beak
            + eye
            + '<path d="M0 0H512V230C400 200 112 200 0 230Z" fill="url(#gl)"/></g>'
            + '<path d="M152 420 H360" stroke="url(#ch)" stroke-width="6" stroke-linecap="round"/>')
    return svg(d, body)


def emblem_voltrone(b):
    # Electric roundel: a lightning bolt inside a ring.
    bolt = "M286 84 L172 282 H248 L222 428 L344 216 H266 Z"
    d = (CHROME + GOLD + field("f", b["paint"], 1.5, .35) + GLOSS
         + '<clipPath id="c"><circle cx="256" cy="256" r="198"/></clipPath>')
    body = ('<circle cx="256" cy="263" r="224" fill="#000" opacity=".35"/>'
            + '<circle cx="256" cy="256" r="224" fill="url(#ch)"/>'
            + '<circle cx="256" cy="256" r="200" fill="url(#f)"/>'
            + '<g clip-path="url(#c)">'
            + '<path d="%s" transform="translate(0 6)" fill="#000" opacity=".3"/>' % bolt
            + '<path d="%s" fill="url(#go)"/>' % bolt
            + '<path d="M0 0H512V240C400 215 112 215 0 240Z" fill="url(#gl)"/></g>'
            + '<circle cx="256" cy="256" r="200" fill="none" stroke="url(#go)" stroke-width="3"/>')
    return svg(d, body)


def emblem_nightforge(b):
    # Art-deco arch with an anvil and a forge flame: the heritage line.
    arch = "M66 484 V236 A190 190 0 0 1 446 236 V484 Z"
    inner = "M86 466 V236 A170 170 0 0 1 426 236 V466 Z"
    flame = ("M256 190 C276 222 300 240 297 272 C295 296 279 312 256 316 C233 312 217 296 "
             "215 272 C212 250 226 236 240 222 C240 236 248 244 256 246 C248 224 248 208 256 190 Z")
    anvil = "M158 340 H354 L332 372 H180 Z"
    stand = "M196 372 H316 L300 404 H212 Z"
    d = (CHROME + GOLD + field("f", b["accent"], 1.35, .55) + GLOSS
         + '<clipPath id="c"><path d="%s"/></clipPath>' % inner)
    body = ('<path d="%s" transform="translate(0 7)" fill="#000" opacity=".35"/>' % arch
            + '<path d="%s" fill="url(#go)"/>' % arch
            + '<path d="M76 476 V236 A180 180 0 0 1 436 236 V476 Z" fill="#241B15"/>'
            + '<path d="%s" fill="url(#f)"/>' % inner
            + '<g clip-path="url(#c)">'
            + '<path d="%s" transform="translate(0 4)" fill="#000" opacity=".3"/>' % flame
            + '<path d="%s" fill="url(#go)"/>' % flame
            + '<path d="%s" transform="translate(0 4)" fill="#000" opacity=".3"/>' % anvil
            + '<path d="%s" fill="url(#ch)"/>' % anvil
            + '<path d="%s" fill="url(#chd)"/>' % stand
            + '<path d="M0 0H512V240C400 215 112 215 0 240Z" fill="url(#gl)"/>'
            + '<rect x="60" y="438" width="392" height="46" fill="url(#go)"/>'
            + '<rect x="60" y="452" width="392" height="5" fill="#241B15"/>'
            + '<rect x="60" y="464" width="392" height="3" fill="#241B15"/></g>')
    return svg(d, body)


EMBLEMS = {"vexron": emblem_vexron, "blackridge": emblem_blackridge, "aerovane": emblem_aerovane,
           "kairova": emblem_kairova, "ravenholt": emblem_ravenholt, "voltrone": emblem_voltrone,
           "nightforge": emblem_nightforge}


# ================================================================ WORDMARKS
class Face:
    def __init__(self, name):
        self.f = TTFont(str(FONTS / name))
        self.gs = self.f.getGlyphSet()
        self.cmap = self.f.getBestCmap()
        self.upm = self.f["head"].unitsPerEm
        self.cap = self.f["OS/2"].sCapHeight
        self.xh = self.f["OS/2"].sxHeight

    def bounds(self, ch, xs=1.0):
        bp = BoundsPen(self.gs)
        self.gs[self.cmap[ord(ch)]].draw(bp)
        b = bp.bounds
        return (b[0] * xs, b[1], b[2] * xs, b[3])

    def stem(self, xs):
        b = self.bounds("I", xs)
        return b[2] - b[0]


def typeset(face, text, xs=1.0, skew=0.0, track=0, serifs=None, sw=2.4, sh=0.28):
    """Return (list of path-d, list of extra svg strings, advances) with y down, baseline 0, units = font units."""
    scale = 1000 / face.upm
    ds, extra, ox = [], [], 0.0
    stem = face.stem(xs) * scale
    for ch in text:
        gn = face.cmap[ord(ch)]
        sp = SVGPathPen(face.gs)
        tp = TransformPen(sp, (xs * scale, 0, skew * scale, -scale, ox, 0))
        face.gs[gn].draw(tp)
        ds.append(sp.getCommands())
        b = face.bounds(ch, xs)
        x0, x1 = ox + b[0] * scale, ox + b[2] * scale
        for pos in (serifs or {}).get(ch, []):
            vy, hx = pos[0], pos[1]
            cx = {"l": x0 + stem / 2, "r": x1 - stem / 2, "c": (x0 + x1) / 2, "L": x0 + stem * .65, "R": x1 - stem * .65}[hx]
            w, h = stem * sw, stem * sh
            y = -h if vy == "b" else -face.cap * scale
            ks = skew * (-(y + h / 2)) if skew else 0
            extra.append('<rect x="%s" y="%s" width="%s" height="%s"/>' % (fmt(cx - w / 2 + ks), fmt(y), fmt(w), fmt(h)))
        ox += face.gs[gn].width * xs * scale + track
    return ds, extra, ox - track


def pack(parts, bbox, pad=14, fill=LIGHT, extra_defs=""):
    x0, y0, x1, y1 = bbox
    vb = "%s %s %s %s" % (fmt(x0 - pad), fmt(y0 - pad), fmt(x1 - x0 + 2 * pad), fmt(y1 - y0 + 2 * pad))
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="%s" width="%s" height="%s"><defs>%s</defs>%s</svg>\n'
            % (vb, fmt(x1 - x0 + 2 * pad), fmt(y1 - y0 + 2 * pad), extra_defs, parts))


GOLDL = ('<linearGradient id="go" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFF0B8"/>'
         '<stop offset="1" stop-color="#E2A83A"/></linearGradient>')


def word_ardore(b):
    # Italian: wide, slanted, heavy; a gold stroke slashes underneath.
    f = Face("Manrope-ExtraBold.ttf")
    ds, ex, w = typeset(f, "ARDORE", xs=1.32, skew=0.21, track=70)
    cap = f.cap * 1000 / f.upm
    body = '<g fill="%s">%s</g>' % (LIGHT, "".join('<path d="%s"/>' % d for d in ds))
    body += '<path d="M%s %s L%s %s L%s %s L%s %s Z" fill="url(#go)"/>' % (
        fmt(-8), fmt(66), fmt(w + 8), fmt(66), fmt(w - 10), fmt(88), fmt(-30), fmt(88))
    return pack(body, (-30, -cap, w + 60, 88), extra_defs=GOLDL)


def word_ashcombe(b):
    # British engraved serif capitals, light, widely spaced, with hairline serifs.
    f = Face("Manrope-Medium.ttf")
    sr = {"A": ["bL", "bR"], "H": ["bl", "br", "tl", "tr"], "M": ["bl", "br", "tl", "tr"],
          "B": ["bl", "tl"], "E": ["bl", "tl"]}
    ds, ex, w = typeset(f, "ASHCOMBE", xs=1.0, track=210, serifs=sr, sw=2.9, sh=.22)
    cap = f.cap * 1000 / f.upm
    body = '<g fill="%s">%s%s</g>' % (LIGHT, "".join('<path d="%s"/>' % d for d in ds), "".join(ex))
    body += '<path d="M0 %s H%s" stroke="%s" stroke-width="3"/>' % (fmt(60), fmt(w), LIGHT)
    return pack(body, (0, -cap, w, 60), pad=16)


def word_gallatin(b):
    # American bold block letters: Anton, condensed heavy, stretched wide, with a red bar underneath.
    f = Face("Anton-Regular.ttf")
    ds, ex, w = typeset(f, "GALLATIN", xs=1.30, track=60)
    cap = f.cap * 1000 / f.upm
    body = '<g fill="%s">%s</g>' % (LIGHT, "".join('<path d="%s"/>' % d for d in ds))
    body += '<rect x="0" y="34" width="%s" height="22" fill="#E02E28"/>' % fmt(w)
    return pack(body, (0, -cap, w, 56), pad=14)


# --- hand-drawn stroke letters (cap height 100, stroke 18)
SHIN = {
    "S": ("M61 9 H19 L9 19 V38 L19 50 H51 L61 62 V81 L51 91 H9", 70),
    "H": ("M9 9 V91 M61 9 V91 M9 50 H61", 70),
    "I": ("M9 9 V91", 18),
    "N": ("M9 91 V9 L61 91 V9", 70),
    "R": ("M9 91 V9 H47 L61 23 V38 L47 52 H9 M36 52 L61 91", 70),
    "Y": ("M9 9 L35 52 L61 9 M35 52 V91", 70),
    "U": ("M9 9 V77 L23 91 H47 L61 77 V9", 70),
}


def word_shinryu(b):
    gap, x, parts = 26, 0.0, []
    for ch in "SHINRYU":
        d, w = SHIN[ch]
        parts.append('<path d="%s" transform="translate(%s 0)"/>' % (d, fmt(x)))
        x += w + gap
    total = x - gap + 9
    body = ('<g fill="none" stroke="%s" stroke-width="18" stroke-linejoin="miter" stroke-miterlimit="2">%s</g>'
            % (LIGHT, "".join(parts))
            + '<path d="M-44 100 L-16 0 L-2 0 L-30 100 Z" fill="%s"/>' % hexc(b["accent"], 1.15)
            + '<path d="M-72 100 L-50 22 L-40 22 L-62 100 Z" fill="%s" opacity=".6"/>' % hexc(b["accent"], 1.15))
    return pack(body, (-72, 0, total, 100), pad=8)


def word_marigny(b):
    # French rounded modern: lowercase geometric, soft corners, yellow dot.
    f = Face("Manrope-Bold.ttf")
    word = "marıgny"  # dotless i, dot drawn in accent below
    ds, ex, w = typeset(f, word, xs=1.02, track=14)
    scale = 1000 / f.upm
    # x position of the dotless i
    ox = 0.0
    dot = ""
    for ch in word:
        if ch == "ı":
            b0 = f.bounds(ch, 1.02)
            cx = ox + (b0[0] + b0[2]) / 2 * scale
            dot = '<circle cx="%s" cy="%s" r="%s" fill="%s"/>' % (fmt(cx), fmt(-(f.xh * scale + 150)), fmt(64), hexc(b["accent"], 1.05))
        ox += f.gs[f.cmap[ord(ch)]].width * 1.02 * scale + 14
    body = ('<g fill="%s" stroke="%s" stroke-width="30" stroke-linejoin="round">%s</g>'
            % (LIGHT, LIGHT, "".join('<path d="%s"/>' % d for d in ds)) + dot)
    xh = f.xh * scale
    return pack(body, (-8, -(xh + 214), w + 8, 230), pad=16)


def word_vossberg(b):
    # German strict grotesk: uppercase, even, tracked, blue rule.
    f = Face("Manrope-Bold.ttf")
    ds, ex, w = typeset(f, "VOSSBERG", xs=1.0, track=120)
    cap = f.cap * 1000 / f.upm
    body = ('<g fill="%s">%s</g>' % (LIGHT, "".join('<path d="%s"/>' % d for d in ds))
            + '<rect x="0" y="62" width="%s" height="15" fill="%s"/>' % (fmt(w), hexc(b["accent"], 1.1)))
    return pack(body, (0, -cap, w, 77), pad=14)


# --- Lodos: art-deco monoline caps (stroke 16), hairline bar through the O, long foot on the L
LODOS = {
    "L": ('<path d="M8 8 V92 H78"/>', 78),
    "O": ('<ellipse cx="38" cy="50" rx="30" ry="42"/>', 76),
    "D": ('<path d="M8 8 H30 A42 42 0 0 1 30 92 H8 Z"/>', 72),
    "S": ('<path d="M62 25 C58 6 14 4 14 28 C14 52 62 48 62 72 C62 96 16 94 12 75"/>', 74),
}


def word_lodos(b):
    gap, x, parts, bars = 22, 0.0, [], []
    for ch in "LODOS":
        d, w = LODOS[ch]
        parts.append('<g transform="translate(%s 0)">%s</g>' % (fmt(x), d))
        if ch == "O":
            bars.append('<path d="M%s 50 H%s" transform="translate(%s 0)"/>' % (6, 70, fmt(x)))
        x += w + gap
    total = x - gap
    body = ('<g fill="none" stroke="%s" stroke-width="16" stroke-linejoin="miter">%s</g>' % (LIGHT, "".join(parts))
            + '<g fill="none" stroke="#14161A" stroke-width="5">%s</g>' % "".join(bars)
            + '<path d="M-6 120 H%s" stroke="url(#go)" stroke-width="3"/>' % fmt(total + 6)
            + '<path d="M-6 130 H%s" stroke="url(#go)" stroke-width="3"/>' % fmt(total + 6))
    # the dark bar is a cut line: draw it as a thin gap by using the page colour is wrong on transparent UI, so
    # use hairlines in the light colour instead.
    body = body.replace('stroke="#14161A" stroke-width="5"', 'stroke="%s" stroke-width="4"' % hexc(b["accent"], 1.2))
    return pack(body, (-6, 0, total + 6, 130), pad=10, extra_defs=GOLDL)


# --- wave 10 wordmarks: one typographic voice per maker
def word_std(text, font_file, xs=1.0, track=80, skew=0.0, extra=""):
    """Typeset text and wrap it with an optional decorative layer (extra may use {W} = text width)."""
    f = Face(font_file)
    ds, ex, w = typeset(f, text, xs=xs, skew=skew, track=track)
    cap = f.cap * 1000 / f.upm
    body = '<g fill="%s">%s%s</g>' % (LIGHT, "".join('<path d="%s"/>' % d for d in ds), "".join(ex))
    body += extra.replace("{W}", fmt(w))
    return pack(body, (0, -cap, w, 64), pad=18, extra_defs=GOLDL)


def word_vexron(b):
    # Wide, slanted, aggressive; a chrome chevron under the name.
    return word_std("VEXRON", "Manrope-ExtraBold.ttf", xs=1.32, track=60, skew=0.12,
                    extra='<path d="M-8 64 L{W} 64 L{W} 82 L-8 82 Z" fill="%s"/>'
                          '<path d="M-8 64 L72 64 L52 82 L-28 82 Z" fill="url(#go)"/>' % hexc(b["accent"]))


def word_blackridge(b):
    # Heavy condensed American slab with a red rule.
    return word_std("BLACKRIDGE", "Anton-Regular.ttf", xs=1.16, track=40,
                    extra='<rect x="0" y="40" width="{W}" height="20" fill="%s"/>' % hexc(b["accent"]))


def word_aerovane(b):
    # Italian wide caps, gold slash beneath.
    return word_std("AEROVANE", "Manrope-ExtraBold.ttf", xs=1.30, track=90,
                    extra='<path d="M-8 68 L{W} 68 L{W} 88 L-30 88 Z" fill="url(#go)"/>')


def word_kairova(b):
    # Sharp modern caps with a red blade stroke.
    return word_std("KAIROVA", "Manrope-ExtraBold.ttf", xs=1.22, track=120,
                    extra='<path d="M-6 66 L{W} 66 L{W} 78 L-6 78 Z" fill="%s"/>' % hexc(b["accent"]))


def word_ravenholt(b):
    # British engraved capitals: light, very widely spaced, hairline.
    return word_std("RAVENHOLT", "Manrope-Medium.ttf", xs=1.0, track=180,
                    extra='<path d="M0 58 H{W}" stroke="%s" stroke-width="3"/>' % LIGHT)


def word_voltrone(b):
    # Electric modern caps with a bolt notch under the name.
    return word_std("VOLTRONE", "Manrope-ExtraBold.ttf", xs=1.08, track=90,
                    extra='<path d="M-6 66 H{W} V80 H-6 Z" fill="%s"/>'
                          '<path d="M{W} 66 L{W} 80 L180 80 L150 66 Z" fill="url(#go)"/>' % hexc(b["accent"]))


def word_nightforge(b):
    # Art-deco heritage: condensed caps between two rules.
    return word_std("NIGHTFORGE", "Anton-Regular.ttf", xs=1.04, track=70,
                    extra='<rect x="0" y="44" width="{W}" height="4" fill="url(#go)"/>'
                          '<rect x="0" y="58" width="{W}" height="8" fill="url(#go)"/>')


WORDS = {"vexron": word_vexron, "blackridge": word_blackridge, "aerovane": word_aerovane,
         "kairova": word_kairova, "ravenholt": word_ravenholt, "voltrone": word_voltrone,
         "nightforge": word_nightforge}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    brands = load_brands()
    for bid, b in brands.items():
        (OUT / ("%s_emblem.svg" % bid)).write_text(EMBLEMS[bid](b), encoding="utf-8")
        (OUT / ("%s_wordmark.svg" % bid)).write_text(WORDS[bid](b), encoding="utf-8")
        print("wrote", bid)
    assert len(brands) == 7, brands.keys()


if __name__ == "__main__":
    main()
