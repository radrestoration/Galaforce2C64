#!/usr/bin/env python3
"""Every data table of Kevin Edwards' BBC build against the same label in the C64 build: the check that the translation to ca65 kept
the data. Tables the port changes on purpose are listed here, and their pointers or pixels are checked instead.
Needs beebasm (BEEBASM, as in tools.cfg) and a built build/c64.    tools/test_tables.py"""
import os, re, subprocess, sys, shutil, tempfile
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
os.chdir(ROOT)
beebasm = os.path.expanduser(os.environ.get('BEEBASM') or 'beebasm')
os.makedirs('build/tables', exist_ok=True)
work = tempfile.mkdtemp(dir='build/tables')
shutil.copytree('bbc', work + '/bbc')
os.makedirs(work + '/build/bbc')
subprocess.run([beebasm, '-i', 'Prebuild.mak'], cwd=work + '/bbc', check=True, capture_output=True)
listing = subprocess.run([beebasm, '-v', '-i', 'Master.mak', '-di', 'G2_BLANK.ssd', '-do', 'out.ssd'], cwd=work + '/bbc',
                         check=True, capture_output=True, text=True).stdout
lst = listing.split('\n')
lbl = {}
for line in open('build/c64/galaforce2.lbl'):
    _, a, n = line.split(); lbl[n[1:]] = int(a, 16)
prg = open('build/c64/galaforce2.prg', 'rb').read()
mem = bytearray(65536); a = prg[0] | prg[1] << 8; mem[a:a + len(prg) - 2] = prg[2:]
tables, cur, order = {}, None, []
for l in lst:
    m = re.match(r'^\.(\w+)\s*$', l)
    if m:
        cur = m.group(1); tables[cur] = []; order.append(cur); continue
    m = re.match(r'^\s+([0-9A-F]{4})\s+((?:[0-9A-F]{2} ?)+)\s*(.*)$', l)
    if cur and m and not m.group(3).strip():
        tables[cur] += [int(x, 16) for x in m.group(2).split()]
        continue
    if cur and re.match(r'^\s+[0-9A-F]{4}\s', l):      # an instruction: this label's data (if any) ends
        cur = None

# changed on purpose: address tables, the screen layout, pixel data (converted), one title line moved up, one left out (TxMainTit:
# 'DEVELOPMENT VERSION')
POINTERS = [('TPatComLo', 'TPatComHi'), ('TInCommLo', 'TInCommHi'), ('TSecLo', 'TSecHi'), ('TPatInLo', 'TPatInHi'), ('TPatDatLo', 'TPatDatHi')]
PIXELS = ['TStarByte', 'BullGra', 'BullGra0', 'BombGra', 'BombGra0', 'FlPoleGra', 'SmBmbGra']
CHANGED = {'strptab', 'rowlow', 'rowhi', 'TxPresSpc', 'TxMainTit', 'TNegKey', 'TChrX'} | set(PIXELS) | {n for p in POINTERS for n in p}
# not in the C64 build: the software sprite plotting's tables and the envelope data (sound is made from them by a tool)
ABSENT = {'NorBraTab', 'PutBraTab', 'ClpBraTab', 'TSpGraLo', 'TSpGraHi', 'EnvDat'}
bad = 0
same = 0
for n in order:
    t = tables[n]
    if not t or n in CHANGED:
        continue
    if n not in lbl:
        if n not in ABSENT:
            bad += 1
            print("  %s: no such label in the C64 build" % n)
        continue
    if list(mem[lbl[n]:lbl[n] + len(t)]) == t:
        same += 1
    else:
        bad += 1
        print("  %s differs: BBC %s C64 %s" % (n, bytes(t[:12]).hex(' '), bytes(mem[lbl[n]:lbl[n] + len(t[:12])]).hex(' ')))
print("%d data tables identical, %d unexpected differences" % (same, bad))
bbc = {}
cur = []
for l in lst:
    m = re.match(r'^\.(\w+)\s*$', l)
    if m: cur.append(m.group(1)); continue
    m = re.match(r'^\s+([0-9A-F]{4})\s', l)
    if m and cur:
        for n in cur: bbc.setdefault(n, int(m.group(1), 16))
        cur = []
def names(tab, a): return {n for n, v in tab.items() if v == a}
pairs = POINTERS
checked = 0
for lo, hi in pairs:
    for i in range(len(tables[lo])):
        b = tables[lo][i] | tables[hi][i] << 8
        c = mem[lbl[lo] + i] | mem[lbl[hi] + i] << 8
        nb, nc = names(bbc, b), names(lbl, c)
        checked += 1
        if not nb & nc: bad += 1; print("  pointer %s[%d]: BBC %s C64 %s" % (lo, i, nb or hex(b), nc or hex(c)))
t = tables['strptab']
for i in range(0, len(t), 2):
    b = t[i] | t[i+1] << 8; c = mem[lbl['strptab']+i] | mem[lbl['strptab']+i+1] << 8
    checked += 1
    if not names(bbc, b) & names(lbl, c): bad += 1; print("  pointer strptab[%d]: BBC %s C64 %s" % (i//2, names(bbc,b), names(lbl,c)))
conv = lambda v: sum((((v >> (7 - p)) & 1) << 1 | ((v >> (3 - p)) & 1)) << (6 - 2 * p) for p in range(4))
for n in PIXELS:
    want = [conv(x) for x in tables[n]]
    got = list(mem[lbl[n]:lbl[n] + len(want)])
    checked += len(want)
    if got != want: bad += 1; print("  pixels %s: want %s got %s" % (n, bytes(want).hex(' '), bytes(got).hex(' ')))
print("%d pointers and graphic bytes checked, %d wrong" % (checked, bad))
shutil.rmtree(work)
sys.exit(1 if bad else 0)
