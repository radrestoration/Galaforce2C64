"""The C64 effects: a flash ends and puts the black background and border back; the border fade goes up,
down and ends black.   tools/test_effects.py"""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.argv = ['x']
import test_game as tg
from test_game import cpu, lbl
tg.run_until(200 * tg.frame_cycles)
def call(name):
    cpu.sp, cpu.i = 0xFF, 1
    cpu.push(2)
    cpu.push(0xFF)
    cpu.pc = lbl[name]
    c0 = cpu.cycles
    while cpu.pc != 0x300:
        cpu.step()
    return cpu.cycles - c0


bad = 0
for colour_fn in ('flash_smart', 'flash_ship'):
    call(colour_fn)
    on = cpu.m[0xD020] & 15, cpu.m[0xD021] & 15
    ticks = 0
    while cpu.m[lbl['fx_flash']] and ticks < 100:
        call('flash_tick')
        ticks += 1
    off = cpu.m[0xD020] & 15, cpu.m[0xD021] & 15
    ok = on[0] == on[1] != 0 and off == (0, 0) and ticks < 10
    bad += not ok
    print("%-11s colour %d for %d ticks, then border %d background %d: %s" % (colour_fn, on[0], ticks, off[0], off[1], "ok" if ok else "WRONG"))
for level in (1, 2, 8, 9, 49):
    cpu.m[lbl['level']] = level
    cpu.m[0xD021] = 0
    call('galaxy_fade')
    seen, ticks = [], 0
    while cpu.m[lbl['fade_t']] and ticks < 200:
        call('flash_tick')
        ticks += 1
        c = cpu.m[0xD020] & 15
        if not seen or seen[-1] != c:
            seen.append(c)
    call('flash_tick')
    ok = ticks == 48 and seen[-1] == 0 and cpu.m[0xD020] & 15 == 0 and cpu.m[0xD021] & 15 == 0 and seen[:3] == seen[-2:-5:-1][::1]
    bad += not ok
    print("fade, galaxy %2d: border %s over %d ticks: %s" % (level, ' '.join(map(str, seen)), ticks, "ok" if ok else "WRONG"))
sys.exit(1 if bad else 0)
