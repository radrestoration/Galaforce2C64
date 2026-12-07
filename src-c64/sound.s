;; Part of the Commodore 64 port (by Rad Restoration) of Galaforce 2, (c) Kevin Edwards 1987-2021.
;; Galaforce 2 C64 - sound. (Included by game.s after hal.s.)
;;
;; Music: Martin Galway's own driver from the BBC game (bbc/object/MOBJ.o), moved to $8000 by tools/g2music.py: it runs
;; unchanged, one call per frame (the BBC's Event routine called it), and every byte it sends to the SN76489 goes to sn_write
;; below, which keeps the chip's registers in a shadow; after each call snd_update turns the shadow into SID registers: the three
;; tone channels become the three SID voices (pulse waves, 50%), the SN's volume the voice's sustain level. The tunes use no noise.
;;
;; Effects: the BBC's SoundFx blocks, played through the BBC's sound model once by tools/make_sound_g2.py and stored as one
;; (period, level) pair per frame (gen/sound.inc); sfx_update plays them on SID voice 2 (tones: the shot, the extra life) and
;; voice 3 (the explosions: SID noise at the rate of the BBC's tone channel 1, which the explosion sweeps). While an effect is on a
;; voice the music leaves that voice alone.

.include "gen/sound.inc"

snd_p   = $F8                     ; work area ($F8-$FB; the driver has $F0-$F7)

.segment "SNDDRV"
.incbin "gen/mobj_g2.bin"

.segment "BSS"
sn_plo:      .res 4               ; the SN76489's shadow: tone period low nibble, high 6 bits, volume (attenuation) per channel
sn_phi:      .res 4
sn_vol:      .res 4
sn_latch:    .res 1
sn_dirty:    .res 4               ; per channel: written since the tick last put it in the SID
snd_voff:    .res 1               ; register offset of the voice being written (0, 7, 14)
snd_f:       .res 2
snd_k:       .res 4               ; an effect's key while it is looked up
snd_n:       .res 2               ; (the frequency table's work)
snd_dv:      .res 2
snd_rem:     .res 2
snd_q:       .res 3
snw_a:       .res 1
snw_x:       .res 1
snw_y:       .res 1
snd_ready:   .res 1               ; $80 once INITSOUND has run
snd_old:     .res 3               ; per SID voice: the level last written
snd_wave:    .res 3               ; ... the waveform bit of its control register ($40 pulse, $80 noise)
sfx_own:     .res 3               ; $80 while an effect plays on the voice
sfx_pl:      .res 3               ; the effect's next frame (0 hi = none)
sfx_ph:      .res 3
sfx_nv:      .res 1               ; the volume of the noise block that came first
snd_lvl:     .res 1

.segment "SNDTAB"
sid_lo:      .res 1024
sid_hi:      .res 1024

.segment "CODE"

; ---- the SN76489 write routine the driver calls (A = the byte for the chip; X and Y kept) ---------------------------------------
sn_write:
    sta snw_a
    stx snw_x
    sty snw_y
    bpl @data
    sta sn_latch            ; 1 cc t dddd: channel cc, t = 1 volume / 0 tone, dddd = the low 4 bits
    jsr sn_chan
    lda sn_latch
    and #$10
    bne @vol
    lda snw_a
    and #$0F
    sta sn_plo,x
    jmp @mark
@vol:
    lda snw_a
    and #$0F
    sta sn_vol,x
    jmp @mark
@data:                      ; 0 xxxxxx: the high 6 bits of the latched tone period
    lda sn_latch
    and #$10
    bne @out
    jsr sn_chan
    lda snw_a
    and #$3F
    sta sn_phi,x
@mark:
    lda #1
    sta sn_dirty,x
@out:
    ldx snw_x
    ldy snw_y
    lda snw_a
    rts

sn_chan:                    ; X = the latched channel
    lda sn_latch
    lsr
    lsr
    lsr
    lsr
    lsr
    and #3
    tax
    rts

; ---- start-up and the BBC's entry points ----------------------------------------------------------------------------------------
INITSOUND:
    lda #<sn_write          ; the driver's chip routine becomes a jump to ours
    sta SND_SNW + 1
    lda #>sn_write
    sta SND_SNW + 2
    jsr snd_table           ; (about a second: the SID frequency of every SN76489 period)
    ldx #2                  ; the SID: all three voices a 50% pulse, fast attack and decay, no sound
@v: jsr snd_off
    lda #0
    sta $D400,y
    sta $D401,y
    sta $D402,y
    sta $D405,y             ; attack 0 (2 ms), decay 0 (6 ms)
    sta $D406,y             ; sustain 0
    lda #8
    sta $D403,y
    lda #$40
    sta $D404,y
    sta snd_wave,x
    lda #0
    sta snd_old,x
    sta sfx_own,x
    sta sfx_ph,x
    dex
    bpl @v
    lda #$0F
    sta $D418
    jsr SND_BASE            ; the driver's own set-up (it silences the SN76489: through sn_write)
    lda #$80
    sta snd_ready
    rts

tune_play:                  ; Y = the tune (the BBC's PlayTune)
    jsr sfx_stop
    php
    sei                     ; (the tick must not come in the middle of the driver's set-up)
    jsr SND_BASE + 3
    plp
    rts

flush:                      ; the BBC's FX 15: clear the sound buffers
sfx_stop:
    php
    sei
    ldx #2
@l: lda sfx_ph,x
    beq @n
    jsr sfx_end
@n: dex
    bne @l
    plp
    rts

; ---- the per-frame tick: called from the 'vsync' interrupt with interrupts enabled (the sprite interrupt may nest) -----------
music_tick:
    bit snd_ready
    bpl @rts
    bit FPause              ; (the BBC's Event: no music while paused)
    bmi @rts
    lda FSound
    ldx #$0F
    ldy #$F0
    jsr SND_BASE + 6
    ldx #2                  ; the SN76489's volumes and periods -> the SID voices the effects are not using
@v: lda sfx_own,x
    bne @n                  ; (an effect has the voice: sfx_end marks it when it gives it back)
    lda sn_dirty,x          ; nothing written since the last time: the SID is as it should be
    beq @n
    lda #0
    sta sn_dirty,x
    ldy sn_vol,x
    lda sidlev,y
    sta snd_lvl
    jsr snd_off
    jsr snd_freq
    jsr snd_level
@n: dex
    bpl @v
    jmp sfx_update
@rts:
    rts

; snd_off: X = voice -> snd_voff and Y = its SID register offset (7 * X). X kept.
snd_off:
    ldy snd_base,x
    sty snd_voff
    rts
snd_base: .byte 0, 7, 14

; snd_freq: X = voice (= the SN76489's channel): the SID frequency of its period
snd_freq:
    lda sn_phi,x
    asl
    asl
    asl
    asl
    ora sn_plo,x
    pha                     ; the period's low byte
    lda sn_phi,x
    lsr
    lsr
    lsr
    lsr
    and #3
    sta snd_p+1
    sta snd_p+3
    lda #0
    sta snd_p
    sta snd_p+2
    lda snd_p+1
    clc
    adc #>sid_lo
    sta snd_p+1
    lda snd_p+3
    clc
    adc #>sid_hi
    sta snd_p+3
    pla
    tay
    lda (snd_p),y
    sta snd_f
    lda (snd_p+2),y
    sta snd_f+1
snd_putf:                   ; the frequency in snd_f -> voice X
    ldy snd_voff
    lda snd_f
    sta $D400,y
    lda snd_f+1
    sta $D401,y
    rts

; snd_level: X = voice, snd_lvl = the level: (re)gate the voice. The SID's envelope can only fall by itself, a rise needs a new attack.
snd_level:
    ldy snd_voff
    lda snd_lvl
    cmp snd_old,x
    beq @rts
    pha
    asl
    asl
    asl
    asl
    sta $D406,y             ; sustain level
    pla
    beq @off
    cmp snd_old,x
    bcc @set                ; lower: the envelope falls to it
    lda snd_wave,x          ; higher: gate off, gate on = a new attack
    sta $D404,y
    ora #1
    sta $D404,y
    jmp @set
@off:
    lda snd_wave,x
    sta $D404,y
@set:
    lda snd_lvl
    sta snd_old,x
@rts:
    rts

; ---- effects ------------------------------------------------------------------------------------------------------------------
; sfx_play: X/Y = the address of the BBC's SoundFx block (channel, amplitude, pitch, duration: four words)
sfx_play:
    stx snd_p
    sty snd_p+1
    ldy #0
    lda (snd_p),y           ; channel
    cmp #$10
    bne @tone
    ldy #2                  ; the noise block: its volume waits for the tone-1 block that follows it
    lda (snd_p),y
    sta sfx_nv
    rts
@tone:
    sta snd_k               ; the key: channel, amplitude (an explosion: the noise block's volume), pitch, duration
    ldy #2
    lda (snd_p),y
    ldx snd_k
    cpx #$11
    bne @k
    lda sfx_nv              ; -amplitude
    eor #$FF
    clc
    adc #1
@k: sta snd_k+1
    ldy #4
    lda (snd_p),y
    sta snd_k+2
    ldy #6
    lda (snd_p),y
    sta snd_k+3
    ldx #0
@s: lda sfx_table,x
    cmp snd_k
    bne @nx
    lda sfx_table+1,x
    cmp snd_k+1
    bne @nx
    lda sfx_table+2,x
    cmp snd_k+2
    bne @nx
    lda sfx_table+3,x
    cmp snd_k+3
    beq @found
@nx:
    txa
    clc
    adc #6
    tax
    cpx #SFX_COUNT * 6
    bcc @s
    rts                     ; (not one of the game's effects)
@found:
    lda sfx_table+4,x
    sta snd_p
    lda sfx_table+5,x
    sta snd_p+1
    php
    sei
    ldx #1                  ; the tones: voice 2, pulse
    lda #$40
    ldy snd_k
    cpy #$11
    bne @w
    ldx #2                  ; the explosions: voice 3, noise
    lda #$80
@w: sta snd_wave,x
    lda snd_p
    sta sfx_pl,x
    lda snd_p+1
    sta sfx_ph,x
    lda #$80
    sta sfx_own,x
    lda #0
    sta snd_old,x           ; a new note: a new attack
    plp
    rts

; sfx_end: X = voice: the effect is over, the music has the voice again
sfx_end:
    lda #1
    sta sn_dirty,x          ; the music gets the voice back
    lda #0
    sta sfx_ph,x
    sta sfx_own,x
    sta snd_old,x
    lda #$40
    sta snd_wave,x
    jsr snd_off
    lda #$40
    sta $D404,y             ; gate off
    rts

sfx_update:
    ldx #2
@v: lda sfx_ph,x
    beq @n
    sta snd_p+1
    lda sfx_pl,x
    sta snd_p
    ldy #1
    lda (snd_p),y           ; period high; bit 7 = the end
    bmi @end
    sta snd_k+1
    dey
    lda (snd_p),y
    sta snd_k               ; period low
    ldy #2
    lda (snd_p),y
    sta snd_lvl
    lda sfx_pl,x            ; the next frame
    clc
    adc #3
    sta sfx_pl,x
    bcc @n1
    inc sfx_ph,x
@n1:
    lda snd_k+1             ; the SID frequency of the period
    clc
    adc #>sid_lo
    sta snd_p+1
    lda snd_k+1
    clc
    adc #>sid_hi
    sta snd_p+3
    lda #0
    sta snd_p
    sta snd_p+2
    ldy snd_k
    lda (snd_p),y
    sta snd_f
    lda (snd_p+2),y
    sta snd_f+1
    cpx #2
    bne @tone
    ldy #4                  ; noise: the SID's noise clock is 16 times its oscillator's, the SN76489's the tone's own
@sh:
    lsr snd_f+1
    ror snd_f
    dey
    bne @sh
@tone:
    jsr snd_off
    jsr snd_putf
    jsr snd_level
@n: dex
    bne @v
    rts
@end:
    jsr sfx_end
    jmp @n

; ---- the SID frequency table: the register value of every SN76489 period (0 = 1024) for this machine's clock -----------------
; reg = SND_C / period, a 24-bit by 11-bit division per entry (clamped to 16 bits)
snd_table:
    lda #0
    sta snd_n
    sta snd_n+1
@n: lda snd_n
    ora snd_n+1
    bne @nz
    sta snd_dv              ; period 0 = 1024
    lda #4
    sta snd_dv+1
    bne @div
@nz:
    lda snd_n
    sta snd_dv
    lda snd_n+1
    sta snd_dv+1
@div:
    lda sz_ntsc
    bpl @pal
    lda #<SND_CNTSC
    sta snd_q
    lda #>SND_CNTSC
    sta snd_q+1
    lda #^SND_CNTSC
    sta snd_q+2
    jmp @d
@pal:
    lda #<SND_CPAL
    sta snd_q
    lda #>SND_CPAL
    sta snd_q+1
    lda #^SND_CPAL
    sta snd_q+2
@d: lda #0
    sta snd_rem
    sta snd_rem+1
    ldx #24
@b: asl snd_q
    rol snd_q+1
    rol snd_q+2
    rol snd_rem
    rol snd_rem+1
    lda snd_rem
    sec
    sbc snd_dv
    tay
    lda snd_rem+1
    sbc snd_dv+1
    bcc @no
    sta snd_rem+1
    sty snd_rem
    inc snd_q
@no:
    dex
    bne @b
    lda snd_q+2             ; clamp the quotient to 16 bits
    beq @ok
    lda #$FF
    sta snd_q
    sta snd_q+1
@ok:
    ldy snd_n
    lda snd_n+1
    clc
    adc #>sid_lo
    sta @wl+2
    lda snd_n+1
    clc
    adc #>sid_hi
    sta @wh+2
    lda snd_q
@wl: sta sid_lo,y
    lda snd_q+1
@wh: sta sid_hi,y
    inc snd_n
    bne @c
    inc snd_n+1
@c: lda snd_n+1
    cmp #4
    bcs @fin
    jmp @n
@fin:
    rts
