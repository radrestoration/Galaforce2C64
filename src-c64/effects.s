;; Part of the Commodore 64 port (by Rad Restoration) of Galaforce 2, (c) Kevin Edwards 1987-2021.
;; Effects the BBC game did not have: flashes for the smart bomb and a lost ship, a border fade as a galaxy is entered.

FADE_TICKS = 48                ; six steps of 8 ticks: up through three colours and down again

.segment "BSS"
fx_flash:  .res 1              ; ticks of flash left
fade_t:    .res 1              ; ticks of the border fade left
fade_col:  .res 3              ; its colours, darkest first

.segment "CODE"

; flash_smart / flash_ship: the background and border light up for a few ticks (flash_tick, in the 'vsync' interrupt, ends it)
flash_smart:
    lda #COL_WHITE
    ldx #3
    bne flash
flash_ship:
    lda #COL_RED
    ldx #6
flash:
    stx fx_flash
    sta $D020
    sta $D021
    rts

; galaxy_fade: starts the border fade in the colours of the galaxy (level), as wave_palette chooses them
galaxy_fade:
    lda level
    sec
    sbc #1
    and #7
    sta fade_t              ; (here: palette * 3)
    asl
    adc fade_t
    tax
    ldy #0
@c: lda fade_ramps,x
    sta fade_col,y
    inx
    iny
    cpy #3
    bne @c
    lda #FADE_TICKS
    sta fade_t
    rts

fade_ramps:                 ; per galaxy palette, up to its own hue: red, green, orange, light red, light green, purple, yellow, light blue
    .byte 9, 2, 10,   11, 5, 13,   9, 2, 8,    9, 2, 10
    .byte 11, 5, 13,  6, 11, 4,    9, 8, 7,    6, 4, 14
fade_seq:                   ; by (ticks left) / 8
    .byte 0, 1, 2, 2, 1, 0

flash_tick:                 ; (in the interrupt: a flash first, else the fade)
    lda fx_flash
    beq fade_tick
    dec fx_flash
    bne @r
    lda #COL_BLACK
    sta $D020
    sta $D021
@r: rts

fade_tick:
    lda fade_t
    beq @r
    dec fade_t
    beq @end
    lda fade_t
    lsr
    lsr
    lsr
    tax
    ldy fade_seq,x
    lda fade_col,y
    sta $D020
    rts
@end:
    lda #COL_BLACK
    sta $D020
@r: rts
