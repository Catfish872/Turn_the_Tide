#!/usr/bin/env python3
"""Isolate the three approved JRPG character illustrations per town."""
from pathlib import Path
from PIL import Image
from scipy import ndimage
import argparse
import numpy as np

ROOT=Path(__file__).resolve().parents[2]
TOWNS=("harbor","forest","forge","snow","abbey","front","rift")

def cut_sheet(source,town):
    im=Image.open(source).convert("RGBA")
    for i in range(3):
        left,right=i*im.width//3,(i+1)*im.width//3
        rgba=np.asarray(im.crop((left,0,right,im.height))).copy()
        alpha=rgba[...,3]
        labels,_=ndimage.label(alpha>=111,structure=np.ones((3,3),dtype=np.int8))
        counts=np.bincount(labels.ravel())
        counts[0]=0
        if max(counts,default=0)<8500:raise ValueError(f"{town}/{i}: missing artwork")
        blob=labels==int(counts.argmax())
        # Suppress isolated colour noise, sheet edges and neighboring cels.
        keep=ndimage.binary_dilation(blob,iterations=5)
        alpha[~keep | (alpha<11)]=0
        rgba[alpha==0]=0
        work=Image.fromarray(rgba)
        bbox=work.getbbox()
        if bbox is None:raise ValueError(f"{town}/{i}: empty cutout")
        work=work.crop(bbox)
        if work.width<90 or work.height<300:raise ValueError(f"{town}/{i}: incomplete cutout ({work.size})")
        h=420
        work=work.resize((round(work.width*h/work.height),h),Image.Resampling.LANCZOS)
        result=Image.new("RGBA",(work.width+12,h+12))
        result.paste(work,(6,6))
        name=f"assets/crew/town_recast_{town}_{i}.webp"
        result.save(ROOT/name,quality=93,exact=True,method=5)
        print(name,result.size)

def main():
    p=argparse.ArgumentParser()
    p.add_argument("town",choices=TOWNS)
    p.add_argument("sheet",type=Path)
    args=p.parse_args()
    cut_sheet(args.sheet,args.town)

if __name__=="__main__":main()
