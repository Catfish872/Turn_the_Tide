#!/usr/bin/env python3
"""Register the red-plume sweep by its planted boot, then add in-betweens."""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

from pack_solo_motion import CELL, RESAMPLE, inbetweens

ROOT = Path(__file__).resolve().parents[2]
# Hand-registered source-cel crops, from the reviewed 1254 square contact sheet.
CROPS = [(410,52,760,386), (849,54,1223,386), (4,474,316,789),
         (400,480,851,789), (865,475,1249,789), (30,882,365,1227), (461,869,779,1227)]
# Keep the rear boot down through prep; transfer to the leading boot on strike.
REAR = [True, True, True, False, False, False, True]
ANCHOR_X = [120, 117, 118, 225, 225, 220, 123]
INTERMEDIATES = [1, 2, 1, 2, 1, 2, 2, 1]


def keyframe(sheet, bounds, rear, anchor_x):
    image = sheet.crop(bounds)
    rgba = np.asarray(image).copy()
    alpha = rgba[..., 3]
    cc, count = ndimage.label(alpha >= 120, np.ones((3, 3), dtype=np.int8))
    areas = np.bincount(cc.flat, minlength=count+1)
    areas[0] = 0
    assert areas.max() > 35000
    body = cc == areas.argmax()
    keep = ndimage.binary_dilation(body, iterations=2)
    alpha[(~keep) | (alpha < 16)] = 0
    rgba[alpha == 0] = 0
    yy, xx = np.where(body)
    sole_y = int(yy.max())
    contact = xx[yy >= sole_y-11]
    mid = (int(xx.min())+int(xx.max()))/2
    shoe = contact[contact < mid] if rear else contact[contact >= mid]
    assert len(shoe) > 25
    sole_x = float(np.median(shoe))
    factor = .60
    cel = Image.new('RGBA', CELL)
    image = Image.fromarray(rgba).resize((round(image.width*factor),round(image.height*factor)),RESAMPLE)
    x,y = round(anchor_x-sole_x*factor),round(234-sole_y*factor)
    cel.paste(image, (x,y))
    return cel


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('source',type=Path)
    args=parser.parse_args()
    sheet=Image.open(args.source).convert('RGBA')
    assert sheet.size==(1254,1254)
    neutral=Image.open(ROOT/'assets/motion/thrust.png').convert('RGBA').crop((0,0,*CELL))
    keys=[neutral]+[keyframe(sheet,b,r,x) for b,r,x in zip(CROPS,REAR,ANCHOR_X)]+[neutral]
    cels=[]
    for i,key in enumerate(keys):
        cels.append(key)
        if i<len(INTERMEDIATES):
            n=INTERMEDIATES[i]
            cels.extend(inbetweens(key, keys[i+1], [(j+1)/(n+1) for j in range(n)]))
    assert len(cels)==21
    atlas=Image.new('RGBA',(CELL[0]*4,CELL[1]*6))
    for i,cel in enumerate(cels):
        atlas.paste(cel,(i%4*CELL[0],i//4*CELL[1]))
    atlas.save(ROOT/'assets/motion/braced_sweep.png', optimize=True)


if __name__=='__main__':
    main()
