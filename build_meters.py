"""Draw the art of the meter styles (4.0.0).

    python build_meters.py             # writes library/misc/meters/*.dds
    python build_meters.py --sheet     # also docs/assets/meter-styles.png and
                                       # meter-styles-classic.png

Style 0 is iWant Widgets' own meter and needs no art. The others are put
together by slw_widget_controller (_buildMeterRow) from layers, so they draw
the same in the Flash renderer and in the Prisma one:

  <style>_plate   what the value runs in, in its own colours, sized with setSize
  <style>_fill    a plain white block, tinted; its scale is the value (setZoom)
  <style>_over    dividers, frame and shine on top of the fill, own colours
  ring_NN         the ring's arc at NN of ARC_STEPS, white, tinted
  glyph_*         the meters' glyphs without the ring an icon has around it; not
                  used with the classic icons, which have none (IconStyle.json)
  label_plate_*   the labeled bars' track with the meter's name above it
  label_fill_N    their fill, dark to light in its own colours, not tinted
  label_trail     what stays behind for a moment when the value drops
  panel_plate_*   the panel bars' box: the meter's name over a framed track
  panel_fill_N_T  their fill for color family N; the tip is hotter in each tone T
  panel_glow      lights the frame up for a moment when the value is at its end

The fills are 200 pixels along the value on purpose: one percent of scale is
then two stage pixels, so the centre a widget is placed by always moves in whole
pixels and the end the fill grows from stays put.

library/misc is not part of an icon style: build_release.py packs it with the
core files. Needs Pillow 11.2 or newer and resvg_py (the glyphs).
"""
import argparse
import math
import os

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

import build_icons
from savedds import save_dxt5

ROOT = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(ROOT, "Interface", "exported", "widgets", "iwant", "widgets", "library", "misc", "meters")
SHEET = os.path.join(ROOT, "docs", "assets", "meter-styles.png")
CLASSIC_SHEET = os.path.join(ROOT, "docs", "assets", "meter-styles-classic.png")

TEX = 2        # texture pixels per stage pixel at 100%, for the layers setSize sizes
SS = 4         # supersampling on top of it

EDGE = (214, 214, 220)   # frames: the light grey of the game's own HUD
DARK = (8, 8, 12)        # plates and dividers

# Stage pixels at 100%. slw_widget_controller holds the same numbers.
BAR_LEN = 320            # a bar's fill, full
BAR_INSET = 7            # plate beyond the fill, each end
SLIM_H, SLIM_FILL = 16, 8
SEG_H, SEG_FILL = 28, 16
TUBE_LEN, TUBE_W, TUBE_FILL = 160, 28, 16
RING = 84
ARC_STEPS = 20
LABEL_H, LABEL_BAR, LABEL_FILL, LABEL_INSET = 20, 16, 12, 2   # name row, bar, its fill
LABEL_TEXT = 17
# by path: Pillow does not find Arial Narrow by its bare file name
LABEL_FONT = os.path.join(os.environ.get("WINDIR", "C:/Windows"), "Fonts", "ARIALNB.TTF")
FILL_LEN = 200           # texture pixels along the value, see above

PANEL_LEN, PANEL_INSET = 280, 32                     # fill, and the caps and margin beside it
PANEL_H, PANEL_BAR, PANEL_FILL = 58, 24, 16           # box, framed track, fill
PANEL_BAR_DOWN, PANEL_TEXT_UP = 12, 13                # from the box's middle to the bar's and the name's
PANEL_GLOW_H = 48
PANEL_TEXT = 22
PANEL_FONT = os.path.join(os.path.dirname(LABEL_FONT), "ARIALN.TTF")

