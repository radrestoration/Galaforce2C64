"""Headless run of build/game.prg (the C64 port of Galaforce 2) in the 6502 interpreter, with a small VIC-II / CIA model (raster
counter from the cycle count, the raster interrupt, the keyboard matrix) - no emulator. Draws the last frame the way the VIC-II
would show it (tools/c64shot.py, PAL) and prints some of the game's variables.

    tools/test_game.py [FRAMES] [OUT.png] [key spec...]

A key spec is NAME@FROM-TO (frames), NAME one of: space return z x up down escape (the C64 keys).
"""
import collections
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
sys.path.insert(0, HERE)
from sim6502 import CPU  # noqa: E402
import c64shot  # noqa: E402

B = os.path.join(ROOT, "build", "c64")
CPL, LINES = (65, 263) if os.environ.get('NTSC') else (63, 312)     # NTSC=1: a 6567R8 (65 cycles, 263 lines)

KEYS = {"space": (7, 4), "return": (0, 1), "z": (1, 4), "x": (2, 7), "up": (6, 2), "down": (6, 7), "escape": (7, 7),
        "p": (5, 1), "s": (1, 5), "f1": (0, 4),
        "jup": ("joy", 0), "jdown": ("joy", 1), "jleft": ("joy", 2), "jright": ("joy", 3), "jfire": ("joy", 4)}
sched = []


def add_keys(specs):
    for k in specs:
        n, r = k.split("@")
        a, b = r.split("-")
        sched.append((KEYS[n], int(a), int(b)))

lbl = {}
for line in open(os.path.join(B, "galaforce2.lbl")):
    _, a, n = line.split()
    lbl[n[1:]] = int(a, 16)

prg = open(os.path.join(B, "galaforce2.prg"), "rb").read()
cpu = CPU()
_ph = 0 if os.environ.get('RAMINV') else 64            # RAM at power-up as VICE leaves it: 64 bytes $00, 64 bytes $FF
for _a in range(0, 0x10000, 128):                      # (RAMINV=1: the other way round)
    cpu.m[_a + _ph:_a + _ph + 64] = bytes([255]) * 64
addr = prg[0] | prg[1] << 8
cpu.m[addr:addr + len(prg) - 2] = prg[2:]
cpu.pc, cpu.sp = 0x080D, 0xFF

frame_cycles = CPL * LINES
events = []
state = dict(pending=False)
raw_rd = cpu.rd


def pressed_now():
    f = cpu.cycles // frame_cycles
    return [k for (k, a, b) in sched if a <= f < b]


