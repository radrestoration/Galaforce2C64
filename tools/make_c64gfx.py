#!/usr/bin/env python3
"""Galaforce 2 BBC sprite graphics -> C64 data (src-c64/gen/).   tools/make_c64gfx.py [OUTDIR]   (make gfx)

Design (decided with the user 2026-12-06): every ship/alien is 13-14 colour pixels wide, a C64 multicolour sprite 12.
So each graphic is drawn as a hardware sprite for its first 12 pixel columns plus a one-byte-wide STRIP in the
multicolour bitmap for the rest (pixels 12-15 of the 16-pixel window). Colours need no mapping: BBC pixel value v
(0 black, 1 red, 2 blue, 3 white) is C64 multicolour value v in both bitmap (01 = screen hi nibble, 10 = screen lo,
11 = colour RAM) and sprites (01 = $D025, 10 = own colour, 11 = $D026).

Graphics are cut into 16-line CHUNKS (the 32-line boss parts are two). Per chunk:
  shapes.bin   64 bytes, a multicolour sprite shape: 3 bytes/line, line 0 = top, lines 16-20 blank
  strips.bin   32 bytes: 16 bitmap bytes for an even X (aligned graphic), 16 for an odd X (the 2-pixel-shifted one),
               line 0 = top. The bytes are bitmap byte column 3 of the 4-byte window, with the pixels the sprite
               already draws removed. (X unit = 2 pixels, as on the BBC; the sprite goes at pixel 2X + SPRX.)
  gfx.inc      per chunk: window start SPRX (the first pixel column the sprite covers), height, flag HASSTRIP
Self-check (--check, also done on every run): sprite pixels + strip pixels == the BBC graphic, both parities.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import g2gfx

# SpGra.asm TGTypConv: graphic type -> index of the first aligned graphic of the type
TGTYPCONV = [0, 12, 14, 16, 18, 20, 22, 24, 26, 28, 30, 32, 34, 36, 38, 42, 44, 46, 50, 52, 54, 56]

def to_chunks():
    """-> list of dict(name, rows_even, rows_odd) 16-line chunks, each rows = 16 rows (top first) of 16 pixels"""
    out = []
    for g in g2gfx.groups():
        name, fn, off, w, h, n = g
        for f, (al, sh) in enumerate(g2gfx.frames(g)):
            def win(rows):
                full = [r + [0] * (16 - len(r)) for r in rows]       # 16 pixels wide
                full += [[0] * 16] * (16 * ((len(full) + 15) // 16) - len(full))
                return full
            a, s = win(al), win(sh)
            for c in range(len(a) // 16):
                nm = name.replace(' ', '_') + ('_f%d' % f if n > 1 else '') + ('_p%d' % c if len(a) > 16 else '')
                out.append(dict(name=nm, even=a[c * 16:(c + 1) * 16], odd=s[c * 16:(c + 1) * 16],
                                gtype=int(name.split()[0][4:]), frame=f, part=c))
    return out

def pack(px4):
    return (px4[0] << 6) | (px4[1] << 4) | (px4[2] << 2) | px4[3]

def make(ch):
    ev, od = ch['even'], ch['odd']
    cols = [c for r in ev for c, v in enumerate(r) if v]
    s = min(cols) if cols and max(cols) - min(cols) < 12 else 0     # narrow graphics: slide the window onto them
    shapes = []
    for rows, par in ((ev, 0), (od, 1)):
        shape = bytearray(64)
        for r in range(16):
            for c in range(12):
                v = rows[r][s + 2 * par + c] if s + 2 * par + c < 16 else 0
                shape[r * 3 + c // 4] |= v << (6 - 2 * (c % 4))
        shapes.append(bytes(shape))
    strips = []
    for rows, par in ((ev, 0), (od, 1)):
        col = []
        for r in range(16):
            row = list(rows[r])
            # remove what the sprite draws: aligned graphic window s..s+11; shifted graphic is the aligned one moved right 2
            lo = s + 2 * par
            for c in range(lo, min(lo + 12, 16)):
                row[c] = 0
            assert not any(row[:12]), (ch['name'], r, par, row)       # whatever is left must be in byte column 3
            col.append(pack(row[12:16]))
        strips.append(col)
    return s, shapes, strips

def reconstruct(s, shapes, strips, par):
    shape = shapes[par]
    img = []
    for r in range(16):
        row = [0] * 16
        for c in range(12):
            v = (shape[r * 3 + c // 4] >> (6 - 2 * (c % 4))) & 3
            if v:
                row[s + 2 * par + c] = v
        b = strips[par][r]
        for n in range(4):
            v = (b >> (6 - 2 * n)) & 3
            if v:
                assert row[12 + n] == 0
                row[12 + n] = v
        img.append(row)
    return img

def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    outdir = args[0] if args else os.path.join(g2gfx.ROOT, 'src-c64', 'gen')
    os.makedirs(outdir, exist_ok=True)
    chunks = to_chunks()
    shapes, strips_bin, inc, extra = bytearray(), bytearray(), [], []
    nstrip = 0
    for i, ch in enumerate(chunks):
        s, shape, strips = make(ch)
        for par in (0, 1):
            assert reconstruct(s, shape, strips, par) == (ch['even'], ch['odd'])[par], (ch['name'], par)
        shapes += shape[0]
        odd_own = shape[1] != shape[0]       # the BBC's shifted copy of a graphic is not always the aligned one moved 2 pixels
        if odd_own:
            extra.append((i, shape[1]))
        for p in (0, 1):
            strips_bin += bytes(strips[p])
        has = any(strips[0]) or any(strips[1])
        nstrip += has
        height = max([r for r in range(16) if any(ch['even'][r])] + [-1]) + 1
        inc.append((ch['name'], s, height, has, len(chunks) + len(extra) - 1 if odd_own else i))
    for _, sh in extra:
        shapes += sh
    open(os.path.join(outdir, 'shapes.bin'), 'wb').write(shapes)
    open(os.path.join(outdir, 'strips.bin'), 'wb').write(strips_bin)
    with open(os.path.join(outdir, 'gfx.inc'), 'w') as f:
        f.write('; generated by tools/make_c64gfx.py - do not edit\n; chunk numbers, and per chunk: SPRX (first pixel column the sprite covers), height, has-strip, shape for odd X\n')
        f.write('GFX_COUNT = %d\n' % len(chunks))
        for i, (n, s, h, has, _o) in enumerate(inc):
            f.write('GFX_%s = %d\n' % (n, i))
        f.write('gfx_sprx:\n .byte ' + ','.join(str(x[1]) for x in inc) + '\n')
        f.write('gfx_height:\n .byte ' + ','.join(str(x[2]) for x in inc) + '\n')
        f.write('gfx_oddshape:   ; shape number to use when X is odd\n .byte ' + ','.join(str(x[4]) for x in inc) + '\n')
        # the BBC's graphic index (TGTypConv of the object's type + its frame number, Object1/SpGra.asm) -> first chunk
        ctab = [0] * 58
        for i, ch in enumerate(chunks):
            if ch['part'] == 0:
                ctab[TGTYPCONV[ch['gtype']] + ch['frame']] = i
        f.write('gfx_ctab:   ; index ObjGra + ObjFrm -> chunk (a 32-line object has the next chunk too)\n .byte ' + ','.join(str(x) for x in ctab) + '\n')
        # the strip rows that are not empty (both parities): only these are plotted
        r0, rn = [], []
        for i in range(len(chunks)):
            rows = [r for r in range(16) if strips_bin[i * 32 + r] or strips_bin[i * 32 + 16 + r]]
            r0.append(rows[0] if rows else 0)
            rn.append(rows[-1] - rows[0] + 1 if rows else 0)
        f.write('gfx_srow0:   ; first non-empty strip row\n .byte ' + ','.join(str(x) for x in r0) + '\n')
        f.write('gfx_srows:   ; strip rows from there to the last non-empty one (0: no strip)\n .byte ' + ','.join(str(x) for x in rn) + '\n')
        f.write('gfx_hasstrip:\n .byte ' + ','.join(str(int(x[3])) for x in inc) + '\n')
    print('%d chunks (+%d odd-X shapes of their own), %d shape bytes, %d strip bytes (%d chunks have a strip); sprite + strip == the BBC graphic for every chunk, both parities'
          % (len(chunks), len(extra), len(shapes), len(strips_bin), nstrip))

if __name__ == '__main__':
    main()
