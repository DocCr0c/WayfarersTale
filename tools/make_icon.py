#!/usr/bin/env python3
"""Draws the Wayfarer's Tale logo: a red wax seal with an embossed open book.

Own artwork only: noise, Bezier curves and simple shapes; no game texture, no font, no other addon's art.
Same palette as the reading window (tools/make_media.py, INK in Window.lua). Needs Pillow and NumPy;
the output is deterministic.

    python3 tools/make_icon.py

Writes:
  docs/media/logo.png            1024x1024, seal and ribbon on parchment (README, CurseForge avatar:
                                 square PNG, at least 400x400, larger is downscaled)
  WayfarersTale/Media/Icon.tga   64x64, the seal alone on transparency (## IconTexture in the TOC)
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..")
S = 2048                                   # supersampled canvas, scaled down for output
INK = (64, 41, 18)
PAPER = np.array([236, 220, 180], dtype=np.float32)
WAX = (142, 32, 26)
RIBBON = (46, 70, 52)


def noise(rng, cell):
    """Smooth value noise in 0..1: random values on a coarse grid, scaled up bicubically."""
    small = rng.random((max(2, S // cell), max(2, S // cell)))
    image = Image.fromarray((small * 255).astype(np.uint8), "L").resize((S, S), Image.BICUBIC)
    return np.asarray(image, dtype=np.float32) / 255


def fractal(rng, cells, weights):
    return sum(noise(rng, cell) * weight for cell, weight in zip(cells, weights)) / sum(weights)


def bezier(points, n=400):
    """Points along a Bezier curve of any degree (de Casteljau)."""
    p = [np.array(point, dtype=np.float64) for point in points]
    t = np.linspace(0, 1, n)[:, None]
    while len(p) > 1:
        p = [(1 - t) * a + t * b for a, b in zip(p[:-1], p[1:])]
    return p[0]


class Layer:
    """A coverage mask at canvas size, composited with a colour afterwards."""

    def __init__(self):
        self.img = Image.new("L", (S, S), 0)
        self.draw = ImageDraw.Draw(self.img)

    def arr(self, blur=0):
        img = self.img.filter(ImageFilter.GaussianBlur(blur)) if blur else self.img
        return np.asarray(img, dtype=np.float32) / 255

    def stroke(self, pts, width):
        for x, y in pts:
            self.draw.ellipse([x - width / 2, y - width / 2, x + width / 2, y + width / 2], fill=255)

    def outline(self, pts, width):
        """Closed outline through the given corner points, as a round-capped stroke."""
        pts = np.vstack([pts, pts[:1]])
        for a, b in zip(pts[:-1], pts[1:]):
            steps = max(2, int(np.hypot(*(b - a)) / 3))
            self.stroke([a + (b - a) * t for t in np.linspace(0, 1, steps)], width)

    def polygon(self, pts):
        self.draw.polygon([tuple(p) for p in pts], fill=255)


def comp(rgb, mask, color, opacity=1.0):
    a = (mask * opacity)[..., None]
    return rgb * (1 - a) + np.array(color, dtype=np.float32) * a


def multiply(rgb, mask, color, opacity=1.0):
    a = (mask * opacity)[..., None]
    return rgb * (1 - a) + rgb * (np.array(color, dtype=np.float32) / 255) * a


def shift(img, dx, dy):
    return img.transform((S, S), Image.AFFINE, (1, 0, -dx, 0, 1, -dy))


def shadow(rgb, mask, dx=18, dy=26, blur=28, opacity=0.38):
    m = shift(Image.fromarray((mask * 255).astype(np.uint8), "L"), dx, dy).filter(ImageFilter.GaussianBlur(blur))
    return multiply(rgb, np.asarray(m, dtype=np.float32) / 255, (70, 40, 15), opacity)


def parchment(rng):
    """Full-bleed aged paper: blotches, grain, fibres and a burnt vignette towards the edges."""
    blotch = fractal(rng, (512, 256, 96, 32), (4, 3, 2, 1))
    grain = noise(rng, 3)
    fibres = np.asarray(Image.fromarray((rng.random((S, S)) * 255).astype(np.uint8), "L")
                        .filter(ImageFilter.GaussianBlur(1.2)).resize((S, S // 8)).resize((S, S), Image.BILINEAR),
                        dtype=np.float32) / 255
    y, x = np.mgrid[0:S, 0:S].astype(np.float32) / (S - 1)
    dist = np.sqrt((x - 0.5) ** 2 + (y - 0.5) ** 2) / 0.7071 + (fractal(rng, (128, 48, 16), (3, 2, 1)) - 0.5) * 0.08
    rim = np.clip((dist - 0.55) / 0.45, 0, 1) ** 1.6
    shade = 1 - 0.24 * (blotch - 0.5) - 0.08 * (grain - 0.5) - 0.06 * (fibres - 0.5) - 0.5 * rim
    rgb = PAPER * shade[..., None]
    burnt = np.clip((rim - 0.55) / 0.45, 0, 1) * 0.65
    return comp(rgb, burnt, (96, 58, 26))


def frame(rgb, rng, inset=92):
    """Double ink rule with small corner diamonds, like the window's dividers."""
    layer = Layer()
    for off, width in ((inset, 14), (inset + 30, 5)):
        layer.draw.rectangle([off, off, S - off, S - off], outline=255, width=width)
    for cx in (inset + 15, S - inset - 15):
        for cy in (inset + 15, S - inset - 15):
            layer.polygon([(cx, cy - 34), (cx + 34, cy), (cx, cy + 34), (cx - 34, cy)])
    uneven = 0.86 + 0.14 * fractal(rng, (64, 16, 4), (3, 2, 1))   # hand-laid ink, not vector-flat
    return comp(rgb, layer.arr(1.2) * uneven, INK, 0.92)