# meter -> (glyph, badge), the glyphs of its status icon (build_icons.SETS)
GLYPHS = {
    "willpower": ("brain", None),
    "arousal": ("hearts", None),
    "fhu_total": ("dripping-goo", None),
    "fhu_vaginal": ("goo-spurt", "<vulva"),
    "fhu_anal": ("goo-spurt", "<anus"),
    "fhu_oral": ("goo-spurt", "<lips"),
    "wt_vaginal": ("vulva", None),
    "wt_anal": ("anus", None),
    "wt_oral": ("lips", None),
    "milk": ("milk-carton", None),
}
# The names are art: both renderers center a text on its place and measure it
# late or never, so a live text could not start at the bar's left end.
NAMES = {
    "willpower": "Willpower",
    "arousal": "Arousal",
    "fhu_total": "Total cum",
    "fhu_vaginal": "Vaginal cum",
    "fhu_anal": "Anal cum",
    "fhu_oral": "Oral cum",
    "wt_vaginal": "Vaginal wear",
    "wt_anal": "Anal wear",
    "wt_oral": "Oral wear",
    "milk": "Milk",
}
# the labeled fills, left end to tip: willpower, arousal, cum, wear and tear, milk
LABEL_COLORS = [
    ((74, 46, 136), (184, 150, 240)),
    ((116, 30, 80), (238, 106, 178)),
    ((112, 102, 84), (236, 228, 212)),
    ((122, 36, 36), (220, 92, 80)),
    ((70, 90, 122), (210, 228, 250)),
]
FAMILY = [0, 1, 2, 2, 2, 2, 3, 3, 3, 4]     # by meter number
PANEL_COLORS = [(150, 112, 226), (232, 92, 168), (228, 218, 198), (214, 92, 92), (190, 212, 240)]     # same families
PANEL_TIPS = [None, (234, 171, 0), (198, 84, 25), (204, 0, 51)]      # below 25, from 25, 50 and 75
LABEL_INK = (221, 216, 208)
LABEL_TRACK = (16, 16, 18)
LABEL_FRAME = (62, 62, 70)
LABEL_TRAIL = (208, 188, 168)


