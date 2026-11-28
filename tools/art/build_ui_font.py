"""Build the Simplified Chinese UI subset while retaining every shipped glyph."""
import argparse
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont


def unicodes(font):
    return set().union(*(set(tab.cmap) for tab in font["cmap"].tables if tab.isUnicode()))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="Noto Sans CJK Regular TTC or Simplified Chinese OTF")
    parser.add_argument("--face", type=int, default=2,
                        help="Zero-based TTC face, default 2 (Noto Sans CJK SC Regular)")
    parser.add_argument("--project", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--previous", type=Path, help="Existing UI font, default project/assets/ui.otf")
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()

    directories = ["world", "scripts", "data"]
    extensions = {".gd", ".json", ".tscn"}
    previous = TTFont(args.previous or args.project / "assets/ui.otf")
    retained = unicodes(previous)
    requested = retained | set(range(0x20, 0x7F))
    for directory in directories:
        for script in (args.project / directory).rglob("*"):
            if script.suffix in extensions:
                requested.update(ord(char) for char in script.read_text(encoding="utf8")
                                 if not char.isascii() and not char.isspace())
    font = TTFont(args.source, fontNumber=args.face if args.source.suffix.lower() == ".ttc" else -1)
    if font["name"].getDebugName(1) != "Noto Sans CJK SC":
        raise ValueError("Select Noto Sans CJK SC to preserve Simplified Chinese glyph forms")
    missing = sorted(requested - unicodes(font))
    if missing:
        raise ValueError("Source font lacks required glyphs: " + "".join(chr(cp) for cp in missing))
    options = subset.Options()
    options.recalc_timestamp = False
    sub = subset.Subsetter(options=options)
    sub.populate(unicodes=requested)
    sub.subset(font)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    font.save(args.output)
    actual = unicodes(TTFont(args.output))
    if not requested <= actual:
        raise ValueError("Output dropped required glyphs")
    print(f"Validated {len(requested)} code points; retained {len(retained)}, added {len(requested-retained)}")


if __name__ == "__main__":
    main()
