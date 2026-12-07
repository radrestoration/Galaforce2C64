"""strip_xor against a plain model of it: random column, top line (including clipped at both ends), row count and data; the bitmap
afterwards must be exactly what the model says, nothing else in memory from $4000 up may change.
    tools/test_strips.py [TRIALS]"""
import sys, os, random
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
trials = int(sys.argv[1]) if len(sys.argv) > 1 else 4000
sys.argv = ['x']
import test_game as tg
from test_game import cpu, lbl
tg.run_until(200 * tg.frame_cycles)              # start-up done (spr_init)
random.seed(1)
data0 = lbl['__STRIPS_LOAD__'] if '__STRIPS_LOAD__' in lbl else 0x4C80
BM = 0x6000
for a in range(BM, BM + 8000):
    cpu.m[a] = random.randrange(256)
total = 0
for t in range(trials):
    col, rows = random.randrange(40), random.randrange(1, 17)
    tp = random.choice([random.randrange(0, 256), random.randrange(24, 56), random.randrange(215, 235)])
    src = data0 + random.randrange(0, 0x420 - 16)
    want = bytearray(cpu.m[0x800:0x10000])
    for r in range(rows):
        line = tp - 32 + r
        if 8 <= line < 200:
            want[BM - 0x800 + (line >> 3) * 320 + col * 8 + (line & 7)] ^= cpu.m[src + r]
    for n, v in (('sx_src', src & 255), ('sx_col', col), ('sx_tp', tp), ('sx_rows', rows)):
        cpu.m[lbl[n]] = v
    cpu.m[lbl['sx_src'] + 1] = src >> 8
    cpu.sp, cpu.i = 0xFF, 1
    cpu.push(0x02)
    cpu.push(0xFF)                                # return to $0300
    cpu.pc = lbl['strip_xor']
    c0 = cpu.cycles
    while cpu.pc != 0x0300:
        cpu.step()
    total += cpu.cycles - c0
    got = bytearray(cpu.m[0x800:0x10000])
    got[0:0x4000 - 0x800] = want[0:0x4000 - 0x800]     # (code below $4000: self-modified operands; the data above is what counts)
    if bytes(got) != bytes(want):
        d = [hex(i + 0x800) for i in range(len(want)) if want[i] != got[i]]
        print("FAIL trial %d: col %d tp %d rows %d: %d bytes differ: %s" % (t, col, tp, rows, len(d), d[:8]))
        sys.exit(1)
print("%d trials: the bitmap and memory are exactly the model's; %.0f cycles per call on average (random rows and clipping)" % (trials, total / trials))
