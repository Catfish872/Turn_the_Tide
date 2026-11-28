#!/usr/bin/env python3
"""Pack a one-shot, eight-key hero hit recoil with seven optical transitions."""
import argparse
from pathlib import Path

from pack_solo_motion import pack_body

p=argparse.ArgumentParser()
p.add_argument("source",type=Path)
p.add_argument("dest",type=Path)
a=p.parse_args()
atlas=pack_body(a.source,"hero_recoil",4,2,205,[1,1,1,1,1,1,2],(320,216))
assert atlas.size==(1280,864)
seen=set()
for i in range(16):
    x,y=i%4*320,i//4*216
    cell=atlas.crop((x,y,x+320,y+216))
    assert cell.getchannel("A").getbbox()
    seen.add(cell.tobytes())
assert len(seen)==16
atlas.save(a.dest,optimize=True)
