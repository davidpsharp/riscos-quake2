#!/usr/bin/env python3
# RISC OS port, copyright David Sharp 2026, GPL 2
"""Draws the application's icon, 512x512 with transparency, from Yamagi Quake II's own icon
(yquake2/stuff/icon/Quake2.png, the Quake II emblem in flat teal), as the Quake 4 and dhewm3
ports use their source ports' icons: the emblem's two strokes made taller and bolder, then
drawn as polished steel (banded reflections, brushed streaks, a bevelled edge) with a dark
outline and a faint orange glow. riscos/tools/make_sprites.py makes the sprites from it:
    python3 riscos/tools/make_icon.py yquake2/stuff/icon/Quake2.png riscos/app-icon.png
    (as riscos-doom3: !Sprites22 for ordinary square-pixel modes, !Sprites11 for high resolution
    modes, !Sprites for rectangular pixels; the Wimp halves a 180 dpi sprite without smoothing)
    python3 riscos/tools/make_sprites.py riscos/app-icon.png 'riscos/app/!YQuake2/!Sprites22,ff9' \\
        '!yquake2:34x34' 'sm!yquake2:18x18'
    python3 riscos/tools/make_sprites.py riscos/app-icon.png 'riscos/app/!YQuake2/!Sprites11,ff9' \\
        '!yquake2:68x68:180' 'sm!yquake2:36x36:180'
    python3 riscos/tools/make_sprites.py riscos/app-icon.png 'riscos/app/!YQuake2/!Sprites,ff9' \\
        '!yquake2:34x17:90x45' 'sm!yquake2:18x9:90x45'"""
import random
import sys

from PIL import Image, ImageChops, ImageFilter

N = 512
LEGS_X = (200, 312)   # the two strokes, in the 512 source
LEGS_TOP = 230        # where they start (they run behind the crossbar)
STRETCH_FROM = 345    # below the crossbar only the strokes remain: stretched down from here
STRETCH = 1.22        # that part made this much taller
SPREAD = 4            # each stroke moved outward, then thickened, by this many pixels
BOLD = 9              # the whole emblem thickened by this (a 2x-size max filter)


def hshift(m, dx):
    return ImageChops.offset(m, dx, 0) if dx else m


def hdilate(m, r):
    out = m
    for d in range(1, r + 1):
        out = ImageChops.lighter(out, ImageChops.lighter(hshift(m, d), hshift(m, -d)))
    return out


def emblem(src):
    a = Image.open(src).convert('RGBA').resize((N, N), Image.LANCZOS).split()[3]
    # taller: stretch everything below the crossbar downwards
    top = a.crop((0, 0, N, STRETCH_FROM))
    bottom = a.crop((0, STRETCH_FROM, N, N))
    bottom = bottom.resize((N, int((N - STRETCH_FROM) * STRETCH)), Image.LANCZOS)
    h = STRETCH_FROM + bottom.height
    m = Image.new('L', (N, h), 0)
    m.paste(top, (0, 0))
    m.paste(bottom, (0, STRETCH_FROM))
    # bolder: move each stroke outward and thicken it (the gap between them stays as it was)
    x0, x1 = LEGS_X
    mid = N // 2
    legs = Image.new('L', (N, h), 0)
    legs.paste(m.crop((x0, LEGS_TOP, x1, h)), (x0, LEGS_TOP))
    left = legs.crop((0, 0, mid, h))
    right = legs.crop((mid, 0, N, h))
    L = Image.new('L', (N, h), 0)
    L.paste(left, (-SPREAD, 0))
    R = Image.new('L', (N, h), 0)
    R.paste(right, (mid + SPREAD, 0))
    bold = hdilate(ImageChops.lighter(L, R), SPREAD)
    m = ImageChops.lighter(m, bold)
    # fit into the square with room for the glow
    pad = 14
    s = (N - 2 * pad) / max(N, h)
    m = m.resize((int(N * s), int(h * s)), Image.LANCZOS)
    out = Image.new('L', (N, N), 0)
    out.paste(m, ((N - m.width) // 2, (N - m.height) // 2))
    # antialiased: cut the edge at twice the size, then scale down (as dhewm3's icon); a little
    # bolder all over, so the horns stay more than a pixel wide on the icon bar
    big = out.resize((2 * N, 2 * N), Image.LANCZOS).filter(ImageFilter.MaxFilter(BOLD))
    big = big.point(lambda v: 255 if v >= 128 else 0)
    return big.resize((N, N), Image.LANCZOS)


def steel():
    """Banded chrome: light sky at the top, a dark horizon, bright again below, with streaks."""
    stops = [(0.00, (235, 238, 242)), (0.30, (170, 176, 184)), (0.47, (60, 64, 70)),
             (0.53, (95, 100, 108)), (0.75, (205, 210, 216)), (1.00, (120, 124, 130))]
    im = Image.new('RGB', (N, N))
    px = im.load()
    rnd = random.Random(2)
    streak = [rnd.uniform(-14, 14) for _ in range(N)]
    for y in range(N):
        t = y / (N - 1)
        for i in range(len(stops) - 1):
            if stops[i][0] <= t <= stops[i + 1][0]:
                (t0, c0), (t1, c1) = stops[i], stops[i + 1]
                f = (t - t0) / (t1 - t0)
                c = [c0[k] + (c1[k] - c0[k]) * f for k in range(3)]
                break
        for x in range(N):
            v = streak[x] * 0.6 + streak[(x * 7 + y // 9) % N] * 0.4  # brushed, mostly vertical
            px[x, y] = tuple(max(0, min(255, int(c[k] + v))) for k in range(3))
    return im


def main(src, dst):
    A = emblem(src)
    body = steel()
    # bevel: light from the top left
    hgt = A.filter(ImageFilter.GaussianBlur(5))
    lit = ImageChops.subtract(hgt, ImageChops.offset(hgt, 4, 4)).point(lambda v: min(255, v * 4))
    shade = ImageChops.subtract(ImageChops.offset(hgt, 4, 4), hgt).point(lambda v: min(220, v * 4))
    rim = ImageChops.subtract(A, A.filter(ImageFilter.MinFilter(5))).point(lambda v: v // 3)
    body = Image.composite(Image.new('RGB', (N, N), (255, 255, 255)), body, lit)
    body = Image.composite(Image.new('RGB', (N, N), (20, 22, 26)), body, shade)
    body = Image.composite(Image.new('RGB', (N, N), (30, 32, 36)), body, rim)

    outline = A.filter(ImageFilter.MaxFilter(9))
    glow = outline.filter(ImageFilter.GaussianBlur(10)).point(lambda v: int(v * 0.75))
    canvas = Image.new('RGBA', (N, N), (225, 110, 30, 0))
    canvas.putalpha(glow)
    dark = Image.new('RGBA', (N, N), (18, 14, 12, 0))
    dark.putalpha(outline)
    canvas = Image.alpha_composite(canvas, dark)
    glyph = body.convert('RGBA')
    glyph.putalpha(A)
    Image.alpha_composite(canvas, glyph).save(dst)


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