class Canvas:
    """A layer in stage pixels at 100%: masks painted on it one after another,
    each in one colour."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.k = TEX * SS
        self.img = Image.new("RGBA", (w * self.k, h * self.k), (0, 0, 0, 0))

    def mask(self):
        return Image.new("L", (self.w * self.k, self.h * self.k), 0)

    def box(self, x0, y0, x1, y1):
        """Pillow's boxes include their last pixel."""
        k = self.k
        return (x0 * k, y0 * k, x1 * k - 1, y1 * k - 1)

    def paint(self, mask, rgb, alpha=255):
        layer = Image.new("RGBA", mask.size, rgb + (255,))
        layer.putalpha(mask.point(lambda v: v * alpha // 255))
        self.img = Image.alpha_composite(self.img, layer)

    def rounded(self, x0, y0, x1, y1, r):
        m = self.mask()
        ImageDraw.Draw(m).rounded_rectangle(self.box(x0, y0, x1, y1), radius=r * self.k, fill=255)
        return m

    def frame(self, x0, y0, x1, y1, r, w):
        return ImageChops.subtract(self.rounded(x0, y0, x1, y1, r),
                                   self.rounded(x0 + w, y0 + w, x1 - w, y1 - w, max(r - w, 0)))

    def ramp(self, inside, a0, a1, vertical=True):
        """inside, with an alpha running from a0 to a1 across its bounding box."""
        x0, y0, x1, y1 = inside.getbbox()
        n = (y1 - y0) if vertical else (x1 - x0)
        line = Image.new("L", (1, n) if vertical else (n, 1))
        line.putdata([int(a0 + (a1 - a0) * i / max(n - 1, 1)) for i in range(n)])
        m = self.mask()
        m.paste(line.resize((x1 - x0, y1 - y0)), (x0, y0))
        return ImageChops.multiply(m, inside)

    def done(self):
        """At texture size. The clear pixels get the frame's grey: a renderer
        that filters the texture would otherwise pull black into its rim."""
        out = self.img.resize((self.w * TEX, self.h * TEX), Image.BOX)
        clear = out.getchannel("A").point(lambda v: 255 if v == 0 else 0)
        out.paste(Image.new("RGBA", out.size, EDGE + (0,)), (0, 0), clear)
        return out


def block(w, h):
    return Image.new("RGBA", (w, h), (255, 255, 255, 255))


# ---- the styles ------------------------------------------------------------------
def slim_plate():
    w = BAR_LEN + 2 * BAR_INSET
    c = Canvas(w, SLIM_H)
    c.paint(c.rounded(1, 1, w - 1, SLIM_H - 1, 5), DARK, 150)
    c.paint(c.frame(1, 1, w - 1, SLIM_H - 1, 5, 1.5), EDGE, 150)
    return c.done()


def seg_plate():
    w = BAR_LEN + 2 * BAR_INSET
    c = Canvas(w, SEG_H)
    c.paint(c.rounded(1, 1, w - 1, SEG_H - 1, 4), DARK, 165)
    return c.done()


def seg_over():
    """Ten cells: nine dividers over the fill, a frame, a soft shine."""
    w = BAR_LEN + 2 * BAR_INSET
    c = Canvas(w, SEG_H)
    top, bottom = (SEG_H - SEG_FILL) / 2, (SEG_H + SEG_FILL) / 2
    c.paint(c.frame(1, 1, w - 1, SEG_H - 1, 4, 2), EDGE, 190)
    c.paint(c.ramp(c.rounded(BAR_INSET, top, w - BAR_INSET, SEG_H / 2, 0), 90, 20), (255, 255, 255))
    c.paint(c.ramp(c.rounded(BAR_INSET, SEG_H / 2, w - BAR_INSET, bottom, 0), 0, 110), DARK)
    for i in range(1, 10):
        x = BAR_INSET + BAR_LEN * i / 10
        c.paint(c.rounded(x - 2.5, top - 1, x + 2.5, bottom + 1, 0), DARK, 235)
    return c.done()


def tube_plate():
    c = Canvas(TUBE_W, TUBE_LEN + 2 * BAR_INSET)
    h = c.h
    c.paint(c.rounded(1, 1, TUBE_W - 1, h - 1, 7), DARK, 160)
    return c.done()


def tube_over():
    """Glass: a frame, marks at the quarters, light from the left."""
    c = Canvas(TUBE_W, TUBE_LEN + 2 * BAR_INSET)
    h = c.h
    x0, x1 = (TUBE_W - TUBE_FILL) / 2, (TUBE_W + TUBE_FILL) / 2
    c.paint(c.frame(1, 1, TUBE_W - 1, h - 1, 7, 2.2), EDGE, 190)
    c.paint(c.ramp(c.rounded(x0, BAR_INSET, TUBE_W / 2, h - BAR_INSET, 0), 100, 0, vertical=False), (255, 255, 255))
    c.paint(c.ramp(c.rounded(TUBE_W / 2, BAR_INSET, x1, h - BAR_INSET, 0), 0, 120, vertical=False), DARK)
    for i in (1, 2, 3):
        y = BAR_INSET + TUBE_LEN * i / 4
        c.paint(c.rounded(x1 - (8 if i == 2 else 5), y - 1, x1, y + 1, 0), EDGE, 200)
    return c.done()


RING_R0, RING_W = RING / 2 - 3, 8   # outer radius and width of the arc's band


def ring_band(c, r0, w):
    m = c.mask()
    k, mid = c.k, RING / 2
    d = ImageDraw.Draw(m)
    d.ellipse([(mid - r0) * k, (mid - r0) * k, (mid + r0) * k - 1, (mid + r0) * k - 1], fill=255)
    r1 = r0 - w
    if r1 > 0:
        d.ellipse([(mid - r1) * k, (mid - r1) * k, (mid + r1) * k - 1, (mid + r1) * k - 1], fill=0)
    return m


def ring_plate():
    c = Canvas(RING, RING)
    c.paint(ring_band(c, RING / 2 - 1, RING / 2 - 1), DARK, 150)
    c.paint(ring_band(c, RING_R0, RING_W), EDGE, 48)
    c.paint(ring_band(c, RING / 2 - 1, 1.5), EDGE, 120)
    return c.done()


def ring_arc(step):
    c = Canvas(RING, RING)
    band = ring_band(c, RING_R0, RING_W)
    if step < ARC_STEPS:
        k, mid = c.k, RING / 2
        wedge = c.mask()
        ImageDraw.Draw(wedge).pieslice([0, 0, RING * k - 1, RING * k - 1], -90, -90 + 360 * step / ARC_STEPS, fill=255)
        band = ImageChops.multiply(band, wedge)
        r = RING_R0 - RING_W / 2
        d = ImageDraw.Draw(band)
        for a in (-90, -90 + 360 * step / ARC_STEPS):     # round ends
            x, y = mid + r * math.cos(math.radians(a)), mid + r * math.sin(math.radians(a))
            h = RING_W / 2
            d.ellipse([(x - h) * k, (y - h) * k, (x + h) * k - 1, (y + h) * k - 1], fill=255)
    c.paint(band, (255, 255, 255))
    return c.done()


def label_plate(name):
    """The track with the meter's name above it. As much clear room below the
    bar as the name takes above, so the bar sits on the widget's center and the
    fill on top of it needs no offset that rounding could shift."""
    w, h = BAR_LEN + 2 * LABEL_INSET, LABEL_BAR + 2 * LABEL_H
    c = Canvas(w, h)
    top, bottom = LABEL_H, LABEL_H + LABEL_BAR
    # The number is live text without an outline. A shade that rises out of the
    # bar keeps it readable, the whole line wide so that it does not look odd
    # behind a short one.
    c.paint(c.ramp(c.rounded(0, 1, w, top + 4, 4), 0, 105), (0, 0, 0))
    c.paint(c.rounded(0, top, w, bottom, 4), LABEL_FRAME)
    c.paint(c.rounded(1, top + 1, w - 1, bottom - 1, 3), LABEL_TRACK)
    font = ImageFont.truetype(LABEL_FONT, LABEL_TEXT * c.k)
    ink = c.mask()
    ImageDraw.Draw(ink).text(((LABEL_INSET + 1) * c.k, (LABEL_H / 2) * c.k), name, font=font, fill=255, anchor="lm")
    shade = ink.filter(ImageFilter.GaussianBlur(1.2 * c.k)).point(lambda v: min(255, v * 2))
    c.paint(shade, (0, 0, 0), 150)
    for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        c.paint(ImageChops.offset(ink, dx * c.k, dy * c.k), (0, 0, 0), 150)
    c.paint(ink, LABEL_INK)
    return c.done()


def label_fill(low, high):
    img = Image.new("RGBA", (FILL_LEN, 1))
    img.putdata([tuple(round(a + (b - a) * i / (FILL_LEN - 1)) for a, b in zip(low, high)) + (255,)
                 for i in range(FILL_LEN)])
    return img.resize((FILL_LEN, LABEL_FILL))


def panel_h():
    """Height of the plate: clear room below the box puts the bar on the
    widget's center, as label_plate does."""
    return 2 * (PANEL_H // 2 + PANEL_BAR_DOWN)


def both_ends(m):
    return ImageChops.lighter(m, m.transpose(Image.FLIP_LEFT_RIGHT))


def panel_body(c, y):
    """The frame's outline around y: a long body with a pointed cap at each end."""
    m = c.mask()
    x, mid, h = PANEL_INSET, c.w / 2, PANEL_BAR / 2
    left = [(mid, -h), (x - 6, -h), (x - 9, 2 - h), (x - 12, -h), (x - 27, 0),
            (x - 12, h), (x - 9, h - 2), (x - 6, h), (mid, h)]
    ImageDraw.Draw(m).polygon([(px * c.k, (y + py) * c.k) for px, py in left], fill=255)
    return both_ends(m)


def panel_lines(c, y, w, *lines):
    m = c.mask()
    d = ImageDraw.Draw(m)
    for line in lines:
        d.line([(px * c.k, (y + py) * c.k) for px, py in line], fill=255, width=round(w * c.k), joint="curve")
    return both_ends(m)


def panel_plate(name):
    w = PANEL_LEN + 2 * PANEL_INSET
    c = Canvas(w, panel_h())
    y, x, mid = c.h / 2, PANEL_INSET, w / 2
    c.paint(c.rounded(0, 0, w, PANEL_H, 0), (40, 40, 42), 140)
    c.paint(panel_body(c, y), (24, 21, 22), 190)
    c.paint(c.rounded(x - 2, y - PANEL_FILL / 2 - 0.5, w - x + 2, y + PANEL_FILL / 2 + 0.5, 0), (0, 0, 0), 110)
    c.paint(panel_lines(c, y, 1.7,
                        [(mid, -9.8), (x - 5.5, -9.8), (x - 17, 0), (x - 5.5, 9.8), (mid, 9.8)],
                        [(x - 11, -9), (x - 22.5, 0), (x - 11, 9)]), (187, 189, 191), 200)
    c.paint(panel_lines(c, y, 1.3, [(x - 7, -5.5), (x - 4.5, -3.6), (x - 4.5, 3.6), (x - 7, 5.5)]), (187, 189, 191), 170)
    ink = c.mask()
    font = ImageFont.truetype(PANEL_FONT, PANEL_TEXT * c.k)
    ImageDraw.Draw(ink).text((8 * c.k, (PANEL_H / 2 - PANEL_TEXT_UP) * c.k), name, font=font, fill=255, anchor="lm")
    c.paint(ink, (255, 255, 255))
    return c.done()


def panel_fill(base, tip):
    """Base color to tip, under glass: a light that grows to the middle and
    stops there, darker below it and along the rim."""
    img = Image.new("RGBA", (FILL_LEN, PANEL_FILL))
    half = PANEL_FILL // 2
    for y in range(PANEL_FILL):
        if y < half:
            shine, a = 255, 0.08 + 0.37 * y / (half - 1)
        else:
            shine, a = 0, 0.10 + 0.22 * (y - half) / (half - 1)
        rim = {0: 0.62, 1: 0.85, PANEL_FILL - 2: 0.85, PANEL_FILL - 1: 0.62}.get(y, 1)
        for x in range(FILL_LEN):
            t = x / (FILL_LEN - 1)
            img.putpixel((x, y), tuple(round(((p + (q - p) * t) * (1 - a) + shine * a) * rim) for p, q in zip(base, tip)) + (255,))
    return img


def panel_glow():
    c = Canvas(PANEL_LEN + 2 * PANEL_INSET, PANEL_GLOW_H)
    y = c.h / 2
    rim = [(c.w / 2, -9.8), (PANEL_INSET - 5.5, -9.8), (PANEL_INSET - 17, 0), (PANEL_INSET - 5.5, 9.8), (c.w / 2, 9.8)]
    # the track stays dark: lit up, a nearly empty bar would look like a full one
    inside = c.mask()
    ImageDraw.Draw(inside).polygon([(px * c.k, (y + py) * c.k) for px, py in rim], fill=255)
    light = panel_body(c, y).filter(ImageFilter.GaussianBlur(3.5 * c.k))
    c.paint(ImageChops.subtract(light, both_ends(inside)), (255, 60, 40), 240)
    c.paint(panel_lines(c, y, 2.2, rim), (255, 190, 170), 255)
    return c.done()


def layers():
    out = {
        "slim_plate": slim_plate(), "slim_fill": block(FILL_LEN, SLIM_FILL),
        "seg_plate": seg_plate(), "seg_fill": block(FILL_LEN, SEG_FILL), "seg_over": seg_over(),
        "tube_plate": tube_plate(), "tube_fill": block(TUBE_FILL, FILL_LEN), "tube_over": tube_over(),
        "ring_plate": ring_plate(),
        "label_trail": Image.new("RGBA", (FILL_LEN, LABEL_FILL), LABEL_TRAIL + (110,)),
    }
    for i, (low, high) in enumerate(LABEL_COLORS):
        out[f"label_fill_{i}"] = label_fill(low, high)
    for key, name in NAMES.items():
        out["label_plate_" + key] = label_plate(name)
        out["panel_plate_" + key] = panel_plate(name)
    for i, base in enumerate(PANEL_COLORS):
        for t, tip in enumerate(PANEL_TIPS):
            out[f"panel_fill_{i}_{t}"] = panel_fill(base, tip or base)
    out["panel_glow"] = panel_glow()
    for i in range(1, ARC_STEPS + 1):
        out[f"ring_{i}"] = ring_arc(i)
    for name, (glyph, badge) in GLYPHS.items():
        out["glyph_" + name] = build_icons.build(glyph, 1.0, badge=badge, classic=True)
    return out


# ---- the sheet: every style at the size the game draws it, geometry as in the script ----
ROWS = [  # meter, percent, fill colour, icon colour, status icon
    ("willpower", 72, (200, 164, 255), (255, 255, 255), "slove/willpower"),
    ("arousal", 45, (255, 112, 192), (255, 140, 202), "sla/arousal/aroused4"),
    ("fhu_total", 88, (251, 245, 233), (251, 245, 233), "fhu/total/cum7"),
    ("wt_vaginal", 25, (255, 72, 72), (255, 114, 114), "apropos2/vaginal/vag2"),
    ("milk", 60, (214, 232, 255), (253, 255, 245), "mme/milk/milk5"),
]
CLASSIC_ROWS = ROWS[:2] + [
    ("fhu_oral", 88, (251, 245, 233), (251, 245, 233), "fhu/oral/cum7"),
    ("wt_oral", 25, (255, 72, 72), (255, 114, 114), "apropos2/oral/oral2"),
    ROWS[4],
]


def tint(img, rgb):
    out = Image.new("RGBA", img.size, rgb + (255,))
    out.putalpha(img.getchannel("A"))
    return out


class Stage:
    """Places widgets by centre in stage pixels, drawn `up` times larger."""

    def __init__(self, w, h, up):
        self.up = up
        self.img = Image.new("RGBA", (w * up, h * up), (70, 78, 84, 255))
        d = ImageDraw.Draw(self.img)
        for y in range(h * up):                      # a landscape's worth of contrast
            t = y / (h * up)
            d.line((0, y, w * up, y), fill=(int(150 - 90 * t), int(165 - 95 * t), int(180 - 115 * t), 255))

    def put(self, img, x, y, w, h):
        u = self.up
        pw, ph = max(1, round(w * u)), max(1, round(h * u))
        if w <= 0 or h <= 0:
            return
        img = img.resize((pw, ph), Image.LANCZOS if pw < img.width else Image.BILINEAR)
        self.img.alpha_composite(img, (max(0, round(x * u - pw / 2)), max(0, round(y * u - ph / 2))))


def draw_style(st, art, style, cx, cy, s, classic=False):
    meters = CLASSIC_ROWS if classic else ROWS
    rows = len(meters)
    pitch = {1: 52, 2: 56, 3: 46, 4: 92, 5: 54, 6: 48, 7: 64}[style] * s // 100
    half = (rows - 1) * pitch // 2
    for i, (name, pct, fill, icon_rgb, icon_path) in enumerate(meters):
        x, y = (cx - half + i * pitch, cy) if style == 3 else (cx, cy - half + i * pitch)
        library = build_icons.CLASSIC_LIB if classic else build_icons.LIB
        status = Image.open(os.path.join(library, icon_path + ".dds")).convert("RGBA")
        glyph = status if classic else art["glyph_" + name]
        if style in (1, 2):
            pre, h, fh = ("slim", SLIM_H, SLIM_FILL) if style == 1 else ("seg", SEG_H, SEG_FILL)
            steps = BAR_LEN * s // 200
            inset = BAR_INSET * s // 100
            left = x - steps
            st.put(art[pre + "_plate"], x, y, 2 * steps + 2 * inset, h * s // 100)
            n = steps * pct // 100
            st.put(tint(art[pre + "_fill"], fill), left + n, y, 2 * n, fh * s / 100)
            if style == 2:
                st.put(art["seg_over"], x, y, 2 * steps + 2 * inset, h * s // 100)
            e = 48 * s // 100
            st.put(tint(status, icon_rgb), left - inset - e // 2 - 6, y, e, e)
        elif style == 3:
            steps = TUBE_LEN * s // 200
            inset = BAR_INSET * s // 100
            e = 40 * s // 100
            mid = y - (e + 6) // 2
            st.put(art["tube_plate"], x, mid, TUBE_W * s // 100, 2 * steps + 2 * inset)
            n = steps * pct // 100
            st.put(tint(art["tube_fill"], fill), x, mid + steps - n, TUBE_FILL * s / 100, 2 * n)
            st.put(art["tube_over"], x, mid, TUBE_W * s // 100, 2 * steps + 2 * inset)
            st.put(tint(glyph, icon_rgb), x, mid + steps + inset + 6 + e // 2, e, e)
        elif style == 4:
            r = RING * s // 100
            st.put(art["ring_plate"], x, y, r, r)
            step = max(1, (pct * ARC_STEPS + 50) // 100)
            st.put(tint(art[f"ring_{step}"], fill), x, y, r, r)
            e = (42 if classic else 46) * s // 100
            st.put(tint(glyph, icon_rgb), x, y, e, e)
        elif style == 6:
            steps = BAR_LEN * s // 200
            inset = LABEL_INSET * s // 100
            left, bar = x - steps, y + LABEL_H // 2 * s // 100
            st.put(art["label_plate_" + name], x, bar, 2 * steps + 2 * inset, (LABEL_BAR + 2 * LABEL_H) * s // 100)
            n = steps * pct // 100
            if i == 1:                                   # caught while dropping
                t = steps * 58 // 100
                st.put(art["label_trail"], left + t, bar, 2 * t, LABEL_FILL * s / 100)
            st.put(art[f"label_fill_{FAMILY[list(GLYPHS).index(name)]}"], left + n, bar, 2 * n, LABEL_FILL * s / 100)
            font = ImageFont.truetype(LABEL_FONT, LABEL_TEXT * s // 100 * st.up)
            ImageDraw.Draw(st.img).text(((x + steps) * st.up, (y - LABEL_BAR // 2 * s // 100) * st.up), str(pct), font=font, fill=LABEL_INK, anchor="rm")
            e = 40 * s // 100
            st.put(tint(status, icon_rgb), left - inset - e // 2 - 6, y, e, e)
        elif style == 7:
            steps = PANEL_LEN * s // 200
            inset = PANEL_INSET * s // 100
            left, bar = x - steps, y + PANEL_BAR_DOWN * s // 100
            st.put(art["panel_plate_" + name], x, bar, 2 * steps + 2 * inset, panel_h() * s // 100)
            heat = 100 - pct if name == "willpower" else pct
            if heat >= 90:
                st.put(art["panel_glow"], x, bar, 2 * steps + 2 * inset, PANEL_GLOW_H * s // 100)
            n = steps * pct // 100
            fill_art = art[f"panel_fill_{FAMILY[list(GLYPHS).index(name)]}_{min(heat // 25, 3)}"]
            st.put(fill_art, left + n, bar, 2 * n, PANEL_FILL * s / 100)
            font = ImageFont.truetype(PANEL_FONT, PANEL_TEXT * s // 100 * st.up)
            ImageDraw.Draw(st.img).text(((x + steps + inset - 8 * s // 100) * st.up, (y - PANEL_TEXT_UP * s // 100) * st.up),
                                        f"{pct}%", font=font, fill=(255, 255, 255), anchor="rm")
            e = 48 * s // 100
            st.put(tint(status, icon_rgb), left - inset - e // 2 - 6, y, e, e)
        else:
            e = 48 * s // 100
            st.put(tint(status, icon_rgb), x - 43 * s // 100, y, e, e)
            font = ImageFont.truetype("arialbd.ttf", 36 * s // 100 * st.up)
            ImageDraw.Draw(st.img).text(((x + 30 * s / 100) * st.up, y * st.up), f"{pct}%", font=font, fill=fill, anchor="mm")


def write_sheet(art, path, classic=False):
    up, s = 2, 60
    # style, name, width, half an icon's width more to the right for the bars
    rows = [(248, [(1, "Slim bars", 290, 17), (2, "Segmented bars", 290, 17), (6, "Labeled bars", 290, 17), (7, "Panel bars", 290, 17)]),
            (326, [(3, "Upright tubes", 420, 0), (4, "Rings", 320, 0), (5, "Numbers", 420, 0)])]
    st = Stage(sum(col[2] for col in rows[0][1]), sum(h for h, _ in rows), up)
    font = ImageFont.truetype("arial.ttf", 13 * up)
    y = 0
    for h, cols in rows:
        x = 0
        for style, name, w, right in cols:
            draw_style(st, art, style, x + w // 2 + right, y + 26 + (h - 26) // 2, s, classic)
            ImageDraw.Draw(st.img).text(((x + w / 2) * up, (y + 14) * up), name, font=font, fill=(255, 255, 255), anchor="mm")
            x += w
        y += h
    st.img.convert("RGB").save(path)
    print("wrote", path)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--sheet", action="store_true", help="also write the pictures in docs/assets")
    parser.add_argument("--preview", metavar="PNG", help="write the sheet to this path and nothing else")
    parser.add_argument("--classic", action="store_true", help="with --preview: the classic icons")
    args = parser.parse_args()
    art = layers()
    if args.preview:
        write_sheet(art, args.preview, args.classic)
        return
    os.makedirs(OUT, exist_ok=True)
    for name, img in art.items():
        if img.width % 4 or img.height % 4:
            raise SystemExit(f"{name}: {img.size} is not a multiple of 4, DXT5 needs that")
        save_dxt5(img, os.path.join(OUT, name + ".dds"))
    print("wrote", len(art), "textures to", OUT)
    if args.sheet:
        write_sheet(art, SHEET)
        write_sheet(art, CLASSIC_SHEET, classic=True)


if __name__ == "__main__":
    main()
