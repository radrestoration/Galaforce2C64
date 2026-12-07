"""Galaforce 2's music driver (bbc/object/MOBJ.o, Martin Galway's, only a binary in the source release) moved to a new address.

The driver is run from $4400 on the BBC and writes the SN76489 through one routine ($44E6: A = the byte for the chip). This module
finds every address inside it - code operands (by following the code from its entry points), the jump table of the stream commands,
the tune table, and the pointers inside the tunes' streams (those commands' operands, found by playing every tune) - and moves
them to the new base, and the driver's zero page ($C0-$C7) to a free place on the C64. The BBC's SN write routine is replaced by
`jmp <C64 routine>` (the address is poked in at start-up). test_relocation() plays every tune with the original and the moved
driver and compares the bytes sent to the chip frame by frame."""
import os, sys, collections
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from sim6502 import CPU, MODES

ROOT = os.path.join(HERE, "..")
OLD = 0x4400
END = 0x5800            # (the blob is 5120 bytes)
SNW = 0x44E6            # the SN76489 write routine
ZP_OLD = 0xC0
TUNES = (4, 10, 16, 22, 28)          # the Y values of PlayTune
LEN = {"imp": 1, "acc": 1, "imm": 2, "zp": 2, "zpx": 2, "zpy": 2, "izx": 2, "izy": 2, "rel": 2, "abs": 3, "abx": 3, "aby": 3, "ind": 3}
ABS = ("abs", "abx", "aby", "ind")
ZPM = ("zp", "zpx", "zpy", "izx", "izy")
# the stream commands with an address operand, and where in the command it is (from the handlers at $4992-$4A4B, voice 0's copy;
# the other voices' handlers are the same): $80 call (b1,b2); $82 call with transposition b1: (b2,b3); $86 and $90 copy an instrument
# block from (b1,b2); $88 jump (b1,b2); $96 / $98 store a word (b2,b3) in the voice's parameters (the vibrato table's address)
PTR_OFFSET = {0x80: 1, 0x82: 2, 0x86: 1, 0x88: 1, 0x90: 1, 0x96: 2, 0x98: 2}
BLOCK14 = 0x86                         # its 14-byte block holds the vibrato table's address at +8 when that is a pointer
DISPATCH = {0x474D: 0xC0, 0x4A5C: 0xC2, 0x4D6B: 0xC4}    # where each of the three voices fetches its next stream byte (zero page pointer)


def load():
    return bytearray(open(os.path.join(ROOT, "bbc", "object", "MOBJ.o"), "rb").read())


def code_flow(b):
    """addresses of the instructions reachable from the entry points: {addr: (mode, length)}"""
    m = lambda a: b[a - OLD]
    work = [OLD, OLD + 3, OLD + 6, OLD + 9]
    for a in range(0x440F, 0x445D, 2):                 # the command handlers (three voices, 23+ each)
        t = m(a) | m(a + 1) << 8
        if OLD <= t < END:
            work.append(t)
    seen = {}
    while work:
        a = work.pop()
        while OLD <= a < END and a not in seen:
            if a == SNW:                                # the chip routine is replaced
                break
            code = m(a)
            if code not in MODES:
                raise SystemExit("unknown opcode %02X at %04X" % (code, a))
            name, mode, _ = MODES[code]
            n = LEN[mode]
            seen[a] = (name, mode, n)
            if mode == "rel":
                o = m(a + 1)
                work.append(a + 2 + (o - 256 if o > 127 else o))
            if name == "JSR" and OLD <= (m(a + 1) | m(a + 2) << 8) < END:
                work.append(m(a + 1) | m(a + 2) << 8)
            if name == "JMP":
                if mode == "abs" and OLD <= (m(a + 1) | m(a + 2) << 8) < END:
                    work.append(m(a + 1) | m(a + 2) << 8)
                break
            if name in ("RTS", "RTI", "BRK"):
                break
            a += n
    return seen


def run_tune(b, Y, frames, hook=None):
    """play a tune with the original driver; hook(cpu) is called at every instruction"""
    c = CPU()
    c.m[OLD:OLD + len(b)] = b
    c.m[0x1FF] = 0xFF
    c.m[0x1FE] = 0xFE
    return c


