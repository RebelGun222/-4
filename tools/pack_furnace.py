"""Normalize an original 4x4 furnace sprite sheet to a contact-aligned WebP."""
import sys
from PIL import Image

CELL, FOOT, SCALE = 256, 239, 0.76

def main_component(matte):
    w,h=matte.size
    data=matte.tobytes()
    seen=bytearray(w*h)
    largest=[]
    for i,a in enumerate(data):
        if a<24 or seen[i]:
            continue
        seen[i]=1
        todo=[i]
        for k in todo:
            x,y=k%w,k//w
            for n in (k-1 if x else -1,k+1 if x+1<w else -1,k-w if y else -1,k+w if y+1<h else -1):
                if n>=0 and not seen[n] and data[n]>=24:
                    seen[n]=1
                    todo.append(n)
        if len(todo)>len(largest):
            largest=todo
    out=bytearray(w*h)
    for k in largest: out[k]=data[k]
    return Image.frombytes("L",(w,h),bytes(out))

source=Image.open(sys.argv[1]).convert("RGBA")
w,h=source.size
if (w,h)!=(1254,1254):
    raise ValueError("The approved source is a 1254px square")
atlas=Image.new("RGBA",(CELL*4,CELL*4))
for i in range(16):
    x,y=i%4,i//4
    tile=source.crop((x*w//4,y*h//4,(x+1)*w//4,(y+1)*h//4))
    alpha=tile.getchannel("A").point(lambda value: round(max(0,value-144)*255/111))
    tile.putalpha(main_component(alpha))
    bounds=tile.getbbox()
    if bounds is None:
        raise ValueError(f"Blank frame {i}")
    tile=tile.crop(bounds)
    tile=tile.resize(tuple(round(v*SCALE) for v in tile.size),Image.Resampling.LANCZOS)
    dx=(CELL-tile.width)//2
    dy=FOOT-tile.height
    if dx<4 or dy<4:
        raise ValueError(f"Frame {i} overflows")
    atlas.paste(tile,(x*CELL+dx,y*CELL+dy))
atlas.save(sys.argv[2],format="WEBP",quality=90,alpha_quality=100,method=6)