def ribbons(rgb, cx, cy):
    """Two ribbon tails hanging from under the seal."""
    fill, edge = Layer(), Layer()
    for side in (-1, 1):
        a = np.array([cx + side * 60, cy + 200])
        b = np.array([cx + side * 330, cy + 820])
        half = np.array([110, 0])
        tail = np.array([a - half * 0.9, a + half * 0.9, b + half, b + np.array([0, -90]), b - half])
        fill.polygon(tail)
        edge.outline(tail, 12)
    rgb = shadow(rgb, fill.arr(), opacity=0.3)
    rgb = comp(rgb, fill.arr(1), RIBBON)
    return comp(rgb, edge.arr(1), INK, 0.85)


def book_outline(cx, cy, w, h, dip, lift):
    """Outline of the left and right page of an open book seen from the front."""
    top, bottom = cy - h / 2, cy + h / 2
    left = np.vstack([
        bezier([(cx, top + dip), (cx - w * 0.35, top - lift), (cx - w * 0.75, top - lift * 0.6), (cx - w, top)]),
        [(cx - w, bottom)],
        bezier([(cx - w, bottom), (cx - w * 0.7, bottom - lift * 0.55), (cx - w * 0.3, bottom - lift * 0.8),
                (cx, bottom + dip)]),
    ])
    right = left.copy()
    right[:, 0] = 2 * cx - right[:, 0]
    return left, right


