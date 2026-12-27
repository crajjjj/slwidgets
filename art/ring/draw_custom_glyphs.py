"""Hand-drawn SVG glyphs for the icon sets game-icons has nothing usable for.

    python art/ring/draw_custom_glyphs.py     # rewrites the hand-drawn files in art/ring/glyphs

Each file has the shape of a game-icons file (512 viewBox, background square
first, white glyph after) so build_icons.py loads them like any other glyph.
Evenodd fill makes the inner shapes holes. The glyphs: vulva, anus, ovum,
belly (pregnant torso), sperm, sun-simple, snowflake-simple, the hair
stages pubic-0..5, armpit-0..6 and hair-0..8 (head hair), the clothes on
hangers modesty-0..7, top-0..4 and bottom-0..4, blood (a splatter), wound
(three claw slashes), goblet (with a drop falling into it) and the badges dots-1..4.
"""
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
GI = os.path.join(HERE, "glyphs")

HEAD = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512"><path d="M0 0h512v512H0z"/>'
TAIL = "</svg>"


def circle(cx, cy, r):
    return f"M{cx - r},{cy} a{r},{r} 0 1 0 {2 * r},0 a{r},{r} 0 1 0 {-2 * r},0 Z "


def almond(cx, cy, half_h, bulge_r):
    """Vesica piscis: two arcs of radius bulge_r meeting at top and bottom."""
    top, bot = cy - half_h, cy + half_h
    return f"M{cx},{top} A{bulge_r},{bulge_r} 0 0 1 {cx},{bot} A{bulge_r},{bulge_r} 0 0 1 {cx},{top} Z "


def capsule(cx, cy, length, width, angle_deg):
    a = math.radians(angle_deg)
    dx, dy = math.cos(a), math.sin(a)
    nx, ny = -dy, dx
    hl, hw = length / 2, width / 2
    p = [
        (cx - dx * hl + nx * hw, cy - dy * hl + ny * hw),
        (cx + dx * hl + nx * hw, cy + dy * hl + ny * hw),
        (cx + dx * hl - nx * hw, cy + dy * hl - ny * hw),
        (cx - dx * hl - nx * hw, cy - dy * hl - ny * hw),
    ]
    rect = "M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in p) + " Z "
    return rect + circle(cx - dx * hl, cy - dy * hl, hw) + circle(cx + dx * hl, cy + dy * hl, hw)


def drop(cx, cy, r):
    return (f"M{cx},{cy - 2.2 * r} C{cx + 0.1 * r},{cy - 1.4 * r} {cx + r},{cy - 0.9 * r} {cx + r},{cy} "
            f"a{r},{r} 0 1 1 {-2 * r},0 C{cx - r},{cy - 0.9 * r} {cx - 0.1 * r},{cy - 1.4 * r} {cx},{cy - 2.2 * r} Z ")


def svg(paths):
    """paths: list of (d, evenodd)"""
    body = "".join(f'<path fill="#fff"{" fill-rule=\"evenodd\"" if eo else ""} d="{d}"/>' for d, eo in paths)
    return HEAD + body + TAIL


def write(name, paths):
    with open(os.path.join(GI, name + ".svg"), "w", encoding="utf-8") as f:
        f.write(svg(paths))
    print("wrote", name)


# --- vulva: a wide almond (outer labia), a narrower almond hole (inner labia /
# slit) and a round hole at the top (clitoris); a second thin almond hole
# inside the slit keeps a visible line once the glyph is filled
outer = almond(256, 262, 222, 260)
inner = almond(256, 290, 150, 420)
inner_line = almond(256, 300, 110, 2600)
clit = circle(256, 128, 22)
write("vulva", [(outer + inner + clit, True), (inner_line, False)])

# --- anus: a ring nearly filling the box, an asterisk of four lines through its
# center (the user's reference, 2026-10-27: inner ring + asterisk inside the
# icon's own progress ring; the asterisk spans about 0.58 of the hole, the
# strokes match the progress ring's weight at bar size)
ring_out, ring_w = 250, 46
ring = circle(256, 256, ring_out) + circle(256, 256, ring_out - ring_w)
arm = int((ring_out - ring_w) * 0.58)
star = "".join(capsule(256, 256, 2 * arm, int(ring_w * 0.9), i * 45) for i in range(4))
write("anus", [(ring, True), (star, False)])

