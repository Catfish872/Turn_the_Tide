"""Pack the three-state, two-row cargo atlas and the journal satchel cutout."""
import argparse
from pathlib import Path
from PIL import Image

parser = argparse.ArgumentParser()
parser.add_argument("chests", type=Path)
parser.add_argument("satchel", type=Path)
parser.add_argument("destination", type=Path)
args = parser.parse_args()
args.destination.mkdir(parents=True, exist_ok=True)


def cutout(sprite):
    alpha = sprite.getchannel("A").point(lambda x: max(0, min(255, (x - 55) * 255 // 182)))
    bounds = alpha.point(lambda x: 255 if x > 100 else 0).getbbox()
    if not bounds:
        raise ValueError("Empty cutout")
    sprite.putalpha(alpha)
    return sprite.crop(bounds)


source = Image.open(args.chests).convert("RGBA")
size = 272
atlas = Image.new("RGBA", (size * 3, size * 2))
for row in range(2):
    frames = [cutout(source.crop((source.width * col // 3, source.height * row // 2,
                                  source.width * (col + 1) // 3, source.height * (row + 1) // 2)))
              for col in range(3)]
    width = min(248, *(int((size - 14) * sprite.width / sprite.height) for sprite in frames))
    for col, sprite in enumerate(frames):
        h = round(sprite.height * width / sprite.width)
        sprite = sprite.resize((width, h), Image.Resampling.LANCZOS)
        atlas.alpha_composite(sprite, (col * size + (size - width) // 2, (row + 1) * size - 7 - h))
atlas.save(args.destination / "chest_atlas.webp", lossless=True, method=6)
satchel = cutout(Image.open(args.satchel).convert("RGBA"))
satchel.thumbnail((342, 258), Image.Resampling.LANCZOS)
satchel.save(args.destination / "cutout_satchel.webp", lossless=True, method=6)
