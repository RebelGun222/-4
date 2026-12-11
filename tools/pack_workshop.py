#!/usr/bin/env python3
"""Strip transparent margins and pack a wide 2D prop without changing contents."""
from pathlib import Path
import argparse
from PIL import Image

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    with Image.open(args.source) as raw:
        if "A" not in raw.getbands():
            raise ValueError("Workshop source needs transparent alpha")
        art = raw.convert("RGBA")
    mask = art.getchannel("A")
    if mask.getextrema() != (0,255):
        raise ValueError("Expected clear margins and solid prop body")
    box = mask.point(lambda p: 255 if p > 24 else 0).getbbox()
    prop = art.crop(box)
    if not 1.55 <= prop.width / prop.height <= 4.8:
        raise ValueError(f"Unexpected workshop aspect ratio {prop.size}")
    prop = prop.resize((416, round(prop.height * 416 / prop.width)), Image.Resampling.LANCZOS)
    prop.save(args.output, "WEBP", quality=87, method=6, exact=True)
    with Image.open(args.output) as packed:
        if packed.mode != "RGBA" or packed.getchannel("A").getextrema() != (0,255):
            raise ValueError("Packed art lost alpha")
        if args.output.stat().st_size > 64*1024:
            raise ValueError("Workshop exceeds 64 KiB")
        print(packed.size, args.output.stat().st_size)

if __name__ == "__main__":
    main()