# --- ovum: a cell with a nucleus hole and a corona of dots
cell = circle(256, 256, 118) + circle(256, 256, 40)
corona = ""
for i in range(14):
    ang = i * (360 / 14)
    corona += circle(256 + 182 * math.cos(math.radians(ang)), 256 + 182 * math.sin(math.radians(ang)), 20)
write("ovum", [(cell, True), (corona, False)])

# --- belly: side profile of a female torso, neck to thigh, with a round swollen
# belly and a navel hole; three drops under the belly for "inflation"
torso = ("M150,16 L222,16 "
         "C222,60 236,86 262,96 "          # neck into the chest
         "C318,100 336,150 300,172 "       # breast
         "C372,186 452,246 448,330 "       # belly, out and down
         "C444,406 390,452 316,452 "       # under the belly
         "L316,496 L150,496 Z ")           # thigh / hip down the back
navel = circle(416, 326, 15)
drops = drop(360, 490, 13) + drop(410, 478, 11) + drop(452, 462, 9)
write("belly", [(torso + navel, True), (drops, False)])


# --- sperm cells: an oval head and a wavy tail (stroked, round caps). A stroke
# is fine here: the glyph pipeline only reads the rendered alpha.
def sperm(cx, cy, scale, angle_deg, tail_w=40):
    """One cell, head at (cx, cy), swimming toward angle_deg (0 = right)."""
    hx, hy = 78 * scale, 56 * scale
    tail = (f"M{-hx * 0.8:.0f},0 C{-hx * 2.2:.0f},{-hy * 1.8:.0f} {-hx * 3.0:.0f},{hy * 1.8:.0f} "
            f"{-hx * 4.3:.0f},{-hy * 0.6:.0f} S{-hx * 6.0:.0f},{hy * 1.2:.0f} {-hx * 6.6:.0f},{hy * 0.2:.0f}")
    return (f'<g transform="translate({cx},{cy}) rotate({angle_deg})">'
            f'<ellipse fill="#fff" cx="0" cy="0" rx="{hx:.0f}" ry="{hy:.0f}"/>'
            f'<path fill="none" stroke="#fff" stroke-width="{tail_w * scale:.0f}" stroke-linecap="round" d="{tail}"/>'
            f'</g>')


def write_raw(name, inner):
    with open(os.path.join(GI, name + ".svg"), "w", encoding="utf-8") as f:
        f.write(HEAD + inner + TAIL)
    print("wrote", name)


# one big cell, diagonal, for "inflation"
write_raw("sperm", sperm(372, 160, 1.0, -35))

# --- sun: a disc with twelve rays, long and short alternating
sun_parts = circle(256, 256, 96)
for i in range(12):
    ang = i * 30
    long = (i % 2 == 0)
    r_mid = 190 if long else 172
    length = 90 if long else 54
    sun_parts += capsule(256 + r_mid * math.cos(math.radians(ang)), 256 + r_mid * math.sin(math.radians(ang)), length, 30, ang)
write("sun-simple", [(sun_parts, False)])

# --- snowflake: six arms, each with a pair of branches and a tip dot
flake = circle(256, 256, 30)
for i in range(6):
    ang = i * 60
    a = math.radians(ang)
    flake += capsule(256 + 118 * math.cos(a), 256 + 118 * math.sin(a), 236, 28, ang)
    for side in (-1, 1):
        bang = ang + side * 55
        bx = 256 + 150 * math.cos(a) + 42 * math.cos(math.radians(bang))
        by = 256 + 150 * math.sin(a) + 42 * math.sin(math.radians(bang))
        flake += capsule(bx, by, 84, 24, bang)
    flake += circle(256 + 236 * math.cos(a), 256 + 236 * math.sin(a), 20)
write("snowflake-simple", [(flake, False)])


