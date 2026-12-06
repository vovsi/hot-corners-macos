#!/usr/bin/env python3
"""Draws the Xangle app icon and writes Resources/AppIcon.icns.

Run: python3 Resources/make_icon.py   (needs Pillow, uses macOS iconutil)
"""
import os, subprocess, tempfile, shutil
from PIL import Image, ImageDraw, ImageFilter, ImageChops

S = 4                      # supersampling factor
N = 1024 * S
def px(v): return int(v * S)

def lin_grad(size, top, bottom):
    col = Image.new("RGBA", (1, 256))
    for i in range(256):
        t = i / 255
        col.putpixel((0, i), tuple(int(a + (b - a) * t) for a, b in zip(top, bottom)))
    return col.resize(size, Image.BILINEAR)

def radial(size, center, radius, color):
    """Soft round glow: a blurred disc, built at 1x and scaled up."""
    small = Image.new("L", (size[0] // S, size[1] // S), 0)
    cx, cy, r = center[0] / S, center[1] / S, radius / S
    ImageDraw.Draw(small).ellipse([cx - r * 0.45, cy - r * 0.45, cx + r * 0.45, cy + r * 0.45], fill=color[3])
    alpha = small.filter(ImageFilter.GaussianBlur(r * 0.35)).resize(size, Image.BILINEAR)
    out = Image.new("RGBA", size, color[:3] + (0,))
    out.putalpha(alpha)
    return out

def mask_rrect(box, r):
    m = Image.new("L", (N, N), 0)
    ImageDraw.Draw(m).rounded_rectangle([px(v) for v in box], px(r), fill=255)
    return m

def stroke_line(draw, p0, p1, w, fill, caps=(True, True)):
    draw.line([px(p0[0]), px(p0[1]), px(p1[0]), px(p1[1])], fill=fill, width=px(w))
    for p, cap in zip((p0, p1), caps):
        if not cap:
            continue
        r = w / 2
        draw.ellipse([px(p[0] - r), px(p[1] - r), px(p[0] + r), px(p[1] + r)], fill=fill)

def bracket(draw, corner, origin, arm, w, fill):
    x, y = origin
    sx = 1 if corner[0] == "l" else -1
    sy = 1 if corner[1] == "t" else -1
    stroke_line(draw, (x, y), (x + sx * arm, y), w, fill)
    stroke_line(draw, (x, y), (x, y + sy * arm), w, fill)

icon = Image.new("RGBA", (N, N), (0, 0, 0, 0))

# Background tile (Apple grid: 824pt tile centered on a 1024 canvas).
tile_box, tile_r = (100, 100, 924, 924), 185
bg = lin_grad((N, N), (52, 56, 70, 255), (14, 15, 20, 255))
bg = Image.alpha_composite(bg, radial((N, N), (px(220), px(200)), px(560), (255, 140, 60, 120)))
icon.paste(bg, (0, 0), mask_rrect(tile_box, tile_r))

# Soft top sheen.
sheen = Image.new("RGBA", (N, N), (0, 0, 0, 0))
ImageDraw.Draw(sheen).ellipse([px(-60), px(-420), px(1084), px(470)], fill=(255, 255, 255, 14))
sheen.putalpha(ImageChops.darker(sheen.getchannel("A"), mask_rrect(tile_box, tile_r)))
icon = Image.alpha_composite(icon, sheen)

# Corner brackets: the "active" top-left one is bright, the rest dim.
lo, hi, arm, bw = 214, 810, 118, 46
corners = {"lt": (lo, lo), "rt": (hi, lo), "lb": (lo, hi), "rb": (hi, hi)}
dim = Image.new("RGBA", (N, N), (0, 0, 0, 0))
dd = ImageDraw.Draw(dim)
for c, o in corners.items():
    if c != "lt":
        bracket(dd, c, o, arm, bw, (255, 255, 255, 60))
icon = Image.alpha_composite(icon, dim)

# The X: four arms meeting in the middle. The upper-left arm heads into the hot
# corner and is drawn in a warm gradient, tucked under the white "/" stroke.
a, b, xw = 336, 688, 112
acc_mask = Image.new("L", (N, N), 0)
stroke_line(ImageDraw.Draw(acc_mask), (a, a), (512, 512), xw, 255, caps=(True, False))
xl = Image.new("RGBA", (N, N), (0, 0, 0, 0))
xd = ImageDraw.Draw(xl)
stroke_line(xd, (512, 512), (b, b), xw, (255, 255, 255, 255), caps=(False, True))
stroke_line(xd, (b, a), (a, b), xw, (255, 255, 255, 255))

shape_a = ImageChops.lighter(xl.getchannel("A"), acc_mask)
shadow = Image.new("RGBA", (N, N), (0, 0, 0, 0))
shadow.putalpha(shape_a.point(lambda v: v * 0.5))
shadow = shadow.filter(ImageFilter.GaussianBlur(px(18)))
icon.alpha_composite(shadow, (0, px(14)))

glow = Image.new("RGBA", (N, N), (255, 130, 50, 0))
glow.putalpha(acc_mask.filter(ImageFilter.GaussianBlur(px(36))).point(lambda v: v * 0.75))
icon = Image.alpha_composite(icon, glow)
icon.paste(lin_grad((N, N), (255, 200, 96, 255), (255, 92, 60, 255)), (0, 0), acc_mask)
icon = Image.alpha_composite(icon, xl)

hot = Image.new("RGBA", (N, N), (0, 0, 0, 0))
bracket(ImageDraw.Draw(hot), "lt", corners["lt"], arm, bw, (255, 255, 255, 255))
glow2 = Image.new("RGBA", (N, N), (255, 170, 80, 0))
glow2.putalpha(hot.getchannel("A").filter(ImageFilter.GaussianBlur(px(22))).point(lambda v: v * 0.7))
icon = Image.alpha_composite(icon, glow2)
icon = Image.alpha_composite(icon, hot)

master = icon.resize((1024, 1024), Image.LANCZOS)

here = os.path.dirname(os.path.abspath(__file__))
master.save(os.path.join(here, "AppIcon.png"))
tmp = tempfile.mkdtemp()
iconset = os.path.join(tmp, "AppIcon.iconset")
os.mkdir(iconset)
for size in (16, 32, 128, 256, 512):
    for scale in (1, 2):
        name = f"icon_{size}x{size}{'@2x' if scale == 2 else ''}.png"
        master.resize((size * scale, size * scale), Image.LANCZOS).save(os.path.join(iconset, name))
subprocess.run(["iconutil", "-c", "icns", iconset, "-o", os.path.join(here, "AppIcon.icns")], check=True)
shutil.rmtree(tmp)
print("wrote AppIcon.icns")
