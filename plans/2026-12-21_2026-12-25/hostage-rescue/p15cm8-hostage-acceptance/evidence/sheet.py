"""sheet.py: contact sheet of screenshots, and JPEG copies for the evidence folder.

  python -I sheet.py sheet <out.jpg> <cols> <tile width> <png> [<png> ...]
  python -I sheet.py jpg <out folder> <name prefix> <width> <png> [<png> ...]    (name prefix + the picture number, 1280 px JPEG by default)
"""
import os
import re
import sys

from PIL import Image, ImageDraw


def sheet(out, cols, tw, files):
    tiles = []
    for f in files:
        im = Image.open(f).convert("RGB")
        th = int(im.height * tw / im.width)
        im = im.resize((tw, th), Image.LANCZOS)
        d = ImageDraw.Draw(im)
        m = re.search(r"(\d+)\.png$", f)
        d.rectangle((0, 0, 70, 16), fill=(0, 0, 0))
        d.text((3, 2), m.group(1) if m else "?", fill=(255, 255, 0))
        tiles.append(im)
    rows = (len(tiles) + cols - 1) // cols
    th = tiles[0].height
    sh = Image.new("RGB", (cols * tw, rows * th), (30, 30, 30))
    for i, t in enumerate(tiles):
        sh.paste(t, ((i % cols) * tw, (i // cols) * th))
    sh.save(out, quality=82)


def jpg(folder, prefix, width, files):
    os.makedirs(folder, exist_ok=True)
    for f in files:
        im = Image.open(f).convert("RGB")
        h = int(im.height * width / im.width)
        im = im.resize((width, h), Image.LANCZOS)
        m = re.search(r"(\d+)\.png$", f)
        im.save(os.path.join(folder, "%s-%s.jpg" % (prefix, m.group(1))), quality=80)


if __name__ == "__main__":
    a = sys.argv
    if a[1] == "sheet":
        sheet(a[2], int(a[3]), int(a[4]), a[5:])
    else:
        jpg(a[2], a[3], int(a[4]), a[5:])
