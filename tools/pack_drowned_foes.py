"""Pack the original left-facing 4x4 source into the right-facing Godot atlas."""
import sys
from PIL import Image, ImageOps

CELL, FEET = 256, 239

def frames(source):
    w, h = source.size
    if w != h or w < 768:
        raise ValueError("Expected a high-resolution square, four by four")
    for index in range(16):
        x, y = index % 4, index // 4
        tile = source.crop((x*w//4, y*h//4, (x+1)*w//4, (y+1)*h//4))
        # Clean the semitransparent fringe left by the source cutout.
        matte = tile.getchannel("A").point(lambda alpha: round(max(alpha-148, 0)*255/107))
        bounds = matte.getbbox()
        if not bounds or bounds[2]-bounds[0] < 80 or bounds[3]-bounds[1] < 70:
            raise ValueError(f"Empty or incomplete sprite in cell {index}")
        tile.putalpha(matte)
        yield ImageOps.mirror(tile.crop(bounds))

def horizontal_anchor(tile, collapsed):
    if collapsed:
        return tile.width / 2
    bottom = tile.getchannel("A").crop((0, round(tile.height*0.88), tile.width, tile.height))
    x0, _, x1, _ = bottom.getbbox()
    return (x0+x1)/2

def pack(path, dest, extract=frames):
    source = Image.open(path)
    if "A" not in source.getbands():
        raise ValueError("Source must provide transparency")
    sprites = list(extract(source.convert("RGBA")))
    anchors = [horizontal_anchor(tile, i%8==7) for i,tile in enumerate(sprites)]
    atlas = Image.new("RGBA", (CELL*4, CELL*4))
    for row in range(2):
        ids = range(row*8, row*8+8)
        scale = min(
            207 / max(sprites[i].height for i in ids),
            min(119 / max(anchors[i], sprites[i].width-anchors[i]) for i in ids),
        )
        for i in ids:
            tile = sprites[i].resize(tuple(round(v*scale) for v in sprites[i].size), Image.Resampling.LANCZOS)
            # LANCZOS can add a one-pixel fringe beyond the previous alpha bounds.
            box = tile.getbbox()
            dx = round(CELL/2-anchors[i]*scale)
            dy = FEET-box[3]
            if dx+box[0] < 4 or dx+box[2] > CELL-4 or dy+box[1] < 4:
                raise ValueError(f"Sprite {i} overflows")
            atlas.paste(tile, (i%4*CELL+dx, i//4*CELL+dy))
    atlas.save(dest,"WEBP",quality=89,alpha_quality=100,method=6)

if __name__ == "__main__":
    pack(*sys.argv[1:])
