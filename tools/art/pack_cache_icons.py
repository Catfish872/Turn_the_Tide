#!/usr/bin/env python3
"""Pack 12 authored salvage icons into one padded raw asset."""
import argparse
from pathlib import Path

from PIL import Image

from pack_solo_motion import grid
from pack_thornhound import body

ROOT=Path(__file__).resolve().parents[2]


def pack(sheet):
    atlas=Image.new("RGBA",(768,576))
    for i,base in enumerate(grid(sheet,4,3)):
        art,box,_=body(base)
        art=art.crop(box)
        art.thumbnail((164,164),Image.Resampling.LANCZOS)
        p=(192*(i%4)+(192-art.width)//2,192*(i//4)+(192-art.height)//2)
        atlas.paste(art,p)
    atlas.save(ROOT/'assets/equipment/cache_icons.webp',quality=90,method=6)


if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("sheet",type=Path)
    pack(p.parse_args().sheet)
