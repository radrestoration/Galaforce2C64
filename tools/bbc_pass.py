"""Run the real BBC Galaforce 2 headless in the 6502 interpreter (no emulator: the OS calls are stubbed, the vsync event is
delivered every 40000 cycles = 20 ms at 2 MHz) and measure how long one pass of its main loop takes: that is the speed the
C64 port has to keep.

    tools/bbc_pass.py [FRAMES]        needs build/bbctrace/out.ssd and syms.txt (make bbc-trace)
"""
import collections
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from sim6502 import CPU  # noqa: E402

B = os.path.join(HERE, "..", "build", "bbctrace")
FRAMES = int(sys.argv[1]) if len(sys.argv) > 1 else 3000
FRAME_CYCLES = 40000
SYM = {l.split()[1]: int(l.split()[2].lstrip("&"), 16) for l in open(os.path.join(B, "syms.txt")) if l.startswith("SYM")}

d = open(os.path.join(B, "out.ssd"), "rb").read()
files = {}
for i in range(d[0x105] // 8):
    e, m = 8 + i * 8, 0x108 + i * 8
    name = d[e:e + 7].decode("latin1").strip()
    load = d[m] | d[m + 1] << 8
    ln = d[m + 4] | d[m + 5] << 8 | ((d[m + 6] >> 4) & 3) << 16
    sec = d[m + 7] | ((d[m + 6] & 3) << 8)
    files[name] = (load, d[sec * 256: sec * 256 + ln])

cpu = CPU()
for n in ("Mod", "Obj"):
    load, data = files[n]
    cpu.m[load:load + len(data)] = data
cpu.pc, cpu.sp = SYM["gogo"], 0xFF
state = dict(next_frame=FRAME_CYCLES)


def event(c):
    """what the OS does at vsync: call the game's Event routine with A=4"""
    save = (c.a, c.x, c.y, c.pc, c.sp, c.c, c.z, c.n, c.v, c.d, c.i)
    c.a = 4
    c.push(0xFF)
    c.push(0xEF)               # return to $FFF0
    c.pc = SYM["Event"]
    guard = 0
    while c.pc != 0xFFF0 and guard < 100000:
        c.step()
        guard += 1
    (c.a, c.x, c.y, c.pc, c.sp, c.c, c.z, c.n, c.v, c.d, c.i) = save


def osbyte(c):
    if c.a == 0x13:                        # wait for vsync
        while c.cycles < state["next_frame"]:
            c.cycles += 10
        deliver(c)
    elif c.a == 0x81:
        c.x, c.y = c.x, 0                  # key not pressed
        c.c = 1
    elif c.a == 0x80:
        c.x, c.y = 0, 0x80


def deliver(c):
    while c.cycles >= state["next_frame"]:
        state["next_frame"] += FRAME_CYCLES
        event(c)


cpu.traps[0xFFF4] = osbyte
cpu.traps[0xFFEE] = lambda c: None
cpu.traps[0xFFF1] = lambda c: None

passes = []        # (cycles, VSyncMast, ActAliens)
last = None
steps = 0
while cpu.cycles < FRAMES * FRAME_CYCLES:
    if cpu.pc == SYM["main_loop"]:
        passes.append((cpu.cycles, cpu.m[SYM["VSyncMast"]], cpu.m[SYM["ActAliens"]], cpu.m[SYM["Demo"]]))
    cpu.step()
    if cpu.cycles >= state["next_frame"] and cpu.pc not in cpu.traps:
        deliver(cpu)
print("frames %d, main loop passes %d, demo flag now %02X, level %d" % (cpu.cycles // FRAME_CYCLES, len(passes), cpu.m[SYM["Demo"]], cpu.m[SYM["level"]]))
gap = collections.Counter()
frames_per = collections.Counter()
for (c0, v0, a0, dm0), (c1, v1, a1, dm1) in zip(passes, passes[1:]):
    if dm0 & 0x80 or True:
        gap[(c1 - c0) // 1000] += 1
        frames_per[(v1 - v0) & 255] += 1
print("pass length in 1000-cycle bins (cycles at 2 MHz; a frame is 40000):")
for k in sorted(gap):
    print("  %3d-%3d k : %d" % (k, k + 1, gap[k]))
print("frames (VSyncMast steps) per pass:", dict(sorted(frames_per.items())))
if passes:
    import statistics
    gaps = [b[0] - a[0] for a, b in zip(passes, passes[1:])]
    print("mean pass %.0f cycles = %.2f frames; median %.0f; passes per second at 50 Hz: %.1f" % (
        statistics.mean(gaps), statistics.mean(gaps) / FRAME_CYCLES, statistics.median(gaps), 50 * FRAME_CYCLES / statistics.mean(gaps)))
