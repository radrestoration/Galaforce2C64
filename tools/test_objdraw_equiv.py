"""ObjDraw / ObjErase against another build: random objects drawn, moved and erased; the sprite entries, pending strips and the two
work lists must be equal after every call.
    tools/test_objdraw_equiv.py OTHER.prg OTHER.lbl [CALLS]"""
import sys, os, random
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from sim6502 import CPU
other = sys.argv[1:3]
calls = int(sys.argv[3]) if len(sys.argv) > 3 else 20000
B = os.path.join(HERE, '..', 'build', 'c64')


def load(prg, lblf):
    c = CPU()
    d = open(prg, 'rb').read()
    a = d[0] | d[1] << 8
    c.m[a:a + len(d) - 2] = d[2:]
    lbl = {n[1:]: int(v, 16) for _, v, n in (x.split() for x in open(lblf))}
    return c, lbl


def call(m, name, x=0):
    c = m[0]
    c.x, c.sp, c.i = x, 0xFF, 1
    c.push(2)
    c.push(0xFF)
    c.pc = m[1][name]
    c0 = c.cycles
    while c.pc != 0x300:
        c.step()
    return c.cycles - c0


A = load(*other)
N = load(os.path.join(B, 'galaforce2.prg'), os.path.join(B, 'galaforce2.lbl'))
ENTRIES = A[1]['sr_xlo'] - A[1]['sr_y']
TOT = ENTRIES // 2
for m in (A, N):
    call(m, 'spr_init')
# which (graphic + frame) values are real: the table's length
gfx_n = 0
ctab = A[1]['gfx_ctab']
nxt = min(v for v in A[1].values() if v > ctab)
gfx_n = nxt - ctab
random.seed(3)
cost = [0, 0]
n = 0
for t in range(calls):
    i = random.randrange(TOT)
    if t % 40 == 0:
        for m in (A, N):                    # (the lists get emptied by spr_build / strip_flush in the game)
            m[0].m[m[1]['sz_nn']] = 0
            m[0].m[m[1]['dn']] = 0
            for k in range(ENTRIES):
                m[0].m[m[1]['s_dirty'] + k] = 0
    erase = random.random() < 0.05
    x = random.choice((random.randint(36, 124), random.randrange(256)))
    vals = dict(ObjSt=random.choice((0x80, 0x80, 0x80, 0x81, 0x00)), ObjX=x, ObjY=random.randrange(256),
                ObjGra=random.randrange(gfx_n), ObjFrm=0, ObjHei=random.choice((16, 16, 32, 8)))
    for m in (A, N):
        for k, v in vals.items():
            m[0].m[m[1][k] + i] = v
    # lists must not overflow
    if A[0].m[A[1]['sz_nn']] > ENTRIES - 4 or A[0].m[A[1]['dn']] > ENTRIES - 4:
        continue
    for k, m in enumerate((A, N)):
        cost[k] += call(m, 'ObjErase' if erase else 'ObjDraw', i)
    n += 1
    out = []
    for c, lbl in (A, N):
        get = lambda name, ln: bytes(c.m[lbl[name]:lbl[name] + ln])
        nn, dn = c.m[lbl['sz_nn']], c.m[lbl['dn']]
        out.append((nn, dn, get('nl', nn), get('dl', dn)) + tuple(get(a, ENTRIES) for a in (
            'sr_y', 'sr_xlo', 'sr_xhi', 'sr_ptr', 's_vld', 's_dirty', 'pn_slo', 'pn_shi', 'pn_col', 'pn_tp', 'pn_rows')))
    names = 'sz_nn dn nl dl sr_y sr_xlo sr_xhi sr_ptr s_vld s_dirty pn_slo pn_shi pn_col pn_tp pn_rows'.split()
    assert out[0] == out[1], ('call %d id %d %r erase %s' % (t, i, vals, erase), [nm for nm, a, b in zip(names, *out) if a != b])
print("%d calls: equal; %d -> %d cycles per call on average" % (n, cost[0] / n, cost[1] / n))
