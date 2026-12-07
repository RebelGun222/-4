"""Reject APKs containing 4 KiB-only ELF load segments."""
import io
import struct
import sys
import zipfile

with zipfile.ZipFile(sys.argv[1]) as apk:
    libraries = [n for n in apk.namelist() if n.startswith("lib/") and n.endswith(".so")]
    assert "lib/arm64-v8a/libcursed_watch.so" in libraries, "missing game library"
    for name in libraries:
        data = apk.read(name)
        assert data[:6] == b"\x7fELF\x02\x01", f"{name}: expected little-endian ELF64"
        phoff = struct.unpack_from("<Q", data, 32)[0]
        entsize, count = struct.unpack_from("<HH", data, 54)
        for i in range(count):
            kind, flags, offset, addr, phys, filesz, memsz, align = struct.unpack_from("<IIQQQQQQ", data, phoff + entsize*i)
            if kind == 1:
                assert align >= 16384 and (addr-offset)%16384 == 0, f"{name}: PT_LOAD not 16 KiB compatible"
        info = apk.getinfo(name)
        if info.compress_type == zipfile.ZIP_STORED:
            apk.fp.seek(info.header_offset+26)
            namesize, extra = struct.unpack("<HH",apk.fp.read(4))
            assert (info.header_offset+30+namesize+extra)%16384 == 0, f"{name}: uncompressed ZIP alignment"
        print(f"{name}: 16 KiB compatible")
