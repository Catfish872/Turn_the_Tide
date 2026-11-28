#!/usr/bin/env python3
"""Rebuild the existing run as a body-registered 16-frame periodic atlas."""
from pathlib import Path

import numpy as np
from PIL import Image
from pack_solo_motion import grid, inbetweens

ROOT=Path(__file__).resolve().parents[2]
# Reviewed face landmark for the eight original keys, in source cell pixels.
# The skin/hair boundary is more stable than a variable-length leading boot.
KEY_FACE=(186,180,208,229,130,185,219,231)
KEY_FACE_Y=(61,69,58,50,54,62,57,52)
TARGET_FACE_Y=(62,64,62,59,62,64,62,59)
TARGET_FACE=147
TARGET_SOLE=238


def anchor(frame, face, face_y=None, target_y=None):
    a=np.asarray(frame.getchannel("A"))
    foot=int(np.where(a>115)[0].max())
    out=Image.new("RGBA",frame.size)
    if face_y is not None:
        scale=(TARGET_SOLE-target_y)/(foot-face_y)
        frame=frame.resize((frame.width,round(frame.height*scale)),Image.Resampling.LANCZOS)
        foot=round(foot*scale)
    out.paste(frame,(TARGET_FACE-face,TARGET_SOLE-foot))
    return out


def main():
    original=list(grid(ROOT/"assets/motion/run.png",4,4))
    keys=[anchor(frame,x,y,goal) for frame,x,y,goal in zip(original[::2],KEY_FACE,KEY_FACE_Y,TARGET_FACE_Y)]
    w,h=keys[0].size
    atlas=Image.new("RGBA",(w*4,h*4))
    for phase,key in enumerate(keys):
        between=next(inbetweens(key,keys[(phase+1)%8],[.50]))
        # Retain the common planted baseline in the interpolated pose as well.
        between=anchor(between,TARGET_FACE)
        for i,cell in enumerate((key,between),2*phase):
            atlas.paste(cell,(i%4*w,i//4*h))
    atlas.save(ROOT/"assets/motion/run_registered.png",optimize=True)


if __name__=="__main__":
    main()
