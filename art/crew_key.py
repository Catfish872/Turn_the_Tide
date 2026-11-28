"""Convert controlled chroma-key reference sheets into Sprite PNGs, centered on foot contact."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage

keys=("hero0","hero1","hero2","raider","guard","warden")
src=Image.open(sys.argv[1]).convert("RGB")
assert src.size==(1536,1024),src.size
pose=len(sys.argv)>2 and sys.argv[2]=="strike"
a=np.array(src,dtype=np.float32)
r,g,b=np.moveaxis(a,2,0)
pink=np.minimum(r,b)-g
likely_screen=(r>105)&(b>105)&(pink>62)
alpha=np.where(likely_screen,np.clip((123-pink)/56,0,1),1.0)
safe=np.maximum(alpha,.001)
bg=np.array([255,0,255],dtype=np.float32)
unmixed=(a-(1-alpha[:,:,None])*bg)/safe[:,:,None]
rgb=np.where(likely_screen[:,:,None],np.clip(unmixed,0,255),a)
# Neutralize residual fringe around the inked contour without touching the shaded body.
border=likely_screen & (alpha>0) & (alpha<.98)
neutral=np.min(rgb,axis=2)
rgb[border]=rgb[border]*.52+neutral[border,None]*.48
a=rgb
labels,_=ndimage.label(alpha>.47,structure=np.ones((3,3)))
counts=np.bincount(labels.ravel())
main=np.argsort(counts[1:])[-6:]+1
assert all(counts[i]>18000 for i in main),counts[main]
candidates=[]
for i in main:
 ys,xs=np.where(labels==i)
 candidates.append((int(ys.mean()>=512),float(xs.mean()),i))
for key, (_,_,i) in zip(keys,sorted(candidates)):
 component=(labels==i)
 mask=ndimage.binary_dilation(component,iterations=1)
 rgba=Image.fromarray(np.clip(np.dstack([a,np.rint(alpha*mask*255)]),0,255).astype(np.uint8),'RGBA')
 ys,xs=np.where(mask)
 l,r,t,b=int(xs.min()),int(xs.max())+1,int(ys.min()),int(ys.max())+1
 feet=np.where(component[max(0,b-20):b])[1]
 anch=int(np.median(feet)) if len(feet)>0 else (l+r)//2
 half=max(anch-l,r-anch)+6
 out=Image.new('RGBA',(2*half,b-t+3))
 out.paste(rgba.crop((l,t,r,b)),(half-(anch-l),0))
 out.thumbnail((600,600),Image.Resampling.LANCZOS)
 out.save(Path('assets/crew')/(key+('_strike' if pose else '')+'.png'),optimize=True)
 print(key,counts[i],out.size)
