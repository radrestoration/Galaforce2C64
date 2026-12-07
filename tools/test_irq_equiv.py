"""The sprite interrupt against another build: random sprite lists, run the line-30 interrupt and then every interrupt it chains to
until the vertical blank; after each one the VIC registers, sprite pointers and the next raster line must be equal.
    tools/test_irq_equiv.py OTHER.prg OTHER.lbl [TRIALS]"""
import sys, os, random
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from sim6502 import CPU
other = sys.argv[1:3]
trials = int(sys.argv[3]) if len(sys.argv) > 3 else 2000
B = os.path.join(HERE, '..', 'build', 'c64')
SPR_BUF, SPR_N, DMA, HC, YMAX = 40, 7, 22, 3, 249


def load(prg, lblf):
    c = CPU()
    d = open(prg, 'rb').read()
    a = d[0] | d[1] << 8
    c.m[a:a + len(d) - 2] = d[2:]
    lbl = {n[1:]: int(v, 16) for _, v, n in (x.split() for x in open(lblf))}
    line = [30]
    raw = c.rd
    c.rd = lambda a: (line[0] & 255) if a == 0xD012 and line[0] is not None else (0x3B if a == 0xD011 else raw(a))
    return c, lbl, line


def irq(m, at):
    c, lbl, line = m
    line[0] = at
    c.sp = 0xFF
    c.push(0x03)
    c.push(0x00)
    c.push(0x20)
    c.i = 1
    c.pc = lbl['spr_irq']
    c0 = c.cycles
    while c.pc != 0x300:            # (the raster line stands still while the handler runs: both builds see the same)
        c.step()
    return c.cycles - c0


A = load(*other)
N = load(os.path.join(B, 'galaforce2.prg'), os.path.join(B, 'galaforce2.lbl'))
random.seed(7)
top_cost = [0, 0]
irqs = 0
for t in range(trials):
    count = random.randrange(0, 20)
    ys = sorted(random.randrange(50, 250) for _ in range(count))
    front = random.choice((0, SPR_BUF))
    placed = []
    for i, y in enumerate(ys):
        if i >= SPR_N:
            y = max(y, placed[i - SPR_N][0] + DMA, placed[i - 1][1] + HC * 2 + 1, placed[i - 1][0])
        if y > YMAX:
            break
        placed.append((y, y - HC - 1 if i >= SPR_N else 0, random.randrange(256), random.choice((0, 1)), random.randrange(256)))
    vals = dict(sz_front=front, sz_fcount=len(placed), sz_back_ready=0, sz_phase=0, sz_ship_on=random.choice((0, 0x80)),
                sz_ship_x=random.randrange(256), sz_ship_xh=random.choice((0, 0x80)), sz_ship_y=random.randrange(256),
                sz_ship_ptr=random.randrange(256))
    d010 = random.randrange(256)
    for m in (A, N):
        c, lbl, line = m
        for k, v in vals.items():
            c.m[lbl[k]] = v
        c.m[0xD010] = d010
        for i, e in enumerate(placed):
            for name, v in zip(('so_ysp', 'so_irq', 'so_x', 'so_xhi', 'so_ptr'), e):
                c.m[lbl[name] + front + i] = v
    nxt, step = 30, 0
    while True:
        out = []
        for i, m in enumerate((A, N)):
            cy = irq(m, nxt)
            if step == 0:
                top_cost[i] += cy
            c, lbl, line = m
            used = [s for s in range(8) if c.m[0xD015] & 1 << s]
            regs = (tuple((c.m[0xD000 + 2 * s], c.m[0xD001 + 2 * s], (c.m[0xD010] >> s) & 1, c.m[0x43F8 + s]) for s in used),
                    c.m[0xD015], c.m[0xD012], c.m[0xD021], c.m[lbl['sz_phase']])
            out.append(regs)
        assert out[0] == out[1], ('trial %d interrupt %d at line %d (%d sprites)' % (t, step, nxt, len(placed)), out[0], out[1])
        irqs += 1
        step += 1
        if A[0].m[A[1]['sz_phase']] == 2 or step > 60:
            break
        nxt = A[0].m[0xD012]
    assert step <= 60, 'the chain does not end'
print("%d lists, %d interrupts: equal; the line-30 interrupt %d -> %d cycles on average" % (trials, irqs, top_cost[0] / trials, top_cost[1] / trials))
