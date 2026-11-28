#!/usr/bin/env python3
"""Pack approved generated sprite grids into deterministic Godot textures."""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

CELL = (384, 256)
RESAMPLE = Image.Resampling.LANCZOS


def grid(path, columns, rows):
    image = Image.open(path).convert("RGBA")
    for y in range(rows):
        for x in range(columns):
            yield image.crop((x * image.width // columns, y * image.height // rows,
                              (x + 1) * image.width // columns, (y + 1) * image.height // rows))


def clean_alpha(frame):
    rgb = np.asarray(frame).copy()
    alpha = rgb[..., 3]
    if np.count_nonzero(alpha < 16) < alpha.size * .15:
        # Recover a neutral pale matte if the generated sprite sheet has no real alpha.
        colors = rgb[..., :3].astype(np.int16)
        mn, mx = colors.min(axis=-1), colors.max(axis=-1)
        fg = (mn < 140) | ((mx - mn > 22) & (mn < 208))
        fg[:5] = fg[-5:] = False
        fg[:, :5] = fg[:, -5:] = False
        label, _ = ndimage.label(fg)
        areas = np.bincount(label.flat)
        areas[0] = 0
        fg = ndimage.binary_fill_holes(areas[label] > 15)
        fg = ndimage.binary_dilation(fg, iterations=1)
        alpha[:] = np.where(fg, 255, 0)
    else:
        alpha[alpha < 13] = 0
    rgb[alpha == 0] = 0
    return Image.fromarray(rgb)


def sample(image, v, u):
    return ndimage.map_coordinates(image, (v, u), order=1, mode="constant", cval=0)


def flow(a, b):
    """Coarse-to-fine optical flow in source pixels, guided by image + silhouette."""
    f = None
    for shrink in (8, 4, 2, 1):
        scale = 1 / shrink
        i, j = [ndimage.zoom(o, (scale, scale, 1), order=1) for o in (a, b)]
        y, x = np.indices(i.shape[:2], dtype=np.float32)
        if f is None:
            f = np.zeros((*y.shape, 2), dtype=np.float32)
        else:
            f = ndimage.zoom(f, (2, 2, 1), order=1) * 2
        for _ in range(5):
            yq, xq = y+f[...,0], x+f[...,1]
            g = np.stack([sample(j[...,k], yq, xq) for k in range(2)], axis=2)
            dy, dx = np.gradient((i + g)*.5, axis=(0,1))
            dt = i - g
            smooth = lambda z: ndimage.gaussian_filter(z.sum(axis=2), 1.8)
            yy, xx, xy = smooth(dy*dy)+.001, smooth(dx*dx)+.001, smooth(dy*dx)
            by, bx = smooth(dy*dt), smooth(dx*dt)
            det = yy*xx - xy*xy
            f[...,0] += np.clip((xx*by-xy*bx)/det, -2.3, 2.3)
            f[...,1] += np.clip((yy*bx-xy*by)/det, -2.3, 2.3)
            f = ndimage.gaussian_filter(f, (1.15,1.15,0))
    return f


def inbetweens(left, right, ratios):
    a, b = [np.asarray(o).astype(np.float32)/255 for o in (left,right)]
    a[..., :3] *= a[...,3:]
    b[..., :3] *= b[...,3:]
    features = lambda o: np.stack([o[...,0]*.30 + o[...,1]*.59 + o[...,2]*.11, o[...,3]*.62], axis=-1)
    af, bf = features(a), features(b)
    ab, ba = flow(af, bf), flow(bf, af)
    y,x = np.indices(a.shape[:2],dtype=np.float32)
    # Gate flow with round-trip consistency. At an occlusion prefer one clear
    # silhouette to blending two hands, faces or spear edges.
    back = np.stack([sample(ba[...,k], y+ab[...,0], x+ab[...,1]) for k in range(2)],axis=-1)
    error = np.linalg.norm(ab+back,axis=-1)
    confidence = 1/(1+(error/7.0)**2)
    delta_ab = ndimage.gaussian_filter(np.clip(ab,-25,25)*confidence[...,None],(1.35,1.35,0))
    forward = np.stack([sample(ab[...,k], y+ba[...,0], x+ba[...,1]) for k in range(2)],axis=-1)
    delta_ba = ndimage.gaussian_filter(np.clip(ba,-25,25)/(1+(np.linalg.norm(ba+forward,axis=-1)/7.0)**2)[...,None],(1.35,1.35,0))
    def warp(o,f,t):
        return np.stack([sample(o[...,c],y-t*f[...,0],x-t*f[...,1]) for c in range(4)],axis=-1)
    for t in ratios:
        fa,fb=warp(a,delta_ab,t),warp(b,delta_ba,1-t)
        primary,secondary=(fa,fb) if t<=.5 else (fb,fa)
        agreement=(primary[...,3]>.75)&(secondary[...,3]>.75)
        agreement&=np.linalg.norm(primary[...,:3]-secondary[...,:3],axis=-1)<.23
        primary[agreement,:3]=.82*primary[agreement,:3]+.18*secondary[agreement,:3]
        primary[primary[...,3]<.055]=0
        primary[...,:3]/=np.maximum(primary[...,3:],.001)
        yield Image.fromarray(np.clip(primary*255,0,255).astype(np.uint8))


def inbetween(left,right):
    return next(inbetweens(left,right,[.5]))


def pack_body(path, key, cols, rows, target, counts=None, output_cell=CELL):
    frames = [clean_alpha(i) for i in grid(path, cols, rows)]
    boxes = [i.getchannel("A").point(lambda px: 255 if px > 105 else 0).getbbox() for i in frames]
    if any(box is None for box in boxes):
        raise ValueError(f"Frame missing from {key}")
    factor = target / np.median([b[3] - b[1] for b in boxes])
    normalized=[]
    for frame, b in zip(frames, boxes):
        x0, y0, x1, y1 = b
        alpha = np.asarray(frame.getchannel("A"))
        depth = alpha[max(y0, y1-round((y1-y0)*.24)):y1, x0:x1]
        _, xx = np.nonzero(depth > 125)
        anchor_x = float(np.median(xx)) + x0 if xx.size else (x0+x1)/2
        anchor_y = max(box[3] for box in boxes) if key == "run" else y1
        crop = frame.crop((max(0,x0-2),max(0,y0-2),min(frame.width,x1+2),min(frame.height,y1+2)))
        crop = crop.resize((round(crop.width*factor),round(crop.height*factor)),RESAMPLE)
        px = int(round(146 - (anchor_x - max(0,x0-2))*factor))
        py = int(round(239 - (anchor_y - max(0,y0-2))*factor))
        cell=Image.new("RGBA", CELL)
        cell.paste(crop,(px,py))
        normalized.append(cell)
    frames=[]
    loop=key=="run"
    for i, frame in enumerate(normalized):
        frames.append(frame)
        if i+1<len(normalized) or loop:
            n=counts[i] if counts is not None else 1
            frames.extend(inbetweens(frame,normalized[(i+1)%len(normalized)],[(j+1)/(n+1) for j in range(n)]))
    columns=4
    out=Image.new("RGBA",(columns*output_cell[0], ((len(frames)+columns-1)//columns)*output_cell[1]))
    for i,frame in enumerate(frames):
        if frame.size!=output_cell:
            frame=frame.resize(output_cell,RESAMPLE)
        out.paste(frame,(i%columns*output_cell[0],i//columns*output_cell[1]))
    return out


def effect_cell(image, stage):
    rgb = np.asarray(image)[..., :3].astype(np.float32)
    value = rgb.max(axis=-1)
    mask = value > 30
    yy, xx = np.where(mask)
    if not len(xx):
        raise ValueError("An effect grid slot had no visible effect")
    x0,x1=max(0,xx.min()-4),min(image.width,xx.max()+5)
    y0,y1=max(0,yy.min()-3),min(image.height,yy.max()+4)
    rgb=rgb[y0:y1,x0:x1]
    a=np.clip((rgb.max(axis=-1)-5)/246,0,1)
    rgb=np.clip(rgb/np.maximum(a[...,None],.06),0,255)
    rgba=np.concatenate((rgb,255*a[...,None]),axis=-1).astype(np.uint8)
    texture=Image.fromarray(rgba)
    # Early glints don't extend to the hurtbox tip; both hit frames do.
    w=(122,254,378,378,355,332)[stage]
    h=min(243, round(texture.height*w/texture.width))
    texture=texture.resize((w,max(5,h)),RESAMPLE)
    cell=Image.new("RGBA",(384,256))
    cell.paste(texture,(3,(256-h)//2))
    return cell


def main():
    parser=argparse.ArgumentParser()
    for name in ("thrust","sweep","air","run","dodge","vfx","vfx2","out"):
        parser.add_argument("--"+name,type=Path,required=name!="dodge")
    opts=parser.parse_args()
    opts.out.mkdir(parents=True,exist_ok=True)
    for key,cols,rows,height in (("thrust",3,3,201),("sweep",3,3,201),("air",3,3,192),
                                 ("run",4,2,207),("dodge",3,3,194)):
        path=getattr(opts,key)
        if path:
            pack_body(path,key,cols,rows,height).save(opts.out/(key+".png"),optimize=True)
    main_vfx=list(grid(opts.vfx,3,3))
    mid_vfx=list(grid(opts.vfx2,3,3))
    for row,key in enumerate(("thrust_fx","sweep_fx","heavy_fx")):
        out=Image.new("RGBA",(384*3,256*2))
        for stage in range(6):
            img=(main_vfx if stage%2==0 else mid_vfx)[row*3+stage//2]
            out.paste(effect_cell(img,stage),(stage%3*384,stage//3*256))
        out.save(opts.out/(key+".png"),optimize=True)


if __name__=="__main__":
    main()
