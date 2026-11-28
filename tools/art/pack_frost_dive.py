#!/usr/bin/env python3
"""Register the frost dragon on an anatomical trunk and talon baseline."""
import argparse
from pathlib import Path

from PIL import Image

from pack_solo_motion import CELL, RESAMPLE, grid, inbetweens
from pack_thornhound import body

ROOT=Path(__file__).resolve().parents[2]


def pack(source):
    cells=[body(frame) for frame in grid(source,4,2)]
    # Global scale keeps the head the same size across folded wings and glides.
    factor=min(343/max(r-l for _,(l,t,r,b),_ in cells),
               218/max(b-t for _,(l,t,r,b),_ in cells))
    keys=[]
    # Contact-point offsets are relative to the simulation root. No rotation is applied to the celestial arc.
    y_offsets=(0,0,-1,-8,-10,0,0,0)
    for i,(cel,(l,t,r,b),torso) in enumerate(cells):
        crop=(max(0,l-2),max(0,t-2),min(cel.width,r+2),min(cel.height,b+2))
        im=cel.crop(crop)
        im=im.resize((round(im.width*factor),round(im.height*factor)),RESAMPLE)
        xf=round(193-(torso-crop[0])*factor)
        xf=min(CELL[0]-4-im.width,max(4,xf))
        yf=round(234-(b-crop[1])*factor)+y_offsets[i]
        assert xf>=4 and yf>=4
        out=Image.new("RGBA",CELL)
        out.paste(im,(xf,yf))
        keys.append(out)
    keys[-1]=keys[0]
    frames=[]
    for i,key in enumerate(keys):
        frames.append(key)
        if i<7:
            frames.extend(inbetweens(key,keys[i+1],[1/3,2/3]))
    assert len(frames)==22
    atlas=Image.new("RGBA",(CELL[0]*4,CELL[1]*6))
    for i,frame in enumerate(frames):
        atlas.paste(frame,(i%4*CELL[0],i//4*CELL[1]))
    atlas.save(ROOT/'assets/motion'/'frost_dive.png',optimize=True)


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("sheet",type=Path)
    pack(parser.parse_args().sheet)
