"""Pack the original 4x4 source into padded, right-facing Godot frames."""
import sys
from pack_drowned_foes import frames, pack


def arranged(source):
    sprites = list(frames(source))
    # The weigher's spare idle follows the fallen pose in the source.
    for index in (*range(11), 15, 11, 12, 13, 14):
        yield sprites[index]


if __name__ == "__main__":
    pack(sys.argv[1], sys.argv[2], arranged)
