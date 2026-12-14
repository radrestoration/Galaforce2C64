#!/usr/bin/env python3
"""Sound data for the C64 port of Galaforce 2: src-c64/gen/mobj_g2.bin (Martin Galway's music driver, moved by g2music.py),
src-c64/gen/sound.inc (addresses, SID constants and the sound effects).

The effects are the BBC's own: SoundFx blocks (channel, amplitude / envelope, pitch, duration) from bbc/src/Subr1B.asm and SUBR1.asm
and the ENVELOPE definitions from bbc/src/StartUp.asm, played through the BBC sound model (pitch in quarter semitones with pitch
sections, amplitude attack/decay/sustain/release, steps of T/100 s, duration in 1/20 s) and sampled once per 1/50 s frame as
(SN76489 period, SN volume): the C64's tick turns those into SID registers."""
import os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import g2music
import soundmap                                   # (stand-in for rad-tools common/soundmap.py)

ROOT = os.path.join(HERE, "..")
GEN = os.path.join(ROOT, "src-c64", "gen")
SND_BASE = 0x8000
SND_ZP = 0xF0
NTSC_CLK, PAL_CLK = soundmap.CLOCK_NTSC, soundmap.CLOCK_PAL
SN_CLK = soundmap.SN_CLOCK


# SID envelope level (0-15, linear) for an SN76489 attenuation of 0-15 (2 dB steps, 15 = off): 15 * 10 ** (-0.1 * attenuation)
SIDLEV = [round(15 * 10 ** (-0.1 * a)) for a in range(15)] + [0]


def sid_level(vol):
    """... for an SN76489 volume (15 = loudest)"""
    return SIDLEV[15 - vol]


def src(name):
    return open(os.path.join(ROOT, "bbc", "src", name), encoding="latin-1").read()


def num(s):
    s = s.strip()
    return int(s[1:], 16) if s.startswith("&") else int(s)


def parse_blocks():
    """{label: (channel, amplitude, pitch, duration)} for every .FxName followed by four EQUW"""
    out = {}
    for f in ("Subr1B.asm", "SUBR1.asm"):
        t = src(f)
        for m in re.finditer(r"^\.(Fx\w+)\s*\n\s*EQUW ([^:\n]+):EQUW ([^:\n]+):EQUW ([^:\n]+):EQUW ([^:\n\\]+)", t, re.M):
            out[m.group(1)] = tuple(num(m.group(i)) for i in range(2, 6))
    return out


def parse_envelopes():
    t = src("StartUp.asm")
    i = t.index(".EnvDat")
    vals = []
    for line in t[i:].splitlines()[1:]:
        line = line.split("\\")[0]
        for m in re.finditer(r"EQUB ([+-]?&?[0-9A-Fa-f]+)", line):
            v = m.group(1)
            vals.append(int(v.replace("&", ""), 16) if "&" in v else int(v))
    env = {}
    for k in range(4):
        e = vals[k * 14:(k + 1) * 14]
        env[e[0]] = dict(T=e[1], PI=e[2:5], PN=e[5:8], AA=e[8], AD=e[9], AS=e[10], AR=e[11], ALA=e[12], ALD=e[13])
    return env


def pitch_to_n(p):
    f = 261.63 * 2 ** ((p - 53) / 48.0)        # pitch 53 = middle C, 48 steps to the octave
    return max(1, min(1023, round(SN_CLK / 32.0 / f)))


def clamp(v, lo, hi):
    return max(lo, min(hi, v))


def synth_env(env, pitch0, dur):
    """(period, volume) per 1/50 s frame of an enveloped note: pitch and amplitude steps every T/100 s, the note lasts dur/20 s,
    then the release runs the amplitude to 0"""
    step = env["T"] & 0x7F
    repeat = not (env["T"] & 0x80)
    seq = [env["PI"][k] for k in range(3) for _ in range(env["PN"][k])]
    end_tick = dur * 5
    pitch, amp, phase, idx = pitch0, 0, "A", 0
    frames = []
    tick = 0
    while True:
        if tick % step == 0:
            if tick > 0 and seq:                       # a pitch step
                if idx < len(seq):
                    pitch += seq[idx]
                    idx += 1
                if idx == len(seq) and repeat:
                    idx = 0
            if tick >= end_tick:
                phase = "R"
            if phase == "A":
                amp += env["AA"]
                if amp >= env["ALA"]:
                    amp, phase = env["ALA"], "D"
            elif phase == "D":
                amp += env["AD"]
                if amp <= env["ALD"]:
                    amp, phase = env["ALD"], "S"
            elif phase == "S":
                amp += env["AS"]
            elif phase == "R":
                amp += env["AR"]
            amp = clamp(amp, 0, 126)
        if tick % 2 == 0:
            frames.append((pitch_to_n(clamp(pitch, 0, 255)), amp >> 3))
        if tick >= end_tick and amp <= 0:
            break
        tick += 1
    return frames


