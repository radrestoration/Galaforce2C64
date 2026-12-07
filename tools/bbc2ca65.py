#!/usr/bin/env python3
"""NOTE: it put .bitxor into expressions without brackets (see NOTES.md, Tests); the maintained source is corrected.
Translate Kevin Edwards' Galaforce 2 beebasm source (bbc/src/*.asm) to ca65.

Mechanical only: comments, labels, '&' hex, ':' statement separators, EQUB/EQUW/EQUS/EQUD, SKIP,
MOD/DIV, FOR..NEXT, MAPCHAR, INCBIN.  Anything the C64 port replaces (drawing, OS calls) is not
changed here: the translated source keeps the original names and the port supplies its own versions.

usage: bbc2ca65.py in.asm out.s [--zp]     (--zp: the file is zero-page variables, emitted in ZEROPAGE)
"""
import re, sys

MNEM = set("""ADC AND ASL BCC BCS BEQ BIT BMI BNE BPL BRK BVC BVS CLC CLD CLI CLV CMP CPX CPY DEC DEX DEY EOR INC INX INY
JMP JSR LDA LDX LDY LSR NOP ORA PHA PHP PLA PLP ROL ROR RTI RTS SBC SEC SED SEI STA STX STY TAX TAY TSX TXA TXS TYA""".split())


def split_comment(line):
    """(code, comment) - a backslash outside a string or character constant starts a comment."""
    out = []
    i = 0
    q = None
    while i < len(line):
        c = line[i]
        if q:
            if c == q:
                q = None
        elif c == '"':
            q = '"'
        elif c == "'" and i + 2 < len(line) and line[i + 2] == "'":
            out.append(line[i:i + 3]); i += 3; continue
        elif c == '\\':
            return ''.join(out), line[i:].lstrip('\\ ').rstrip()
        out.append(c)
        i += 1
    return ''.join(out), ''


def split_colons(code):
    """split on ':' outside strings / character constants"""
    parts, cur, q, i = [], [], None, 0
    while i < len(code):
        c = code[i]
        if q:
            cur.append(c)
            if c == q:
                q = None
        elif c == '"':
            q = '"'; cur.append(c)
        elif c == "'" and i + 2 < len(code) and code[i + 2] == "'":
            cur.append(code[i:i + 3]); i += 3; continue
        elif c == ':':
            parts.append(''.join(cur)); cur = []
        else:
            cur.append(c)
        i += 1
    parts.append(''.join(cur))
    return parts


def expr(e):
    """beebasm expression -> ca65 expression"""
    out, i, q = [], 0, None
    # protect strings and character constants
    toks = re.split(r'("[^"]*"|\'.\')', e)
    for t in toks:
        if t.startswith('"') or (len(t) == 3 and t[0] == "'" and t[2] == "'"):
            out.append(t)
            continue
        t = re.sub(r'&([0-9A-Fa-f]+)', r'$\1', t)
        t = re.sub(r'(\w+)\s+MOD\s+\$100\b', r'<\1', t)    # the linker cannot do .mod on an address
        t = re.sub(r'(\w+)\s+DIV\s+\$100\b', r'>\1', t)
        t = re.sub(r'\bMOD\b', '.mod', t)
        t = re.sub(r'\bDIV\b', '/', t)
        t = re.sub(r'\bAND\b', '.bitand', t)
        t = re.sub(r'\bOR\b', '.bitor', t)
        t = re.sub(r'\bEOR\b', '.bitxor', t)
        t = re.sub(r'\bLO\s*\(', '.lobyte(', t)
        t = re.sub(r'\bHI\s*\(', '.hibyte(', t)
        out.append(t)
    return ''.join(out)


