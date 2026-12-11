"""Pack the saved 4x4 ferryman source to a feet-aligned runtime WebP.

Usage: python tools/pack_ferryman.py source.png godot/assets/ferryman.webp
The printed grips use 82px runtime cells and the existing weapon sprites.
"""
import sys
from PIL import Image

# Hand-traced pelvis and lead glove, measured on the 850px inspection sheet.
PELVIS = [111,324,535,749,107,325,540,753,109,316,535,746,111,315,525,742]
GLOVES = [(146,120),(356,119),(572,123),(785,120),
          (155,325),(356,325),(578,329),(778,329),
          (150,540),(264,504),(615,490),(788,534),(158,712)]
SIZE, FOOT, SCALE = 256, 239, 0.76
source = Image.open(sys.argv[1]).convert("RGBA")
w,h=source.size
if (w,h)!=(1254,1254):
    raise ValueError("Unexpected source format; grip coordinates would not match")
atlas = Image.new("RGBA",(4*SIZE,4*SIZE))
for i,pelvis in enumerate(PELVIS):
    dx,dy = i%4,i//4
    x0,y0,x1,y1 = dx*w//4,dy*h//4,(dx+1)*w//4,(dy+1)*h//4
    frame = source.crop((x0,y0,x1,y1))
    # Remove the very-low-alpha color spill; keep a soft contour at scale.
    alpha = frame.getchannel("A").point(lambda a: round(max(0,a-143)*255/112))
    frame.putalpha(alpha)
    bounds = alpha.point(lambda a:255 if a>48 else 0).getbbox()
    if bounds is None:
        raise ValueError(f"Blank frame {i}")
    l,t,r,b=bounds
    frame = frame.crop((l,t,r,b)).resize((round((r-l)*SCALE),round((b-t)*SCALE)),Image.Resampling.LANCZOS)
    left=round(SIZE/2-(pelvis*w/850-x0-l)*SCALE)
    top=FOOT-frame.height
    if not (4<=left and left+frame.width<=SIZE-4 and top>=4):
        raise ValueError(f"Frame {i} does not fit with margins")
    atlas.paste(frame,(SIZE*dx+left,SIZE*dy+top))
    if i < len(GLOVES):
        x,y=GLOVES[i]
        gx=round((x*w/850-x0-l)*SCALE)+left
        gy=round((y*h/850-y0-t)*SCALE)+top
        print(i,round((gx-SIZE/2)*82/SIZE,1),round((gy-SIZE/2)*82/SIZE,1),frame.getpixel((gx-left,gy-top))[3])
atlas.save(sys.argv[2],format="WEBP",quality=90,alpha_quality=100,method=6)
