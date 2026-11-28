#!/usr/bin/env python3
"""Assemble the reviewed full-body keys into registered single-silhouette clips."""
from pathlib import Path
import argparse
import numpy as np
from scipy import ndimage
from PIL import Image
from pack_solo_motion import CELL, grid, inbetweens

ROOT=Path(__file__).resolve().parents[2]
RES=Image.Resampling.LANCZOS
# Waist landmarks are read off the reviewed cells, not re-centered on a spear.
RUN_HIP=(224,214,218,220,225,214,217,223)
RUN_FLOOR=(394,394,395,337,395,395,396,342)
RUN_LIFT=(0,0,0,12,0,0,0,12)
SWEEP_HIP=(213,249,232,240,228,233,220,218)
GROUND_Y=239
GROUND_X=146

def decontaminate(frame):
    a=np.array(frame.convert("RGBA"))
    m=a[:,:,3]>125
    labels,_=ndimage.label(m)
    areas=np.bincount(labels.ravel())
    areas[0]=0
    if areas.size<=1 or max(areas)<1500: raise ValueError("A drawn pose is missing.")
    major=labels==np.argmax(areas)
    ok=ndimage.binary_dilation(major,iterations=4)
    a[:,:,3]=np.where(ok & (a[:,:,3]>13),a[:,:,3],0)
    a[a[:,:,3]==0]=0
    return Image.fromarray(a)

def align(frame, hip, sole, rise, scale):
    frame=decontaminate(frame)
    frame=frame.resize([round(v*scale) for v in frame.size],RES)
    out=Image.new("RGBA",CELL)
    out.paste(frame,(round(GROUND_X-hip*scale),round(GROUND_Y-rise-sole*scale)))
    return out

def save(name,frames):
    if any(not frame.getbbox() for frame in frames):raise ValueError("Atlas has an empty cell.")
    w,h=CELL
    atlas=Image.new("RGBA",(4*w,((len(frames)+3)//4)*h))
    for i,frame in enumerate(frames):atlas.paste(frame,(i%4*w,i//4*h))
    atlas.save(ROOT/f"assets/motion/{name}.webp",quality=95,method=5,exact=True)

def expand(keys,counts,loop=False):
    result=[]
    for i,k in enumerate(keys):
        result.append(k)
        if i<len(counts) and counts[i]:
            n=counts[i]
            result+=list(inbetweens(k,keys[(i+1)%len(keys)],[(j+1)/(n+1) for j in range(n)]))
    return result

def main():
    p=argparse.ArgumentParser()
    p.add_argument("run_sheet",type=Path);p.add_argument("sweep_sheet",type=Path)
    args=p.parse_args()
    a=list(grid(args.run_sheet,4,2))
    if len(a)!=8:raise ValueError("The sprint needs eight reviewed poses.")
    stride=[align(f,x,y,l,.62) for f,x,y,l in zip(a,RUN_HIP,RUN_FLOOR,RUN_LIFT)]
    stride_all=expand(stride,[2]*8,True)
    save("run_stride",stride_all)
    idle=next(grid(ROOT/"assets/motion/thrust.png",4,5))
    # Convert old standee into the sprint coordinate system exactly.
    idle_in_stride=Image.new("RGBA",CELL)
    idle_in_stride.paste(idle.resize((384,239),RES),(-21,17))
    save("run_entry",expand([idle_in_stride,stride[0]],[3]))
    raw=list(grid(args.sweep_sheet,4,2))
    img=Image.open(args.sweep_sheet).convert("RGBA")
    # The extended thrust leaves its nominal box by 44px, use the original tip.
    raw[4]=img.crop((0,img.height//2,503,img.height))
    sweep=[align(f,SWEEP_HIP[i],decontaminate(f).getchannel("A").getbbox()[3],0,.57)
           for i,f in enumerate(raw[:7])]
    save("ground_sweep",expand([idle_in_stride]+sweep+[idle_in_stride],[1,1,2,1,2,1,2,2]))

if __name__=="__main__":main()
