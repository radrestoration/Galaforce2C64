"""BBC MODE 5 byte <-> C64 multicolour byte: now rad-tools common/modes.py (bbc5_to_c64mc, convert_bytes); kept here under the old names for the generators.
A BBC byte holds 4 pixels with the colour's two bits in different nibbles (pixel n: high bit 7-n, low bit 3-n); the C64 keeps a pixel's two bits side by side."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import modes                                  # (stand-in for rad-tools common/modes.py)


def conv(b): return modes.bbc5_to_c64mc(b)


def conv_bytes(data): return modes.convert_bytes(data)


if __name__ == '__main__':
    assert conv(0x88) == 0xC0 and conv(0x80) == 0x80 and conv(0x08) == 0x40 and conv(0x22) == 0x0C
    assert conv(0x07) == 0x15 and conv(0x0C) == 0x50 and conv(0x01) == 0x01 and conv(0xC0) == 0xA0 and conv(0x30) == 0x0A
    print('ok')
