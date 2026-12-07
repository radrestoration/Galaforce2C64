"""Game speed headless: logic passes per second over a stretch of play, as a fraction of the BBC's 50.   NTSC=1 for NTSC.
    tools/speed.py [from to]  (frames; default 800-3000: busy waves, the ship firing and moving)"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import test_game as tg
from test_game import *
a = int(sys.argv[1]) if len(sys.argv) > 1 else 800
b = int(sys.argv[2]) if len(sys.argv) > 2 else 3000
tg.add_keys(["space@150-160", "return@300-%d" % b, "z@600-700", "x@900-1100", "z@1300-1500", "x@1700-1900", "z@2100-2200", "x@2400-2600"])
cnt = [0]
ticks = []                           # game ticks (the BBC's 50 Hz 'vsync's) between successive passes
last = [None]


def take(c):
    cnt[0] += 1
    t = c.m[lbl["VSyncMast"]]
    if last[0] is not None:
        ticks.append((t - last[0]) & 255)
    last[0] = t


stops[lbl["spr_ship_take"]] = take
run_until(a * frame_cycles)
c0 = cnt[0]
ticks.clear()
run_until(b * frame_cycles)
fps = (1022727 / (65 * 263)) if os.environ.get("NTSC") else (985248 / (63 * 312))
secs = (b - a) / fps
run = [t for t in ticks if t <= 4]            # (longer gaps are the game's own delays: death, GET READY)
print("in play: %d passes, mean %.2f ticks per pass (1.00 = the BBC's speed) = %.0f%% speed; %d%% of passes took 2+ ticks" % (
    len(run), sum(run) / len(run), 100 * len(run) / sum(run), 100 * sum(t >= 2 for t in run) / len(run)))
print("%s: %d passes in %.1f s = %.1f per second (the BBC: 50) = %.0f%% speed" % ("NTSC" if os.environ.get("NTSC") else "PAL", cnt[0] - c0, secs, (cnt[0] - c0) / secs, 100 * (cnt[0] - c0) / secs / 50))
