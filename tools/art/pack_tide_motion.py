#!/usr/bin/env python3
"""Pack reviewed enemy gait, tide effects, and small HUD icons."""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from pack_solo_motion import grid, pack_body

RESAMPLE = Image.Resampling.LANCZOS


def make_effect(image):
    rgb = np.asarray(image)[..., :3].astype(np.float32)
    brightness = rgb.max(axis=-1)
    ys, xs = np.where(brightness > 26)
    if not len(xs):
        raise ValueError("Empty visual effect cell")
    x0, x1 = max(0, xs.min()-3), min(image.width, xs.max()+4)
    y0, y1 = max(0, ys.min()-3), min(image.height, ys.max()+4)
    rgb = rgb[y0:y1, x0:x1]
    alpha = np.clip((rgb.max(axis=-1)-5)/247, 0, 1)
    rgb = np.clip(rgb / np.maximum(alpha[..., None], .065), 0, 255)
    result = Image.fromarray(np.concatenate((rgb, alpha[...,None]*255), axis=-1).astype(np.uint8))
    result.thumbnail((450, 244), RESAMPLE)
    canvas = Image.new("RGBA", (464,256))
    canvas.paste(result, ((464-result.width)//2,246-result.height))
    return canvas


def effect_pack(frames):
    out = Image.new("RGBA", (464*3, 256*((len(frames)+2)//3)))
    for i, frame in enumerate(frames):
        out.paste(make_effect(frame), (i%3*464, i//3*256))
    return out


def icons(path):
    out = Image.new("RGBA",(4*128,3*128))
    mask = Image.new("L",(256,256))
    ImageDraw.Draw(mask).rounded_rectangle((3,3,252,252), radius=52, fill=255)
    mask = mask.resize((128,128), RESAMPLE)
    for i,tile in enumerate(grid(path,4,3)):
        tile = tile.crop((5,5,tile.width-5,tile.height-5)).resize((128,128),RESAMPLE)
        tile.putalpha(mask)
        out.paste(tile,(i%4*128,i//4*128))
    return out


def main():
    ap=argparse.ArgumentParser()
    for k in ("enemies","domain","skills","icons","out"):
        ap.add_argument("--"+k,type=Path,required=True)
    opt=ap.parse_args()
    opt.out.mkdir(parents=True,exist_ok=True)
    opt.out=opt.out.resolve()
    import tempfile
    img=Image.open(opt.enemies)
    with tempfile.TemporaryDirectory() as td:
        for i,(k,target) in enumerate((("raider",193),("guard",193),("warden",202))):
            row=Path(td)/"row.png"
            img.crop((0,i*img.height//3,img.width,(i+1)*img.height//3)).save(row)
            pack_body(row,"run",4,1,target).save(opt.out/(k+"_walk.png"),optimize=True)
    fx=list(grid(opt.skills,3,2))
    effect_pack(list(grid(opt.domain,3,2))).save(opt.out/"ritual.png",optimize=True)
    effect_pack(fx[:3]).save(opt.out/"rush_fx.png",optimize=True)
    effect_pack(fx[3:]).save(opt.out/"eddy.png",optimize=True)
    icons(opt.icons).save(opt.out/"skills.png",optimize=True)


if __name__=="__main__":
    main()
