#!/usr/bin/env python3
"""Check locomotion atlases, including the last-to-first seam, with source artwork."""
import ast
import math
import re
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.signal import correlate2d

ROOT = Path(__file__).resolve().parents[2]
LOOPS = ("run_registered", "raider_walk", "guard_walk", "warden_walk", "sentry_walk", "crusher_walk")


def cells(path, count=16):
    atlas = Image.open(path).convert("RGBA")
    w, h = atlas.width // 4, atlas.height // math.ceil(count / 4)
    assert w*4 == atlas.width and h*math.ceil(count/4) == atlas.height, path
    for i in range(count):
        x, y = i % 4 * w, i // 4 * h
        data = np.asarray(atlas.crop((x,y,x+w,y+h)), dtype=np.float32) / 255.0
        data[:,:,:3] *= data[:,:,3:]
        yield data


def measure(frames):
    a = np.stack(frames)[...,3]
    w, h = a.shape[2], a.shape[1]
    # Only the solid lower body feeds registration: stray hair, straps,
    # shadows and weapon tips must not move the character's planted root.
    x0, x1 = round(w*.26), round(w*.52)
    y0, y1 = round(h*.62), round(h*.90)
    foot = a[:,y0:y1,x0:x1]>.45
    y, x = np.indices(foot.shape[1:])
    area = foot.sum(axis=(1,2))
    assert min(area)>20, "locomotion cell missing a body"
    roots = np.stack([(foot*x).sum(axis=(1,2))/area,(foot*y).sum(axis=(1,2))/area],axis=1)
    return roots


def check_hero_face(frames):
    # Track a premultiplied face patch, not the moving weapon, coat or front foot.
    x, y = 147,62
    h,w=22,26
    tpl=frames[0][y-h//2:y+h//2,x-w//2:x+w//2,:3]
    tpl=tpl-tpl.mean(axis=(0,1))
    kernel=np.ones((h,w))
    marks=[]
    for frame in frames:
        band=frame[28:108,104:196,:3]
        n=sum(correlate2d(band[:,:,c],tpl[:,:,c],mode="valid") for c in range(3))
        div=np.zeros_like(n)
        for c in range(3):
            f=band[:,:,c]
            weight=correlate2d(f,kernel,mode="valid")
            div+=correlate2d(f*f,kernel,mode="valid")-weight*weight/(w*h)
        iy,ix=np.unravel_index(np.argmax(n/np.sqrt(np.clip(div,.02,None))),n.shape)
        marks.append((ix+104+w//2,iy+28+h//2))
    a=np.asarray(marks)
    d=np.abs(a-np.roll(a,1,axis=0))
    print("registered hero face bounds",a.min(axis=0).tolist(),a.max(axis=0).tolist(),
          "closing step",d[0].tolist(),"worst step",d.max(axis=0).tolist())
    assert max(d[:,0])<=6 and abs(d[0,0])<=4,(marks,d)
    assert max(d[:,1])<=10 and abs(d[0,1])<=8,(marks,d)


def verify(path):
    frames=list(cells(path))
    if path.stem=="run_registered":
        check_hero_face(frames)
    roots=measure(frames)
    soles=np.array([np.where(f[:,:,3]>.45)[0].max() for f in frames])
    if path.stem=="run":
        row=re.search(r"RUN_SOLE_Y: Array\[int\] = (\[[^\n]+\])",(ROOT/"world/solo_motion.gd").read_text())
        soles+=np.asarray(ast.literal_eval(row[1]))
    assert abs(soles[-1]-soles[0])<=5,(path.name,"boot-floor seam",soles.tolist())
    assert np.ptp(soles)<=9,(path.name,"boot-floor drift",soles.tolist())
    seam=float(np.linalg.norm(roots[-1]-roots[0]))
    drift=max(float(np.linalg.norm(a-b)) for a,b in zip(roots[:-1],roots[1:]))
    diffs=np.array([np.mean(np.abs(a-b)) for a,b in zip(frames,np.roll(frames,-1,axis=0))])
    assert seam <= max(4.0,drift*1.20), (path.name,"lower silhouette seam",seam,drift)
    assert diffs[-1] <= max(.012,np.max(diffs[:-1])*1.14), (path.name,"silhouette seam",diffs[-1],max(diffs[:-1]))
    assert len({f.tobytes() for f in frames}) >= 15, (path.name,"repeated static poses")
    print(f"{path.stem:16} lower-body closing step {seam:5.2f} px; worst internal {drift:5.2f} px; silhouette {diffs[-1]:.4f}; sole drift {np.ptp(soles)} px")


if __name__=="__main__":
    for loop in LOOPS:
        verify(ROOT/"assets"/"motion"/(loop+".png"))
