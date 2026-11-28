#!/usr/bin/env python3
"""Build forward, non-looping field sequences from 12 generated key images."""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image
from pack_solo_motion import grid
from pack_tide_motion import make_effect

CELL=(416,224)


def between(a,b):
    a,b=[np.asarray(i).astype(np.float32)/255 for i in (a,b)]
    alpha=(a[...,3:]+b[...,3:])*.5
    rgb=(a[...,:3]*a[...,3:]+b[...,:3]*b[...,3:])*.5/np.maximum(alpha,.001)
    return Image.fromarray(np.clip(np.concatenate([rgb,alpha],axis=-1)*255,0,255).astype(np.uint8))


def pack(path):
    keys=[make_effect(i).resize(CELL,Image.Resampling.LANCZOS) for i in grid(path,4,3)]
    out=Image.new("RGBA",(CELL[0]*4,CELL[1]*6))
    frames=[]
    for i,frame in enumerate(keys):
        frames.append(frame)
        if i+1<len(keys):
            frames.append(between(frame,keys[i+1]))
    assert len(frames)==23 and len(set(im.tobytes() for im in frames))==23
    for i,f in enumerate(frames):
        out.paste(f,((i%4)*CELL[0],(i//4)*CELL[1]))
    return out


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    for name in ("eddy","ritual","out"):
        parser.add_argument("--"+name,type=Path,required=True)
    a=parser.parse_args()
    a.out.mkdir(parents=True,exist_ok=True)
    for key in ("eddy","ritual"):
        pack(getattr(a,key)).save(a.out/(key+".png"),optimize=True)
