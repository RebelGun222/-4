#!/usr/bin/env python3
"""Normalize the selected transparent 2D source to a compact in-game actor."""
from pathlib import Path
import argparse
from PIL import Image

def main():
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("source", type=Path)
    args.add_argument("output", type=Path)
    paths = args.parse_args()
    with Image.open(paths.source) as src:
        if "A" not in src.getbands():
            raise ValueError("Expected source with genuine alpha")
        sprite = src.convert("RGBA")
    alpha = sprite.getchannel("A")
    if min(alpha.getextrema()) != 0:
        raise ValueError("Full opaque source cannot be used for a floor actor")
    bounds = alpha.point(lambda p: 255 if p > 16 else 0).getbbox()
    if not bounds:
        raise ValueError("Missing character silhouette")
    sprite = sprite.crop(bounds)
    width, height = sprite.size
    if not 0.30 < width / height < 0.74:
        raise ValueError(f"Expected a single upright figure, got {sprite.size}")
    sprite = sprite.resize((round(width * 240 / height), 240), Image.Resampling.LANCZOS)
    sprite.save(paths.output, "WEBP", quality=88, method=6, exact=True)
    with Image.open(paths.output) as result:
        if result.mode != "RGBA" or result.getchannel("A").getextrema() != (0,255):
            raise ValueError("Packed sprite lost alpha")
        print(f"Packed actor {result.size}: {paths.output.stat().st_size} bytes")

if __name__ == "__main__":
    main()
