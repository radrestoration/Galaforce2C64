#!/usr/bin/env python3
"""The loading screens for the C64, made from what extract_disc.py took from the original disc (intro/).

    make_intro.py OUT.inc          (make intro does this)

* The "Superior Software presents" screen (presents.mode5) and the title picture (title.mode5) are MODE 5: 160 pixels across, two bits each, which is the C64's multicolour bitmap, so neither is resampled.
  The C64 has 200 lines: the presents screen loses 8 blank lines above, 8 below and 40 identical lines of its empty box;
  the title picture loses 6 sparse lines of stars (DROP) and its 2 blank lines at the bottom.
* The instruction pages (pages.bas.txt: the MODE 7 text of the BASIC loader) are run by a small interpreter of the statements they
  use, then become C64 text pages: colours, the block graphics of the logo (64 extra characters), the flashing lines. The
  keys and what the C64 game does not have are changed (PATCH).

The teletext part is the one of the Galaforce 1 C64 port's tool.
"""
import os
import re
import sys

SRC = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "intro")
COLS, ROWS = 40, 25
# teletext colours 1-7: red green yellow blue magenta cyan white -> C64 colours (light red and light blue: the C64's red and
# blue are too dark for text)
C64 = {0: 0, 1: 10, 2: 5, 3: 7, 4: 14, 5: 4, 6: 3, 7: 1}
DROP = (29, 40, 44, 49, 86, 89)     # title picture lines left out: among the stars, little differs from the line beside