# --- hair (3.4.0): one glyph per SPH stage, from the user's references (hip
# brackets around a Y that grows into a filled triangle; a raised arm with the
# hollow filling up; a razor and sparkles when shaved). Strokes at weight B of
# the drafts (x1.4): the thin reference lines vanished at the 40 px bar size.
# build_icons draws these full and lets the ring alone show the stage.
HAIR_K = 1.4


def hstroke(d, w, extra=""):
    return (f'<path fill="none" stroke="#fff" stroke-width="{w * HAIR_K:.0f}" stroke-linecap="round" '
            f'stroke-linejoin="round"{extra} d="{d}"/>')


def hpoly(points, w=20, extra=""):
    d = "M" + " L".join(f"{x:.0f},{y:.0f}" for x, y in points) + " Z"
    return f'<path fill="#fff" stroke="#fff" stroke-width="{w * HAIR_K:.0f}" stroke-linejoin="round"{extra} d="{d}"/>'


def razor(cx, cy, s=1.0):
    """A silhouette: the rounded head with the blade line as a hole, a handle."""
    head_w, head_h, r = 120 * s, 46 * s, 12 * s
    x, y = cx - head_w / 2, cy - head_h
    head = (f"M{x + r:.0f},{y:.0f} h{head_w - 2 * r:.0f} a{r:.0f},{r:.0f} 0 0 1 {r:.0f},{r:.0f} v{head_h - 2 * r:.0f} "
            f"a{r:.0f},{r:.0f} 0 0 1 {-r:.0f},{r:.0f} h{-(head_w - 2 * r):.0f} a{r:.0f},{r:.0f} 0 0 1 {-r:.0f},{-r:.0f} "
            f"v{-(head_h - 2 * r):.0f} a{r:.0f},{r:.0f} 0 0 1 {r:.0f},{-r:.0f} Z ")
    slot = f"M{x + 10 * s:.0f},{cy - head_h / 2 - 4 * s:.0f} h{head_w - 20 * s:.0f} v{8 * s:.0f} h{-(head_w - 20 * s):.0f} Z "
    out = f'<path fill="#fff" fill-rule="evenodd" d="{head}{slot}"/>'
    out += hpoly([(cx - 17 * s, cy), (cx + 17 * s, cy), (cx + 13 * s, cy + 96 * s), (cx - 13 * s, cy + 96 * s)], 8 * s)
    return out


def sparkle(cx, cy, s=1.0):
    return hstroke(f"M{cx - 20 * s:.0f},{cy} L{cx + 20 * s:.0f},{cy} M{cx},{cy - 20 * s:.0f} L{cx},{cy + 20 * s:.0f}", 12 * s)


def hip_brackets():
    out = ""
    for side in (-1, 1):
        x_in = 256 + side * 128
        x_ctl = 256 + side * 214
        out += hstroke(f"M{x_in},62 Q{x_ctl},256 {x_in},450", 34)
    return out


def bush(w, h, y_top, tufts=False):
    """A filled triangle, point down; tufts: three small ones on the top edge."""
    l, r = 256 - w / 2, 256 + w / 2
    apex = (256, y_top + h)
    parts = hpoly([(l, y_top), (r, y_top), apex])
    if tufts:
        for dx in (-76, 0, 76):
            x = 256 + dx
            parts += hpoly([(x - 16, y_top + 4), (x + 16, y_top + 4), (x, y_top - 26)], 10)
    return parts, apex[1]


def cleft_stem(apex_y):
    return hstroke(f"M256,{apex_y:.0f} L256,404", 26)


def cleft_y(w=22):
    return hstroke("M196,232 L256,300 L316,232", w)


PUBIC_STAGES = [
    lambda: cleft_y() + cleft_stem(300) + razor(332, 340, 0.82) + sparkle(184, 350, 0.9),
    lambda: cleft_y(26) + cleft_stem(300) + hpoly([(201, 236), (311, 236), (256, 300)], 0, ' fill-opacity="0.42"'),
    lambda: (lambda p: p[0] + cleft_stem(p[1]))(bush(120, 72, 232)),
    lambda: (lambda p: p[0] + cleft_stem(p[1]))(bush(172, 100, 218)),
    lambda: (lambda p: p[0] + cleft_stem(p[1]))(bush(226, 128, 204)),
    lambda: (lambda p: p[0] + cleft_stem(p[1]))(bush(258, 144, 196, tufts=True)),
]
for i, make in enumerate(PUBIC_STAGES):
    write_raw(f"pubic-{i}", hip_brackets() + make())


