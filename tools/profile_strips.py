"""strip_xor: calls, rows and cycles per call in a busy game run.
    tools/profile_strips.py [FRAMES]"""
import sys, os, collections
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
n = int(sys.argv[1]) if len(sys.argv) > 1 else 1500
sys.argv = ['x']
import test_game as tg
from test_game import cpu, lbl
tg.add_keys(["space@150-160", "return@300-%d" % n, "z@600-700", "x@900-1100", "z@1300-1500"])
A, B = lbl['strip_xor'], lbl['strip_xor_end']
st = dict(calls=0, total=0, rows=collections.Counter())
orig = cpu.step
def step():
    pc = cpu.pc
    c0 = cpu.cycles
    if pc == A:
        st['calls'] += 1
        st['rows'][cpu.m[lbl['sx_rows']]] += 1
    orig()
    if A <= pc < B or 0xC000 <= pc < 0xD000:       # strip_xor and its unrolled routines
        st['total'] += cpu.cycles - c0
cpu.step = step
tg.run_until(n * tg.frame_cycles)
c = st['calls']
print("frames %d: %d strip_xor calls (%.1f per frame), %.0f cycles per call" % (n, c, c / n, st['total'] / c))
print("rows per call:", dict(sorted(st['rows'].items())))
