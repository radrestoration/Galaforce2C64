"""spr_build (the sprite list for the next frame) against another build: random states kept up over many calls - entries appear,
move, hide - with the same changes made to both; the list handed to the interrupt and the lists kept for next time must be equal.
    tools/test_build_equiv.py OTHER.prg OTHER.lbl [CALLS]"""
import sys, os, random
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from sim6502 import CPU
other = sys.argv[1:3]
calls = int(sys.argv[3]) if len(sys.argv) > 3 else 6000
B = os.path.join(HERE, '..', 'build', 'c64')
SPR_BUF = 40


def load(prg, lblf):
    c = CPU()
    d = open(prg, 'rb').read()
    a = d[0] | d[1] << 8
    c.m[a:a + len(d) - 2] = d[2:]
    lbl = {n[1:]: int(v, 16) for _, v, n in (x.split() for x in open(lblf))}
    return c, lbl


A = load(*other)
N = load(os.path.join(B, 'galaforce2.prg'), os.path.join(B, 'galaforce2.lbl'))
ENTRIES = A[1]['sr_xlo'] - A[1]['sr_y']
random.seed(11)
cost = [0, 0]
for m in (A, N):
    for n in ('sz_ncount', 'sz_nn', 'sz_front'):
        m[0].m[m[1][n]] = 0
    for i in range(ENTRIES):
        m[0].m[m[1]['s_vld'] + i] = 0
for t in range(calls):
    if t % 400 == 0:
        busy = random.choice((4, 10, 18, 30, 60))
    front = random.choice((0, SPR_BUF))
    changes = []
    for i in range(ENTRIES):
        vld = A[0].m[A[1]['s_vld'] + i]
        if vld and random.random() < 0.05:
            changes.append((i, 'hide'))
        elif not vld and random.random() < busy / ENTRIES * 0.05:
            changes.append((i, 'show'))
    moves = [(i, random.choice((-8, -3, -1, 0, 1, 3, 8))) for i in range(ENTRIES)]
    new = [(random.choice((random.randrange(18, 256), 120, 121, 200)), random.randrange(256), random.randrange(2), random.randrange(256)) for i in range(ENTRIES)]
    for m in (A, N):
        c, lbl = m
        w = lambda n, i, v: c.m.__setitem__(lbl[n] + i, v & 255)
        c.m[lbl['sz_front']] = front
        for i, d in moves:
            if c.m[lbl['s_vld'] + i]:
                w('sr_y', i, min(255, max(1, c.m[lbl['sr_y'] + i] + d)))
        for i, what in changes:
            if what == 'hide':
                w('s_vld', i, 0)
            else:
                y, x, xh, p = new[i]
                w('sr_y', i, y), w('sr_xlo', i, x), w('sr_xhi', i, xh), w('sr_ptr', i, p)
                w('s_vld', i, 1)
                nn = c.m[lbl['sz_nn']]
                if nn < ENTRIES:
                    w('nl', nn, i)
                    c.m[lbl['sz_nn']] = nn + 1
    out = []
    for k, (c, lbl) in enumerate((A, N)):
        c.sp, c.i = 0xFF, 1
        c.push(2)
        c.push(0xFF)
        c.pc = lbl['spr_build']
        c0 = c.cycles
        while c.pc != 0x300:
            c.step()
        cost[k] += c.cycles - c0
        m = c.m
        get = lambda n, i, ln: tuple(m[lbl[n] + i:lbl[n] + i + ln])
        bc, nc, nn, base = m[lbl['sz_bcount']], m[lbl['sz_ncount']], m[lbl['sz_nn']], front ^ SPR_BUF
        out.append((bc, nc, nn, get('s_idx', 0, nc), get('nl', 0, nn), get('s_vld', 0, ENTRIES)) +
                   tuple(get(n, base, bc) for n in ('so_ysp', 'so_irq', 'so_x', 'so_xhi', 'so_ptr')))
    assert out[0] == out[1], ('call %d' % t, out[0], out[1])
print("%d calls: equal; spr_build %d -> %d cycles on average" % (calls, cost[0] / calls, cost[1] / calls))
