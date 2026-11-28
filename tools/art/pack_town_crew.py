#!/usr/bin/env python3
"""Pack approved NPC alpha to inspectable small standing portraits."""
import argparse
from pathlib import Path

from PIL import Image
from pack_solo_motion import grid
from pack_thornhound import body

ROOT=Path(__file__).resolve().parents[2]/"assets"/"crew"


def pack(sheet):
    for i,frame in enumerate(grid(sheet,3,2)):
        cel,box,_=body(frame)
        cropped=cel.crop(box)
        cropped.thumbnail((300,360),Image.Resampling.LANCZOS)
        cropped.save(ROOT/f"town_npc_{i+3}.webp",quality=89,method=6)
        remaining=cel.crop((box[0],box[1],box[2],box[1]+round((box[3]-box[1])*.46)))
        # Keep the portrait as a square with transparent side columns and a fixed crop.
        remaining.thumbnail((224,224),Image.Resampling.LANCZOS)
        portrait=Image.new("RGBA",(224,224))
        portrait.paste(remaining,((224-remaining.width)//2,0))
        portrait.save(ROOT/f"town_portrait_{i+3}.webp",quality=88,method=6)


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("sheet",type=Path)
    pack(parser.parse_args().sheet)