def raised_arm():
    # the arm across the top, the torso down the right, the armpit curve between
    return hstroke("M80,64 L360,64 L360,340 L286,340 L250,156 Q244,122 204,122 L80,122 Z", 30)


def strand(x0, y0, length, lean, wave, w=24):
    c1 = (x0 + lean * 0.2 + wave, y0 + length * 0.35)
    c2 = (x0 + lean * 0.8 - wave, y0 + length * 0.7)
    return hstroke(f"M{x0:.0f},{y0:.0f} C{c1[0]:.0f},{c1[1]:.0f} {c2[0]:.0f},{c2[1]:.0f} {x0 + lean:.0f},{y0 + length:.0f}", w)


def strands(n, length, wave, spread, w=24):
    """n strands hanging from the arm's inner edge, fanning out as they lengthen."""
    xs = [128 + i * (92 / max(n - 1, 1)) for i in range(n)]
    out = ""
    for i, x in enumerate(xs):
        lean = (i - (n - 1) / 2) * spread
        out += strand(x, 150, length, lean, wave * (1 if i % 2 else -1), w)
    return out


ARMPIT_STAGES = [
    lambda: razor(148, 236, 0.9) + sparkle(228, 172, 0.9) + sparkle(104, 170, 0.7),
    lambda: '<ellipse fill="#fff" fill-opacity="0.42" cx="176" cy="168" rx="56" ry="26"/>',
    lambda: "".join(f'<circle fill="#fff" cx="{x}" cy="162" r="13"/>' for x in (128, 160, 192, 220)),
    lambda: strands(4, 42, 0, 6),
    lambda: strands(5, 78, 6, 9),
    lambda: strands(5, 118, 14, 12),
    lambda: strands(5, 140, 14, 13, 26),
]
for i, make in enumerate(ARMPIT_STAGES):
    write_raw(f"armpit-{i}", raised_arm() + make())


# --- head hair (4.0.6): one glyph per length, drawn full like the body hair. A
# head and shoulders in outline, a translucent body vanished into the plate of
# the diamond style; the hair solid, with a gap cut around it (a mask) so it
# stays apart from the shoulders behind it.
FACE = "M256,46 C304,46 324,86 324,128 C324,176 292,214 256,214 C220,214 188,176 188,128 C188,86 208,46 256,46 Z"
JAW = "M190,140 C190,180 222,214 256,214 C290,214 322,180 322,140"
SHOULDERS = "M78,486 L78,372 C78,306 134,288 206,262 M434,486 L434,372 C434,306 378,288 306,262"
CROP = ("M172,142 C160,66 194,20 256,20 C318,20 352,66 340,142 C326,140 324,122 318,108 C300,92 280,90 256,90 "
        "C232,90 212,92 194,108 C188,122 186,140 172,142 Z")


def locks(y, outer, inner, wave=0):
    """Parted hair down to y, between the edges outer and inner down there."""
    x, m = 158, (150 + y) / 2

    def r(v):
        return 512 - v
    return (f"M256,14 C190,14 {x},66 {x},136 C{x},{m:.0f} {outer - wave},{m + 10:.0f} {outer},{y} "
            f"Q{(outer + inner) / 2:.0f},{y + 24} {inner},{y - 4} C{inner - 2},{m + 10:.0f} 200,{m:.0f} 200,142 "
            f"C204,118 236,106 256,76 C276,106 308,118 312,142 C312,{m:.0f} {r(inner - 2)},{m + 10:.0f} {r(inner)},{y - 4} "
            f"Q{r((outer + inner) / 2):.0f},{y + 24} {r(outer)},{y} C{r(outer - wave)},{m + 10:.0f} {r(x)},{m:.0f} {r(x)},136 "
            f"C{r(x)},66 322,14 256,14 Z")


