"""The ship's strip over a background (level flags, lives): it must cover what is under it as the sprite does, other XORs made
while it is there (stars, bullets, flags redrawn) must survive, and taking it away must leave the background.
tools/test_ship.py [trials]"""
import os, random, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import test_game as tg
from test_game import *

N = int(sys.argv[1]) if len(sys.argv) > 1 else 500
tg.add_keys(["space@120-130", "z@300-340"])
L = lambda n: lbl[n]
m = cpu.m
inlist = 0                                             # the ship is sprite 7 only: never also one of the multiplexer's (drawn twice,
for f in range(1, 601):                                # the copy a frame late: a doubled left side and a right edge missing)
    run_until(f * frame_cycles)
    if f > 200:
        inlist += 0 in [m[L("s_idx") + i] for i in range(m[L("sz_ncount")])]
print("ship in the multiplexer's list in %d of 400 frames: %s" % (inlist, "ok" if not inlist else "WRONG"))
cpu.i = 1                                              # (nothing interrupts the calls)
assert m[L("st_rows")], "no ship strip on the screen"
rows, src = m[L("st_rows")], m[L("st_slo")] | m[L("st_shi")] << 8
data = bytes(m[src:src + rows])


def call(name, y):
    ret = 0x0801
    cpu.push((ret - 1) >> 8)
    cpu.push((ret - 1) & 255)
    cpu.y = y
    m[L("od_ent")] = y
    cpu.pc = L(name)
    for _ in range(200000):
        cpu.step()
        if cpu.pc == ret:
            return
    raise SystemExit("runaway")


def mask(s):
    return sum(3 << sh for sh in (0, 2, 4, 6) if s >> sh & 3)


call("strip_erase", 0)
rnd = random.Random(1)
bad = 0
for t in range(N):
    col, tp = rnd.randrange(3, 40), rnd.randrange(8 + 32, 200 - rows + 32)
    addrs = [0x6000 + (ln >> 3) * 320 + col * 8 + (ln & 7) for ln in range(tp - 32, tp - 32 + rows)]
    m[0x6000:0x7F40] = bytes(rnd.getrandbits(8) for _ in range(0x1F40))
    before = bytes(m[0x6000:0x7F40])
    for n, v in (("pn_rows", rows), ("pn_slo", src & 255), ("pn_shi", src >> 8), ("pn_col", col), ("pn_tp", tp), ("s_shift", 0)):
        m[L(n)] = v
    call("flush_one", 0)
    want = bytearray(before)
    for a, s in zip(addrs, data):
        want[a - 0x6000] = before[a - 0x6000] & ~mask(s) & 255 | s
    ok = bytes(m[0x6000:0x7F40]) == bytes(want)
    # someone else XORs the same bytes while the strip is there
    other = [rnd.getrandbits(8) for _ in addrs]
    for a, x in zip(addrs, other):
        m[a] ^= x
    call("strip_erase", 0)
    left = bytearray(before)
    for a, x in zip(addrs, other):
        left[a - 0x6000] ^= x
    bad += not (ok and bytes(m[0x6000:0x7F40]) == bytes(left))
print("ship strip over a background, %d rows, %d trials: %s" % (rows, N, "ok" if not bad else "%d WRONG" % bad))
sys.exit(1 if (bad or inlist) else 0)
