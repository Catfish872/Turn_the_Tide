#!/usr/bin/env python3
"""Remove the diffuse source matte and align the caster's support foot."""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image

from pack_solo_motion import CELL, RESAMPLE, clean_alpha, grid, inbetweens
from pack_thornhound import body

ROOT=Path(__file__).resolve().parents[2]


def build(sheet):
    raw=[body(clean_alpha(frame)) for frame in grid(sheet,4,2)]
    scale=min(344/max(r-l for _,(l,t,r,b),_ in raw),
              216/max(b-t for _,(l,t,r,b),_ in raw))
    keys=[]
    for i,(cel,(l,t,r,b),_) in enumerate(raw):
        # In these poses the candle prop moves much farther than the arm.
        # The torso stays registered relative to the artist-placed pelvis.
        # Manual pelvis anchors measured in the source 4×2 tile array.
        hip=(249,254,244,243,276,255,278,254)[i]
        crop=(max(0,l-1),max(0,t-1),min(cel.width,r+1),min(cel.height,b+1))
        im=cel.crop(crop)
        im=im.resize((round(im.width*scale),round(im.height*scale)),RESAMPLE)
        x=min(380-im.width,max(4,round(196-(hip-crop[0])*scale)))
        y=round(232-(b-crop[1])*scale)
        assert x>=4 and y>=4
        layer=Image.new("RGBA",CELL)
        layer.paste(im,(x,y))
        keys.append(layer)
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
    atlas.save(ROOT/'assets/motion'/'chapel_cast.png',optimize=True)
    hit=np.asarray(frames[12])
    # The leftmost visible burning crown is used as the projectile origin.
    mask=(hit[:,:,3]>170) & (hit[:,:,0]>164) & (hit[:,:,1]>98)
    yy,xx=np.where(mask)
    staff=xx<xx.min()+14
    print("contact source in frame 12:",float(np.median(xx[staff])),float(np.median(yy[staff])))


if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("sheet",type=Path)
    build(p.parse_args().sheet)
