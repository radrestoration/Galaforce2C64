"""Wide objects stay in one piece: each time the sprite list is handed to the interrupt, every listed object with a bitmap strip must
have it plotted as far below its true place as its sprite was moved by the multiplexer (0 for most).   tools/test_tails.py [LEVEL ...]"""
import sys, os, subprocess
HERE = os.path.dirname(os.path.abspath(__file__))
if len(sys.argv) < 3 or sys.argv[1] != '--one':
    bad = 0
    for lv in [int(a) for a in sys.argv[1:]] or [5, 11, 14]:
        bad |= subprocess.run([sys.executable, '-I', __file__, '--one', str(lv)]).returncode
    sys.exit(bad)
LEV = int(sys.argv[2])
sys.argv = ['x']
sys.path.insert(0, HERE)
import test_game as tg
from test_game import cpu, lbl
tg.add_keys(["space@140-150", "return@300-1800", "z@400-470", "x@600-700", "z@800-880", "x@1000-1100", "z@1300-1400"])
tg.run_until(120 * tg.frame_cycles)
cpu.m[lbl['StrtLev']] = LEV
cpu.m[lbl['HighestLev']] = max(LEV, 1)
n = dict(checked=0, shifted=0, bad=0, max=0)


def released(c):
    if c.cycles < 400 * tg.frame_cycles:
        return
    m = c.m
    nc, bc, base = m[lbl['sz_ncount']], m[lbl['sz_bcount']], m[lbl['sz_bbase']]
    ids = [m[lbl['s_idx'] + i] for i in range(nc)]
    ids = [e for e in ids if m[lbl['sr_y'] + e] <= 249]
    if len(ids) != bc:
        return                          # (something dropped: positions in the buffer no longer match the order)
    for i, e in enumerate(ids):
        if m[lbl['s_vld'] + e] != 2 or not m[lbl['st_rows'] + e] or not m[lbl['pn_rows'] + e]:
            continue
        shift = m[lbl['so_ysp'] + base + i] - m[lbl['sr_y'] + e]
        got = m[lbl['st_tp'] + e] - m[lbl['pn_tp'] + e]
        n['checked'] += 1
        n['shifted'] += shift != 0
        n['max'] = max(n['max'], shift)
        n['bad'] += got != shift


tg.stops[lbl['spr_released']] = released
tg.run_until(1800 * tg.frame_cycles)
print("level %2d: %5d strips checked, %4d under a moved sprite (up to %2d lines): %s"
      % (LEV, n['checked'], n['shifted'], n['max'], "all in step" if not n['bad'] else "%d NOT in step" % n['bad']))
sys.exit(1 if n['bad'] or not n['checked'] else 0)
