"""BBC MODE 5 byte <-> C64 multicolour byte. A BBC byte holds 4 pixels with the colour's two bits in different nibbles
(pixel n: high bit 7-n, low bit 3-n); the C64 keeps a pixel's two bits side by side (pixel n: bits 7-2n, 6-2n)."""

def conv(b):
    out = 0
    for p in range(4):
        v = (((b >> (7 - p)) & 1) << 1) | ((b >> (3 - p)) & 1)
        out |= v << (6 - 2 * p)
    return out

def conv_bytes(data):
    return bytes(conv(b) for b in data)

if __name__ == '__main__':
    assert conv(0x88) == 0xC0 and conv(0x80) == 0x80 and conv(0x08) == 0x40 and conv(0x22) == 0x0C
    assert conv(0x07) == 0x15 and conv(0x0C) == 0x50 and conv(0x01) == 0x01 and conv(0xC0) == 0xA0 and conv(0x30) == 0x0A
    print('ok')
