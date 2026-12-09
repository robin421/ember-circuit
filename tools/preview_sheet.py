"""Preview helper: decode a generated sheet and write a scaled-down PNG."""
import struct, zlib, sys
from pathlib import Path


def load(path):
    p = Path(path).read_bytes()
    i, w, h, idat = 8, None, None, b""
    while i < len(p):
        ln = struct.unpack(">I", p[i:i + 4])[0]
        typ = p[i + 4:i + 8]
        data = p[i + 8:i + 8 + ln]
        i += 12 + ln
        if typ == b"IHDR":
            w, h = struct.unpack(">II", data[:8])
        elif typ == b"IDAT":
            idat += data
    raw = zlib.decompress(idat)
    stride = w * 4 + 1
    out = bytearray(w * h * 4)
    prev = bytearray(w * 4)
    for y in range(h):
        f = raw[y * stride]
        line = bytearray(raw[y * stride + 1:(y + 1) * stride])
        if f == 1:
            for x in range(4, len(line)):
                line[x] = (line[x] + line[x - 4]) & 255
        elif f == 2:
            for x in range(len(line)):
                line[x] = (line[x] + prev[x]) & 255
        elif f == 3:
            for x in range(len(line)):
                line[x] = (line[x] + (((line[x - 4] if x >= 4 else 0) + prev[x]) >> 1)) & 255
        elif f == 4:
            for x in range(len(line)):
                a = line[x - 4] if x >= 4 else 0
                b = prev[x]
                c = prev[x - 4] if x >= 4 else 0
                pp = a + b - c
                pa, pb, pc = abs(pp - a), abs(pp - b), abs(pp - c)
                pr = a if pa <= pb and pa <= pc else (b if pb <= pc else c)
                line[x] = (line[x] + pr) & 255
        out[y * w * 4:(y + 1) * w * 4] = line
        prev = line
    return w, h, out


def save(path, w, h, px):
    def chunk(k, b):
        return struct.pack(">I", len(b)) + k + b + struct.pack(">I", zlib.crc32(k + b) & 0xffffffff)
    raw = b"".join(b"\0" + bytes(px[y * w * 4:(y + 1) * w * 4]) for y in range(h))
    Path(path).write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
                           + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def crop_scale(src, dst, cols=10, rows=3, x0=0, y0=0, factor=1, on_white=True):
    w, h, px = load(src)
    cw, ch = w // cols, h // rows
    sw, sh = cw // factor, ch // factor
    out = bytearray(sw * sh * 4)
    for y in range(sh):
        for x in range(sw):
            si = ((y0 * ch + y * factor) * w + x0 * cw + x * factor) * 4
            a = px[si + 3]
            if a < 128 and on_white:
                out[(y * sw + x) * 4:(y * sw + x) * 4 + 4] = bytes((240, 240, 244, 255))
            else:
                out[(y * sw + x) * 4:(y * sw + x) * 4 + 4] = bytes((px[si], px[si + 1], px[si + 2], 255))
    save(dst, sw, sh, out)


if __name__ == "__main__":
    crop_scale(sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5]), int(sys.argv[6]), int(sys.argv[7]))
