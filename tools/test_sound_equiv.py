"""The sound tick against another build of the game: both play every tune with effects thrown in at random; after every tick the SID
registers must be equal, and so must the sequence of writes to the voices' control registers (the envelope gates).
    tools/test_sound_equiv.py OTHER.prg OTHER.lbl [TICKS]"""
import sys, os, random
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from sim6502 import CPU
other = sys.argv[1:3]
ticks = int(sys.argv[3]) if len(sys.argv) > 3 else 1500
B = os.path.join(HERE, '..', 'build', 'c64')


def load(prg, lblf):
    c = CPU()
    d = open(prg, 'rb').read()
    a = d[0] | d[1] << 8
    c.m[a:a + len(d) - 2] = d[2:]
    lbl = {n[1:]: int(v, 16) for _, v, n in (x.split() for x in open(lblf))}
    sid, gates = bytearray(32), []

    def hook(a, v):
        if 0xD400 <= a <= 0xD418:
            sid[a - 0xD400] = v
            if a in (0xD404, 0xD40B, 0xD412):
                gates.append((a, v))
    c.write_hooks.append(hook)
    return c, lbl, sid, gates


def call(m, name, x=0, y=0):
    c = m[0]
    c.x, c.y, c.sp, c.i = x, y, 0xFF, 1
    c.push(2)
    c.push(0xFF)
    c.pc = m[1][name] if isinstance(name, str) else name
    c0 = c.cycles
    while c.pc != 0x300:
        c.step()
    return c.cycles - c0


A = load(*other)
N = load(os.path.join(B, 'galaforce2.prg'), os.path.join(B, 'galaforce2.lbl'))
for m in (A, N):
    call(m, 'INITSOUND')
    m[0].m[m[1]['FSound']] = 0x80
    m[0].m[m[1]['FPause']] = 0
FX = (('FxEx1', 'FxEx2'), ('FxEx3', 'FxEx5'), ('FxFire',), ('FxXtra',))
random.seed(5)
cost = [0, 0]
total = 0
for tune in (4, 10, 16, 22, 28):
    for m in (A, N):
        call(m, 'tune_play', y=tune)
    for t in range(ticks):
        r = random.random()
        if r < 0.03:
            for b in random.choice(FX):
                for m in (A, N):
                    call(m, 'sfx_play', x=m[1][b] & 255, y=m[1][b] >> 8)
        elif r < 0.032:
            for m in (A, N):
                call(m, 'sfx_stop')
        for i, m in enumerate((A, N)):
            cost[i] += call(m, 'music_tick')
        total += 1
        assert A[2] == N[2], ('tune %d tick %d: SID' % (tune, t), A[2].hex(), N[2].hex())
        assert A[3] == N[3], ('tune %d tick %d: gates' % (tune, t), A[3][-6:], N[3][-6:])
print("%d ticks: SID registers and gates equal; music_tick %d -> %d cycles on average" % (total, cost[0] / total, cost[1] / total))
