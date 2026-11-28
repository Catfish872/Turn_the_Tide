#!/usr/bin/env python3
"""Bake compact outlines from the actual stored sprite alpha, pose by pose."""
import json
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT=Path(__file__).resolve().parents[2]
MOTION={
    "thrust":17, "braced_sweep":21, "ground_sweep":21, "plunge":23, "sweep":17, "guard_attack":16,
    "raider_attack":16, "crusher_attack":16, "sentry_attack":16,
    "warden_attack":16, "warden_walk":16,
}


def simplify(points, eps):
    if len(points)<=2:
        return points
    path=np.asarray(points,dtype=float)
    a,b=path[0],path[-1]
    dx,dy=b-a
    denominator=max(1e-6,dx*dx+dy*dy)
    v=path-a
    t=np.clip((v[:,0]*dx+v[:,1]*dy)/denominator,0,1)
    error=((v-t[:,None]*(b-a))**2).sum(axis=1)
    best=int(np.argmax(error))
    if error[best]<=eps*eps:
        return [points[0],points[-1]]
    return simplify(points[:best+1],eps)[:-1]+simplify(points[best:],eps)


def contours(image):
    alpha=np.asarray(image.convert("RGBA"))[...,3]
    height,width=alpha.shape
    mask=ndimage.binary_fill_holes(ndimage.binary_closing(alpha>=126, iterations=2))
    labels,n=ndimage.label(mask,structure=np.ones((3,3),dtype=np.int8))
    size=np.bincount(labels.flat)
    size[0]=0
    if not n:
        return []
    # Existing interpolations can contain a detached smear or particle.
    # Only the actual body silhouette may carry the armor contour.
    mask=labels==int(size.argmax())
    padded=np.pad(mask,1)
    links={}
    for eroded,offset0,offset1 in [
      (padded[:-2,1:-1],(0,0),(1,0)),(padded[1:-1,2:],(1,0),(1,1)),
      (padded[2:,1:-1],(1,1),(0,1)),(padded[1:-1,:-2],(0,1),(0,0))]:
        for y,x in np.argwhere(mask&~eroded):
            p=(int(x)+offset0[0],int(y)+offset0[1])
            q=(int(x)+offset1[0],int(y)+offset1[1])
            links.setdefault(p,set()).add(q)
    out=[]
    while links:
        start=next(iter(links));cur=start
        last=(start[0]-1,start[1])
        path=[start]
        while cur in links:
            vx,vy=cur[0]-last[0],cur[1]-last[1]
            def preference(p):
                wx,wy=p[0]-cur[0],p[1]-cur[1]
                return (vx*wy-vy*wx,vx*wx+vy*wy)
            nxt=max(links[cur],key=preference)
            links[cur].remove(nxt)
            if not links[cur]:
                del links[cur]
            last,cur=cur,nxt
            path.append(cur)
            if cur==start:
                break
        if cur!=start or len(path)<25:
            continue
        cut=max(range(1,len(path)-1),key=lambda i:(path[i][0]-start[0])**2+(path[i][1]-start[1])**2)
        points=simplify(path[:cut+1],1.15)[:-1]+simplify(path[cut:],1.15)
        if len(points)>4:
            out.append([coord for x,y in points for coord in (round(x/width,4),round(y/height,4))])
    return out


def main():
    result={}
    for key,count in MOTION.items():
        sheet=Image.open(ROOT/"assets/motion"/(key+(".webp" if key=="ground_sweep" else ".png")))
        w,h=sheet.width//4,sheet.height//((count+3)//4)
        result[key]=[]
        for i in range(count):
            x,y=i%4*w,i//4*h
            result[key].append(contours(sheet.crop((x,y,x+w,y+h))))
        assert all(result[key]),key
    result["warden_portrait"]=[contours(Image.open(ROOT/"assets/crew/warden.png"))]
    dest=ROOT/"data/armor_contours.json"
    dest.write_text(json.dumps(result,separators=(",",":"))+"\n")
    print(f"{sum(map(len,result.values()))} poses · {dest.stat().st_size} bytes")


if __name__=="__main__":
    main()