def seal(rgb, rng, cx, cy, radius=560):
    """Red wax blob with a raised ring, a bead ring, an embossed open book and a small star.

    Returns the image and the seal's coverage mask (used as alpha for the in-game icon).
    """
    ang = np.linspace(0, 2 * math.pi, 720, endpoint=False)
    wobble = sum(amp * np.sin(k * ang + rng.random() * 2 * math.pi)
                 for k, amp in ((3, 0.025), (5, 0.02), (9, 0.015), (17, 0.01)))
    blob = Layer()
    blob.polygon(np.stack([cx + radius * (1 + wobble) * np.cos(ang), cy + radius * (1 + wobble) * np.sin(ang)], 1))
    mask = blob.arr(1.5)
    rgb = shadow(rgb, mask, dx=22, dy=30, blur=30, opacity=0.45)

    y, x = np.mgrid[0:S, 0:S].astype(np.float32)
    lx, ly = (x - cx) / radius, (y - cy) / radius
    light = np.clip(0.95 - 0.35 * (lx * 0.6 + ly * 0.8), 0.45, 1.25)           # light from the top left
    wax = np.array(WAX, dtype=np.float32) * light[..., None]
    rgb = rgb * (1 - mask[..., None]) + wax * mask[..., None]

    def emboss(layer, depth):
        """Raised shape: highlight on its top-left edge, shadow on its bottom-right edge."""
        nonlocal rgb
        soft = layer.img.filter(ImageFilter.GaussianBlur(3))
        base = np.asarray(soft, np.float32) / 255
        below = np.asarray(shift(soft, -depth, -depth), np.float32) / 255
        above = np.asarray(shift(soft, depth, depth), np.float32) / 255
        rgb = comp(rgb, np.clip(base - above, 0, 1) * mask, (235, 120, 100), 0.55)
        rgb = comp(rgb, np.clip(base - below, 0, 1) * mask, (50, 8, 6), 0.62)

    ring = Layer()
    ring.draw.ellipse([cx - 430, cy - 430, cx + 430, cy + 430], outline=255, width=26)
    emboss(ring, 7)

    beads = Layer()
    for i in range(36):
        a = 2 * math.pi * i / 36
        bx, by = cx + 372 * math.cos(a), cy + 372 * math.sin(a)
        beads.draw.ellipse([bx - 13, by - 13, bx + 13, by + 13], fill=255)
    emboss(beads, 5)

    book = Layer()
    for page in book_outline(cx, cy + 10, 230, 290, 22, 34):
        book.polygon(page)
    book.draw.rectangle([cx - 9, cy - 200, cx + 9, cy + 200], fill=0)                # gutter between the pages
    emboss(book, 8)
    lines = Layer()
    top = cy + 10 - 145
    for i in range(5):
        f = 0.24 + i * 0.13
        yy = top + 290 * f
        for side in (-1, 1):
            x0, x1 = cx + side * 45, cx + side * 190
            lines.stroke(bezier([(x0, yy + 14), ((x0 + x1) / 2, yy - 18 * (1 - f)), (x1, yy - 6)], 120), 11)
    rgb = multiply(rgb, lines.arr(1.5) * mask, (120, 40, 35), 0.8)

    star = Layer()
    star.polygon([(cx + (52 if i % 2 == 0 else 20) * math.cos(math.pi * i / 4 - math.pi / 2),
                   cy - 250 + (52 if i % 2 == 0 else 20) * math.sin(math.pi * i / 4 - math.pi / 2))
                  for i in range(8)])
    emboss(star, 5)

    gloss = np.clip(1 - np.hypot(lx + 0.45, ly + 0.5) / 0.35, 0, 1) ** 2 * mask
    return comp(rgb, gloss, (255, 200, 180), 0.25), mask


def logo():
    rng = np.random.default_rng(13)
    rgb = frame(parchment(rng), rng)
    rgb = ribbons(rgb, S / 2, S / 2)
    rgb, _ = seal(rgb, np.random.default_rng(63), S / 2, S / 2)
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB").resize((1024, 1024), Image.LANCZOS)


def icon():
    """The seal alone, filling the square, on transparency; parchment-coloured base keeps the edge clean."""
    rgb = np.broadcast_to(PAPER, (S, S, 3)).copy()
    rgb, mask = seal(rgb, np.random.default_rng(63), S / 2, S / 2, radius=560)
    image = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), mask * 255]).astype(np.uint8), "RGBA")
    return image.crop((S / 2 - 620, S / 2 - 620, S / 2 + 620, S / 2 + 620)).resize((64, 64), Image.LANCZOS)


if __name__ == "__main__":
    os.makedirs(os.path.join(ROOT, "docs", "media"), exist_ok=True)
    logo().save(os.path.join(ROOT, "docs", "media", "logo.png"), optimize=True)
    icon().save(os.path.join(ROOT, "WayfarersTale", "Media", "Icon.tga"), compression=None)
    print("Logo and icon written")