class Tr:
    def __init__(self, zp=False, bss=False):
        self.zp = zp
        self.bss = bss
        self.mapchar = None  # (lo, hi, base)
        self.out = []
        self.for_stack = 0

    def emit(self, s, comment=''):
        self.out.append(s + (('   ; ' + comment) if comment else ''))

    def strbytes(self, s):
        vals = []
        for ch in s:
            o = ord(ch)
            if self.mapchar and ord(self.mapchar[0]) <= o <= ord(self.mapchar[1]):
                o = o - ord(self.mapchar[0]) + self.mapchar[2]
            vals.append(o)
        return vals

    def data(self, kw, arg):
        arg = arg.strip()
        if self.bss:      # a variable area: the bytes are not initialised (the BBC cleared its workspace at start-up too)
            if kw == 'EQUS':
                return '.res %d' % len(self.strbytes(arg.strip('"')))
            n = len([x for x in arg.split(',')])
            return '.res %d' % (n * {'EQUB': 1, 'EQUW': 2, 'EQUD': 4}[kw])
        if kw == 'EQUS':
            # "text" possibly followed by more items
            m = re.match(r'^"([^"]*)"\s*$', arg)
            if m:
                vals = self.strbytes(m.group(1))
                return '.byte ' + ', '.join(str(v) for v in vals) if vals else None
            raise ValueError('EQUS form ' + arg)
        if kw == 'EQUB':
            items = [x.strip() for x in re.split(r",(?=(?:[^']*'[^']*')*[^']*$)", arg)]
            fmt = lambda e: e if re.fullmatch(r"[0-9$A-Fa-f]+|'.'", e) else '<(' + e + ')'
            return '.byte ' + ', '.join(fmt(expr(x)) for x in items)
        if kw == 'EQUW':
            e = expr(arg)
            return '.word ' + (e if re.fullmatch(r"[0-9$A-Fa-f]+", e) else '(' + e + ') .bitand $FFFF')
        if kw == 'EQUD':
            return '.dword ' + expr(arg)

    def stmt(self, s, comment):
        s = s.strip()
        if not s:
            return
        m = re.match(r'^\.([A-Za-z_][A-Za-z0-9_]*)\s*(.*)$', s)
        if m:
            self.emit(m.group(1) + ':')
            s = m.group(2).strip()
            if not s:
                return
        # equate
        m = re.match(r'^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$', s)
        if m:
            self.emit('%s = %s' % (m.group(1), expr(m.group(2))), comment)
            return
        mk = re.match(r'^([A-Za-z]+)(.*)$', s)
        kw = mk.group(1) if mk else s.split()[0]
        arg = (mk.group(2) if mk else '').strip()
        K = kw.upper()
        if K in ('EQUB', 'EQUW', 'EQUS', 'EQUD'):
            d = self.data(K, arg)
            if d:
                self.emit('  ' + d, comment)
            return
        if K == 'SKIP':
            self.emit('  .res ' + expr(arg), comment)
            return
        if K == 'MAPCHAR':
            a = [x.strip() for x in arg.split(',')]
            self.mapchar = (a[0].strip("'"), a[1].strip("'"), int(a[2]))
            return
        if K == 'INCBIN':
            self.emit('  .incbin ' + arg, comment)
            return
        if K in ('ORG', 'PRINT', 'SAVE', 'GUARD', 'CLEAR', 'PUTFILE', 'PUTBASIC', 'INCLUDE', 'COPYBLOCK'):
            self.emit('; (dropped) ' + s)
            return
        if K == 'FOR':
            a = [x.strip() for x in arg.split(',')]
            var, lo, hi, step = a[0], int(a[1]), int(a[2]), int(a[3])
            if lo != 0 or step != 1:
                raise ValueError('FOR form ' + s)
            self.emit('  .repeat %d, %s' % (hi + 1, var))
            return
        if K == 'NEXT':
            self.emit('  .endrepeat')
            return
        if K in MNEM:
            # operand
            op = expr(arg) if arg else ''
            self.emit('  ' + K.lower() + (' ' + op if op else ''), comment)
            return
        raise ValueError('cannot translate: ' + s)

    def line(self, raw):
        code, comment = split_comment(raw.rstrip('\n'))
        if not code.strip():
            self.emit(('; ' + comment) if comment else '')
            return
        parts = split_colons(code)
        # a label followed by data/instructions on the same line keeps order
        for k, p in enumerate(parts):
            self.stmt(p, comment if k == len(parts) - 1 else '')


def main():
    src, dst = sys.argv[1], sys.argv[2]
    zp = '--zp' in sys.argv
    t = Tr(zp, '--bss' in sys.argv)
    if zp:
        t.emit('.zeropage')
    for n, raw in enumerate(open(src, encoding='latin-1'), 1):
        try:
            t.line(raw)
        except ValueError as e:
            sys.exit('%s:%d: %s' % (src, n, e))
    open(dst, 'w').write('\n'.join(t.out) + '\n')


if __name__ == '__main__':
    main()
