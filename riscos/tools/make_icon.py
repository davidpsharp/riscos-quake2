#!/usr/bin/env python3
# RISC OS port, copyright David Sharp 2026, GPL 2
"""Draws the application's icon, 512x512 with transparency: a worn "Q2" stencilled on a
scratched olive armour plate, bolted at the corners, with hazard stripes along the bottom
(an original picture: nothing of id Software's logos). The lettering is macOS's Impact
(Arial Black if it's missing). riscos/tools/make_sprites.py makes the sprites from it.
    python3 riscos/tools/make_icon.py riscos/app-icon.png"""
import math
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

S = 512
C = S / 2


def L(fn):
    m = Image.new('L', (S, S), 0)
    fn(ImageDraw.Draw(m))
    return m


def solid(c):
    return Image.new('RGB', (S, S), c)


def noise(scale, seed):
    rnd = random.Random(seed)
    n = max(2, S // scale)
    small = Image.new('L', (n, n))
    small.putdata([rnd.randint(0, 255) for _ in range(n * n)])
    return small.resize((S, S), Image.BICUBIC).filter(ImageFilter.GaussianBlur(max(1, scale / 3)))


def metal(base, rust=(140, 62, 22), amount=0.6, seed=1):
    img = solid(base)
    grad = Image.linear_gradient('L').resize((S, S))
    img = Image.composite(solid(tuple(int(c * 0.55) for c in base)), img, grad)
    blot = noise(20, seed).point(lambda v: int(max(0, min(255, (v - 130) * 3)) * amount))
    img = Image.composite(solid(rust), img, blot)
    g = noise(2, seed + 9).point(lambda v: v // 7)
    return ImageChops.subtract(img, Image.merge('RGB', (g, g, g)))


def glow_layer(mask, color, radius, strength=1.0):
    return mask.filter(ImageFilter.GaussianBlur(radius)).point(lambda v: min(255, int(v * strength))), solid(color)


def finish(rgb, alpha, shadow=True):
    out = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    if shadow:
        sh = ImageChops.offset(alpha, 8, 10).filter(ImageFilter.GaussianBlur(9)).point(lambda v: int(v * 0.55))
        out.paste((0, 0, 0, 255), (0, 0), sh)
        a = ImageChops.lighter(alpha, sh)
    else:
        a = alpha
    out.paste(rgb, (0, 0), alpha)
    out.putalpha(a)
    return out


def rivet(d, x, y, r=11):
    d.ellipse((x - r - 2, y - r - 2, x + r + 2, y + r + 2), fill=(30, 24, 18))
    d.ellipse((x - r, y - r, x + r - 3, y + r - 3), fill=(165, 140, 110))
    d.ellipse((x - r * .55, y - r * .6, x, y - r * .05), fill=(225, 205, 175))


def font(size):
    for f in ('/System/Library/Fonts/Supplemental/Impact.ttf', '/System/Library/Fonts/Supplemental/Arial Black.ttf',
              '/System/Library/Fonts/Helvetica.ttc'):
        try:
            return ImageFont.truetype(f, size)
        except OSError:
            pass
    return ImageFont.load_default()


# --- 3: a stencilled "Q2" on an olive armour plate, with hazard stripes -------------------------
def stencil():
    shape = L(lambda d: d.polygon([(70, 40), (442, 40), (480, 78), (480, 434), (442, 472),
                                   (70, 472), (32, 434), (32, 78)], fill=255))
    img = metal((112, 118, 70), rust=(120, 72, 34), amount=0.35, seed=21)
    # hazard stripes along the bottom
    stripes = L(lambda d: [d.polygon([(x, 400), (x + 34, 400), (x + 4, 472), (x - 30, 472)], fill=255)
                           for x in range(0, 560, 68)])
    band = L(lambda d: d.rectangle((32, 400, 480, 472), fill=255))
    img = Image.composite(solid((30, 28, 20)), img, band)
    img = Image.composite(solid((225, 180, 30)), img, ImageChops.multiply(stripes, band))
    d = ImageDraw.Draw(img)
    d.line((32, 398, 480, 398), fill=(30, 28, 20), width=6)
    # scratches
    rnd = random.Random(4)
    for _ in range(26):
        x, y = rnd.randint(60, 450), rnd.randint(60, 380)
        a = rnd.uniform(-0.5, 0.5)
        l = rnd.randint(20, 70)
        d.line((x, y, x + l * math.cos(a), y + l * math.sin(a)), fill=(170, 170, 140), width=2)
    # the stencil: Q2, with the bridges a stencil leaves
    f = font(300)
    txt = L(lambda d: d.text((C, 218), 'Q2', font=f, anchor='mm', fill=255))
    gaps = L(lambda d: (d.rectangle((150, 60, 162, 380), fill=255), d.rectangle((60, 214, 470, 224), fill=255)))
    txt = ImageChops.subtract(txt, gaps)
    wear = noise(4, 33).point(lambda v: 255 if v < 200 else 90)
    paint = ImageChops.multiply(txt, wear)
    img = Image.composite(solid((235, 225, 190)), img, paint)
    # bevelled edge and corner bolts
    edge = ImageChops.subtract(shape, shape.filter(ImageFilter.MinFilter(13)))
    img = Image.composite(solid((60, 64, 38)), img, edge)
    d = ImageDraw.Draw(img)
    for x, y in ((74, 80), (438, 80), (74, 362), (438, 362)):
        rivet(d, x, y, 12)
    return finish(img, shape)



if __name__ == '__main__':
    stencil().save(sys.argv[1] if len(sys.argv) > 1 else 'app-icon.png')
