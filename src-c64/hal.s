;; Part of the Commodore 64 port (by Rad Restoration) of Galaforce 2, (c) Kevin Edwards 1987-2021.
;; Galaforce 2 C64 - what the BBC's operating system and hardware did for the game: keys, joystick, frame timing, colours,
;; start-up. (Included by game.s after the translated game source.)
;;
;; The BBC game calls check_key with X = the key's negative INKEY number (osbyte &81) and tests Z (set = pressed); the joystick
;; through osbyte &80. The same entry points are kept here, so the game code is the BBC's.

COL_BLACK = 0
COL_RED   = 2
COL_BLUE  = 6
COL_WHITE = 1
MATRIX    = $4000
BITMAP    = $6000

.zeropage
ck_code:  .res 1
ck_tmp:   .res 1
kb_last:  .res 1
pal1:     .res 1                  ; the C64 colours of the BBC's logical colours 1 (red in the game), 2 (blue; magenta/green on the pages)
pal2:     .res 1                  ; and 3 (white), and the background (black): the same for the bitmap cells and the sprites
pal3:     .res 1
row_i:    .res 1                  ; hs_colours' loop
row_col:  .res 1                  ; matrix_byte's colour 2
fillp:    .res 2
sz_ntsc:  .res 1                  ; $80 on an NTSC machine: every 6th frame does not count (the game runs at the BBC's 50 Hz)

.segment "BSS"
fire_up:  .res 1

.segment "CODE"

; ---- keys -------------------------------------------------------------------------------------------------------------------
; keycol/keymask (gen/keys.inc, tools/make_keys.py): per BBC negative INKEY number the CIA1 column select ($DC00, active low) and
; the row mask ($DC01) of the C64 key.
.include "gen/keys.inc"

; check_key: X = the BBC key number. Z set if it is down (the BBC returned Y = $FF and the caller did CPY #$FF). X is kept.
check_key:
    lda keycol,x
    beq @special            ; no key of this number in the table
    sta $DC00
    lda $DC01
    eor #$FF
    and keymask,x
    bne @yes
    cpx #$B7                ; up has a third key, the C64's ':'
    bne @n1
    lda #$DF
    ldy #$20
    bne @extra
@n1:
    cpx #$FF                ; and SHIFT a right one
    bne @no
    lda #$BF                ; (column 6, row 4)
    ldy #$10
@extra:
    sta $DC00
    tya
    and $DC01
    beq @yes
@no:
    ldy #0
    beq @done
@yes:
    ldy #$FF
@done:
    lda #$FF
    sta $DC00
    cpy #$FF
    rts
@special:                   ; cursor up = the C64's cursor-down key with SHIFT, cursor down the same without
    cpx #$C6
    beq @cur
    cpx #$D6
    bne @no
@cur:
    lda #$FE
    sta $DC00
    lda $DC01
    and #$80
    bne @no
    stx ck_code
    ldx #$FF                ; SHIFT
    jsr check_key
    beq @shift
    ldx ck_code
    cpx #$D6
    beq @yes
    bne @no
@shift:
    ldx ck_code
    cpx #$C6
    beq @yes
    bne @no

; ---- joystick (port 2) ---------------------------------------------------------------------------------------------------------
; The BBC's analogue stick: chkjoy X=1 is C=1 for left, X=2 for up; chkjoy2 X=1 right, X=2 down (as the key pairs Z,X and :,/).
chkjoy:
    lda #$04                ; left
    cpx #1
    beq joy_test
    lda #$01                ; up
    bne joy_test
chkjoy2:
    lda #$08                ; right
    cpx #1
    beq joy_test
    lda #$02                ; down
    bne joy_test
RxJoyBut:                   ; C=1 if the fire button is down
    lda #$10
joy_test:                   ; A = the stick's bit: C=1 if it is pulled low
    sta ck_tmp
    lda #$FF
    sta $DC00
    lda $DC00
    and ck_tmp
    beq @yes
    clc
    rts
@yes:
    sec
    rts

; spc_or_fire: Z set if SPACE or the joystick's button is down
spc_or_fire:
    jsr RxJoyBut
    bcc @key
    lda #0
    rts
@key:
    jmp testspc

; new_fire: Z set if the button is down and has been seen up since fire_up was cleared (a button still held from the game
; does not start the next one)
new_fire:
    jsr RxJoyBut
    bcs @down
    lda #$80
    sta fire_up
    rts                     ; (Z clear)
@down:
    lda fire_up
    eor #$80
    rts

; ---- the rest of the BBC OS the game calls ------------------------------------------------------------------------------------
fx19:                      ; wait for the next frame
    lda VSyncMast
@w: cmp VSyncMast
    beq @w
    rts

bbc_col:                   ; BBC physical colour -> C64 colour
    .byte 0, 2, 5, 7, 6, 4, 3, 1

vdu19:                     ; X = logical colour, Y = physical colour. Only colour 2 changes: it is the low nibble of the screen matrix.
    cpx #2
    bne @rts
    lda bbc_col,y
    sta pal2
    jmp fill_matrix
@rts:
    rts

oswrch:                    ; only 'reset the palette' (VDU 20) is used
    cmp #20
    bne @rts
    jsr default_palette
    jmp set_palette
@rts:
    rts

; ---- the palette ------------------------------------------------------------------------------------------------------------
; Colour 1 is the high nibble of the screen matrix, colour 2 the low one, colour 3 the colour RAM; the sprites share colour 1 (D025)
; and 3 (D026) and have colour 2 as their own (D027-D02E). Everything the game draws uses the three the same way, so a palette change
; recolours the bitmap and the sprites together.
default_palette:
    lda #COL_RED
    sta pal1
    lda #COL_BLUE
    sta pal2
    lda #COL_WHITE
    sta pal3
    rts

; set_palette: pal1-3 -> the screen matrix, colour RAM, sprites, background
set_palette:
    jsr fill_matrix
    lda pal3
    ldx #0
@c: sta $D800,x
    sta $D900,x
    sta $DA00,x
    sta $DAE8,x
    inx
    bne @c
    lda pal1
    sta $D025
    lda pal3
    sta $D026
    lda #COL_BLACK
    sta $D021
    ; the HUD row: its own colours (colour 3 is all it uses; nothing else draws in it)
    ldx #39
@h: lda hud_cols,x
    sta $D800,x
    dex
    bpl @h
    rts

hud_cols:
    .repeat 14
    .byte 7                  ; the first score: yellow
    .endrepeat
    .repeat 3
    .byte 1                  ; (the ship icon: colour 3 white)
    .endrepeat
    .repeat 6
    .byte 3                  ; the lives: cyan
    .endrepeat
    .repeat 3
    .byte 1
    .endrepeat
    .repeat 14
    .byte 13                 ; the other score: light green
    .endrepeat

; matrix_byte: A = colour 2 -> the screen matrix byte (colour 1 in the high nibble)
matrix_byte:
    sta row_col
    lda pal1
    asl
    asl
    asl
    asl
    ora row_col
    rts

fill_matrix:               ; the whole screen matrix: colour 1 (high nibble), colour 2 (low nibble); the sprites' own colour is colour 2
    lda pal2
    jsr matrix_byte
    ldx #0
@l: sta MATRIX,x
    sta MATRIX + $100,x
    sta MATRIX + $200,x
    sta MATRIX + $2E8,x
    inx
    bne @l
    ldx #7
    lda pal2
@s: sta $D027,x
    dex
    bpl @s
    rts

; Each wave has its own colours (the BBC's were fixed): colours 1, 2 and 3 by (level - 1) mod 8.
; Wave 1's are the original's.
wave_palette:
    lda level
    sec
    sbc #1
    and #7
    tax
    lda wp1,x
    sta pal1
    lda wp2,x
    sta pal2
    lda wp3,x
    sta pal3
    jmp set_palette

wp1:   .byte 2,  5, 8,  10, 13, 4,  7,  14   ; red, green, orange, light red, light green, purple, yellow, light blue
wp2:   .byte 6,  3, 4,  14, 6,  3,  2,  4    ; blue, cyan, purple, light blue, blue, cyan, red, purple
wp3:   .byte 1,  1, 7,  7,  1,  15, 1,  1    ; white, white, yellow, yellow, white, light grey, white, white

mrow_lo: .repeat 25, I
    .byte <(MATRIX + I * 40)
.endrepeat
mrow_hi: .repeat 25, I
    .byte >(MATRIX + I * 40)
.endrepeat

; row_colour: A = cell row, X = colour: that row's colour 2
row_colour:
    tay
    lda mrow_lo,y
    sta fillp
    lda mrow_hi,y
    sta fillp+1
    txa
    jsr matrix_byte
    ldy #39
@c: sta (fillp),y
    dey
    bpl @c
    rts

; the title page: the logo yellow over orange, the credit lines cyan
title_colours:
    lda #4
    ldx #7
    jsr row_colour
    lda #5
    ldx #8
    jsr row_colour
    lda #10
    ldx #3
    jsr row_colour
    lda #12
    ldx #3
    jsr row_colour
    lda #14
    ldx #3
    jmp row_colour

; the high score table: a colour for each rank
hs_colours:
    ldx #5
@l: stx row_i
    lda hs_rows,x
    pha
    lda hs_cols,x
    tax
    pla
    jsr row_colour
    ldx row_i
    dex
    bpl @l
    rts
hs_rows: .byte 8, 10, 12, 14, 16, 18
hs_cols: .byte 7, 15, 8, 13, 3, 14

; osbyte: the calls the game makes for the keyboard. &81 = read a key (the high score name entry): C=0 and X = the ASCII
; code when a new key went down, else C=1 (the BBC timed out).
osbyte:
    cmp #$81
    bne @no
    jsr kb_scan
    bcs @out
    cmp kb_last
    beq @held
    sta kb_last
    tax
    ldy #0
    clc
    rts
@held:
    sec
    rts
@out:                      ; no key down
    lda #0
    sta kb_last
    sec
    rts
@no:
    rts

; kb_scan: C=0 and A = the ASCII of a key that is down (the first found), C=1 if none
kb_scan:
    ldx #0                 ; column
    lda #$FE
    sta ck_tmp
@col:
    lda ck_tmp
    sta $DC00
    lda $DC01
    eor #$FF
    beq @nextcol
    ldy #0
@row:
    lsr
    bcs @found
    iny
    bne @row
@found:
    pha                    ; (the rest of the row's bits are not needed: the first key counts)
    txa
    asl
    asl
    asl
    sty ck_code
    ora ck_code
    tay
    pla
    lda kb_ascii,y
    beq @nextcol
    pha
    lda #$FF
    sta $DC00
    pla
    clc
    rts
@nextcol:
    sec
    rol ck_tmp
    inx
    cpx #8
    bne @col
    lda #$FF
    sta $DC00
    sec
    rts

; ASCII (what the BBC's high score entry understands: a letter, space, return, delete) per C64 matrix position, column*8 + row
kb_ascii:
    .byte $7F,$0D,0,0,0,0,0,0                   ; col 0: DEL RETURN ...
    .byte '3','W','A','4','Z','S','E',0           ; col 1
    .byte '5','R','D','6','C','F','T','X'         ; col 2
    .byte '7','Y','G','8','B','H','U','V'         ; col 3
    .byte '9','I','J','0','M','K','O','N'         ; col 4
    .byte '+','P','L','-','.',':','@',','         ; col 5
    .byte 0,'*',';',0,0,'=',0,'/'                 ; col 6
    .byte '1',0,0,'2',' ',0,'Q',0                 ; col 7

; bbcmask: A = a text colour byte of the BBC ($88 white, $80 blue (colour 2), $08 red (colour 1), $00 black) -> the first
; pixel in C64 multicolour bits
bbcmask:
    cmp #$88
    beq @w
    cmp #$80
    beq @b
    cmp #$08
    beq @r
    lda #0
    rts
@w: lda #$C0
    rts
@b: lda #$80
    rts
@r: lda #$40
    rts

; ---- the digits graphic ----------------------------------------------------------------------------------------------------------
DigGra:
.incbin "gen/Digits.bin"

; ---- start-up ---------------------------------------------------------------------------------------------------------------------
c64start:
    sei
    cld
    ldx #$FF
    txs
    lda #0                 ; the BBC's start-up cleared its workspace: our zero page, and $0300-$07FF (the variables)
    tax
@z: sta $00,x
    sta $0300,x
    sta $0400,x
    sta $0500,x
    sta $0600,x
    sta $0700,x
    inx
    bne @z
    lda #$2F               ; (the processor port: $00/$01 were cleared too)
    sta $00
    lda #$35
    sta $01
    lda #$7F
    sta $DC0D              ; no CIA interrupts: no KERNAL keyboard scan behind our own
    sta $DD0D
    lda $DC0D
    lda $DD0D
    lda $DD00              ; VIC bank 1: $4000-$7FFF
    and #$FC
    ora #$02
    sta $DD00
    lda #$08               ; matrix $4000, bitmap $6000
    sta $D018
    lda #$3B
    sta $D011
    lda #$18               ; multicolour
    sta $D016
    lda #0
    sta $D020
    sta $D021
    jsr default_palette
    jsr set_palette        ; (matrix, colour RAM)
    lda #<BITMAP           ; clear the bitmap (and the bytes below it the stars use)
    sta fillp
    lda #>BITMAP
    sta fillp+1
    ldx #32
    ldy #0
    tya
@b: sta (fillp),y
    iny
    bne @b
    inc fillp+1
    dex
    bne @b
    jsr detect_ntsc
    jsr spr_init
    jmp start

; detect_ntsc: a PAL machine's raster counts to line 311, an NTSC one's stops at 261/262. Watch it for a few frames.
detect_ntsc:
    ldx #0
    stx sz_ntsc
    ldy #$30                ; (about 5 frames)
@o: ldx #0
@l: lda $D011
    bpl @lo                 ; raster line < 256
    lda $D012
    cmp #$10                ; a line >= 272: only PAL has them
    bcs @pal
@lo:
    dex
    bne @l
    dey
    bne @o
    lda #$80                ; none seen in about 4 frames: NTSC
    sta sz_ntsc
@pal:
    rts
