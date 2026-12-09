"""Headless check of the loading screens (intro/intro.s): the PRG runs in the plain 6502 interpreter with a small VIC/CIA
model; the presents screen is left to time out, SPACE is pressed for each page, and every screen is drawn to a PNG in
build/c64/intro_test/. Checks both pictures against make_intro's, the waits, that RUN/STOP skips the pages, that the loader
asks for the file "game" from device 8 and jumps to $080D, and that the game, started in the memory the intro leaves behind,
draws the same title page as it does from a clean machine. Adapted from the Galaforce 1 C64 port's test.

    tools/test_intro.py [skip|pickey]   skip: press RUN/STOP at the first page; pickey: press a key 30 frames into the picture
    NTSC=1 tools/test_intro.py          a 263-line machine

The title picture must stay up for 5 seconds (250 PAL frames, 300 NTSC) unless a key is pressed, the presents screen for
2.55 seconds.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sim6502 import CPU  # noqa: E402
import make_intro  # noqa: E402
from PIL import Image  # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
B = os.path.join(ROOT, "build", "c64")
OUT = os.path.join(B, "intro_test")
os.makedirs(OUT, exist_ok=True)
CHARGEN = "/usr/share/vice/C64/chargen-901225-01.bin"
SKIP = len(sys.argv) > 1 and sys.argv[1] == "skip"
PICKEY = len(sys.argv) > 1 and sys.argv[1] == "pickey"
NTSC = bool(os.environ.get("NTSC"))
CPL, LINES = (65, 263) if NTSC else (63, 312)
pic_t = None                                          # the frame the picture wait began
pres_t = None                                         # ... and the presents screen's
in_presents = False

lbl = {}
for line in open(os.path.join(B, "intro.lbl")):
    _, a, n = line.split()
    lbl[n[1:]] = int(a, 16)
prg = open(os.path.join(B, "intro.prg"), "rb").read()
cpu = CPU()
cpu.m[0x0801:0x0801 + len(prg) - 2] = prg[2:]
cpu.pc, cpu.sp = 0x0810, 0xFF
cpu.m[0xBA] = 8
chargen = open(CHARGEN, "rb").read()                  # the sim has no banking: the ROM's set 2 sits where the program reads it
cpu.m[0xD800:0xDC00] = chargen[0x800:0xC00]
PAL = [(0, 0, 0), (255, 255, 255), (136, 0, 0), (170, 255, 238), (204, 68, 204), (0, 204, 85), (0, 0, 170), (238, 238, 119),
       (221, 136, 85), (102, 68, 0), (255, 119, 119), (51, 51, 51), (119, 119, 119), (170, 255, 102), (0, 136, 255), (187, 187, 187)]
raw_rd = cpu.rd
log = []


def frame():
    return cpu.cycles // (CPL * LINES)


def rd(a):
    a &= 0xFFFF
    if a == 0xD012:
        return (cpu.cycles // CPL) % LINES & 255
    if a == 0xD011:
        return (cpu.m[0xD011] & 0x7F) | (((cpu.cycles // CPL) % LINES >> 8) << 7)
    if a == 0xDC01:
        v = 0xFF
        if in_presents:
            return 0xFF
        if pic_t is not None:                            # in the picture wait: no key, or (pickey) SPACE 30 frames in
            return 0xEF if PICKEY and frame() >= pic_t + 30 and not cpu.m[0xDC00] & 0x80 else 0xFF
        # SPACE (column 7, row 4) for 3 frames in every 40 once released; RUN/STOP (column 7, row 7) in the skip test
        if not cpu.m[0xDC00] & 0x80 and frame() % 40 < 3 and frame() > 5:
            v &= ~(0x80 if SKIP else 0x10)
        return v
    if a == 0xDC00:
        return 0xFF
    return raw_rd(a)


cpu.rd = rd


def text_png(n):
    scr, col, cs = cpu.m[0xC000:0xC000 + 1000], cpu.m[0xD800:0xD800 + 1000], cpu.m[0xC800:0xD000]
    im = Image.new("RGB", (320, 200), PAL[0])
    px = im.load()
    for i, code in enumerate(scr):
        cx, cy = i % 40, i // 40
        c = PAL[col[i] & 15]
        for ln in range(8):
            b = cs[code * 8 + ln]
            for k in range(8):
                if b >> (7 - k) & 1:
                    px[cx * 8 + k, cy * 8 + ln] = c
    im.resize((640, 400), Image.NEAREST).save(os.path.join(OUT, "page%d.png" % n))


def picture_png(name):
    bm, scr, col = cpu.m[0xE000:0xE000 + 8000], cpu.m[0xC400:0xC400 + 1000], cpu.m[0xD800:0xD800 + 1000]
    im = Image.new("RGB", (160, 200))
    px = im.load()
    for y in range(200):
        for x in range(160):
            cell = (y // 8) * 40 + x // 4
            v = bm[cell * 8 + y % 8] >> (6 - 2 * (x % 4)) & 3
            px[x, y] = (PAL[0], PAL[scr[cell] >> 4], PAL[scr[cell] & 15], PAL[col[cell] & 15])[v]
    im.resize((640, 400), Image.NEAREST).save(os.path.join(OUT, name + ".png"))


page = 0
shown = []
steps = 0
prev = 0
done = False
while steps < 60_000_000 and not done:
    steps += 1
    pc = cpu.pc
    if pc == lbl["wait_key"] and not lbl["wait_key"] < prev <= lbl["wait_key"] + 8:   # (the loop that waits for the keys to be let go starts at the same address)
        text_png(page)
        shown.append(bytes(cpu.m[0xC000:0xC000 + 1000]))
        page += 1
    if pc == lbl["wait_presents"] and pres_t is None:
        pres_t, in_presents = frame(), True
        picture_png("presents")
        pres_bm = bytes(cpu.m[0xE000:0xE000 + 8000])
    if in_presents and pc == lbl["presents_done"]:
        in_presents, pres_waited = False, frame() - pres_t
    if pc == lbl["wait_picture"] and pic_t is None:
        pic_t = frame()
    if pc == 0x0335:                                    # the relocated loader: the picture is complete
        picture_png("title")
        files = {}
        files["bitmap"] = bytes(cpu.m[0xE000:0xE000 + 8000])
        cpu.m[0x01] = 0x37
        # run the loader up to LOAD ($FFD5), which the sim does not have: read the name it gave SETNAM
        cpu.traps[0xFFBD] = lambda c: files.__setitem__("namelen", c.a) or files.__setitem__("name", (c.x, c.y))
        cpu.traps[0xFFBA] = lambda c: files.__setitem__("lfs", (c.a, c.x, c.y))

        def load(c):
            files["loaded"] = True
            c.c = 0
        cpu.traps[0xFFD5] = load
        for _ in range(200):
            if cpu.pc == 0x080D:
                break
            cpu.step()
        done = True
        break
    prev = pc
    cpu.step()
pref, ref = make_intro.pictures()
name = bytes(cpu.m[files["name"][0] | files["name"][1] << 8:][:files["namelen"]])
print("pages shown:", page, " frames:", frame())
print("pictures as made from intro/: presents", pres_bm == pref, " title", files["bitmap"] == ref)
print("loader: file %r, SETLFS %s, entered the game at $%04X" % (name, files["lfs"], cpu.pc))
ok = pres_bm == pref and files["bitmap"] == ref and name == b"GAME" and files["lfs"] == (1, 8, 1) and cpu.pc == 0x080D
ok = ok and page == (1 if SKIP else 4)
waited = frame() - pic_t
print("presents screen waited %d frames, title picture %d" % (pres_waited, waited))
ok = ok and abs(pres_waited - (153 if NTSC else 128)) <= 3
ok = ok and (28 <= waited <= 36 if PICKEY else abs(waited - (300 if NTSC else 250)) <= 3)

# the game in the memory the intro leaves behind, against the game in a clean machine
import test_game as tg  # noqa: E402
clean = bytearray(tg.cpu.m)
dirty = bytearray(cpu.m)
game = open(os.path.join(B, "galaforce2.prg"), "rb").read()
dirty[0x0801:0x0801 + len(game) - 2] = game[2:]
dirty[0xD000:0xE000] = clean[0xD000:0xE000]            # (the chip registers: the game sets what it uses)
tg.cpu.m[:] = dirty
tg.run_until(400 * tg.frame_cycles)
after_intro = bytes(tg.cpu.m[0x6000:0x7F40])
tg.cpu.m[:] = clean
tg.cpu.pc, tg.cpu.sp, tg.cpu.i, tg.cpu.cycles = 0x080D, 0xFF, 0, 0
tg.state["pending"], tg.last_line, tg.next_snap = False, -1, 0
tg.run_until(400 * tg.frame_cycles)
diff = sum(a != b for a, b in zip(after_intro, tg.cpu.m[0x6000:0x7F40]))
lit = sum(b != 0 for b in after_intro)
print("game after the intro: title page %d bytes lit, %d differ from a clean start" % (lit, diff))
ok = ok and lit > 500 and diff < 40                     # (stars: their seed comes from the raster line)
print("ok" if ok else "FAILED")
sys.exit(0 if ok else 1)
