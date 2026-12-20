#!/usr/bin/env python3
# RISC OS port, copyright David Sharp 2026, GPL 2
"""Makes a RISC OS sprite file from a PNG.

    make_sprites.py <in.png> <out,ff9> name:WxH[:dpi[xYdpi]] [name:WxH[:dpi[xYdpi]] ...]

Each sprite is the picture scaled to W x H pixels, in 32 bpp (sprite type 6)
with an 8 bpp alpha mask (mode word bit 31), so RISC OS 5 blends its edges with
whatever is behind it. The dpi (90 by default, 180 for the large icons of high
resolution modes) is the same across and down. RISC OS 5 plots these in any
screen mode.
"""
import io
import struct
import subprocess
import sys

from PIL import Image


def png_bytes(picture):
    b = io.BytesIO()
    picture.convert('RGBA').save(b, 'PNG')
    return b.getvalue()


def sprite(picture, name, width, height, dpi, ydpi=None):
    # Lanczos with premultiplied alpha, then a light sharpen, as riscos-doom3's make-sprites.py
    # (of the colours only: sharpening the alpha too leaves bright specks round the edge)
    raw = subprocess.run(['magick', 'png:-', '-filter', 'Lanczos', '-resize', '%dx%d!' % (width, height),
                          '-channel', 'RGB', '-unsharp', '0x0.6+0.6+0', '+channel', '-depth', '8', 'rgba:-'],
                         input=png_bytes(picture), check=True, capture_output=True).stdout
    im = Image.frombytes('RGBA', (width, height), raw)
    px = im.load()
    image = bytearray()
    for y in range(height):
        for x in range(width):
            r, g, b, _ = px[x, y]
            image += bytes((r, g, b, 0))  # each word is &00BBGGRR
    mask = bytearray()  # a byte of alpha per pixel, each row a whole number of words
    for y in range(height):
        mask += bytes(px[x, y][3] for x in range(width)).ljust((width + 3) // 4 * 4, b'\0')
    mode = (1 << 31) | (6 << 27) | ((ydpi or dpi) << 14) | (dpi << 1) | 1
    header_size = 44
    total = header_size + len(image) + len(mask)
    header = struct.pack('<I12s7I', total, name.lower().encode('latin-1')[:12].ljust(12, b'\0'),
                         width - 1, height - 1, 0, 31,
                         header_size, header_size + len(image), mode)
    return header + bytes(image) + bytes(mask)


def main():
    if len(sys.argv) < 4:
        sys.exit(__doc__)
    picture = Image.open(sys.argv[1])
    sprites = []
    for spec in sys.argv[3:]:
        name, size, *rest = spec.split(':')
        width, height = (int(n) for n in size.split('x'))
        dpi = rest[0].split('x') if rest else ['90']
        sprites.append(sprite(picture, name, width, height, int(dpi[0]), int(dpi[-1])))
    body = b''.join(sprites)
    # A sprite file is a sprite area without its first word (the area's size).
    with open(sys.argv[2], 'wb') as out:
        out.write(struct.pack('<3I', len(sprites), 16, 16 + len(body)) + body)


if __name__ == '__main__':
    main()
