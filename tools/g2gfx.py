#!/usr/bin/env python3
"""Decode Galaforce 2's BBC MODE 5 sprite graphics (object/Section/*.o) and draw preview sheets.

Formats, verified against src/Sprites.asm (the plot loops) and by looking at the result:
  * MODE 5 byte = 4 pixels of 2 bits; pixel n (0 = left) has its high bit in bit 7-n and its low bit in bit 3-n.
    This is a 4-pixel-wide, 8-row cell: the same cell as a C64 multicolour character cell.
  * a graphic is W bytes wide x H rows; the data is stored bottom row first and, within a row, rightmost byte first
    (the plot loops walk the screen upwards, and Y=$18,$10,8,0 for a 4-wide sprite).
  * every graphic exists twice: aligned, then the same size again shifted for odd X (x unit = 2 pixels).
  * SpGra.asm's MkGraVec lists the frames of a group in reverse order (num-1 .. 0).
Run: tools/g2gfx.py sheet OUTDIR   -> PNG preview sheets (gameplay palette: black, red, blue, white)
"""
import os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SEC = os.path.join(ROOT, 'bbc', 'object', 'Section')

def load(name):
    with open(os.path.join(SEC, name), 'rb') as f:
        return f.read()

def pixels(b):
    return [(((b >> (7 - n)) & 1) << 1) | ((b >> (3 - n)) & 1) for n in range(4)]

def decode(data, off, w, h):
    """one stored graphic -> list of h rows (top first), each a list of 4*w pixel values 0..3"""
    rows = []
    for r in range(h):
        row = [0] * (4 * w)
        for c in range(w):
            b = data[off + (h - 1 - r) * w + (w - 1 - c)]
            row[c * 4:c * 4 + 4] = pixels(b)
        rows.append(row)
    return rows

# (name, file, byte offset of the group, w, h, frames) - group = aligned x frames, then shifted x frames.
# Offsets follow src/SpGra.asm. Graphic types are src/Object1.asm's TSpWid/TSpHei/TSpNFrm lists.
def groups():
    g = []
    g.append(('type0 explosion', 'ObExpl.o', 0, 4, 16, 6))
    for i in range(3):
        g.append(('type%d ship' % (1 + i), 'ObMyShip.o', i * 2 * 64, 4, 16, 1))
    for i in range(10):
        g.append(('type%d alien' % (4 + i), 'ObAliens.o', i * 2 * 64, 4, 16, 1))
    g.append(('type14 feature object', 'ObAliens.o', 20 * 64, 4, 16, 2))
    b = 24 * 64
    g.append(('type15 1000pts', 'ObAliens.o', b, 4, 7, 1)); b += 2 * 4 * 7
    g.append(('type16 xtra life', 'ObAliens.o', b, 3, 8, 1)); b += 2 * 3 * 8
    g.append(('type17 flash bomb', 'ObAliens.o', b, 2, 8, 2))
    for i in range(4):
        g.append(('type%d big alien part' % (18 + i), 'ObBigAl.o', i * 2 * 128, 4, 32, 1))
    return g

def frames(grp):
    """-> list of (aligned_rows, shifted_rows) per frame, in frame order 0..n-1"""
    name, fn, off, w, h, n = grp
    data = load(fn)
    size = w * h
    out = []
    for f in range(n):
        idx = n - 1 - f                       # reverse order within the group
        out.append((decode(data, off + idx * size, w, h), decode(data, off + (n + idx) * size, w, h)))
    return out

PAL = [(0, 0, 0), (255, 0, 0), (0, 0, 255), (255, 255, 255)]

def sheet(path, scale=6):
    from PIL import Image, ImageDraw
    gs = groups()
    cellw = 4 * 4 * 2 * scale + 12
    img = Image.new('RGB', (1800, 40 + len(gs) * (32 * scale + 20)), (40, 40, 40))
    dr = ImageDraw.Draw(img)
    y = 10
    for g in gs:
        dr.text((4, y), g[0], fill=(255, 255, 0))
        y += 12
        x = 4
        h = g[4]
        for (al, sh) in frames(g):
            for rows in (al, sh):
                for r, row in enumerate(rows):
                    for c, v in enumerate(row):
                        dr.rectangle([x + c * 2 * scale, y + r * scale, x + c * 2 * scale + 2 * scale - 1, y + r * scale + scale - 1], fill=PAL[v])
                x += 4 * g[3] * 2 * scale // 1 + 10 if False else (len(rows[0]) * 2 * scale + 10)
        y += max(h, 16) * scale + 8
    img.save(path)

if __name__ == '__main__':
    if len(sys.argv) >= 3 and sys.argv[1] == 'sheet':
        os.makedirs(sys.argv[2], exist_ok=True)
        sheet(os.path.join(sys.argv[2], 'sprites.png'), 4)
        print('wrote', sys.argv[2])
    else:
        print(__doc__)
