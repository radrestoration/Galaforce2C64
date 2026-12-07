"""Play the C64 game headless (tools/test_game.py's model) from each start level for a while, ship firing and moving, and report any
crash (illegal opcode, a jump out of the program) or hang. Boss waves and the later patterns get run this way.
    tools/soak_levels.py [FRAMES] [first last]      one process per level; or    soak_levels.py --one LEVEL FRAMES"""
import os, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__))
if len(sys.argv) > 1 and sys.argv[1] == "--one":
    sys.argv = [sys.argv[0]] + sys.argv[2:]
    sys.path.insert(0, HERE)
    import test_game as tg
    from test_game import *
    L, FR = int(sys.argv[1]), int(sys.argv[2])
    tg.add_keys(["space@140-150", "return@300-%d" % FR, "z@400-470", "x@600-700", "z@800-880", "x@1000-1100", "z@1300-1400",
                 "x@1500-1700", "z@1800-1900"])
    run_until(120 * frame_cycles)
    cpu.m[lbl["StrtLev"]] = L
    cpu.m[lbl["HighestLev"]] = max(L, 1)
    seen = set()
    stops[lbl["spr_ship_take"]] = lambda c: seen.add(c.m[lbl["level"]])
    try:
        run_until(FR * frame_cycles)
    except Exception as e:
        print("L%d CRASH at frame %d: %s (pc %04X)" % (L, cpu.cycles // frame_cycles, e, cpu.pc))
        sys.exit(1)
    m = cpu.m
    print("L%d ok: levels seen %s, lives %d, ActAliens %d, score %s" % (L, sorted(seen), m[lbl["lives"]], m[lbl["ActAliens"]], bytes(m[lbl["score"]:lbl["score"] + 7]).hex()))
    sys.exit(0)
FR = int(sys.argv[1]) if len(sys.argv) > 1 else 1500
a = int(sys.argv[2]) if len(sys.argv) > 2 else 1
b = int(sys.argv[3]) if len(sys.argv) > 3 else 49
bad = 0
for L in range(a, b + 1):
    r = subprocess.run([sys.executable, "-I", __file__, "--one", str(L), str(FR)], capture_output=True, text=True)
    print((r.stdout + r.stderr).strip())
    bad += r.returncode != 0
print("%d of %d levels crashed" % (bad, b - a + 1))
sys.exit(1 if bad else 0)
