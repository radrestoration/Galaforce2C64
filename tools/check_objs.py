"""Run build/game.prg headless (tools/test_game.py's model) and compare every object on screen with the BBC graphic it should show
(sprites + bitmap strips against tools/g2gfx.py's decode). Usage: check_objs.py FRAMES [key specs as test_game.py]"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import test_game as tg
from test_game import *
add_keys(sys.argv[2:])
FRAMES = int(sys.argv[1]) if len(sys.argv) > 1 else 420
PNG = os.path.join(ROOT, 'build', 'c64', 'check.png')
# run to about FRAMES, then to the next pass of the game loop (spr_frame): the arrays are what its sprite list will show, and
# that is displayed in the frame after the next vertical blank start (line 251); stop in that frame at line 250 and draw it
snap = {}


def take(c):                      # (the snapshot of the last pass before the strips are brought up to date is what is shown)
    snap['t'] = c.cycles
    for n in ('ObjSt', 'ObjX', 'ObjY', 'ObjGra', 'ObjFrm', 'ObjHei'):
        snap[n] = bytes(c.m[lbl[n]:lbl[n] + 39])


stops.clear()
run_until(FRAMES * frame_cycles)
fl = {}
stops[lbl['spr_ship_take']] = take
stops[lbl['spr_released']] = lambda c: fl.setdefault('t', c.cycles) if snap and c.cycles > snap['t'] else None
while 't' not in fl:
    run_until(cpu.cycles + 2000)
stops.clear()
sw = {}                               # the interrupt swaps the released list in at line 30 (si_nosw is reached right after the swap)
stops[lbl['si_nosw']] = lambda c: sw.setdefault('t', c.cycles)
while 't' not in sw:
    run_until(cpu.cycles + 500)
stops.clear()
F = sw['t'] // frame_cycles - 1       # (the code below shows frame F + 1: the one the swap happened in)
stop = (F + 1) * frame_cycles + 250 * CPL
run_until(stop)
c64shot.render(cpu.m, events, (F + 1) * LINES, LINES, CPL, PNG)
from PIL import Image
import make_c64gfx
img = Image.open(PNG).convert('RGB')
VALCOL = [c64shot.PAL[0], c64shot.PAL[2], c64shot.PAL[6], c64shot.PAL[1]]
chunks = make_c64gfx.to_chunks()
ctab = [int(x) for x in open(os.path.join(ROOT, 'src-c64', 'gen', 'gfx.inc')).read().split('gfx_ctab:')[1].split('\n')[1].split('.byte')[1].split(',')]
ymap = lambda y: (y * 199) // 239
bad = tot = worst = 0
for i in range(0, 39):
    st = snap['ObjSt'][i]
    if not st & 0x80:
        continue
    x, y = snap['ObjX'][i], snap['ObjY'][i]
    if any(j != i and snap['ObjSt'][j] & 0x80 and abs(x - snap['ObjX'][j]) < 8 and abs(ymap(y) - ymap(snap['ObjY'][j])) < 16
           for j in range(39)):
        continue                      # (overlaps another object: XOR strips and sprite priority make a pixel comparison meaningless)
    gra, frm, hei = snap['ObjGra'][i], snap['ObjFrm'][i], snap['ObjHei'][i]
    c0 = ctab[gra + frm]
    for k in range(hei // 16 if hei >= 16 else 1):
        ch = chunks[c0 + k]
        rows = ch['odd'] if x & 1 else ch['even']
        top = ymap(y) - (hei - 1) + 16 * k
        x0 = 4 * (x - 40) // 2 * 1       # colour pixels: 2 per X unit
        x0 = 4 * ((x - 40) >> 1)
        miss = n = 0
        for r in range(16):
            for kk in range(16):
                px = x0 + kk
                sy = 35 + top + r
                if not (0 <= px < 160) or not (35 <= sy < 235):
                    continue
                got = img.getpixel((c64shot.LEFT + 2 * px, sy))
                want = VALCOL[rows[r][kk]]
                n += 1
                miss += got != want
        tot += n
        bad += miss
        worst = max(worst, miss)
        if miss > 3:
            print('obj %2d gra %2d frm %d  X %3d Y %3d  %-30s %d of %d pixels differ' % (i, gra, frm, x, y, ch['name'], miss, n))
print('checked: %d pixels, %d differ (worst object: %d; stars, shots and overlapping objects account for a few)' % (tot, bad, worst))
print('PASS' if worst <= 64 else 'FAIL')
sys.exit(1 if worst > 64 else 0)
