#!/usr/bin/env python3
"""Regenerates the SHINC-Remote icons committed in res/ and flutter/."""
import pathlib
from PIL import Image, ImageDraw

root = pathlib.Path(__file__).resolve().parent.parent


def draw(n):
    s = 1024
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    white = (255, 255, 255, 255)
    d.rounded_rectangle([0, 0, s - 1, s - 1], radius=int(s * 0.22), fill=(21, 94, 239, 255))
    d.rounded_rectangle([int(s * .20), int(s * .24), int(s * .80), int(s * .64)], radius=int(s * .05), outline=white, width=int(s * 0.066))
    d.rectangle([int(s * .46), int(s * .64), int(s * .54), int(s * .74)], fill=white)
    d.rounded_rectangle([int(s * .34), int(s * .72), int(s * .66), int(s * .79)], radius=int(s * .03), fill=white)
    x0, y0, x1, y1 = s * .40, s * .54, s * .565, s * .375
    d.line([(x0, y0), (x1, y1)], fill=white, width=int(s * .06))
    d.ellipse([x0 - s * .03, y0 - s * .03, x0 + s * .03, y0 + s * .03], fill=white)
    d.polygon([(s * .635, s * .305), (s * .635, s * .455), (s * .485, s * .305)], fill=white)
    return im.resize((n, n), Image.LANCZOS)


sizes = [(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]
for p in ["res/icon.ico", "res/tray-icon.ico", "flutter/windows/runner/resources/app_icon.ico"]:
    draw(256).save(root / p, format="ICO", sizes=sizes)
for p, n in [("res/icon.png", 256), ("res/32x32.png", 32), ("res/64x64.png", 64), ("res/128x128.png", 128), ("res/128x128@2x.png", 256)]:
    draw(n).save(root / p)
(root / "flutter/assets/icon.svg").write_text(
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256"><rect width="256" height="256" rx="56" fill="#155eef"/>'
    '<rect x="51" y="61" width="154" height="103" rx="13" fill="none" stroke="#fff" stroke-width="17"/>'
    '<rect x="118" y="164" width="20" height="26" fill="#fff"/><rect x="87" y="184" width="82" height="18" rx="8" fill="#fff"/>'
    '<path d="M102 138 L145 96" stroke="#fff" stroke-width="15" stroke-linecap="round"/><path d="M163 78 V116 L124 78 Z" fill="#fff"/></svg>\n'
)
