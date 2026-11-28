#!/usr/bin/env python3
"""Register Abyss lunge keyframes to a fixed foot line and chest pivot."""
import argparse
from pathlib import Path

from PIL import Image
from pack_solo_motion import CELL, RESAMPLE, inbetweens
from pack_thornhound import body

ROOT=Path(__file__).resolve().parents[2]


def pack(source):
    art=Image.open(source).convert("RGBA")
    assert art.size==(1774,887)
    # Crops separate the actual characters even when a long blade crosses a grid division.
    boxes=[(32,41,425,423),(470,41,872,423),(1026,0,1309,423),(1433,15,1748,422),
           (0,491,479,855),(478,493,906,854),(937,481,1318,855),(1348,480,1741,856)]
    bodies=[body(art.crop(box)) for box in boxes]
    factor=min(.94,min(320/(r-l) for _,(l,t,r,b),_ in bodies),
               min(214/(b-t) for _,(l,t,r,b),_ in bodies))
    keys=[]
    for source,(l,t,r,b),chest in bodies:
        crop=(max(0,l-1),max(0,t-1),min(source.width,r+1),min(source.height,b+1))
        im=source.crop(crop)
        im=im.resize((round(im.width*factor),round(im.height*factor)),RESAMPLE)
        x=round(192-(chest-crop[0])*factor)
        x=min(377-im.width,max(7,x))
        y=round(233-(b-crop[1])*factor)
        assert x>=6 and y>=12
        cell=Image.new("RGBA",CELL)
        cell.paste(im,(x,y))
        keys.append(cell)
    keys[-1]=keys[0]
    frames=[]
    for i,key in enumerate(keys):
        frames.append(key)
        if i<7:
            n=1 if i==3 else 2
            frames.extend(inbetweens(key,keys[i+1],[(j+1)/(n+1) for j in range(n)]))
    assert len(frames)==21
    atlas=Image.new("RGBA",(CELL[0]*4,CELL[1]*6))
    for i,frame in enumerate(frames):
        atlas.paste(frame,(i%4*CELL[0],i//4*CELL[1]))
    atlas.save(ROOT/'assets/motion'/'abyss_lance.png',optimize=True)


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("sheet",type=Path)
    args=parser.parse_args()
    pack(args.sheet)
