#!/usr/bin/env python3
"""Convert painted equipment sheets with a solid matte to transparent WebP.

Each cell shares its original coordinates. Decontaminate antialiased edges
against the measured matte and leave the opaque part of the icon unchanged.
"""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

CELL = 112


def cutout(tile: Image.Image) -> Image.Image:
    rgba = np.asarray(tile.convert("RGBA"))
    if rgba[..., 3].min() == 0:
        return tile.convert("RGBA")
    rgb = rgba[..., :3].astype(np.float32)
    border = np.concatenate((rgb[0], rgb[-1], rgb[:, 0], rgb[:, -1]))
    matte = np.median(border, axis=0)
    distance = np.linalg.norm(rgb - matte, axis=2)
    # Keep dark details enclosed by the object, instead of keying out every
    # dark pixel. Larger negative spaces (e.g. inside a ring) remain clear.
    labels, _ = ndimage.label(distance > 7, structure=np.ones((3, 3)))
    sizes = np.bincount(labels.ravel())
    sizes[0] = 0
    body = (labels != 0) & (sizes[labels] >= 16)
    holes = ndimage.binary_fill_holes(body) & ~body
    island, _ = ndimage.label(holes)
    small = holes & (np.bincount(island.ravel())[island] <= 32)
    inside = ndimage.binary_erosion(body | small) | small
    alpha = np.clip((distance - 4.5) / 22, 0, 1)
    alpha *= ndimage.binary_dilation(body)
    alpha[inside] = 1
    unmatted = (rgb - matte * (1 - alpha[..., None])) / np.maximum(alpha[..., None], .001)
    result = np.dstack((np.clip(unmatted, 0, 255), alpha * 255))
    return Image.fromarray(np.rint(result).astype(np.uint8), "RGBA")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sheet", nargs="+", type=Path)
    for path in parser.parse_args().sheet:
        sheet = Image.open(path).convert("RGBA")
        if sheet.width % CELL or sheet.height % CELL:
            raise ValueError(f"Unexpected equipment grid: {path}")
        for y in range(0, sheet.height, CELL):
            for x in range(0, sheet.width, CELL):
                tile = sheet.crop((x, y, x + CELL, y + CELL))
                sheet.paste(cutout(tile), (x, y))
        sheet.save(path, lossless=True, method=6)


if __name__ == "__main__":
    main()