def haired(d, shoulders=True):
    body = hstroke(FACE, 20) + (hstroke(SHOULDERS, 20) if shoulders else "")
    return (f'<mask id="m" maskUnits="userSpaceOnUse" x="0" y="0" width="512" height="512"><path fill="#fff" d="M-9-9h530v530h-530z"/>'
            f'<path fill="#000" stroke="#000" stroke-width="40" stroke-linejoin="round" d="{d}"/></mask>'
            f'<g mask="url(#m)">{body}</g><path fill="#fff" d="{d}"/>')


def stubble():
    out = ""
    for k, n in ((0.98, 6), (0.52, 3)):
        for i in range(n):
            a = math.radians(205 + 130 * i / (n - 1))
            out += f'<circle fill="#fff" cx="{256 + 62 * k * math.cos(a):.0f}" cy="{128 + 74 * k * math.sin(a):.0f}" r="15"/>'
    return out


HAIR_STAGES = [
    lambda: hstroke(FACE, 20) + hstroke(SHOULDERS, 20) + sparkle(372, 64, 1.1) + sparkle(420, 122, 0.7),
    lambda: hstroke(JAW, 20) + hstroke(SHOULDERS, 20) + stubble(),
    lambda: haired(CROP),
    lambda: haired(locks(196, 152, 190)),
    lambda: haired(locks(248, 150, 196)),
    lambda: haired(locks(312, 146, 204)),
    lambda: haired(locks(376, 134, 212)),
    lambda: haired(locks(436, 112, 218)),
    lambda: haired(locks(484, 62, 226, 14), shoulders=False),
]
for i, make in enumerate(HAIR_STAGES):
    write_raw(f"hair-{i}", make())


# --- modesty (4.0.6, Advanced Nudity Detection): clothes on a hanger, a glyph
# per rank, drawn full. Each rank wears less, the last hangs empty: a whole
# outfit, a top on the same hanger, a skirt on one with clips. The cloth is
# solid with a gap cut around it (a mask), so the hanger behind stays apart.
HOOK = "M256,92 C256,70 288,66 288,42 C288,20 262,10 242,20 C232,26 226,34 226,44"
ARMS = "M256,92 L92,176 M256,92 L420,176"
CLIPBAR = "M96,120 L416,120"


def mirrored(points):
    """A closed outline from its right half, top to bottom."""
    pts = points + [(512 - x, y) for x, y in reversed(points)]
    return "M" + " L".join(f"{x:.0f},{y:.0f}" for x, y in pts) + " Z"


def hung(cloth, back, w=22, gap=44):
    """cloth: outlines, solid. back: strokes behind it, kept off it by a gap."""
    d = " ".join(cloth)
    return (f'<mask id="m" maskUnits="userSpaceOnUse" x="0" y="0" width="512" height="512"><path fill="#fff" d="M-9-9h530v530h-530z"/>'
            f'<path fill="#000" stroke="#000" stroke-width="{gap}" stroke-linejoin="round" d="{d}"/></mask>'
            f'<g mask="url(#m)">{hstroke(back, w)}</g>'
            f'<path fill="#fff" stroke="#fff" stroke-width="12" stroke-linejoin="round" d="{d}"/>')


def straps(y, x0=316, x1=330):
    return hstroke(f"M{x0},126 L{x1},{y} M{512 - x0},126 L{512 - x1},{y}", 16)


SLEEVE_L = mirrored([(256, 150), (300, 100), (372, 128), (462, 372), (398, 398), (350, 236), (342, 300), (424, 496)])
SLEEVE_S = mirrored([(256, 150), (300, 100), (372, 128), (430, 222), (372, 256), (348, 214), (336, 290), (408, 496)])
KNEE = mirrored([(256, 176), (298, 106), (346, 122), (340, 214), (322, 268), (398, 440)])
SHORT = mirrored([(256, 214), (334, 178), (338, 232), (320, 276), (384, 384)])
SLIP = mirrored([(256, 226), (334, 188), (334, 240), (326, 276), (344, 338)])
BAND = mirrored([(256, 206), (340, 196), (340, 244), (256, 250)])
HANGER = "M256,92 L436,212 C452,224 446,242 428,242 L84,242 C66,242 60,224 76,212 Z"
# folded over the hanger's bar, a long end in front and a short one behind
SCARF = ["M150,196 L236,196 L236,426 L214,402 L193,426 L172,402 L150,426 Z", "M260,196 L322,196 L322,338 L302,316 L281,338 L260,316 Z"]


