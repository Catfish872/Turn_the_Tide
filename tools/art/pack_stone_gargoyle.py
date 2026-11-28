#!/usr/bin/env python3
"""Register gargoyle cels to a measured shoulder and feet, keeping the loop seam planted."""
import argparse
from pathlib import Path

from PIL import Image

from pack_solo_motion import CELL, RESAMPLE, grid, inbetweens
from pack_thornhound import body

ROOT=Path(__file__).resolve().parents[2]/"assets"/"motion"


def register(path,size,y_adjust):
    ink=[body(frame) for frame in grid(path,4,2)]
    factor=min(size/max(r-l for _,(l,t,r,b),_ in ink),
               212/max(b-t for _,(l,t,r,b),_ in ink))
    cels=[]
    for i,(frame,(l,t,r,b),x) in enumerate(ink):
        crop=(max(0,l-2),max(0,t-2),min(r+2,frame.width),min(b+2,frame.height))
        im=frame.crop(crop)
        im=im.resize((round(im.width*factor),round(im.height*factor)),RESAMPLE)
        left=min(379-im.width,max(5,round(193-(x-crop[0])*factor)))
        top=round(230-(b-crop[1])*factor)+y_adjust[i]
        if top<3:
            raise ValueError("a tall gargoyle cel clips the atlas")
        cell=Image.new("RGBA",CELL)
        cell.paste(im,(left,top))
        cels.append(cell)
    return cels


def save(cels,name):
    atlas=Image.new("RGBA",(CELL[0]*4,CELL[1]*((len(cels)+3)//4)))
    for i,cel in enumerate(cels):
        atlas.paste(cel,(CELL[0]*(i%4),CELL[1]*(i//4)))
    atlas.save(ROOT/f'{name}.png',optimize=True)


def pack_run(path):
    keys=register(path,312,(0,0,0,0,0,0,0,0))
    out=[]
    for i,img in enumerate(keys):
        out.append(img)
        out.extend(inbetweens(img,keys[(i+1)%len(keys)],[.5] if i!=7 else [.77]))
    assert len(out)==16
    save(out,"stone_walk")


def pack_strike(path):
    keys=register(path,322,(0,0,-1,-7,-8,0,0,0))
    keys[-1]=keys[0]
    out=[]
    for i,img in enumerate(keys):
        out.append(img)
        if i==7:break
        out.extend(inbetweens(img,keys[i+1],[.45] if i==2 else [1/3,2/3]))
    assert len(out)==21
    save(out,"stone_stoop")


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--walk",type=Path)
    parser.add_argument("--stoop",type=Path)
    opts=parser.parse_args()
    if opts.walk:pack_run(opts.walk)
    if opts.stoop:pack_strike(opts.stoop)
