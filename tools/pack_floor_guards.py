"""Extract 16 connected sprites before packing to preserve overhanging beams."""
import sys
from PIL import Image, ImageOps
from pack_drowned_foes import pack

def components(source):
    w,h = source.size
    if w != h:
        raise ValueError("Expected a square transparent source")
    data = source.getchannel("A").point(lambda a: round(max(a-148,0)*255/107)).tobytes()
    seen = bytearray(w*h)
    slots = {}
    for i,a in enumerate(data):
        if not a or seen[i]:
            continue
        seen[i] = 1
        queue = [i]
        lx = rx = i%w
        ty = by = i//w
        for j in queue:
            x,y = j%w,j//w
            lx,rx,ty,by = min(lx,x),max(rx,x),min(ty,y),max(by,y)
            for n in (j-1 if x else -1,j+1 if x<w-1 else -1,j-w if y else -1,j+w if y<h-1 else -1):
                if n>=0 and data[n] and not seen[n]:
                    seen[n]=1
                    queue.append(n)
        if len(queue) < 2500:
            continue
        col,row = (lx+rx)*2//w,(ty+by)*2//h
        idx = row*4+col
        if idx in slots:
            raise ValueError(f"Ambiguous sprite position {idx}")
        width,height = rx-lx+1,by-ty+1
        tile = source.crop((lx,ty,rx+1,by+1))
        alpha = bytearray(width*height)
        for j in queue:
            alpha[(j//w-ty)*width+j%w-lx] = data[j]
        tile.putalpha(Image.frombytes("L",(width,height),bytes(alpha)))
        slots[idx] = ImageOps.mirror(tile)
    if set(slots) != set(range(16)):
        raise ValueError("Expected sixteen separate sprites")
    return (slots[i] for i in range(16))

if __name__ == "__main__":
    pack(sys.argv[1],sys.argv[2],components)