def rd(a):
    a &= 0xFFFF
    if a == 0xD012:
        return ((cpu.cycles // CPL) % LINES) & 255
    if a == 0xD011:
        return (cpu.m[0xD011] & 0x7F) | ((((cpu.cycles // CPL) % LINES) >> 8) << 7)
    if a == 0xDC01:
        sel = cpu.m[0xDC00]
        v = 0xFF
        for (col, row) in pressed_now():
            if col != 'joy' and not sel & (1 << col):
                v &= ~(1 << row)
        return v
    if a == 0xDC00:           # port 2 (the joystick): jup jdown jleft jright jfire, active low
        v = 0xFF
        for (col, row) in pressed_now():
            if col == 'joy':
                v &= ~(1 << row)
        return v
    if a == 0xDC04:
        return cpu.cycles & 255
    return raw_rd(a)


cpu.rd = rd


def wr_hook(a, v):
    if a == 0xD019 and v & 1:
        state["pending"] = False
    if 0xD000 <= a <= 0xD02E or 0x43F8 <= a <= 0x43FF:
        events.append((cpu.cycles, a, v))


cpu.write_hooks.append(wr_hook)

irqs = 0
last_line = -1
snaps = []
next_snap = 0
stops = {}          # pc -> fn(cpu), called when execution reaches pc (before the instruction)


def run_until(limit):
    global irqs, last_line, next_snap
    while cpu.cycles < limit:
        if cpu.pc in stops:
            stops[cpu.pc](cpu)
        cpu.step()
        line = (cpu.cycles // CPL) % LINES
        if line != last_line:
            last_line = line
            cmp_ = cpu.m[0xD012] | ((cpu.m[0xD011] & 0x80) << 1)
            if line == cmp_:
                state["pending"] = True
        if state["pending"] and not cpu.i and cpu.m[0xD01A] & 1:
            cpu.push(cpu.pc >> 8)
            cpu.push(cpu.pc & 255)
            cpu.push(cpu.p() & ~0x10)
            cpu.i = 1
            cpu.pc = cpu.rw(0xFFFE)
            cpu.cycles += 7
            irqs += 1
            state["pending"] = False
        if cpu.cycles >= next_snap:
            next_snap += 50 * frame_cycles // 10
            m = cpu.m
            snaps.append((cpu.cycles // frame_cycles, m[lbl["ActAliens"]], m[lbl["ObjSt"]], m[lbl["level"]], m[lbl["lives"]],
                          m[lbl["Demo"]], m[lbl["MaxAlID"]]))


def report(frames, png):
    print("ran %d frames, %d IRQs, %d VIC writes" % (cpu.cycles // frame_cycles, irqs, len(events)))
    for s in snaps[::max(1, len(snaps) // 30)]:
        print("frame %4d  ActAliens %2d  ship ObjSt %02X  level %d  lives %d  Demo %02X  MaxAlID %d" % s)
    c64shot.render(cpu.m, events, (frames - 1) * LINES, LINES, CPL, png)
    print("wrote", png)


def pass_stats():
    """frames between successive passes of the game loop (spr_frame calls)"""
    import collections
    ps = []
    stops[lbl["spr_ship_take"]] = lambda c: ps.append(c.cycles)
    return ps


def work_stats():
    """cycles of one pass of the game loop (from the end of spr_frame to its next call), of spr_build, of strip_flush"""
    w = dict(work=[], build=[], flush=[], last_done=None, t_build=None, t_flush=None, entries=[])

    def entry(c):
        w["entries"].append(c.cycles)
        if w["last_done"] is not None:
            w["work"].append(c.cycles - w["last_done"])

    def done(c):
        w["last_done"] = c.cycles
    stops[lbl["spr_ship_take"]] = entry
    stops[lbl["spr_frame_done"]] = done
    stops[lbl["spr_build"]] = lambda c: w.__setitem__("t_build", c.cycles)
    stops[lbl["strip_flush"]] = lambda c: (w["build"].append(c.cycles - w["t_build"]) if w["t_build"] else None,
                                         w.__setitem__("t_flush", c.cycles))
    return w


def print_work(w):
    import statistics, collections
    h = collections.Counter()
    for a, b in zip(w["entries"], w["entries"][1:]):
        h[round((b - a) / frame_cycles, 1)] += 1
    print("pass period in frames (a frame is %d cycles):" % frame_cycles, dict(sorted(h.items())))
    for k in ("work", "build"):
        v = w[k]
        if v:
            print("%-6s cycles: mean %6.0f  max %6d  (>19656: %d of %d)" % (k, statistics.mean(v), max(v), sum(x > 19656 for x in v), len(v)))


def print_pass_stats(ps):
    import collections
    h = collections.Counter()
    for a, b in zip(ps, ps[1:]):
        h[round((b - a) / frame_cycles, 1)] += 1
    print("pass period in frames (PAL 19656 cycles/frame):", dict(sorted(h.items())))


if __name__ == "__main__":
    args = sys.argv[1:]
    FRAMES = int(args[0]) if args else 300
    PNG = args[1] if len(args) > 1 else os.path.join(B, "game.png")
    add_keys(args[2:])
    w = work_stats()
    ps = []
    run_until(FRAMES * frame_cycles)
    report(FRAMES, PNG)
    print_work(w)
