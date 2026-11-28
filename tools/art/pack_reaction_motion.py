#!/usr/bin/env python3
"""Build only the new 0.1.8 motion atlases and validate each pose cell."""
import argparse
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
from tempfile import TemporaryDirectory

from PIL import Image
from pack_solo_motion import pack_body

CELL=(320,216)


def write(job):
    path,key,columns,rows,height,counts,expect,out=job
    packed=pack_body(path,"run" if key.endswith("_walk") else key,columns,rows,height,counts,CELL)
    assert packed.size==(4*CELL[0],((expect+3)//4)*CELL[1])
    seen=set()
    for n in range(expect):
        x,y=(n%4)*CELL[0],(n//4)*CELL[1]
        frame=packed.crop((x,y,x+CELL[0],y+CELL[1]))
        assert frame.getchannel("A").getbbox() is not None,(key,n)
        seen.add(frame.tobytes())
    assert len(seen)==expect,key
    packed.save(out/(key+".png"),optimize=True)
    return key,expect


def main():
    p=argparse.ArgumentParser()
    for k in ("walk","foes","aerial","plunge","triple","eddybody","out"):
        p.add_argument("--"+k,type=Path)
    opt=p.parse_args()
    if opt.out is None:
        p.error("out required")
    opt.out.mkdir(parents=True,exist_ok=True)
    with TemporaryDirectory() as td:
        jobs=[]
        for src,suffix,counts in ((opt.walk,"walk",[3]*4),(opt.foes,"attack",[4]*3)):
            if src is None:continue
            im=Image.open(src)
            for i,(kind,h) in enumerate([("raider",193),("guard",197),("warden",202)]):
                path=Path(td)/(kind+"_"+suffix+".png")
                im.crop((0,i*im.height//3,im.width,(i+1)*im.height//3)).save(path)
                jobs.append((path,kind+"_"+suffix,4,1,h,counts,16,opt.out))
        for src,k,h in ((opt.aerial,"air_jab",192),(opt.plunge,"plunge",194),(opt.triple,"rapid_thrust",201),(opt.eddybody,"eddy_body",199)):
            if src is not None:
                jobs.append((src,k,4,3,h,None,23,opt.out))
        with ProcessPoolExecutor(max_workers=4) as pool:
            for name,frames in pool.map(write,jobs):
                print(name,frames,flush=True)


if __name__=="__main__":
    main()
