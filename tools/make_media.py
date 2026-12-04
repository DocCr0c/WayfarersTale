#!/usr/bin/env python3
"""Draws the reading window's own textures into WayfarersTale/Media/.

Everything here is generated from noise and simple shapes: no photo, no texture from the game or
another addon. Run it again after changing it (needs Pillow and NumPy); the output is deterministic.

    python3 tools/make_media.py
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "WayfarersTale", "Media")
RNG = np.random.default_rng(20261204)


def noise(size, cell):
    """Smooth value noise in 0..1: random values on a coarse grid, scaled up bicubically."""
    small = RNG.random((max(2, size // cell), max(2, size // cell)))
    image = Image.fromarray((small * 255).astype(np.uint8), "L").resize((size, size), Image.BICUBIC)
    return np.asarray(image, dtype=np.float32) / 255


def fractal(size, cells, weights):
    total = sum(noise(size, cell) * weight for cell, weight in zip(cells, weights))
    return total / sum(weights)


def save(array, name):
    image = Image.fromarray(np.clip(array, 0, 255).astype(np.uint8), "RGBA")
    image.save(os.path.join(OUT, name), compression=None)


def parchment(size=512):
    """Aged paper: warm base, blotches, fibres, darker rim and a slightly ragged, singed edge."""
    blotch = fractal(size, (128, 64, 24, 8), (4, 3, 2, 1))
    grain = noise(size, 2)
    fibres = np.asarray(
        Image.fromarray((RNG.random((size, size)) * 255).astype(np.uint8), "L")
        .filter(ImageFilter.GaussianBlur(0.6))
        .resize((size, size // 6))
        .resize((size, size), Image.BILINEAR),
        dtype=np.float32) / 255

    y, x = np.mgrid[0:size, 0:size].astype(np.float32) / (size - 1)
    edge = np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y))      # 0 at the rim, 0.5 in the middle
    ragged = edge + (fractal(size, (32, 12, 4), (3, 2, 1)) - 0.5) * 0.035
    rim = np.clip(1 - ragged / 0.12, 0, 1) ** 2                          # darkening towards the edge

    shade = 1.0 - 0.10 * (blotch - 0.5) * 2 - 0.035 * (grain - 0.5) * 2 - 0.03 * (fibres - 0.5) * 2
    shade = shade - 0.30 * rim
    base = np.array([236, 220, 180], dtype=np.float32)
    burnt = np.array([110, 70, 32], dtype=np.float32)
    rgb = base * shade[..., None]
    singe = np.clip(1 - ragged / 0.025, 0, 1)[..., None]                 # thin brown band at the very edge
    rgb = rgb * (1 - singe) + burnt * singe

    alpha = np.clip((ragged - 0.004) / 0.006, 0, 1) * 255
    save(np.dstack([rgb, alpha]), "Parchment.tga")


def divider(width=256, height=32):
    """An ink rule with a small diamond in the middle, tapering to both ends."""
    scale = 4
    image = Image.new("L", (width * scale, height * scale), 0)
    draw = ImageDraw.Draw(image)
    mid_x, mid_y = width * scale // 2, height * scale // 2
    for side in (-1, 1):
        for step in range(0, mid_x - 8 * scale, scale):
            thickness = 1.6 * scale * (1 - step / mid_x) ** 0.7
            x0 = mid_x + side * (12 * scale + step)
            draw.ellipse([x0 - thickness, mid_y - thickness / 2, x0 + thickness, mid_y + thickness / 2], fill=255)
    diamond = 7 * scale
    draw.polygon([(mid_x, mid_y - diamond), (mid_x + diamond, mid_y), (mid_x, mid_y + diamond),
                  (mid_x - diamond, mid_y)], fill=255)
    draw.polygon([(mid_x, mid_y - diamond // 2), (mid_x + diamond // 2, mid_y), (mid_x, mid_y + diamond // 2),
                  (mid_x - diamond // 2, mid_y)], fill=0)
    alpha = np.asarray(image.resize((width, height), Image.LANCZOS), dtype=np.float32)
    ink = np.full((height, width, 3), 255, dtype=np.float32)            # white: tinted in game
    save(np.dstack([ink, alpha]), "Divider.tga")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    parchment()
    divider()
    print("Media written to", os.path.normpath(OUT))