def synth_noise(vol, pitch0, dur, env1):
    """white noise at the rate of tone channel 1, whose pitch the envelope 1 sweeps: (period, volume) per frame"""
    end_tick = dur * 5
    out = []
    pitch = pitch0
    step = env1["T"] & 0x7F
    left = env1["PN"][0]
    for tick in range(end_tick):
        if tick % 2 == 0:
            out.append((pitch_to_n(clamp(pitch, 0, 255)), vol))
        if (tick + 1) % step == 0 and left:
            pitch += env1["PI"][0]
            left -= 1
    return out


def build_effects():
    blocks = parse_blocks()
    env = parse_envelopes()
    fx = []           # (kind, chan, key..., frames)
    noise_vol = {}
    for name, (ch, amp, pitch, dur) in blocks.items():
        pass
    # the effects the game plays: a noise block (channel &10) followed by a tone-1 block (channel &11) = one explosion; a single
    # tone block with an envelope (channel &12, &13)
    pairs = [("FxEx1", "FxEx2"), ("FxEx3", "FxEx5"), ("FxEx4", "FxEx5"), ("FxEx6", "FxEx7")]
    tab = []
    for n, t in pairs:
        ch0, amp0, pit0, dur0 = blocks[n]
        ch1, amp1, pit1, dur1 = blocks[t]
        assert ch0 == 0x10 and ch1 == 0x11 and pit0 == 7 and amp1 == 1 and dur0 == dur1, (n, t)
        vol = -amp0                               # amplitude -15 .. 0: 15 is the loudest
        frames = synth_noise(vol, pit1, dur1, env[amp1])
        tab.append(dict(name="%s+%s" % (n, t), chan=0x11, a=vol & 255, pitch=pit1, dur=dur1, noise=True, frames=frames))
    for n in ("FxFire", "FxXtra"):
        ch, amp, pitch, dur = blocks[n]
        assert ch in (0x12, 0x13) and amp in env
        frames = synth_env(env[amp], pitch, dur)
        tab.append(dict(name=n, chan=ch, a=amp, pitch=pitch, dur=dur, noise=False, frames=frames))
    return tab


def main():
    os.makedirs(GEN, exist_ok=True)
    blob, st = g2music.relocate(g2music.load(), SND_BASE, SND_ZP)
    assert g2music.test_relocation(SND_BASE, SND_ZP)
    open(os.path.join(GEN, "mobj_g2.bin"), "wb").write(blob)
    fx = build_effects()
    L = []
    L.append("; generated by tools/make_sound_g2.py - do not edit")
    L.append("SND_BASE  = $%04X          ; Martin Galway's music driver (bbc/object/MOBJ.o), moved here: +0 init, +3 tune (Y), +6 tick" % SND_BASE)
    L.append("SND_ZP    = $%02X            ; its zero page (8 bytes)" % SND_ZP)
    L.append("SND_SNW   = SND_BASE + $%X   ; its SN76489 write routine: JMP to the C64 one (patched at start-up)" % (g2music.SNW - g2music.OLD))
    L.append("SND_CNTSC = %d             ; SID register of an SN76489 period of 1 (NTSC / PAL) x 1: reg = C / period" % round(SN_CLK / 32.0 * 16777216 / NTSC_CLK))
    L.append("SND_CPAL  = %d" % round(SN_CLK / 32.0 * 16777216 / PAL_CLK))
    L.append("SFX_COUNT = %d" % len(fx))
    L.append("sidlev:   ; SID sustain level for an SN76489 attenuation 0-15")
    L.append("  .byte " + ", ".join(str(v) for v in SIDLEV))
    L.append("; sound effect table: channel, amplitude / volume, pitch, duration (the BBC's SoundFx block), pointer to the frames")
    L.append("sfx_table:")
    for i, e in enumerate(fx):
        L.append("  .byte $%02X, $%02X, %d, %d   ; %s" % (e["chan"], e["a"], e["pitch"], e["dur"], e["name"]))
        L.append("  .word sfx_%d" % i)
    for i, e in enumerate(fx):
        L.append("sfx_%d:   ; %s: %d frames of (period lo, period hi, SID level); $80 ends" % (i, e["name"], len(e["frames"])))
        for n, v in e["frames"]:
            L.append("  .byte $%02X, $%02X, %d" % (n & 255, n >> 8, sid_level(v)))
        L.append("  .byte 0, $80, 0")
    open(os.path.join(GEN, "sound.inc"), "w").write("\n".join(L) + "\n")
    for e in fx:
        print("%-16s %3d frames, first %s last %s" % (e["name"], len(e["frames"]), e["frames"][0], e["frames"][-1]))


if __name__ == "__main__":
    main()
