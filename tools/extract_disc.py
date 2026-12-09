#!/usr/bin/env python3
"""The loading screens out of the original disc (Play It Again Sam 6, Galaforce 2; not in this repository) into intro/:

    extract_disc.py DISC OS12.ROM          (make extract DISC=...; only needed if this tool changes)

    presents.mode5   the "Superior Software presents" screen: the BBC's 10K MODE 5 screen memory
    title.mode5      the title picture: the 26 character rows the file Gala2Ti copies to the screen
    pages.bas.txt    the instruction pages: lines 110-460 of the BASIC loader Galafor, as text (\\xNN in strings)

The presents screen is drawn by machine code in the file Gala2In with the OS's move, line and triangle plots, then patched
byte by byte. To get the same pixels, that code runs here in the 6502 interpreter on top of the real OS 1.20 ROM (also not
in this repository): the OS is booted until it stops for want of a language ROM, then the code is called as BASIC calls it,
up to its final wait for a key."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from sim6502 import CPU  # noqa: E402

OUT = os.path.join(HERE, "..", "intro")
# BBC BASIC keyword tokens &80..: only what the loader uses
TOKENS = {0x80: "AND", 0x89: "SPC", 0x8A: "TAB(", 0x8B: "ELSE", 0xA5: "GET", 0xBD: "CHR$", 0xDB: "CLS", 0xE0: "ENDPROC",
          0xE4: "GOSUB", 0xE5: "GOTO", 0xEB: "MODE", 0xEF: "VDU", 0xF1: "PRINT", 0xF4: "REM", 0xF5: "REPEAT",
          0xF8: "RETURN", 0xFD: "UNTIL"}


def disc_files(path):
    """{name: bytes} for the files of an Acorn DFS .ssd image."""
    d = open(path, "rb").read()
    out = {}
    for i in range(d[256 + 5] // 8):
        name = bytes(c & 0x7f for c in d[8 + i * 8:15 + i * 8]).decode("latin1").rstrip("\x00 ")
        f = d[264 + i * 8:272 + i * 8]
        length = f[4] | f[5] << 8 | ((f[6] >> 4) & 3) << 16
        sec = f[7] | (f[6] & 3) << 8
        out[name] = d[sec * 256:sec * 256 + length]
    return out


def program_lines(d):
    """[(line number, text)] of a tokenised BASIC program; inside quotes a byte that is not printable is \\xNN"""
    out, p = [], 0
    while p + 3 < len(d) and d[p] == 13 and d[p + 1] != 0xFF:
        num, n = d[p + 1] << 8 | d[p + 2], d[p + 3]
        text, quoted = "", False
        for c in d[p + 4:p + n]:
            if c == 34:
                quoted = not quoted
            if quoted and not 32 <= c < 127 or quoted and c == 92:
                text += "\\x%02x" % c
            elif c >= 0x80:
                text += TOKENS.get(c, "<%02X>" % c)
            else:
                text += chr(c)
        out.append((num, text))
        p += n
    return out


def presents_screen(code, rom):
    cpu = CPU()
    cpu.m[0xC000:0x10000] = open(rom, "rb").read()
    cpu.pc = cpu.m[0xFFFC] | cpu.m[0xFFFD] << 8
    cpu.sp = 0xFF
    try:
        for _ in range(3_000_000):
            cpu.step()
    except RuntimeError:
        pass                                            # (BRK: "Language?" - the VDU driver is set up by now)
    cpu.m[0x1900:0x1900 + len(code)] = code             # PAGE = &1900
    cpu.m[0x56F1] = 0x19                                # what Gala2In's BASIC leaves for the code: PAGE ...
    cpu.m[0x5600:0x560C] = b"GALAFORCE2/\r"             # ... and the title to print
    cpu.sp, cpu.i = 0xFF, 1
    cpu.pc = 0x1A00                                     # CALL(PAGE+256)
    for _ in range(5_000_000):
        if cpu.pc == 0x19EE:                            # its wait for a key (OSBYTE &81): the screen is complete
            break
        cpu.step()
    else:
        raise SystemExit("the code did not reach its wait, pc %04X" % cpu.pc)
    assert cpu.m[0x355] == 5, "not MODE 5"
    return bytes(cpu.m[0x5800:0x8000])


def main(disc, rom):
    files = disc_files(disc)
    os.makedirs(OUT, exist_ok=True)

    def save(name, data):
        open(os.path.join(OUT, name), "wb").write(data)
        print("intro/%s: %d bytes" % (name, len(data)))
    save("presents.mode5", presents_screen(files["Gala2In"], rom))
    save("title.mode5", files["Gala2Ti"][0x2F:0x2F + 0x2080])       # (its code copies &2080 bytes from &202F)
    save("pages.bas.txt", "".join("%d %s\n" % (n, t) for n, t in program_lines(files["Galafor"])
                                  if 110 <= n <= 460).encode("ascii"))


if __name__ == "__main__":
    main(*sys.argv[1:3])
