#!/usr/bin/env python3
"""BBC MODE 5 pixel data (flags, lives icon, arrow, score digits) -> C64 multicolour byte packing (src-c64/gen/*.bin).
The BBC's text fonts (CHARDAT, SpFont) are 1 bit per pixel columns and need no change."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from bbcpix import conv_bytes
ROOT = os.path.join(HERE, '..')
SRC = os.path.join(ROOT, 'bbc', 'object', 'Section')
DST = os.path.join(ROOT, 'src-c64', 'gen')
for name in ('ObFlag', 'ObMiniShip', 'ObArrow', 'Digits'):
    d = open(os.path.join(SRC, name + '.o'), 'rb').read()
    open(os.path.join(DST, name + '.bin'), 'wb').write(conv_bytes(d))
    print(name, len(d), 'bytes')