def stream_pointers(b):
    """the addresses of the address operands the tunes execute (see PTR_OFFSET), and of the pointers in the instrument blocks"""
    sites, blocks = set(), set()
    for Y, frames in ((4, 9000), (10, 400), (16, 400), (22, 400), (28, 9000)):
        c = CPU()
        c.m[OLD:OLD + len(b)] = b

        def call(addr, a=0, x=0, y=0):
            c.a, c.x, c.y = a, x, y
            c.m[0x1FF] = 0xFF
            c.m[0x1FE] = 0xFE
            c.sp = 0xFD
            c.pc = addr
            while c.pc != 0xFFFF:
                if c.pc in DISPATCH:
                    z = DISPATCH[c.pc]
                    p = c.m[z] | c.m[z + 1] << 8
                    cmd = c.m[p]
                    if cmd in PTR_OFFSET:
                        o = PTR_OFFSET[cmd]
                        t = c.m[p + o] | c.m[p + o + 1] << 8
                        if OLD <= t < END:
                            sites.add(p + o)
                            if cmd == BLOCK14:
                                v = c.m[t + 8] | c.m[t + 9] << 8
                                if OLD <= v < END:
                                    blocks.add(t + 8)
                        elif cmd in (0x96, 0x98):
                            pass                   # (a value, not an address)
                        else:
                            raise SystemExit("command %02X at %04X has operand %04X, outside the driver" % (cmd, p, t))
                c.step()
        call(OLD)
        call(OLD + 3, y=Y)
        for f in range(frames):
            call(OLD + 6, a=0x80, x=0xF, y=0xF0)
    return sites | blocks


def relocate(b, new, zp_new):
    """the driver as it runs at `new`, with the zero page pointers at zp_new (8 bytes)"""
    d = new - OLD
    zd = zp_new - ZP_OLD
    out = bytearray(b)
    flow = code_flow(b)
    w = lambda a: out[a - OLD] | out[a + 1 - OLD] << 8

    def put(a, v):
        out[a - OLD] = v & 255
        out[a + 1 - OLD] = v >> 8
    n_abs = n_zp = 0
    for a, (name, mode, n) in flow.items():
        if mode in ABS:
            t = b[a + 1 - OLD] | b[a + 2 - OLD] << 8
            if OLD <= t < END:
                put(a + 1, t + d)
                n_abs += 1
        elif mode in ZPM:
            t = b[a + 1 - OLD]
            if ZP_OLD <= t < ZP_OLD + 8:
                out[a + 1 - OLD] = t + zd
                n_zp += 1
    for a in range(0x440F, 0x445D, 2):                  # the jump table of the stream commands
        t = b[a - OLD] | b[a + 1 - OLD] << 8
        if OLD <= t < END:
            put(a, t + d)
    for a in range(0x464F, 0x466D, 2):                  # the tune table: three stream addresses per tune
        put(a, (b[a - OLD] | b[a + 1 - OLD] << 8) + d)
    sp = stream_pointers(b)
    for a in sp:
        put(a, (b[a - OLD] | b[a + 1 - OLD] << 8) + d)
    # The three voices' parsers do JMP (table + command): the indirect's address is patched at run time (low byte only), the page is
    # in the code ( .byte $6C, lo, hi at 4764/4A73/...): found as ABS/IND operands of the instructions above only if the flow decoded
    # them; the low byte is stored by the code itself so it must stay: the table's offset within its page is kept ($0F).
    assert (new & 0xFF) == 0 and (zp_new + 8) <= 0x100
    # the SN write routine: JMP to be filled in
    out[SNW - OLD:SNW - OLD + 3] = bytes([0x4C, 0, 0])
    return bytes(out), dict(abs=n_abs, zp=n_zp, stream=len(sp))


def play(blob, base, Y, frames, snw):
    """frames of SN writes [(A, ...) per frame] from a driver loaded at `base` (snw = the address of its chip routine)"""
    c = CPU()
    c.m[base:base + len(blob)] = blob
    out = []
    cur = []

    def call(addr, a=0, x=0, y=0):
        c.a, c.x, c.y = a, x, y
        c.m[0x1FF] = 0xFF
        c.m[0x1FE] = 0xFE
        c.sp = 0xFD
        c.pc = addr
        while c.pc != 0xFFFF:
            if c.pc == snw:
                cur.append(c.a)
                c.rts()
                continue
            c.step()
    call(base)
    call(base + 3, y=Y)
    for f in range(frames):
        cur.clear()
        call(base + 6, a=0x80, x=0xF, y=0xF0)
        out.append(tuple(cur))
    return out


def test_relocation(new=0x9000, zp=0xF0):
    b = bytes(load())
    r, st = relocate(load(), new, zp)
    for Y, frames in ((4, 5000), (10, 300), (16, 300), (22, 300), (28, 5000)):
        a = play(b, OLD, Y, frames, SNW)
        z = play(r, new, Y, frames, SNW + new - OLD)
        bad = [i for i, (p, q) in enumerate(zip(a, z)) if p != q]
        print("tune Y=%2d: %d frames, %d SN bytes, %s" % (Y, frames, sum(map(len, a)), "identical" if not bad else "FIRST DIFFERENCE at frame %d" % bad[0]))
        if bad:
            return False
    return True


if __name__ == "__main__":
    sys.exit(0 if test_relocation() else 1)
