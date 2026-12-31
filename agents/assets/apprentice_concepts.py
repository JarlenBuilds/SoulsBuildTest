"""Generate 2D costume concept boards for Item 7 — The Apprentice (blacksmith's apprentice).

Run from /data/godot-project:
    python3 agents/assets/apprentice_concepts.py

Outputs (outside repo, per no-PNG-commit rule):
    /data/concepts/apprentice/source.png   (1600x900 main 3-option costume board)
    /data/concepts/apprentice/details.png  (1600x900 hood/eye close-ups + silhouettes)
"""

import math
import pathlib
import random
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

OUT = pathlib.Path("/data/concepts/apprentice")
OUT.mkdir(parents=True, exist_ok=True)

FONT_TITLE = "references/fonts/Cinzel-Bold.ttf"
FONT_BODY = "references/fonts/Cormorant-Medium.ttf"


def hex_rgba(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def mix_hex(h1, h2, t, a=255):
    c1 = hex_rgba(h1)
    c2 = hex_rgba(h2)
    return (
        int(c1[0] + (c2[0] - c1[0]) * t),
        int(c1[1] + (c2[1] - c1[1]) * t),
        int(c1[2] + (c2[2] - c1[2]) * t),
        a,
    )


def caption(draw, x, y, text, size, body=False, fill=None, anchor="mm"):
    font = ImageFont.truetype(FONT_BODY if body else FONT_TITLE, int(size * 2))
    color = fill if fill is not None else ("#e4dcc8" if body else "#dfc38c")
    draw.text((int(2 * x), int(2 * y)), text, font=font, anchor=anchor, fill=color)


class FigureCanvas:
    """2x supersampled helper for drawing one character column."""

    def __init__(self, img, draw, col_x, origin_y=85, rng=None):
        self.img = img
        self.d = draw
        self.X = col_x
        self.Y0 = origin_y
        self.S = 1.0
        self.rng = rng or random.Random(101)

    def pts(self, coords):
        return [
            (int(2 * (self.X + self.S * x)), int(2 * (self.Y0 + y)))
            for x, y in zip(coords[::2], coords[1::2])
        ]

    def poly(self, color, *coords):
        self.d.polygon(self.pts(coords), fill=color)

    def line(self, color, *coords, w=1.0):
        self.d.line(self.pts(coords), fill=color, width=max(1, int(w * 2)))

    def dot(self, color, x, y, r=2.0):
        cx = int(2 * (self.X + self.S * x))
        cy = int(2 * (self.Y0 + y))
        rr = max(1, int(2 * r))
        self.d.ellipse([(cx - rr, cy - rr), (cx + rr, cy + rr)], fill=color)

    def ragged_poly(self, color, x0, y0, x1, y1, top_pts, n=36, fray=8, tear_chance=7):
        edge = []
        for j in range(n + 1):
            t = j / n
            h = self.rng.randint(0, fray)
            if self.rng.randint(0, tear_chance) == 0:
                h += self.rng.randint(6, 20)
            edge.extend([x0 + (x1 - x0) * t, y0 + (y1 - y0) * t + h])
        self.poly(color, *top_pts, *edge)
        for a, b in zip(edge[::2], edge[1::2]):
            self.line(
                (20, 16, 15, 130),
                a,
                b,
                a + self.rng.randint(-3, 3),
                b + self.rng.randint(2, 10),
                w=0.6,
            )

    def stitch_line(self, color, x0, y0, x1, y1, steps=10, w=0.8):
        for j in range(steps):
            t0 = (j + 0.15) / steps
            t1 = (j + 0.65) / steps
            self.line(
                color,
                x0 + (x1 - x0) * t0,
                y0 + (y1 - y0) * t0,
                x0 + (x1 - x0) * t1,
                y0 + (y1 - y0) * t1,
                w=w,
            )

    def rivet(self, x, y, r=2.3, bright="#c9be9e", dark="#1c1918"):
        self.dot(dark, x + 0.6, y + 0.8, r + 0.7)
        self.dot("#757a82", x, y, r)
        self.dot(bright, x - r * 0.35, y - r * 0.35, r * 0.45)

    def soot_streaks(self, x0, x1, y0, y1, count=16, alpha=55):
        for _ in range(count):
            sx = self.rng.uniform(x0, x1)
            sy = self.rng.uniform(y0, y1)
            ex = sx + self.rng.uniform(-10, 10)
            ey = sy + self.rng.uniform(14, 48)
            self.line((16, 14, 15, alpha), sx, sy, ex, ey, w=self.rng.uniform(1.0, 3.2))


def paint_backdrop(img, draw, col_x, rng, warm_glow=False):
    # Misty pine forest column backdrop matching Fugitive board language
    fog = Image.radial_gradient("L").resize((1260, 1620)).point(
        lambda v: max(0, 208 - v)
    )
    tint = (142, 148, 146) if not warm_glow else (146, 144, 140)
    img.paste(tint, (2 * col_x - 630, 76, 2 * col_x + 630, 1696), fog)

    # Distant dark pine silhouettes in mist
    for _ in range(30):
        px = 2 * col_x + rng.randint(-470, 470)
        py = rng.randint(190, 960)
        draw.polygon(
            [(px, py), (px + rng.randint(-95, -20), 1500), (px + rng.randint(20, 95), 1500)],
            (17, 22, 27, 15),
        )

    # Subtle ground shadow under boots
    for _ in range(26):
        y = rng.randint(644, 676)
        x = rng.randint(-155, 10)
        w = rng.randint(45, 195)
        draw.line(
            [
                (int(2 * (col_x + x)), int(2 * (85 + y))),
                (int(2 * (col_x + x + w)), int(2 * (85 + y - 2))),
            ],
            fill=(10, 10, 13, 58),
            width=rng.randint(2, 10),
        )


def draw_legs_and_boots(fc, palette, style):
    """Draw sturdy apprentice trousers and heavy clouted forge boots."""
    ink = "#161518"
    trouser_dk = palette["trouser_dk"]
    trouser_lt = palette["trouser_lt"]
    boot_dk = palette["boot_dk"]
    boot_mid = palette["boot_mid"]
    boot_rim = palette["boot_rim"]
    iron = "#7d828a"

    for s in (-1, 1):
        fc.S = s
        # Outer leg silhouette
        fc.poly(
            ink,
            2, 272,
            64, 265,
            78, 355,
            70, 448,
            80, 525,
            76, 598,
            105, 628,
            106, 650,
            50, 650,
            40, 620,
            27, 490,
            24, 425,
            4, 345,
        )
        # Trousers upper thigh & knee
        fc.poly(trouser_dk, 16, 295, 61, 286, 72, 362, 65, 452, 34, 466, 28, 390)
        fc.poly(trouser_lt, 24, 315, 55, 305, 62, 365, 44, 405, 33, 398, 42, 358)
        # Knee crease & wear highlight
        fc.line(mix_hex(trouser_lt, "#d8ccb8", 0.35), 34, 434, 58, 430, 62, 442, w=1.4)
        fc.line(ink, 31, 446, 64, 442, w=1.5)

        if style == "C":
            # Heavy buckled leather half-chaps / forge gaiters
            fc.poly(boot_dk, 31, 456, 71, 448, 79, 584, 39, 590, 32, 515)
            fc.poly(boot_mid, 37, 463, 62, 458, 66, 574, 44, 578)
            for by in (474, 514, 554):
                fc.line("#1d1715", 33, by, 74, by - 4, w=4.5)
                fc.line(boot_rim, 35, by - 1, 68, by - 5, w=1.5)
                fc.rivet(66, by - 3, r=2.2)
        else:
            # Lower trouser leg tucked cleanly into heavy leather boot cuff
            fc.poly(trouser_dk, 31, 452, 67, 448, 71, 518, 36, 522)
            fc.poly(trouser_lt, 38, 458, 56, 456, 54, 510, 41, 512)
            # Thick rolled leather boot cuff (matches Jarlen's feedback on sturdy boots!)
            fc.poly(boot_dk, 32, 508, 77, 504, 81, 536, 35, 540)
            fc.poly(boot_mid, 37, 512, 67, 510, 69, 531, 40, 534)
            fc.line(boot_rim, 36, 512, 71, 509, w=1.8)
            fc.line(ink, 34, 535, 79, 532, w=2.0)

        # Heavy clouted forge boot (differentiated per option A/B/C)
        fc.poly(boot_dk, 36, 534, 78, 530, 77, 598, 102, 626, 103, 643, 52, 644, 42, 610)
        fc.poly(boot_mid, 41, 540, 66, 538, 63, 596, 91, 624, 92, 635, 56, 636, 47, 606)
        if style == "A":
            # Forged iron toe-cap + soot-rubbed heavy sole
            fc.poly("#494d54", 76, 606, 100, 625, 101, 639, 72, 639)
            fc.line("#9aa0a8", 76, 607, 98, 624, w=1.6)
            fc.line("#9a8b74", 51, 641, 102, 641, w=2.2)
        elif style == "B":
            # Agile laced rawhide ankle wraps + lighter suede welt
            for ly in (552, 566, 580, 594):
                fc.line("#9e8260", 42, ly, 73, ly - 5, w=1.8)
                fc.line("#211814", 42, ly + 2, 73, ly - 3, w=1.2)
            fc.line(boot_rim, 58, 612, 78, 614, 95, 626, w=1.5)
            fc.line("#8e7c66", 51, 641, 102, 641, w=2.0)
        else:
            # C: heavy stitched toe-cap & thick hobnailed sole
            fc.line(boot_rim, 58, 610, 78, 612, 95, 625, w=1.8)
            fc.line("#9a8b74", 51, 641, 102, 641, w=2.5)
        fc.line(ink, 50, 645, 104, 645, w=2.5)
        # Boot ankle strap
        fc.line("#231915", 38, 584, 76, 580, w=3.2)
        fc.dot(iron, 70, 581, 2.0)

    fc.S = 1.0


def draw_hood_and_eyes(fc, palette, style):
    """Deep overhanging hood/cowl with lean soot-smudged face & glowing multicolored Rylmwalker eyes."""
    ink = "#0a090d"
    base = palette["hood_base"]
    lit = palette["hood_lit"]
    rim = palette["hood_rim"]

    if style == "A":
        # Low-pulled soot-blackened linen cowl/hood, slightly slouching
        fc.poly(base, -58, 96, -45, 58, -39, 24, -25, 6, 4, -4, 30, 7, 42, 29, 44, 62, 60, 94, 4, 122)
        fc.poly(lit, -54, 92, -41, 52, -35, 24, -21, 8, 5, -1, 24, 8, -4, 11, -27, 32, -34, 68, -22, 64)
        fc.line(rim, -48, 76, -36, 25, -22, 8, 5, -1, 21, 6, w=1.6)
        # Deep overhanging brow recess
        fc.poly(ink, -36, 68, -29, 32, 3, 15, 32, 32, 38, 70, 8, 102, -20, 88)
    elif style == "B":
        # Battered charcoal work-hood draped into heavy bundled neckerchief
        fc.poly(base, -60, 94, -48, 55, -40, 20, -22, 2, 8, -6, 33, 10, 44, 34, 45, 64, 58, 96, 0, 120)
        fc.poly(lit, -55, 88, -43, 50, -35, 21, -18, 5, 7, -3, 25, 10, -2, 12, -26, 32, -34, 65, -23, 62)
        fc.line(rim, -50, 72, -36, 21, -19, 4, 8, -3, 24, 8, w=1.7)
        fc.poly(ink, -35, 69, -28, 33, 4, 16, 33, 34, 37, 71, 6, 100, -21, 87)
    else:
        # C: Peaked oilcloth work-hood with stiffened spark/rain brim
        fc.poly(base, -62, 96, -46, 54, -41, 22, -24, 2, 2, -10, 28, 3, 44, 26, 47, 60, 62, 94, 2, 120)
        fc.poly(lit, -57, 90, -42, 50, -36, 23, -21, 5, 2, -6, 22, 5, -6, 9, -28, 30, -35, 66, -24, 60)
        # Stiffened peaked brow edge catching cold rim light
        fc.line(rim, -45, 58, -36, 22, -20, 4, 2, -7, 24, 5, 36, 24, w=2.0)
        fc.poly(ink, -37, 70, -30, 31, 2, 13, 33, 31, 39, 72, 6, 101, -22, 88)

    # Lean, hard-lived, soot-smudged lower face beneath deep brow shadow
    fc.poly("#382822", -19, 57, 19, 59, 22, 74, 5, 91, -13, 79)
    # Deep brow shadow casting across upper eye sockets
    fc.poly((8, 7, 11, 215), -24, 44, 25, 44, 22, 58, -22, 58)
    # Cheekbone & nose bridge highlight (warm forge/moon catch)
    fc.poly("#6c4f3e", -16, 61, -6, 65, -10, 75, -15, 70)
    fc.poly("#8a6852", 1, 56, 5, 57, 7, 69, 0, 68)
    # Prominent soot smudge across cheek & jaw
    fc.poly((18, 15, 15, 150), 5, 61, 20, 60, 19, 74, 6, 76)
    fc.line("#1f1614", -5, 79, 2, 80, 9, 78, w=1.4)

    # Signature Rylmwalker eyes: pale multicolored glow (cyan-teal + soft violet-gold)
    for ex, glow_hex, core_hex in [(-11, "#79f0ee", "#f8fff6"), (14, "#eabaff", "#fff5cc")]:
        rgb = hex_rgba(glow_hex)[:3]
        for rad in range(13, 1, -1):
            fc.dot((*rgb, 21), ex, 53, rad * 0.92)
        fc.line(glow_hex, ex - 5.8, 52.5, ex, 54.5, ex + 5.8, 52.5, w=2.2)
        fc.line(core_hex, ex - 2.4, 53.3, ex + 2.4, 53.3, w=2.0)

    # Deep cowl/collar folds around chin & neck
    if style == "B":
        # High soot-stained bundled neckerchief pulled near chin
        fc.poly("#494440", -46, 80, -16, 76, 15, 83, 44, 70, 56, 98, 10, 124, -38, 110)
        fc.poly("#6c645c", -40, 82, -10, 80, 16, 88, 38, 79, 6, 104, -30, 98)
        fc.line("#9a8f7d", -40, 82, -10, 80, 16, 88, w=1.5)
        fc.line("#221f1e", -38, 96, 8, 109, 44, 92, w=2.6)
    else:
        fc.poly(base, -52, 80, -18, 78, 13, 88, 46, 70, 58, 96, 6, 122, -34, 108)
        fc.poly(lit, -47, 83, 12, 95, 42, 81, 2, 106)
        fc.line(rim, -47, 83, -12, 85, 11, 91, w=1.4)
        fc.line("#1f1d20", -40, 98, 6, 111, 45, 93, w=2.8)


def draw_option_a(fc):
    """A / CINDER APRON — Classic split oxhide smithy apron, crossed harness, rolled sleeves."""
    pal = {
        "hood_base": "#2b2a2e",
        "hood_lit": "#48474e",
        "hood_rim": "#8e8c86",
        "shirt_dk": "#59534b",
        "shirt_lt": "#877f72",
        "shirt_rim": "#b5ab98",
        "apron_dk": "#3b2119",
        "apron_mid": "#5c3528",
        "apron_lit": "#875139",
        "apron_rim": "#bd835b",
        "trouser_dk": "#34312f",
        "trouser_lt": "#524c47",
        "boot_dk": "#281e1a",
        "boot_mid": "#4a372e",
        "boot_rim": "#7d604e",
    }

    draw_legs_and_boots(fc, pal, "A")

    # Arms: rolled-up coarse ash linen sleeves + dark leather heat bracers
    ink = "#161518"
    for s in (-1, 1):
        fc.S = s
        # Arm silhouette
        fc.poly(
            ink,
            46, 96, 86, 110, 105, 182, 115, 212, 111, 232,
            122, 294, 129, 326, 116, 352, 102, 346, 97, 322,
            92, 336, 88, 306, 91, 286, 73, 218, 44, 158,
        )
        # Rolled linen upper sleeve
        fc.poly(pal["shirt_dk"], 52, 112, 85, 120, 99, 178, 70, 188, 52, 156)
        fc.poly(pal["shirt_lt"], 58, 118, 82, 124, 93, 172, 74, 178)
        # Bunched sleeve roll cuff at mid-bicep
        fc.poly(pal["shirt_lt"], 66, 174, 104, 168, 108, 192, 70, 198)
        fc.line(pal["shirt_rim"], 68, 176, 103, 170, w=1.6)
        fc.line(ink, 68, 196, 107, 190, w=2.0)

        # Bare soot-smudged elbow/upper forearm sliver
        fc.poly("#785846", 74, 196, 106, 192, 111, 215, 80, 220)
        fc.poly("#99735b", 82, 198, 98, 196, 101, 212, 86, 215)

        # Dark stitched leather heat-bracer on forearm
        fc.poly("#36251e", 78, 214, 112, 208, 119, 292, 93, 298)
        fc.poly("#573d30", 84, 218, 105, 214, 111, 286, 97, 290)
        for j in range(4):
            by = 228 + j * 18
            fc.line("#1c1411", 81 + j * 2, by, 113 + j * 1.5, by - 5, w=2.4)
            fc.dot("#9c9fa6", 107 + j * 1.5, by - 4, 1.7)

        # Lean soot-stained hand
        fc.poly("#785745", 95, 296, 117, 289, 126, 322, 115, 346, 103, 338, 106, 318, 94, 324)
        fc.poly("#9b745d", 101, 298, 114, 294, 120, 318, 111, 328)
        for j in range(3):
            fc.line(ink, 108 + j * 5.5, 322, 105 + j * 5.5, 341, w=1.0)
    fc.S = 1.0

    # Coarse ash-linen work tunic beneath apron
    fc.poly(pal["shirt_dk"], -60, 104, 62, 104, 66, 250, 74, 330, -72, 330, -64, 250)
    fc.poly(pal["shirt_lt"], -50, 112, 52, 112, 48, 230, -48, 230)
    fc.line(pal["shirt_rim"], -48, 116, -24, 124, w=1.4)

    # Full-length SPLIT OXHIDE BLACKSMITH'S APRON (signature silhouette)
    # Shadow backing & right/left split flaps
    fc.poly("#21120e", -52, 132, 50, 130, 56, 240, 82, 534, 14, 530, 3, 334, -9, 532, -80, 528, -56, 240)
    # Main midtone apron body + split legs
    fc.poly(pal["apron_mid"], -48, 136, 46, 134, 52, 238, 76, 524, 18, 520, 3, 326, -13, 522, -74, 518, -52, 238)
    # Directional warm lit planes on bib & left thigh flap
    fc.poly(pal["apron_lit"], -44, 140, 14, 139, 10, 234, -46, 234)
    fc.poly(pal["apron_lit"], -48, 256, -6, 256, -14, 510, -66, 506)
    fc.poly(pal["apron_dk"], 12, 256, 50, 256, 70, 512, 22, 510)
    # Scorched & soot-darkened lower apron edges + forge-ash smudges on bib
    fc.soot_streaks(-42, 42, 165, 230, count=12, alpha=75)
    fc.soot_streaks(-72, -14, 385, 515, count=22, alpha=95)
    fc.soot_streaks(18, 74, 385, 515, count=22, alpha=95)
    # Rim catch on left apron edge & split center seam
    fc.line(pal["apron_rim"], -48, 136, -52, 238, -74, 518, w=1.8)
    fc.line(pal["apron_rim"], -13, 520, 2, 326, w=1.3)
    fc.stitch_line("#b88d67", -44, 140, 42, 138, steps=9, w=0.9)

    # Crossed leather shoulder harness straps + hammered iron chest ring
    fc.poly("#2b1913", -56, 100, -34, 96, 42, 198, 28, 210)
    fc.poly("#2b1913", 56, 100, 34, 96, -42, 198, -28, 210)
    fc.line("#8c5e3f", -48, 100, 32, 200, w=2.2)
    fc.line("#8c5e3f", 48, 100, -32, 200, w=2.2)
    # Hammered iron harness ring at sternum
    fc.dot("#1a1716", 0, 152, 11.5)
    fc.dot("#757a82", 0, 152, 9.5)
    fc.dot(pal["apron_mid"], 0, 152, 5.2)
    fc.rivet(-38, 140, r=2.2)
    fc.rivet(38, 138, r=2.2)

    # Heavy blacksmith's tool belt + iron tongs (left hip) + tucked heavy leather glove (right hip)
    fc.poly("#1b1310", -58, 224, 58, 224, 61, 254, -61, 254)
    fc.poly("#4a2d20", -56, 228, 56, 228, 58, 249, -58, 249)
    fc.line("#a6764f", -55, 229, 55, 229, w=1.8)
    # Iron belt buckle
    fc.line("#a8adb5", -10, 229, 10, 229, 10, 248, -10, 248, -10, 229, w=2.4)
    fc.line("#d2d6dc", -9, 230, 8, 230, w=1.2)
    # Unmistakable forged iron smith's tongs hanging from left belt ring
    fc.dot("#787d85", -48, 254, 5.5)
    fc.line("#1b1d22", -50, 248, -68, 376, w=5.8)
    fc.line("#7f8690", -50, 248, -67, 374, w=2.8)
    fc.line("#1b1d22", -45, 250, -52, 378, w=5.2)
    fc.line("#9ca3ae", -45, 250, -51, 376, w=2.4)
    # Tongs pivot jaws peeking above ring
    fc.line("#8c939e", -52, 236, -47, 250, -42, 236, w=3.0)
    fc.rivet(-47, 250, r=2.6)
    # Heavy leather forge glove tucked into right belt
    fc.poly("#291913", 28, 244, 62, 246, 68, 304, 44, 316, 24, 294)
    fc.poly("#613b29", 31, 248, 57, 250, 62, 296, 44, 306, 29, 288)
    fc.line("#9c6d4c", 31, 248, 58, 250, w=1.5)

    draw_hood_and_eyes(fc, pal, "A")
    return ["#262426", "#5c3528", "#8c553b", "#737880", "#8f8678"]


def draw_option_b(fc):
    """B / BELLOWS MANTLE — Asymmetric singed wool forge shawl, suede tool-skirt, gauntlet left hand."""
    pal = {
        "hood_base": "#32373e",
        "hood_lit": "#545b66",
        "hood_rim": "#9ba1ab",
        "shawl_dk": "#23272e",
        "shawl_mid": "#393f48",
        "shawl_lit": "#5a626e",
        "shawl_rim": "#9ba3ae",
        "skirt_dk": "#5a422c",
        "skirt_mid": "#856343",
        "skirt_lit": "#ab835a",
        "trouser_dk": "#2f2c2a",
        "trouser_lt": "#4c4642",
        "boot_dk": "#271d18",
        "boot_mid": "#4c382c",
        "boot_rim": "#82644e",
    }

    # Flowing singed wool forge-shawl back drape (behind left hip for strong asymmetric silhouette)
    fc.ragged_poly(
        pal["shawl_dk"],
        -156, 488, 24, 405,
        [32, 96, -72, 98, -112, 255],
        n=40, fray=9, tear_chance=6,
    )
    fc.poly(pal["shawl_mid"], -74, 114, -108, 336, -146, 470, -102, 426, -42, 260)
    fc.soot_streaks(-145, -55, 340, 475, count=14, alpha=65)

    draw_legs_and_boots(fc, pal, "B")

    # Arms: Asymmetric! Left arm (S=-1) has heavy flared leather gauntlet; Right arm (S=+1) has linen wraps
    ink = "#161518"
    for s in (-1, 1):
        fc.S = s
        fc.poly(
            ink,
            46, 98, 86, 112, 102, 182, 116, 212, 111, 232,
            122, 294, 129, 326, 116, 350, 102, 344, 96, 320,
            92, 334, 88, 304, 91, 284, 73, 218, 44, 158,
        )
        # Dark soot-washed wool sleeve
        fc.poly("#3b3836", 54, 118, 86, 126, 98, 184, 108, 212, 78, 222, 56, 162)
        fc.poly("#58524d", 62, 126, 82, 132, 91, 182, 79, 198)

        if s == -1:
            # Heavy flared blacksmith's leather gauntlet on left (tong/spark) arm
            fc.poly("#291b16", 74, 206, 118, 194, 126, 294, 130, 328, 115, 350, 96, 336, 91, 292)
            fc.poly("#5c3d2d", 80, 210, 110, 200, 116, 290, 122, 322, 112, 338, 100, 326, 96, 288)
            fc.line("#9c7051", 79, 210, 111, 200, w=2.0)
            fc.line("#201410", 85, 250, 117, 242, w=3.0)
            fc.rivet(108, 244, r=2.0)
        else:
            # Right arm: soot-stained linen hand & forearm wraps for nimble hammer grip
            for j in range(7):
                wy = 208 + j * 13
                wx = 79 + j * 2
                fc.poly("#948977" if j % 2 == 0 else "#786e5e", wx, wy, wx + 32, wy - 6, wx + 33, wy + 5, wx + 3, wy + 14)
                fc.line("#3e362e", wx, wy + 12, wx + 32, wy + 2, w=1.6)
            fc.poly("#7c5c48", 97, 298, 118, 290, 126, 324, 115, 346, 103, 336, 106, 318, 95, 324)
            for j in range(3):
                fc.line(ink, 109 + j * 5.5, 322, 106 + j * 5.5, 340, w=1.0)
    fc.S = 1.0

    # Under-tunic (dark charcoal linen)
    fc.poly("#2d2b2b", -58, 106, 58, 106, 62, 245, -60, 245)
    fc.poly("#474340", -46, 118, 46, 118, 44, 232, -46, 232)

    # Short patched suede tool-skirt / half-apron (ochre-tan + dark stitched patches)
    fc.ragged_poly(
        pal["skirt_dk"],
        -76, 382, 78, 376,
        [58, 236, -58, 236],
        n=32, fray=7, tear_chance=8,
    )
    fc.poly(pal["skirt_mid"], -54, 244, 54, 244, 70, 372, -68, 376)
    fc.poly(pal["skirt_lit"], -50, 248, 8, 248, 2, 366, -62, 368)
    # Stitched darker leather reinforcement patch on right thigh
    fc.poly("#4a3323", 12, 282, 58, 278, 64, 344, 16, 348)
    fc.stitch_line("#b8956a", 15, 285, 55, 281, steps=6, w=0.9)
    fc.stitch_line("#b8956a", 17, 344, 60, 341, steps=6, w=0.9)
    fc.soot_streaks(-64, 66, 315, 375, count=12, alpha=60)

    # Wide blacksmith's belt + brass/iron rivets + tool pouch
    fc.poly("#1b1411", -60, 218, 60, 222, 62, 252, -62, 248)
    fc.poly("#4f3322", -58, 222, 58, 226, 59, 247, -59, 243)
    fc.line("#a67d54", -57, 224, 57, 227, w=1.6)
    for rx in (-46, -28, 28, 46):
        fc.rivet(rx, 235, r=2.0)
    # Iron buckle off-center
    fc.line("#adb2ba", -12, 225, 8, 226, 8, 245, -12, 244, -12, 225, w=2.3)
    # Leather tool pouch on right hip
    fc.poly("#281a14", 32, 240, 68, 244, 72, 294, 42, 300, 28, 286)
    fc.poly("#6d4a33", 32, 243, 66, 246, 63, 266, 44, 271, 30, 264)
    fc.rivet(48, 262, r=2.2)
    # Compact cross-peen blacksmith's hammer tucked in left hip iron loop
    fc.line("#7d838c", -44, 246, -56, 272, -38, 274, -35, 247, w=2.6)
    # Ash-wood hammer shaft hanging down
    fc.line("#241812", -48, 260, -64, 344, w=6.0)
    fc.line("#7d5b3e", -48, 260, -63, 342, w=3.2)
    # Forged iron cross-peen hammer head resting across belt loop
    fc.poly("#1b1d22", -66, 252, -30, 248, -28, 266, -64, 270)
    fc.poly("#6d737d", -63, 254, -33, 251, -32, 263, -62, 266)
    fc.line("#b2b8c2", -62, 254, -33, 251, w=1.6)

    # Asymmetric HEAVY SINGED WOOL FORGE SHAWL draped over left shoulder
    fc.ragged_poly(
        pal["shawl_mid"],
        -128, 268, 68, 128,
        [60, 94, 22, 74, -34, 70, -86, 102],
        n=34, fray=7, tear_chance=7,
    )
    fc.poly(pal["shawl_lit"], -88, 104, -32, 74, 34, 84, -46, 152, -118, 256)
    fc.poly((16, 17, 22, 115), -74, 128, 48, 96, -56, 168, 18, 126, -112, 248)
    fc.line(pal["shawl_rim"], -88, 104, -34, 74, 28, 80, w=1.7)
    # Crude hammered iron cloak pin on left chest
    fc.dot("#1a1b1f", -36, 122, 8.5)
    fc.dot("#8b919b", -36, 122, 6.8)
    fc.line("#cfd4dc", -48, 116, -22, 128, w=2.0)

    draw_hood_and_eyes(fc, pal, "B")
    return ["#343940", "#555c66", "#9b7852", "#3d2b22", "#b4aea0"]


def draw_option_c(fc):
    """C / FURNACE SMOCK — Quilted oil-darkened forge smock, boiled-leather yoke, buckled chaps."""
    pal = {
        "hood_base": "#2b302a",
        "hood_lit": "#494f43",
        "hood_rim": "#8e917d",
        "smock_dk": "#282c25",
        "smock_mid": "#41463a",
        "smock_lit": "#606452",
        "smock_rim": "#96967c",
        "yoke_dk": "#2a1d17",
        "yoke_mid": "#4a3326",
        "yoke_lit": "#704d38",
        "yoke_rim": "#a87e5a",
        "trouser_dk": "#2d2a27",
        "trouser_lt": "#49433d",
        "boot_dk": "#251b17",
        "boot_mid": "#473327",
        "boot_rim": "#80604a",
    }

    draw_legs_and_boots(fc, pal, "C")

    # Arms: Padded quilted sleeves + thick leather cuff guards
    ink = "#151517"
    for s in (-1, 1):
        fc.S = s
        fc.poly(
            ink,
            48, 96, 90, 112, 108, 182, 118, 214, 114, 234,
            124, 296, 130, 326, 117, 350, 102, 344, 96, 320,
            92, 334, 88, 304, 90, 284, 72, 218, 44, 158,
        )
        # Quilted padded sleeve
        fc.poly(pal["smock_mid"], 54, 114, 88, 124, 106, 206, 80, 216, 56, 158)
        fc.poly(pal["smock_lit"], 60, 120, 82, 128, 95, 198, 82, 204)
        # Quilting seam lines on sleeve
        for qy in (148, 174, 198):
            fc.line("#232620", 60 + (qy - 148) * 0.35, qy, 95 + (qy - 148) * 0.25, qy - 6, w=1.4)
        # Heavy boiled-leather forearm guard + cuffed glove
        fc.poly(pal["yoke_dk"], 78, 210, 114, 204, 121, 296, 92, 300)
        fc.poly(pal["yoke_mid"], 83, 214, 108, 209, 114, 290, 96, 294)
        fc.line(pal["yoke_rim"], 82, 214, 110, 209, w=1.6)
        fc.rivet(108, 232, r=1.9)
        fc.rivet(111, 272, r=1.9)
        # Gloved/wrapped dark hand
        fc.poly("#3c2b22", 95, 298, 118, 292, 126, 324, 115, 346, 103, 336, 106, 318, 95, 324)
        fc.poly("#614637", 101, 300, 114, 296, 119, 320, 110, 330)
        for j in range(3):
            fc.line(ink, 109 + j * 5.5, 322, 106 + j * 5.5, 340, w=1.0)
    fc.S = 1.0

    # Knee-length QUILTED CANVAS/LINEN FORGE SMOCK (oil-darkened & padded against sparks)
    fc.poly("#1b1d19", -62, 112, 62, 112, 64, 240, 86, 456, -84, 456, -64, 240)
    fc.poly(pal["smock_mid"], -58, 116, 58, 116, 60, 238, 80, 448, -78, 448, -60, 238)
    fc.poly(pal["smock_lit"], -54, 120, 8, 120, 4, 440, -70, 440, -56, 238)
    # Center-front walking slit at bottom of smock
    fc.poly("#161518", -5, 360, 5, 360, 10, 450, -10, 450)
    # Vertical quilting channels on torso & skirt
    for qx in (-44, -22, 0, 22, 44):
        top_y = 148 if abs(qx) < 35 else 160
        bot_y = 356 if qx == 0 else 442
        flare = qx * 1.25
        fc.line("#232720", qx, top_y, qx, 228, flare, bot_y, w=1.4)
        fc.line(mix_hex(pal["smock_lit"], "#a6a68c", 0.25, 130), qx - 2, top_y, qx - 2, 228, flare - 2, bot_y, w=0.9)
    # Scorch-darkened lower hem + visible soot smudges
    fc.soot_streaks(-76, 76, 360, 448, count=30, alpha=95)
    fc.soot_streaks(-52, 52, 180, 226, count=10, alpha=65)
    fc.line(pal["smock_rim"], -58, 120, -60, 238, -78, 448, w=1.6)

    # Stiff BOILED-LEATHER SHOULDER YOKE / GORGET GUARD (utilitarian forge protection)
    fc.poly(pal["yoke_dk"], -96, 152, -74, 100, -30, 84, 30, 84, 74, 100, 96, 152, 54, 166, 0, 184, -54, 166)
    fc.poly(pal["yoke_mid"], -90, 148, -70, 104, -28, 88, 28, 88, 70, 104, 90, 148, 50, 160, 0, 176, -50, 160)
    fc.poly(pal["yoke_lit"], -86, 144, -67, 106, -26, 91, 8, 91, 4, 170, -48, 156)
    fc.line(pal["yoke_rim"], -90, 148, -70, 104, -28, 88, 28, 88, w=1.8)
    # Rivets along yoke edge
    for rx, ry in [(-72, 142), (-42, 154), (0, 168), (42, 154), (72, 142)]:
        fc.rivet(rx, ry, r=2.3)

    # Broad iron-studded waist belt with twin forged buckles + hanging iron rings
    fc.poly("#1a120f", -63, 214, 63, 214, 65, 258, -65, 258)
    fc.poly("#472e20", -60, 218, 60, 218, 62, 253, -62, 253)
    fc.line("#a67d54", -59, 220, 59, 220, w=1.6)
    fc.line("#231610", -60, 236, 60, 236, w=2.0)
    # Twin forged iron buckles
    for by in (221, 239):
        fc.line("#aeb3bc", -11, by, 11, by, 11, by + 11, -11, by + 11, -11, by, w=2.0)
    for rx in (-48, -32, 32, 48):
        fc.rivet(rx, 227, r=1.9)
        fc.rivet(rx, 244, r=1.9)
    # Hanging iron utility rings on left & right hip
    for hx in (-52, 52):
        fc.dot("#1a1b1f", hx, 266, 9.0)
        fc.dot("#7e848d", hx, 266, 7.2)
        fc.dot(pal["smock_mid"], hx, 266, 4.0)

    draw_hood_and_eyes(fc, pal, "C")
    return ["#2f352e", "#4e5243", "#9d8056", "#362823", "#a79b84"]


def build_main_board():
    rng = random.Random(61)
    im = Image.new("RGB", (3200, 1800), "#161719")
    d = ImageDraw.Draw(im, "RGBA")

    caption(
        d,
        800,
        36,
        "R Y L M    /    THE APPRENTICE                                    COSTUME STUDIES    •    07B",
        22,
    )

    columns = [
        (
            284,
            draw_option_a,
            "A   /   Cinder Apron",
            "Split oxhide apron  ·  crossed harness  ·  rolled sleeves",
            False,
        ),
        (
            800,
            draw_option_b,
            "B   /   Bellows Mantle",
            "Singed wool shawl  ·  suede tool-skirt  ·  gauntlet left",
            True,
        ),
        (
            1316,
            draw_option_c,
            "C   /   Furnace Smock",
            "Quilted forge smock  ·  boiled-leather yoke  ·  chaps",
            False,
        ),
    ]

    for col_x, fn, title, sub, warm in columns:
        paint_backdrop(im, d, col_x, rng, warm_glow=warm)
        fc = FigureCanvas(im, d, col_x, origin_y=85, rng=rng)
        swatches = fn(fc)
        caption(d, col_x, 792, title, 25)
        caption(d, col_x, 829, sub, 20, body=True)
        for j, c in enumerate(swatches):
            d.rectangle(
                (2 * col_x - 134 + j * 55, 1720, 2 * col_x - 87 + j * 55, 1734),
                fill=c,
            )

    # Subtle paper/film grain matching studies.png
    noise = Image.effect_noise(im.size, 11).convert("RGB")
    im_noisy = ImageChops.add(im, noise, offset=-128)
    out_main = im_noisy.resize((1600, 900), Image.Resampling.LANCZOS)
    out_main.save(OUT / "source.png")
    return im  # Return clean 3200x1800 for crisp detail crops


def build_detail_sheet(hi_res_board):
    """Build companion 1600x900 sheet: zoomed hood/eye close-ups + waist/gear crops + silhouette strip."""
    sheet = Image.new("RGB", (3200, 1800), "#151618")
    d = ImageDraw.Draw(sheet, "RGBA")

    caption(
        d,
        800,
        36,
        "R Y L M    /    THE APPRENTICE                          HOOD, EYES & SILHOUETTE CHECK    •    07B",
        21,
    )

    col_centers = [284, 800, 1316]
    labels = ["A  /  Cinder Apron", "B  /  Bellows Mantle", "C  /  Furnace Smock"]
    notes = [
        "Soot cowl · iron ring harness · split apron + tongs",
        "Battered hood · iron cloak pin · gauntlet + pouch",
        "Peaked oilcloth brim · riveted leather yoke · twin buckles",
    ]

    # Top row: 3 zoomed hood/face/shoulder close-ups (each 880x620 on 3200x1800 canvas)
    for idx, cx in enumerate(col_centers):
        # Crop head + shoulders from hi_res_board (logical x: cx-115..cx+115, y: 75..265)
        crop_box = (
            int(2 * (cx - 115)),
            int(2 * 75),
            int(2 * (cx + 115)),
            int(2 * 265),
        )
        crop = hi_res_board.crop(crop_box).resize((880, 726), Image.Resampling.LANCZOS)
        dx = 160 + idx * 1000
        dy = 130
        sheet.paste(crop, (dx, dy))
        d.rectangle((dx, dy, dx + 880, dy + 726), outline="#7a6138", width=3)
        caption(d, (dx + 440) / 2, 452, labels[idx], 20)
        caption(d, (dx + 440) / 2, 478, notes[idx], 17, body=True, fill="#cfc7b4")

    # Bottom-left & center: 3 belt/apron/boot detail crops
    for idx, cx in enumerate(col_centers):
        crop_box = (
            int(2 * (cx - 135)),
            int(2 * 290),
            int(2 * (cx + 135)),
            int(2 * 520),
        )
        crop = hi_res_board.crop(crop_box).resize((620, 528), Image.Resampling.LANCZOS)
        dx = 160 + idx * 670
        dy = 1040
        sheet.paste(crop, (dx, dy))
        d.rectangle((dx, dy, dx + 620, dy + 528), outline="#5c4b2f", width=2)

    caption(d, 580, 818, "Waist, Apron & Tool-Belt Material Studies (A / B / C)", 18, body=True)

    # Bottom-right: Solid-value silhouette comparison box (proves readability at distance)
    sx0, sy0, sw, sh = 2210, 1040, 830, 528
    d.rectangle((sx0, sy0, sx0 + sw, sy0 + sh), fill="#8e989b", outline="#7a6138", width=3)
    draw_fns = [draw_option_a, draw_option_b, draw_option_c]
    for idx, fn in enumerate(draw_fns):
        # Render figure cleanly onto transparent RGBA canvas for an exact silhouette
        layer = Image.new("RGBA", (800, 1600), (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer, "RGBA")
        fc_sil = FigureCanvas(layer, ld, col_x=200, origin_y=60, rng=random.Random(61 + idx))
        fn(fc_sil)
        alpha = layer.getchannel("A")
        solid = Image.new("RGBA", layer.size, (18, 20, 24, 255))
        solid.putalpha(alpha)
        # Crop tight to figure height
        sil_crop = solid.crop((40, 80, 760, 1480)).resize((250, 486), Image.Resampling.LANCZOS)
        sheet.paste(sil_crop, (sx0 + 25 + idx * 265, sy0 + 20), sil_crop)
        caption(d, (sx0 + 150 + idx * 265) / 2, 795, ["A", "B", "C"][idx], 18, fill="#1a1c20")

    caption(d, (sx0 + sw / 2) / 2, 818, "Silhouette Readability Check (Gameplay Distance)", 18, body=True)

    noise = Image.effect_noise(sheet.size, 8).convert("RGB")
    sheet = ImageChops.add(sheet, noise, offset=-128).resize((1600, 900), Image.Resampling.LANCZOS)
    sheet.save(OUT / "details.png")


if __name__ == "__main__":
    hi_board = build_main_board()
    build_detail_sheet(hi_board)
    print("Wrote:", OUT / "source.png", OUT / "details.png")