# ---- the pictures ---------------------------------------------------------------------------------------------------
def mode5_lines(scr):
    """the MODE 5 screen as lines of 160 pixel values 0-3"""
    out = []
    for y in range(len(scr) // 320 * 8):
        row = []
        for col in range(40):
            b = scr[(y // 8) * 320 + col * 8 + y % 8]
            row += [((b >> (7 - n)) & 1) << 1 | ((b >> (3 - n)) & 1) for n in range(4)]
        out.append(row)
    return out


def bitmap(lines):
    """C64 multicolour bitmap (8000 bytes, cell by cell) from 200 lines of 160 values"""
    assert len(lines) == 200
    bm = bytearray(8000)
    for y, row in enumerate(lines):
        for x, v in enumerate(row):
            bm[((y // 8) * 40 + x // 4) * 8 + y % 8] |= v << (6 - 2 * (x % 4))
    return bytes(bm)


def title_picture(scr):
    lines = mode5_lines(scr)
    assert len(lines) == 208
    assert not any(any(r) for r in lines[206:]), "bottom lines are not blank"
    return bitmap([r for y, r in enumerate(lines[:206]) if y not in DROP])


def presents_picture(scr):
    lines = mode5_lines(scr)
    assert len(lines) == 256
    assert not any(any(r) for r in lines[:8] + lines[248:]), "margins are not blank"
    box = lines[140:180]                # inside the empty box: every line the same
    assert all(r == lines[180] for r in box), "the box's lines differ"
    return bitmap(lines[8:140] + lines[180:248])


def rle(data):
    """n in 1..127: n bytes as they are follow; 128..255: the next byte n-126 times; 0: the end"""
    out, i, lit = bytearray(), 0, bytearray()

    def flush():
        while lit:
            part = lit[:127]
            out.append(len(part))
            out.extend(part)
            del lit[:127]
    while i < len(data):
        j = i
        while j < len(data) and data[j] == data[i] and j - i < 129:
            j += 1
        if j - i >= 3:
            flush()
            out += bytes([126 + j - i, data[i]])
            i = j
        else:
            lit.append(data[i])
            i += 1
    flush()
    out.append(0)
    return bytes(out)


# ---- the MODE 7 pages -----------------------------------------------------------------------------------------------
class Screen:
    def __init__(self):
        self.mode7()

    def mode7(self):
        self.cells = [[32] * COLS for _ in range(ROWS)]
        self.win = (0, ROWS - 1, COLS - 1, 0)           # left, bottom, right, top
        self.r, self.c = 0, 0

    def home(self):
        self.r, self.c = self.win[3], self.win[0]

    def cls(self):
        l, b, r, t = self.win
        for y in range(t, b + 1):
            for x in range(l, r + 1):
                self.cells[y][x] = 32
        self.home()

    def newline(self):
        l, b, r, t = self.win
        self.c = l
        self.r += 1
        if self.r > b:
            for y in range(t, b):
                self.cells[y][l:r + 1] = self.cells[y + 1][l:r + 1]
            self.cells[b][l:r + 1] = [32] * (r - l + 1)
            self.r = b

    def put(self, ch):
        self.cells[self.r][self.c] = ch
        self.c += 1
        if self.c > self.win[2]:                         # (the cursor wraps at once, as on the BBC)
            self.newline()

    def tab(self, x, y=None):
        self.c = self.win[0] + x
        if y is not None:
            self.r = self.win[3] + y


def split_statements(line):
    out, cur, q = [], "", False
    for ch in line:
        if ch == '"':
            q = not q
        if ch == ":" and not q:
            out.append(cur)
            cur = ""
        else:
            cur += ch
    out.append(cur)
    return out


def string_bytes(s):
    return bytes(int(m.group(1), 16) if m.group(1) else ord(m.group(2)) for m in re.finditer(r"\\x([0-9a-f]{2})|(.)", s))


# The BBC's MODE 7 print routine swaps three codes on the way to the screen (so that the keyboard's # _ ` show as the
# teletext set's # _ and its pound sign): `#` is stored as &5F, `_` as &60 and the backtick as &23. In graphics mode the
# stored &23 is the two top blocks, which is how the logo's strings use the backtick.
MODE7_CODE = {0x23: 0x5F, 0x5F: 0x60, 0x60: 0x23}


def do_print(scr, args):
    i, newline = 0, True
    while i < len(args):
        ch = args[i]
        newline = True
        if ch == '"':
            j = args.index('"', i + 1)
            for b in string_bytes(args[i + 1:j]):
                scr.put(MODE7_CODE.get(b, b))
            i = j + 1
        elif ch == "'":
            scr.newline()
            i += 1
        elif ch == ";":
            newline = False
            i += 1
        elif args.startswith("TAB(", i):
            j = args.index(")", i)
            scr.tab(*[int(x) for x in args[i + 4:j].split(",")])
            i = j + 1
        elif args.startswith("CHR$", i):
            m = re.match(r"CHR\$(\d+)", args[i:])
            scr.put(MODE7_CODE.get(int(m.group(1)), int(m.group(1))))
            i += m.end()
        elif args.startswith("SPC", i):
            m = re.match(r"SPC\(?(\d+)\)?", args[i:])
            for _ in range(int(m.group(1))):
                scr.put(32)
            i += m.end()
        else:
            raise SystemExit("PRINT: cannot read %r" % args[i:])
    if newline:
        scr.newline()


# The loader's text with the C64's keys (README.md): fire moves on as SPACE does, keys and joystick work together, and
# there is no f1/f5 wide and narrow screen
PATCH = {
    190: 'PRINT\'TAB(3)CHR$133;"\\x88Press SPACE or FIRE to continue":*FX15',
    290: 'PRINT\'"\\x82The game may be played from the":PRINT"\\x82keyboard or a joystick in port 2."',
    300: '',
    350: 'PRINTTAB(11)CHR$130;"; or = - Up"',
    360: 'PRINTTAB(16)CHR$130;"/ - Down"',
    380: 'PRINT\'TAB(9)CHR$129;"RUN/STOP - Quit game"',
    420: '',
    430: 'PRINT\'TAB(4)CHR$130;"\\x88Press SPACE or FIRE to load."',
}


def run(program):
    """The screens (40 x 25 lists of codes) at each wait for SPACE: Galafor's lines 110 to 460."""
    scr, pages = Screen(), []
    prog = dict(program)
    for ln, t in PATCH.items():
        assert ln in prog, ln
        prog[ln] = t
    for ln in sorted(prog):
        if ln < 110:
            continue
        for st in split_statements(prog[ln].strip()):
            st = st.strip()
            if not st or st[0] == "*" or st.startswith("REM"):
                continue
            if st.startswith("MODE7"):
                scr.mode7()
            elif st.startswith("VDU23"):
                pass
            elif st.startswith("VDU28"):
                l, b, r, t = [int(x) for x in st[6:].split(",")]
                scr.win = (l, b, r, t)
                scr.home()
            elif st == "CLS":
                scr.cls()
            elif st.startswith("PRINT"):
                do_print(scr, st[5:])
            elif st.startswith("REPEATUNTILGET=32"):
                pages.append([row[:] for row in scr.cells])
            elif st == "RETURN":
                return pages
            else:
                raise SystemExit("line %d: cannot run %r" % (ln, st))
    raise SystemExit("no RETURN at the end of the pages")


def row_attrs(row):
    """For each cell: (code shown, graphics?, foreground 1-7, flashing?). The attributes a control code sets (colour,
    alphanumeric/graphics, flash) take effect from the next cell and are reset at the start of each row; the code itself
    shows as a space."""
    fg, gfx, flash, out = 7, False, False, []
    for code in row:
        if 128 <= code < 160:
            out.append((32, False, fg, flash))
            if 129 <= code <= 135:
                fg, gfx = code - 128, False
            elif 145 <= code <= 151:
                fg, gfx = code - 144, True
            elif code == 136:
                flash = True
            elif code == 137:
                flash = False
            elif code in (141, 140, 156, 157, 158, 159, 153, 152):
                raise SystemExit("teletext code %d is not supported" % code)
            continue
        out.append((code & 0x7f, gfx, fg, flash))
    return out


def sixel(c):
    """The six blocks (bit 0 top left, 1 top right, 2 middle left, 3 middle right, 4 bottom left, 5 bottom right) of a graphics
    character, or None when the character is a letter even in graphics mode (0x40-0x5f)."""
    if 0x20 <= c < 0x40 or 0x60 <= c < 0x80:
        return (c & 0x1f) | ((c >> 6) & 1) << 5
    return None


def screen_code(ch):
    """C64 screen code (the lower case character set) for an ASCII character."""
    if 97 <= ch <= 122:
        return ch - 96
    if ch == 64:
        return 0
    return {0x23: 28, 0x5F: 35, 0x60: 45}.get(ch, ch)   # (the teletext set's pound sign, #, and a dash)


def c64_page(cells):
    """Runs (offset in the screen, C64 colour | 0x80 if flashing, screen codes): letters as the character ROM's, blocks as
    codes 128 + the six-bit pattern (see sixel_font)."""
    runs = []
    for y, row in enumerate(cells):
        cur = None
        for x, (ch, gfx, fg, flash) in enumerate(row_attrs(row)):
            s = sixel(ch) if gfx else None
            if s is not None:
                code = 128 + s if s else 32
            else:
                code = screen_code(ch)
            blank = code == 32
            if blank:
                if cur:
                    cur[3].append(32)                  # (spaces inside a run stay in it; trailing ones are trimmed)
                continue
            colour = C64[fg] | (0x80 if flash else 0)
            if cur and cur[2] == colour and cur[0] == y:
                cur[3].append(code)
            else:
                if cur:
                    runs.append(cur)
                cur = [y, x, colour, bytearray([code])]
        if cur:
            runs.append(cur)
    out = []
    for y, x, colour, b in runs:
        while b and b[-1] == 32:
            b.pop()
        if b:
            assert 0 not in b
            out.append((y * COLS + x, colour, bytes(b)))
    return out


def sixel_font():
    """512 bytes: the 8x8 glyphs of the 64 block patterns. The teletext cell is 10 lines and its block rows are 3, 4 and 3 of
    them, so here 2, 4 and 2 of 8 lines (the crossbars of the logo's letters stay as thick as the BBC's); columns of 4 + 4 pixels."""
    out = bytearray()
    for v in range(64):
        for line in range(8):
            r = 0 if line < 2 else 1 if line < 6 else 2
            b = 0
            if v >> (2 * r) & 1:
                b |= 0xf0
            if v >> (2 * r + 1) & 1:
                b |= 0x0f
            out.append(b)
    return bytes(out)


def bytes_lines(b, per=16):
    return "\n".join("    .byte " + ",".join(str(v) for v in b[i:i + per]) for i in range(0, len(b), per))


def read(name):
    return open(os.path.join(SRC, name), "rb").read()


def pictures():
    return presents_picture(read("presents.mode5")), title_picture(read("title.mode5"))


def main(out):
    presents, title = pictures()
    pics = (("presents", presents), ("title", title))
    lines = [ln.split(" ", 1) for ln in read("pages.bas.txt").decode("ascii").split("\n") if ln]
    pages = run([(int(n), t) for n, t in lines])
    text = ["; made by tools/make_intro.py from the original disc: do not edit", "N_PAGES = %d" % len(pages), ""]
    for name, bm in pics:
        comp = rle(bm)
        text += ["%s_rle:" % name, bytes_lines(comp), ""]
        print("%s picture: %d -> %d bytes" % (name, len(bm), len(comp)))
    text += ["sixel_font:", bytes_lines(sixel_font()), "", "page_table:"]
    for n in range(len(pages)):
        text.append("    .word page_%d" % n)
    for n, p in enumerate(pages):
        text.append("page_%d:" % n)
        for off, colour, b in c64_page(p):
            text.append("    .word %d\n    .byte %d, %d\n    .byte %s" % (off, colour, len(b), ",".join(str(v) for v in b)))
        text.append("    .word $ffff")
    open(out, "w").write("\n".join(text) + "\n")
    print("%s: %d pages" % (out, len(pages)))
    if os.environ.get("SHOW"):
        for n, p in enumerate(pages):
            print("--- page", n + 1)
            for row in p:
                print("".join(chr(c) if 32 <= c < 127 else "#" if c >= 160 else " " if c >= 128 else "." for c in row).rstrip())


if __name__ == "__main__":
    main(sys.argv[1])