def lowered(glyph, dy, k=1.0):
    """What is small moves down to the middle, and grows a little."""
    return f'<g transform="translate({256 - 256 * k:.0f} {dy}) scale({k})">{glyph}</g>'


def empty(d, more=""):
    return lowered(hstroke(d, 28) + more, 122) + sparkle(412, 128, 1.1) + sparkle(116, 178, 0.7)


MODESTY_STAGES = [
    lambda: hung([SLEEVE_L], HOOK),
    lambda: hung([SLEEVE_S], HOOK),
    lambda: hung([KNEE], HOOK + ARMS),
    lambda: lowered(hung([SHORT], HOOK + ARMS) + straps(182), 40),
    lambda: lowered(hung([SLIP], HOOK + ARMS) + straps(190), 50, 1.1),
    lambda: lowered(hung([BAND], HOOK + ARMS) + straps(198), 90, 1.15),
    lambda: lowered(hung(SCARF, HOOK + HANGER, 22, 36), 40),
    lambda: empty(HOOK + HANGER),
]
SHIRT_L = mirrored([(256, 150), (300, 100), (372, 128), (462, 372), (398, 398), (350, 236), (350, 420)])
SHIRT_S = mirrored([(256, 178), (300, 104), (372, 128), (430, 222), (372, 256), (346, 214), (344, 380)])
TOP_STAGES = [
    lambda: hung([SHIRT_L], HOOK),
    lambda: hung([SHIRT_S], HOOK),
    lambda: lowered(hung([BAND], HOOK + ARMS) + straps(198), 90, 1.15),
    lambda: lowered(hung(SCARF, HOOK + HANGER, 22, 36), 40),
    lambda: empty(HOOK + HANGER),
]


def clips(y=120):
    return "".join(f'<rect fill="#fff" x="{x - 22}" y="{y - 26}" width="44" height="72" rx="8"/>' for x in (136, 376))


def skirt(hem, flare):
    return mirrored([(372, 178), (386, 214), (flare, hem)])


BOTTOM_STAGES = [
    lambda: hung([skirt(496, 448)], HOOK + CLIPBAR) + clips(),
    lambda: hung([skirt(392, 428)], HOOK + CLIPBAR) + clips(),
    lambda: lowered(hung([skirt(286, 408)], HOOK + CLIPBAR) + clips(), 80),
    lambda: lowered(hung([mirrored([(372, 178), (374, 206)])], HOOK + CLIPBAR) + clips(), 110),
    lambda: empty(HOOK + CLIPBAR, clips()),
]
for prefix, stages in (("modesty", MODESTY_STAGES), ("top", TOP_STAGES), ("bottom", BOTTOM_STAGES)):
    for i, make in enumerate(stages):
        write_raw(f"{prefix}-{i}", make())


# --- blood: a splatter, an uneven blot of overlapping discs with tapered spikes
# of uneven length and a few loose drops, so it reads apart from the wetness
# droplets and the pee splash (ball-tipped arms around a disc read as a germ).
# Every shape is its own path: the pieces overlap, and one path of mixed
# windings would punch holes where they do.
def spike(cx, cy, ang_deg, r0, r1, half_w, tip_r=7):
    a = math.radians(ang_deg)
    dx, dy = math.cos(a), math.sin(a)
    nx, ny = -dy, dx
    bx, by = cx + dx * r0, cy + dy * r0
    tx, ty = cx + dx * r1, cy + dy * r1
    tri = (f"M{bx + nx * half_w:.1f},{by + ny * half_w:.1f} L{tx + nx * tip_r:.1f},{ty + ny * tip_r:.1f} "
           f"L{tx - nx * tip_r:.1f},{ty - ny * tip_r:.1f} L{bx - nx * half_w:.1f},{by - ny * half_w:.1f} Z ")
    return [tri, circle(round(tx), round(ty), tip_r)]


