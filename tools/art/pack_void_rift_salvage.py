#!/usr/bin/env python3
"""Pack verified Void Rift salvage art from the original project's checkout.

Example: python tools/art/pack_void_rift_salvage.py /path/to/gachaWeb
"""
import argparse
import hashlib
import json
from pathlib import Path
from functools import lru_cache

from PIL import Image


@lru_cache(maxsize=16)
def open_original(path:Path, expected:str)->Image.Image:
    raw=path.read_bytes()
    actual=hashlib.sha1(f"blob {len(raw)}\0".encode()+raw).hexdigest()
    if actual!=expected:
        raise ValueError(f"Original artwork blob mismatch for {path}")
    with Image.open(path) as resource:
        return resource.convert("RGBA")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="checkout root at the pinned source commit")
    parser.add_argument("--source-flat", action="store_true",
                        help="read individually downloaded source files by their basename")
    args = parser.parse_args()
    folder = Path(__file__).resolve().parent
    manifest = json.loads((folder / "void_rift_salvage_sources.json").read_text())
    output = folder.parents[1] / "assets/salvage"
    index_map={"items":{}, "containers":{}}
    for name, spec in manifest["atlases"].items():
        size, columns, entries = spec["cell"], spec["columns"], spec["entries"]
        atlas = Image.new("RGBA", (size * columns, size * ((len(entries) + columns - 1) // columns)))
        if max(atlas.size)>2048:
            raise ValueError(f"Atlas exceeds Android texture normalization budget: {name}")
        extended=name not in {"void_rift_items","void_rift_containers"}
        for index, (key,entry) in enumerate(entries.items()):
            source = args.source / (entry["stem"] + ".png" if args.source_flat else entry["path"])
            art = open_original(source,entry["blob"])
            if "crop" in entry:
                x,y,w,h=entry["crop"]
                if min(x,y)<0 or min(w,h)<=0 or x+w>art.width or y+h>art.height:
                    raise ValueError(f"Source crop outside original texture for {key}: {entry['crop']}")
                art=art.crop((x,y,x+w,y+h))
            if extended:
                group="containers" if spec["grounded"] else "items"
                index_map[group][key]=[name,columns,size,index]
            bounds = art.getchannel("A").point(lambda a: 255 if a > 16 else 0).getbbox()
            if not bounds:
                raise ValueError(f"Empty artwork for {source}")
            art = art.crop(bounds)
            content_size = size - (24 if spec["grounded"] else 12)
            art.thumbnail((content_size, content_size), Image.Resampling.LANCZOS)
            x = index % columns * size + (size - art.width) // 2
            y = index // columns * size + (size - art.height - 7 if spec["grounded"] else (size - art.height) // 2)
            atlas.alpha_composite(art, (x, y))
        atlas.save(output / f"{name}.webp", lossless=True, method=6)
        print(f"{name}: {len(entries)} entries")
    index_path=folder.parents[1]/"data/void_rift_art_index.json"
    index_path.write_text(json.dumps(index_map,ensure_ascii=False,separators=(",",":"))+"\n")


if __name__ == "__main__":
    main()
