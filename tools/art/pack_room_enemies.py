#!/usr/bin/env python3
"""Build two 16-frame enemy atlases from a 4 x 2 generated sheet per enemy."""
import argparse
from pathlib import Path
from tempfile import TemporaryDirectory

import numpy as np
from PIL import Image
from pack_solo_motion import pack_body


def build(source, stem, target):
    h_goal=196 if stem=="sentry" else 199
    im=Image.open(source).convert("RGBA")
    iw, ih=im.size
    with TemporaryDirectory() as temp:
        for i, mode in enumerate(("walk","attack")):
            row=Path(temp)/"row.png"
            im.crop((0, i*ih//2, iw, (i+1)*ih//2)).save(row)
            size=(320,216)
            atlas=pack_body(row,"run" if i==0 else stem,4,1,h_goal,[3]*4 if i==0 else [4]*3,size)
            if i==0:
                stable=Image.new("RGBA",atlas.size)
                for n in range(16):
                    x,y=n%4*size[0],n//4*size[1]
                    cell=atlas.crop((x,y,x+size[0],y+size[1]))
                    a=np.asarray(cell.getchannel("A"))
                    sole=np.where(a>115)[0].max()
                    registered=Image.new("RGBA",size)
                    registered.paste(cell,(0,200-sole))
                    stable.paste(registered,(x,y))
                atlas=stable
            atlas.save(target/(stem+"_"+mode+".png"),optimize=True)


if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--sentry",type=Path,required=True)
    p.add_argument("--crusher",type=Path,required=True)
    p.add_argument("--out",type=Path,required=True)
    o=p.parse_args()
    for kind in ("sentry","crusher"):
        build(getattr(o,kind),kind,o.out)
