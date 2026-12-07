"""BullAlienCol (the ship's bullets against the aliens) with the C64's shortcut (the aliens' hittable state worked out once when two
or more bullets fly) and without it (the BBC's tests per bullet and alien): random wave and bullet positions, the two must leave the
same state (every variable, the bitmap, the score).     tools/test_bullets.py [trials]"""
import os, random, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import test_game as tg
from test_game import *

N = int(sys.argv[1]) if len(sys.argv) > 1 else 300
tg.add_keys(["space@120-130"])
run_until(300 * frame_cycles)
base = bytearray(cpu.m)
regs = (cpu.a, cpu.x, cpu.y, cpu.sp, cpu.pc)
L = lambda n: lbl[n]
rnd = random.Random(1)
_rd = cpu.rd
cpu.rd = lambda a: 0x5A if (a & 0xFFFF) == 0xDC04 else _rd(a)      # (rand must not depend on the cycle count)


def setup(m, r):
    maxid = r.randint(4, 24)
    m[L("MaxAlID")] = maxid
    for i in range(1, 39):
        live = i <= maxid
        st = r.choice([0x80, 0x80, 0x80, 0x81, 0x00]) if live else 0
        m[L("ObjSt") + i] = st
        m[L("ObjX") + i] = r.randint(44, 150) if r.random() < 0.9 else r.choice([0, 1, 2, 40, 41, 253, 254, 255, r.randrange(256)])
        m[L("ObjY") + i] = r.randint(30, 230)
        m[L("ObjXWid") + i] = r.choice([8, 10, 12] * 5 + [0, 1, 2, 3, 250])
        m[L("ObjHei") + i] = 16
        m[L("ObjDestr") + i] = r.choice([0, 0, 0, 0x80])
        m[L("ObjInfo") + i] = r.choice([0, 0, 0, 1, 8, 9, 0x40, 0x80, 0xC0])
        m[L("ObjHits") + i] = r.randint(1, 3)
        m[L("ObjGTyp") + i] = r.randint(4, 18)
    nb = r.choice([1, 2, 2, 3, 3, 3])
    act = 0
    for b in range(3):
        on = b < nb
        m[L("MyBmbSt") + b] = 0x80 if on else 0
        act += on
        i = r.randint(1, maxid)                       # (most bullets aimed near an alien)
        m[L("MyBmbX") + b] = max(40, min(158, m[L("ObjX") + i] + r.randint(-14, 6)))
        m[L("MyBmbY") + b] = max(8, min(232, (m[L("ObjY") + i] + r.randint(-12, 12)) & 0xF8))
    m[L("ActBullets")] = act


def run(seed, shortcut):
    cpu.m[:] = base
    cpu.a, cpu.x, cpu.y, cpu.sp, cpu.pc = regs
    cpu.i = 1                                          # (nothing interrupts the call)
    setup(cpu.m, random.Random(seed))
    ret = 0x0801
    cpu.push((ret - 1) >> 8)
    cpu.push((ret - 1) & 255)
    cpu.pc = L("BullAlienCol")
    if not shortcut:
        stops[L("BuAlCoS")] = lambda c: c.m.__setitem__(L("BuUse"), 0)
    else:
        stops.pop(L("BuAlCoS"), None)
    n = 0
    while cpu.pc != ret:
        if cpu.pc in stops:
            stops[cpu.pc](cpu)
        cpu.step()
        n += 1
        if n > 400000:
            raise SystemExit("runaway")
    return bytes(cpu.m[:0x800]) + bytes(cpu.m[0x6000:0x7F40]), cpu.cycles, (cpu.a, cpu.x, cpu.y)


saved_cyc = [0, 0]
hits = 0
bad = 0
for t in range(N):
    c0 = cpu.cycles
    a, ca, ra = run(t, True)
    ca -= c0
    c1 = cpu.cycles
    b, cb, rb = run(t, False)
    cb -= c1
    saved_cyc[0] += 1
    saved_cyc[1] += cb - ca
    hits += a[L('ActBullets')] < 3 and a[L('ActBullets')] != 0 or False
    skip = set(range(0x100, 0x200)) | set(range(L('BuNext'), L('BuUse') + 1))        # (the stack, the shortcut's own variables)
    d = [i for i in range(len(a)) if a[i] != b[i] and i not in skip]
    if d:
        bad += 1
        if bad < 4:
            print("trial %d: %d bytes differ, first at %04X (%02X vs %02X)" % (t, len(d), d[0] if d[0] < 0x800 else 0x6000 + d[0] - 0x800, a[d[0]], b[d[0]]))
    hits += a[L("ActBullets")] != 0 if False else 0
print("%d trials: %s" % (N, "identical" if not bad else "%d DIFFER" % bad))
print("(shortcut saves %d cycles per call on average; trials where a bullet was used up: see ActBullets)" % (saved_cyc[1] // max(1, N)))


# PlotBull: the unrolled XORs against the BBC's loop (BullGra / BullGra0 through xycalcG)
cpu.m[:] = base
cpu.a, cpu.x, cpu.y, cpu.sp, cpu.pc = regs
bg = bytes(cpu.m[L('BullGra'):L('BullGra') + 8])
bg0 = bytes(cpu.m[L('BullGra0'):L('BullGra0') + 8])


def call(name, x):
    ret = 0x0801
    cpu.push((ret - 1) >> 8)
    cpu.push((ret - 1) & 255)
    cpu.x = x
    cpu.pc = L(name)
    while cpu.pc != ret:
        cpu.step()


pb = 0
for x, y in ((a, b * 8) for a in range(40, 120) for b in range(1, 32)):
    cpu.m[L('MyBmbX') + 1], cpu.m[L('MyBmbY') + 1] = x, y
    snap = bytes(cpu.m[0x6000:0x7F50])
    cpu.x, cpu.y = x - 40, y
    cpu.push(0x08)
    cpu.push(0x00)
    cpu.pc = L('xycalcG')
    while cpu.pc != 0x0801:
        cpu.step()
    ad = (cpu.a << 8 | cpu.x) - 0x6000
    exp = bytearray(snap)
    if x & 1 == 0:
        for r_ in range(8):
            exp[ad + r_] ^= bg[r_]
    else:
        for k in range(8):
            exp[ad + 0xF - k] ^= bg0[7 - k]
        exp[ad + 6] ^= 1
    call('PlotBull', 1)
    pb += bytes(cpu.m[0x6000:0x7F50]) != bytes(exp)
print("PlotBull against the BBC's loop: %s" % ("identical" if not pb else "%d DIFFER" % pb))
sys.exit(1 if (bad or pb) else 0)
