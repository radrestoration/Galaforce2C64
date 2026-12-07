"""Headless check of the C64 sound (build/c64/galaforce2.prg in tools/test_game.py's 6502 model, no emulator):
 1. the music driver as it runs inside the game sends the SN76489 the same bytes as the BBC's driver (tools/g2music.py plays the
    original), tick by tick, for the title tune;
 2. the SID follows: each voice's frequency is the period's (125000 / period Hz), its level the volume's;
 3. an effect (the shot, an explosion) is heard on its voice and ends again.
Also prints what a music tick costs.        tools/test_sound.py [frames]"""
import os, sys, statistics
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import test_game as tg
from test_game import *
import g2music

SND = 0x8000
CLK = 1022727 if os.environ.get('NTSC') else 985248
FRAMES = int(sys.argv[1]) if len(sys.argv) > 1 else 700
sn_by_tick = []            # the bytes of each tick
sid = []                   # (tick, reg, value)
cost = []
cur = {}


def tick_in(c):
    sn_by_tick.append([])
    cur['t'] = c.cycles


def tick_out(c):
    cost.append(c.cycles - cur['t'])


stops[SND + 6] = tick_in
tune_at = {}


def mt_in(c):
    ret = (c.m[0x100 + c.sp + 1] | c.m[0x100 + c.sp + 2] << 8) + 1
    cur['mt'] = (c.cycles, ret)
    stops[ret] = mt_out


def mt_out(c):
    if 'mt' in cur and c.pc == cur['mt'][1]:
        cost.append(c.cycles - cur['mt'][0])
        del stops[cur['mt'][1]]
        del cur['mt']


stops[lbl['music_tick']] = mt_in
stops[SND + 3] = lambda c: tune_at.setdefault('tick', len(sn_by_tick))
stops[lbl['sn_write']] = lambda c: sn_by_tick[-1].append(c.a) if sn_by_tick else None
stops[lbl['snd_table']] = lambda c: cur.setdefault('tab', c.cycles)
cpu.write_hooks.append(lambda a, v: sid.append((len(sn_by_tick), a - 0xD400, v)) if 0xD400 <= a <= 0xD418 else None)
run_until(FRAMES * frame_cycles)
n = len(sn_by_tick)
print("%d music ticks in %d frames" % (n, FRAMES))
t_tune = tune_at['tick']
ref = g2music.play(bytes(g2music.load()), g2music.OLD, 4, n - t_tune, g2music.SNW)
ok = True
for i in range(n - t_tune):
    if tuple(sn_by_tick[t_tune + i]) != ref[i]:
        print("SN bytes differ at tick %d: C64 %s, BBC %s" % (i, sn_by_tick[t_tune + i], ref[i]))
        ok = False
        break
print("SN76489 bytes: %s (%d ticks, %d bytes)" % ("identical to the BBC driver's" if ok else "DIFFERENT", n, sum(map(len, sn_by_tick))))

# the SID: replay the writes, at each tick compare with the SN state
reg = [0] * 32
shadow = dict(plo=[0] * 4, phi=[0] * 4, vol=[15] * 4, latch=0)


def sn_apply(b):
    if b & 0x80:
        shadow['latch'] = b
        ch = (b >> 5) & 3
        if b & 0x10:
            shadow['vol'][ch] = b & 15
        else:
            shadow['plo'][ch] = b & 15
    elif not shadow['latch'] & 0x10:
        shadow['phi'][(shadow['latch'] >> 5) & 3] = b & 0x3F


bad = 0
si = 0
checked = 0
for t in range(n):
    for b in sn_by_tick[t]:
        sn_apply(b)
    while si < len(sid) and sid[si][0] <= t + 1:
        reg[sid[si][1]] = sid[si][2]
        si += 1
    if t < 5:
        continue
    for v in range(3):
        N = (shadow['phi'][v] << 4 | shadow['plo'][v]) or 1024
        want = min(65535, round(125000.0 / N * 16777216 / CLK))
        got = reg[v * 7] | reg[v * 7 + 1] << 8
        if abs(got - want) > max(2, want * 0.002) and shadow['vol'][v] < 15:
            bad += 1
            if bad < 4:
                print("tick %d voice %d: period %d -> SID %d, want %d" % (t, v, N, got, want))
        checked += 1
print("SID frequencies: %s (%d checked)" % ("ok" if not bad else "%d wrong" % bad, checked))
print("music tick (driver, SID, effects): mean %d, max %d cycles" % (statistics.mean(cost), max(cost)))


# 3. the effects: play the explosion (noise block, then its tone-1 block, as the game does) and the shot
def call(name, x, y):
    ret = cpu.pc
    cpu.push((ret - 1) >> 8)
    cpu.push((ret - 1) & 255)
    cpu.x, cpu.y = x, y
    cpu.pc = lbl[name]
    while cpu.pc != ret:
        cpu.step()


def effect(blocks, voice, label, noise):
    i0 = len(sid)
    for b in blocks:
        call('sfx_play', lbl[b] & 255, lbl[b] >> 8)
    started = cpu.m[lbl['sfx_ph'] + voice] != 0
    run_until(cpu.cycles + 90 * frame_cycles)
    regs = [(r - 7 * voice, v) for t, r, v in sid[i0:] if 7 * voice <= r < 7 * voice + 7]
    wave = [v for r, v in regs if r == 4]
    freqs = [(r, v) for r, v in regs if r in (0, 1)]
    ends = cpu.m[lbl['sfx_ph'] + voice] == 0 and cpu.m[lbl['sfx_own'] + voice] == 0
    print("%-22s voice %d: %s, waveform %s, %d frequency writes, %s" % (
        label, voice + 1, "started" if started else "NOT STARTED", "noise" if (noise and 0x81 in wave) else ("pulse" if 0x41 in wave else "?"),
        len(freqs) // 2, "ended" if ends else "STILL ON"))
    return started and ends and ((0x81 in wave) if noise else (0x41 in wave))


good = True
for blocks, voice, label, noise in ((('FxEx1', 'FxEx2'), 2, 'alien explodes', True), (('FxEx3', 'FxEx5'), 2, 'ship explodes', True),
                                    (('FxFire',), 1, 'ship fires', False), (('FxXtra',), 1, 'extra life', False)):
    good &= effect(blocks, voice, label, noise)
print("effects: %s" % ("ok" if good else "FAILED"))
sys.exit(0 if (ok and not bad and good) else 1)
