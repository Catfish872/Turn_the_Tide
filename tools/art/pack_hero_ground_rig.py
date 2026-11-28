#!/usr/bin/env python3
"""Cut rigid upper art and articulated leg pieces from the reviewed sprint keys."""
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
CELL = (384, 256)


def mask_polygon(frame, polygon):
    width, height = frame.size
    mask = Image.new("L", (width * 3, height * 3))
    ImageDraw.Draw(mask).polygon([(x * 3, y * 3) for x, y in polygon], fill=255)
    piece = frame.copy()
    alpha = ImageChops.multiply(
        frame.getchannel("A"), mask.resize(frame.size, Image.Resampling.LANCZOS)
    )
    piece.putalpha(alpha)
    return piece


def build():
    old = Image.open(ROOT / "assets/motion/run_stride.webp").convert("RGBA")

    def key(i):
        x, y = i % 4 * CELL[0], i // 4 * CELL[1]
        return old.crop((x, y, x + CELL[0], y + CELL[1]))

    original, torso = key(0), key(6)
    masks = [
        (torso, [(0,0),(384,0),(384,256),(201,256),(201,128),(184,126),
                 (174,124),(164,134),(152,146),(140,145),(124,172),
                 (114,187),(98,194),(0,195)]),
        (original, [(145,141),(162,141),(181,143),(198,156),(202,174),
                    (191,191),(177,193),(169,172),(149,164),(142,152)]),
        (original, [(180,174),(203,174),(212,198),(218,223),(211,230),
                    (194,225),(190,207),(180,195)]),
        (original, [(192,216),(211,213),(220,224),(238,224),(241,245),
                    (194,245),(190,229)]),
    ]
    atlas = Image.new("RGBA", (len(masks) * CELL[0], CELL[1]))
    for i, (source, points) in enumerate(masks):
        piece = mask_polygon(source, points)
        if not piece.getchannel("A").getbbox():
            raise ValueError(f"Missing hero rig component {i}")
        atlas.paste(piece, (i * CELL[0], 0))
    # Keep the spear tip and painted outlines exactly as extracted, lossless.
    atlas.save(ROOT / "assets/motion/hero_ground_rig.webp", lossless=True, method=6, exact=True)


if __name__ == "__main__":
    build()
