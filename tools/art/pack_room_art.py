#!/usr/bin/env python3
"""Package reviewed generated room plates, prop and enemy sprites for Godot."""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps


def pack_plate(source, dest):
    width, height = 1280, 720
    image = ImageOps.fit(Image.open(source).convert("RGB"), (width, height), Image.Resampling.LANCZOS)
    image.save(dest, "WEBP", quality=87, method=6)


def transparent(source):
    image = Image.open(source).convert("RGBA")
    rgba = np.asarray(image).copy()
    alpha = rgba[...,3]
    assert (alpha<12).mean()>.10, f"Expected honest alpha: {source}"
    rgba[alpha<12] = 0
    return Image.fromarray(rgba)


def pack_prop(source, dest):
    image=transparent(source)
    image=image.crop(image.getchannel("A").getbbox())
    image.thumbnail((384,512),Image.Resampling.LANCZOS)
    image.save(dest, "WEBP", lossless=True, method=5)


def pack_portrait(source, dest):
    image=transparent(source)
    image=image.crop(image.getchannel("A").getbbox())
    image.thumbnail((405,325),Image.Resampling.LANCZOS)
    image.save(dest, optimize=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--plate", nargs=2, action="append", default=[])
    parser.add_argument("--portrait", nargs=2, action="append", default=[])
    parser.add_argument("--door", type=Path)
    args=parser.parse_args()
    rooms=args.root/"assets/rooms"
    rooms.mkdir(exist_ok=True, parents=True)
    for name, source in args.plate:
        pack_plate(source, rooms/(name+".webp"))
    for name, source in args.portrait:
        pack_portrait(source, args.root/"assets/crew"/(name+".png"))
    if args.door:
        pack_prop(args.door, rooms/"door.webp")


if __name__=="__main__":
    main()
