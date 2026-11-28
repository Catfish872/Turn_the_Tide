#!/usr/bin/env python3
"""Pack ordered authored thornhound cels with a stable body anchor and one-time bite."""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

from pack_solo_motion import CELL, RESAMPLE, grid, inbetweens

ROOT=Path(__file__).resolve().parents[2]


def body(image):
    rgba=np.asarray(image.convert("RGBA")).copy()
    alpha=rgba[:,:,3]
    alpha[:4,:]=alpha[-4:,:]=0
    alpha[:,:4]=alpha[:,-4:]=0
    mask=alpha>116
    labels,n=ndimage.label(mask,np.ones((3,3),dtype=int))
    areas=np.bincount(labels.flat,minlength=n+1)
    areas[0]=0
    if not n or areas.max()<500:
        raise ValueError("Missing visible wolf")
    main=labels==areas.argmax()
    alpha[(~ndimage.binary_dilation(main,iterations=3)) | (alpha<22)]=0
    rgba[alpha==0]=0
    yy,xx=np.where(main)
    l,r,t,b=min(xx),max(xx)+1,min(yy),max(yy)+1
    # A torso marker is more stable than the snout or tail.
    middle=(yy>=t+(b-t)*.30)&(yy<=t+(b-t)*.62)
    center=float(np.median(xx[middle]))
    return Image.fromarray(rgba), (l,t,r,b), center


def build(input_path,key,loop):
    raw=[body(i) for i in grid(input_path,4,2)]
    widths=[r-l for _,(l,_,r,_),_ in raw]
    factor=min(282/max(widths),.95)
    keys=[]
    for i,(im,(l,t,r,b),center) in enumerate(raw):
        crop=(max(0,l-1),max(0,t-1),min(im.width,r+1),min(im.height,b+1))
        cel=im.crop(crop)
        cel=cel.resize((round(cel.width*factor),round(cel.height*factor)),RESAMPLE)
        out=Image.new("RGBA",CELL)
        y_offset=([0,0,0,0,0,-6,-8,-3][i] if loop else [0,0,0,-2,-7,0,0,0][i])
        out.paste(cel,(round(194-(center-crop[0])*factor),round(232-(b-crop[1])*factor)+y_offset))
        keys.append(out)
    if not loop:
        keys[-1]=keys[0]
    cels=[]
    for i,cel in enumerate(keys):
        cels.append(cel)
        if i==len(keys)-1 and not loop:
            continue
        n=1 if loop else (1 if i==2 else 2)
        cels.extend(inbetweens(cel,keys[(i+1)%len(keys)],[(j+1)/(n+1) for j in range(n)]))
    expected=16 if loop else 21
    assert len(cels)==expected
    out=Image.new("RGBA",(CELL[0]*4,CELL[1]*((expected+3)//4)))
    for i,cel in enumerate(cels):
        out.paste(cel,(i%4*CELL[0],i//4*CELL[1]))
    out.save(ROOT/'assets/motion'/f'{key}.png',optimize=True)


def main():
    p=argparse.ArgumentParser()
    p.add_argument("--run",type=Path)
    p.add_argument("--bite",type=Path)
    args=p.parse_args()
    if args.run:build(args.run,"bramble_run",True)
    if args.bite:build(args.bite,"bramble_bite",False)


if __name__=="__main__":
    main()