def blood():
    cx, cy = 256, 256
    parts = [circle(250, 266, 96), circle(212, 222, 70), circle(300, 300, 78), circle(310, 214, 52),
             circle(196, 314, 50), circle(262, 196, 48)]
    # (angle, tip distance, base half-width)
    for ang, reach, w in [(-112, 196, 30), (-74, 150, 18), (-34, 226, 34), (4, 160, 20), (58, 214, 32),
                          (96, 146, 18), (134, 192, 26), (176, 222, 34), (226, 150, 20)]:
        parts += spike(cx, cy, ang, 70, reach, w)
    # (angle, distance, radius): the loose drops
    for ang, dist, r in [(-92, 222, 14), (-56, 196, 20), (24, 210, 11), (34, 186, 16), (80, 206, 22),
                         (112, 222, 10), (156, 210, 15), (204, 196, 19), (248, 214, 12)]:
        a = math.radians(ang)
        parts.append(circle(round(cx + math.cos(a) * dist), round(cy + math.sin(a) * dist), r))
    return [(d, False) for d in parts]


write("blood", blood())


# --- wound: three claw slashes, upper right to lower left, each a curved
# stroke that tapers to a point at both ends; the middle one is the longest
def slash(cx, cy, length, half_w, angle_deg, bend, n=32):
    a = math.radians(angle_deg)
    dx, dy = math.cos(a), math.sin(a)
    nx, ny = -dy, dx
    x0, y0 = cx - dx * length / 2, cy - dy * length / 2
    x1, y1 = cx + dx * length / 2, cy + dy * length / 2
    qx, qy = cx + nx * bend, cy + ny * bend
    left, right = [], []
    for i in range(n + 1):
        t = i / n
        # quadratic bezier point and its tangent
        px = (1 - t) ** 2 * x0 + 2 * (1 - t) * t * qx + t * t * x1
        py = (1 - t) ** 2 * y0 + 2 * (1 - t) * t * qy + t * t * y1
        tx = 2 * (1 - t) * (qx - x0) + 2 * t * (x1 - qx)
        ty = 2 * (1 - t) * (qy - y0) + 2 * t * (y1 - qy)
        tl = math.hypot(tx, ty) or 1.0
        ox, oy = -ty / tl, tx / tl
        hw = half_w * math.sin(math.pi * t) ** 0.6
        left.append((px + ox * hw, py + oy * hw))
        right.append((px - ox * hw, py - oy * hw))
    pts = left + right[::-1]
    return "M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in pts) + " Z "


WOUND_ANGLE = 115
_perp = math.radians(WOUND_ANGLE + 90)
wound = []
for off, length in [(-112, 330), (0, 410), (112, 330)]:
    wound.append((slash(256 + math.cos(_perp) * off, 256 + math.sin(_perp) * off, length, 36, WOUND_ANGLE, 26), False))
write("wound", wound)

# --- goblet: a cup on a foot, a drop falling into it (the craving icon)
write("goblet", [
    ("M96,196 H416 C416,316 366,372 284,384 V440 H352 C370,440 380,456 380,480 "
     "H132 C132,456 142,440 160,440 H228 V384 C146,372 96,316 96,196 Z", False),
    ("M256,20 C275,63 309,96 309,135 A53,53 0 0 1 203,135 C203,96 237,63 256,20 Z", False),
])

# --- dots-1..4: a level as a badge, laid out like the pips of a die
DOT_R, DOT_D = 88, 98
for n, dots in enumerate([
    [(0, 0)],
    [(-1, 0), (1, 0)],
    [(0, -1), (-1, 1), (1, 1)],
    [(-1, -1), (1, -1), (-1, 1), (1, 1)],
], 1):
    write(f"dots-{n}", [(circle(256 + x * DOT_D, 256 + y * DOT_D, DOT_R), False) for x, y in dots])
