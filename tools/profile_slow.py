"""Which routines make the slow passes of the game loop slow?  Cycles per routine in passes whose busy time (not idle waiting) is over
a limit, against the other passes.      [NTSC=1] tools/profile_slow.py [from to [limit]]"""
import os, sys, collections, bisect
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import test_game as tg
from test_game import *
a = int(sys.argv[1]) if len(sys.argv) > 1 else 800
b = int(sys.argv[2]) if len(sys.argv) > 2 else 3000
limit = int(sys.argv[3]) if len(sys.argv) > 3 else 15000
tg.add_keys(["space@150-160", "return@300-%d" % b, "z@600-700", "x@900-1100", "z@1300-1500", "x@1700-1900", "z@2100-2200", "x@2400-2600"])
ENT = """main_loop PlayGame ProcessAliens ObjectProcess ActObjPro MoveObject Animate KillObj InitObj ProcessInit InitInit TryMe controls
TryStars MoveStars InitStars AtTop BullAlienCol MeAlienCol MeAlBmbCol DoSmart ProcessMyBombs PlotBull ProcessAlBombs PlotBomb InitAlBomb
OpKeys OpKeysB check_key rand AddScr PDigit ShowLives ShowFlags pstring FeatPro ExplNoise ExplNoB ExplNoC ExplNoD SoundFx
ObjDraw od_entry strip_flush strip_xor strip_erase spr_build spr_ship_take spr_frame spr_irq fx19 spr_present spr_wait
MoveMeDelay frame_delay music_tick""".split()
ents = sorted((lbl[n], n) for n in ENT if n in lbl)
addrs = [x for x, _ in ents]
cur = collections.Counter()
fast, slow = collections.Counter(), collections.Counter()
npass = [0, 0]
orig = cpu.step


def end_pass(c):
    busy = sum(v for k, v in cur.items() if k not in ("spr_wait", "spr_present", "fx19", "frame_delay", "MoveMeDelay"))
    if sum(cur.values()) < 60000:
        t = slow if busy > limit else fast
        npass[busy > limit] += 1
        t.update(cur)
    cur.clear()


stops[lbl["spr_ship_take"]] = end_pass


def step():
    pc = cpu.pc
    c0 = cpu.cycles
    orig()
    i = bisect.bisect_right(addrs, pc) - 1
    cur[ents[i][1] if i >= 0 else "?"] += cpu.cycles - c0


run_until(a * frame_cycles)
cpu.step = step
run_until(b * frame_cycles)
print("passes: %d fast, %d slow (busy > %d)" % (npass[0], npass[1], limit))
names = sorted(set(fast) | set(slow), key=lambda n: -(slow[n] / max(1, npass[1])))
print("%-14s %9s %9s" % ("", "fast/pass", "slow/pass"))
for n in names[:16]:
    print("%-14s %9.0f %9.0f" % (n, fast[n] / max(1, npass[0]), slow[n] / max(1, npass[1])))
