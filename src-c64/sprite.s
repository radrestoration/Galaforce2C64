;; Part of the Commodore 64 port (by Rad Restoration) of Galaforce 2, (c) Kevin Edwards 1987-2021.
;; Galaforce 2 C64 - the display of the game objects: hardware sprites from a Y-sorted raster-interrupt multiplexer (the engine
;; of Galaforce 1's SPRMUX.asm: 7 sprites for the aliens, sprite 7 the ship), plus a one-byte-wide strip in the bitmap for the
;; 13-14 pixel wide BBC graphics (tools/make_c64gfx.py).
;;
;; The BBC game erased and re-plotted an object each time it processed it. Here the game code is the BBC's and only calls
;;   ObjDraw  (X = object id)  after it has moved an object: that works out the object's sprite (shape, hardware X, Y) and
;;                             strip(s) from ObjX/ObjY/ObjGra/ObjFrm, XORs the old strip out of the bitmap and the new one in
;;   ObjErase (X = object id)  when the object is gone
;;   spr_frame                 once a pass of the game loop: sorts the sprites and hands the list to the interrupt, then waits for
;;                             the next frame
;; Sprite entries: entry e = object id (the object's first 16 lines), or TotObj + id for the second 16 lines of a 32-line boss
;; part. The ship (id 0) is not in the multiplexer: sprite 7, set up by ObjDraw and written by the interrupt at the top of a frame.
;;
;; Coordinates: the game keeps BBC coordinates. ObjX is in 2-pixel units, ObjX-XExcess = the screen column; the sprite goes at
;; hardware X = 24 + 4*(ObjX-40) + 2*SPRX. ObjY is the bottom line of the object on the BBC's 240-line play area; the C64's is 200
;; lines, the object is placed by ymap[ObjY] (the mapped bottom line) but keeps its size.

.include "gen/gfx.inc"

SXC_A         = $C000        ; strip_xor's unrolled routines (made at start-up in the RAM at $C000-$CFFF)
SXC_B         = $C800
SPR_PTRS      = $43F8
SPR_N         = 7            ; sprites for the multiplexer (0-6); sprite 7 is the ship
SPR_ENTRIES   = 2 * TotObj   ; entries: id, and TotObj + id for the second half of a boss part
SPR_BUF       = 40           ; objects the multiplexer lists carry (a frame's worth; the rest are dropped, the lowest first)
SPR_TOP_LINE  = 30
SPR_RETOP_MAX = 42           ; the latest line the top interrupt may be re-run at (the first sprite is at line 50 or later)
SPR_VBLANK_LINE = 251        ; the bottom of the screen: the strips in the bitmap are updated from here to the sprite list swap
SPR_MUSIC_LINE = 8           ; the 'vsync' interrupt (frame counters, music): after the last sprite of a frame, before the next top
SPR_DONE_LINES = 17          ; lines from a sprite's Y to the line after its 16 lines of data
SPR_HC        = 3            ; lines one handler run is assumed to take
SPR_DMA_END   = 22           ; first line a sprite's Y may match again (its DMA runs 21 lines)
SHIP_LEAD     = 64           ; lines before the ship's first line from which its strip and sprite must not start to change: the change
                             ; (erase, ship_mask, plot, move) must be over before the beam reaches the sprite, whatever the interrupts and the
                             ; VIC-II's own cycle use make of it
SPR_YOFF      = 50           ; sprite Y of the first screen line
SPR_YMAX      = SPR_YOFF + 199

.zeropage
sz_front:      .res 1        ; 0 or SPR_BUF: base of the buffer the IRQ reads
sz_fcount:     .res 1
sz_bcount:     .res 1
sz_back_ready: .res 1
sz_nn:         .res 1        ; entries in nl
sz_flp:        .res 1        ; $80: the strips are not up to date yet
sz_fl0:        .res 1        ; VSyncMast when they last were
sz_tick:       .res 1        ; $80: this frame is a 'vsync': the music runs (after the next sprite interrupt is set up)
sz_bbase:      .res 1
sz_phase:      .res 1
sz_sp:         .res 1        ; sprite to program next
sz_ix:         .res 1        ; index (in the front buffer's arrays) of the next object to program
sz_end:        .res 1        ; index just past the front buffer's last object
sz_ncount:     .res 1
sz_oc:         .res 1
sz_oi:         .res 1
sz_key:        .res 1
sz_keyy:       .res 1
sz_rw:         .res 1
sz_ty:         .res 1
sz_tmp2:       .res 1
sz_wy:         .res 1        ; index in the back buffer of the next object
sz_ship_on:    .res 1        ; $80 while the ship sprite is shown, else 0
sz_ship_x:     .res 1
sz_ship_xh:    .res 1        ; $80 if the ship's hardware X has its 9th bit
sz_ship_y:     .res 1
sz_ship_ptr:   .res 1
sz_new_on:     .res 1        ; the ship as this pass has it: shown by strip_flush at the moment its strip changes
sz_new_x:      .res 1
sz_new_xh:     .res 1
sz_new_y:      .res 1
sz_new_ptr:    .res 1
sz_d010:       .res 1        ; the interrupt's: $D010 being made up
sz_last:       .res 1        ; spr_build
sz_low:        .res 1        ; flush_window: strips may be changed from this raster line on ...
sz_stop:       .res 1        ; ... but not between these two (the beam is drawing the ship)
sz_sbot:       .res 1
; ObjDraw work
od_id:         .res 1
od_ent:        .res 1
od_chunk:      .res 1
od_xl:         .res 1
od_xh:         .res 1
od_top:        .res 1        ; mapped top line + 32 (so it is never negative)
od_par:        .res 1
od_cp:         .res 1
; strip_xor
sx_src:        .res 2
sx_dst:        .res 2
sx_col:        .res 1
sx_tp:         .res 1        ; top line + 32
sx_rows:       .res 1
sx_cnt:        .res 1
; ship_mask
sm_data:       .res 1        ; the strip byte in hand
sm_mask:       .res 1
sm_row:        .res 1        ; row of the strip
sm_line:       .res 1        ; line within the character cell
sz_ncnt:       .res 1
sz_vb:         .res 1        ; set by the interrupt at the start of the vertical blank (line 251)
sz_v0:         .res 1
dn:            .res 1        ; entries on the dirty list

.segment "BSS"
ship_buf:      .res 16       ; ship_mask: what the ship's strip XORs in

.segment "SPRTAB"
; --- per entry state (BSS, in the VIC bank above the shapes) ---
sr_y:      .res SPR_ENTRIES      ; hardware Y
sr_xlo:    .res SPR_ENTRIES
sr_xhi:    .res SPR_ENTRIES
sr_ptr:    .res SPR_ENTRIES
s_idx:     .res SPR_ENTRIES      ; entries in Y order, kept from frame to frame
s_vld:     .res SPR_ENTRIES      ; 0 = not shown, 1 = shown and not yet in the list, 2 = in the list
st_slo:    .res SPR_ENTRIES      ; the strip plotted in the bitmap: where its data is, column, top line + 32, rows (0 = none)
st_shi:    .res SPR_ENTRIES
st_col:    .res SPR_ENTRIES
st_tp:     .res SPR_ENTRIES
st_rows:   .res SPR_ENTRIES
pn_slo:    .res SPR_ENTRIES      ; the strip to plot next (spr_frame does it in the vertical blank, when the sprite list swaps)
pn_shi:    .res SPR_ENTRIES
pn_col:    .res SPR_ENTRIES
pn_tp:     .res SPR_ENTRIES
pn_rows:   .res SPR_ENTRIES
s_dirty:   .res SPR_ENTRIES
nl:        .res SPR_ENTRIES      ; entries that became visible since the list was built (they go at the end of it)
dl:        .res SPR_ENTRIES      ; the dirty list: entries whose strip has to be brought up to date
so_ysp:    .res 2*SPR_BUF
so_x:      .res 2*SPR_BUF
so_xhi:    .res 2*SPR_BUF
so_ptr:    .res 2*SPR_BUF
so_irq:    .res 2*SPR_BUF
sxb_lo:    .res 201              ; strip_xor: the block of each line in SXC_A (SXC_B: $800 on)
sxb_hi:    .res 201
sp_lo:     .res GFX_COUNT*2      ; per chunk and parity: the strip's data address (the empty top rows skipped)
sp_hi:     .res GFX_COUNT*2
sp_ptr:    .res GFX_COUNT*2      ; per chunk and parity: the sprite pointer
s_shift:   .res SPR_ENTRIES      ; how far the multiplexer moved the sprite down: its strip goes the same way

.segment "STRIPS"
strips: .incbin "gen/strips.bin"      ; in the VIC bank behind the shapes: room is short below $4000

.segment "RODATA"

; SpGra.asm: graphic type -> index of its first graphic (the BBC's graphic table, here gfx_ctab + the shapes)
TGTypConv:
    .byte 0, 12, 14, 16, 18, 20, 22, 24, 26, 28, 30, 32, 34, 36, 38, 42, 44, 46, 50, 52, 54, 56


strip_lo: .repeat GFX_COUNT, I
    .byte <(strips + 32 * I)
.endrepeat
strip_hi: .repeat GFX_COUNT, I
    .byte >(strips + 32 * I)
.endrepeat

; the large lookup tables go with the data behind the sprite shapes: room is short below $4000
.segment "DATA"
; BBC bottom line -> C64 bottom line: the BBC's play area is 240 lines (0-239), the C64's 200
spr_ymap:
.repeat 256, I
    .byte (I * 199) / 239
.endrepeat

; hardware X of ObjX, before the shape's own offset: 24 + 4 * (ObjX - 40), signed 16 bits
x4_lo: .repeat 256, I
    .byte <(24 + 4 * (I - XExcess))
.endrepeat
x4_hi: .repeat 256, I
    .byte <(((24 + 4 * (I - XExcess) + 1024) >> 8) - 4)
.endrepeat
; the strip's bitmap column of ObjX: ((ObjX - 40) >> 1) + 3, $FF if it is not on the screen
col_tab: .repeat 256, I
    .if ((I - XExcess + 128) >> 1) - 64 + 3 >= 0 .and ((I - XExcess + 128) >> 1) - 64 + 3 < 40
    .byte ((I - XExcess + 128) >> 1) - 64 + 3
    .else
    .byte $FF
    .endif
.endrepeat
.segment "RODATA"

spr_enmask: .byte 0,1,3,7,15,31,63,127,255
spr_bitm:   .byte 1,2,4,8,16,32,64,128
spr_bitn:   .byte $FE,$FD,$FB,$F7,$EF,$DF,$BF,$7F

.segment "SPRITES"
.incbin "gen/shapes.bin"

.segment "CODE"

; ---- ObjDraw: X = object id. Brings the object's sprite entries and strips up to date. ------------------------------------------
ObjDraw:
    stx od_id
    lda ObjSt,x
    bmi @alive
    jmp ObjErase
@alive:
    ; the graphic: chunk = gfx_ctab[ObjGra + ObjFrm]; an odd ObjX uses the shifted shape
    lda ObjGra,x
    clc
    adc ObjFrm,x
    tay
    lda gfx_ctab,y
    sta od_chunk
    lda ObjX,x
    and #1
    sta od_par
    ; hardware X = 24 + 4 * (ObjX - 40) + 2 * SPRX (9 bits, signed): the first part from a table
    ldy ObjX,x
    ldx od_chunk
    lda gfx_sprx,x
    asl
    clc
    adc x4_lo,y
    sta od_xl
    lda x4_hi,y
    adc #0
    sta od_xh
    ; the mapped bottom line, and the top line of the first chunk
    ldx od_id
    ldy ObjY,x
    lda spr_ymap,y
    sta od_top              ; bottom line
    lda ObjHei,x
    sec
    sbc #1                  ; height-1
    sta sz_tmp2
    lda od_top
    clc
    adc #32                 ; top line + 32 ...
    sec
    sbc sz_tmp2             ; ... = bottom + 32 - (height-1)
    sta od_top              ; (>= 1: bottom >= 0, height <= 32)
    ; the first chunk -> entry id
    lda od_id
    sta od_ent
    jsr od_entry
    ; a 32-line object: the second chunk, 16 lines lower
    ldx od_id
    lda ObjHei,x
    cmp #32
    bne od_one
    inc od_chunk
    lda od_top
    clc
    adc #16
    sta od_top
    lda od_id
    clc
    adc #TotObj
    sta od_ent
    jsr od_entry
od_one:
    rts

; od_entry: the entry od_ent shows chunk od_chunk with its top line od_top (+32), X = od_xh:od_xl (the hardware X of the object's
; first sprite column, parity od_par).
od_entry:
    ldy od_ent              ; (Y stays the entry all the way through)
    ; hidden if off the left of the screen (hardware X < 0), or its top is below the screen
    lda od_xh
    bmi @hide
    lda od_top              ; the top line + 32
    cmp #200 + 32
    bcc oe_topok            ; (a top above the first line is fine: the border hides it)
@hide:
    jmp oe_hide
oe_topok:
    ; the sprite entry
    adc #SPR_YOFF - 32      ; (carry clear)
    sta sr_y,y
    lda od_xl
    sta sr_xlo,y
    lda od_xh
    sta sr_xhi,y
    lda od_chunk            ; chunk * 2 + parity: the index of the shape and of the strip's data
    asl
    ora od_par
    sta od_cp
    tax
    lda sp_ptr,x
    sta sr_ptr,y
    lda s_vld,y
    bne :+
    lda #1
    sta s_vld,y
    cpy #0                  ; (the ship is sprite 7, never in the multiplexer's list: there it would be drawn twice, the second
    beq :+                  ; copy a frame behind the first, and take one of the aliens' sprites)
    ldx sz_nn               ; (a new entry: spr_build puts it in the list)
    tya
    sta nl,x
    inc sz_nn
:   ; the strip: the one to show from now on, plotted by strip_flush
    ldx od_chunk
    lda gfx_srows,x
    beq pend_none
    ; its bitmap column: (x >> 1) + 3, x = the signed screen column (a table: 255 = off the screen)
    ldx od_id
    lda ObjX,x
    tax
    lda col_tab,x
    bmi pend_none
    sta pn_col,y
    ldx od_chunk
    lda gfx_srows,x
    sta pn_rows,y
    lda od_top              ; the first row that is not empty
    clc
    adc gfx_srow0,x
    sta pn_tp,y
    ldx od_cp               ; the strip's data, the empty top rows skipped
    lda sp_lo,x
    sta pn_slo,y
    lda sp_hi,x
    sta pn_shi,y
mark_dirty:                 ; Y = the entry
    lda s_dirty,y
    bne @d
    lda #1
    sta s_dirty,y
    ldx dn
    tya
    sta dl,x
    inc dn
@d: rts

pend_none:                  ; Y = the entry
    lda #0
    sta pn_rows,y
    beq mark_dirty

oe_hide:
    ldy od_ent
    lda #0
    sta s_vld,y
    jmp pend_none

; strip_erase: XOR the strip of entry Y out of the bitmap (it was plotted), if it has one
strip_erase:
    lda st_rows,y
    beq @no
    sta sx_rows
    lda st_slo,y
    sta sx_src
    lda st_shi,y
    sta sx_src+1
    lda st_col,y
    sta sx_col
    lda st_tp,y
    sta sx_tp
    lda #0
    sta st_rows,y
    cpy #0                  ; the ship: what went in was ship_buf (ship_mask), so that comes out
    bne :+
    lda #<ship_buf
    sta sx_src
    lda #>ship_buf
    sta sx_src+1
:   jmp strip_xor
@no:
    rts

; strip_flush: bring every dirty entry's strip in the bitmap up to date (erase the old one, plot the new one)
strip_flush:
    ldy #0                  ; the ship first, and its sprite moved at once: the two halves must never be seen apart (it is at the
    jsr flush_one           ; bottom of the screen, so this is long before the beam gets there)
    jsr ship_show
@lp:
    ldx dn
    beq @out
    dex
    stx dn
    ldy dl,x
    jsr flush_one
    jmp @lp
@out:
    rts

; flush_one: Y = the entry
flush_one:
    lda #0
    sta s_dirty,y
    sty od_ent
    lda pn_rows,y           ; unchanged? (the same strip in the same place): nothing to do
    cmp st_rows,y
    bne @chg
    lda pn_slo,y
    cmp st_slo,y
    bne @chg
    lda pn_shi,y
    cmp st_shi,y
    bne @chg
    lda pn_col,y
    cmp st_col,y
    bne @chg
    lda pn_tp,y
    clc
    adc s_shift,y
    cmp st_tp,y
    beq @out
@chg:
    jsr strip_erase
    ldy od_ent
    lda pn_rows,y
    beq @out
    sta st_rows,y
    sta sx_rows
    lda pn_slo,y
    sta st_slo,y
    sta sx_src
    lda pn_shi,y
    sta st_shi,y
    sta sx_src+1
    lda pn_col,y
    sta st_col,y
    sta sx_col
    lda pn_tp,y
    clc
    adc s_shift,y
    sta st_tp,y
    sta sx_tp
    cpy #0
    bne :+
    jsr ship_mask
:   jsr strip_xor
@out:
    rts

; ship_mask: the ship is at the bottom, over the level flags and lives, which a plain XOR would mix with its right edge (the
; edge turned blue or vanished there, though the sprite beside it covers them). So make ship_buf, the bytes to XOR in for the
; strip to come out solid: (bitmap AND the strip's pixels) EOR strip. XORing the same bytes again takes it away, whatever else
; was XORed there meanwhile. In: sx_src, sx_rows, sx_col, sx_tp (kept, sx_src now ship_buf).
ship_mask:
    lda sx_tp
    sec
    sbc #32
    pha
    and #7
    sta sm_line
    pla
    lsr
    lsr
    lsr                     ; character row: its cell is at $6000 + row * 320 + column * 8
    sta sm_row
    lsr
    lsr
    clc
    adc sm_row
    adc #$60
    sta sx_dst+1
    lda sm_row
    and #3
    lsr
    ror
    ror
    sta sx_dst
    lda sx_col
    cmp #32                 ; columns 32 up: column * 8 is a page further
    bcc :+
    inc sx_dst+1
:   asl
    asl
    asl
    clc
    adc sx_dst
    sta sx_dst
    bcc :+
    inc sx_dst+1
:   lda #0
    sta sm_row
@row:
    ldy sm_row
    lda (sx_src),y
    sta sm_data
    lsr
    ora sm_data
    and #$55                ; one bit per pixel that is not black ...
    sta sm_mask
    asl
    ora sm_mask             ; ... both bits
    ldy sm_line
    and (sx_dst),y
    eor sm_data
    ldy sm_row
    sta ship_buf,y
    inc sm_line
    lda sm_line
    cmp #8
    bne :+
    lda #0
    sta sm_line
    lda sx_dst              ; the cell below
    clc
    adc #<320
    sta sx_dst
    lda sx_dst+1
    adc #>320
    sta sx_dst+1
:   inc sm_row
    lda sm_row
    cmp sx_rows
    bne @row
    lda #<ship_buf
    sta sx_src
    lda #>ship_buf
    sta sx_src+1
    rts

; ship_show: sprite 7 takes the values spr_ship_take noted (now, and from the top interrupt on every frame after)
ship_show:
    php
    sei                     ; ($D010 and $D015 are shared with the multiplexer's interrupts)
    lda sz_new_on
    sta sz_ship_on
    bne @on
    lda $D015
    and #$7F
    sta $D015
    plp
    rts
@on:
    lda sz_new_x
    sta sz_ship_x
    sta $D00E
    lda sz_new_y
    sta sz_ship_y
    sta $D00F
    lda sz_new_ptr
    sta sz_ship_ptr
    sta SPR_PTRS+7
    lda sz_new_xh
    sta sz_ship_xh
    lda $D010
    and #$7F
    ora sz_ship_xh
    sta $D010
    lda $D015
    ora #$80
    sta $D015
    plp
    rts

; ---- ObjErase: X = object id. The object has gone. -----------------------------------------------------------------------------
ObjErase:
    stx od_id
    stx od_ent
    jsr oe_hide
    ldx od_id
    beq @ship               ; (the ship has no second half)
    txa
    clc
    adc #TotObj
    sta od_ent
    jmp oe_hide
@ship:
    rts

; ---- strip_xor: XOR sx_rows bytes of strip data (sx_src) into bitmap byte column sx_col from line sx_tp-32 downwards ------------
strip_xor:
    lda sx_tp
    sec
    sbc #32 + 8             ; the score row (lines 0-7) is left alone: a strip over the digits would be XORed out again after the digit
    bcs @pos                ; was redrawn, which leaves holes in it (the BBC's window starts at line 8 too)
    ; the top is above line 8: skip its rows from there up
    eor #$FF
    clc
    adc #1
    sta sz_tmp2
    lda sx_rows
    sec
    sbc sz_tmp2
    bcc @no
    beq @no
    sta sx_cnt
    lda sx_src
    clc
    adc sz_tmp2
    sta sx_src
    bcc @st
    inc sx_src+1
@st:
    lda #8
    jmp @go
@no:
    rts
@pos:
    clc
    adc #8
    cmp #200
    bcs @no
    sta sz_tmp2             ; line
    lda #200
    sec
    sbc sz_tmp2
    cmp sx_rows
    bcc @lim
    lda sx_rows
@lim:
    sta sx_cnt
    lda sz_tmp2
; The plotting is an unrolled routine made at start-up (strip_gen) with one 9-byte block per bitmap line, one copy for the columns
; 0-31 and one for 32-39:       lda (sx_src),y / eor LINE,x / sta LINE,x / iny        (X = (column and 31) * 8, Y = row of data)
; It is entered at the first line's block and stopped by an RTS put (for the call) over the block after the last line: no per-cell
; address arithmetic at all.
@go:                        ; A = first line (8-199), sx_cnt rows
    tay
    ldx sx_col
    lda sxc_pg,x
    sta sz_tmp2
    clc
    adc sxb_hi,y
    sta @call+2
    lda sxb_lo,y
    sta @call+1
    tya
    clc
    adc sx_cnt              ; the line after the last one (<= 200: no carry)
    tay
    lda sxb_lo,y
    sta sx_dst
    lda sxb_hi,y
    adc sz_tmp2
    sta sx_dst+1
    ldy #0
    lda #$60                ; RTS
    sta (sx_dst),y
    lda sxc_x,x
    tax
@call:
    jsr $FFFF
    ldy #0
    lda #$B1                ; lda (zp),y back
    sta (sx_dst),y
    rts
strip_xor_end:

; ---- the ship (id 0): sprite 7 ------------------------------------------------------------------------------------------------
; ObjDraw for id 0 goes through the same entry code: entry 0 is simply not in the multiplexer; spr_ship_take copies it to the
; values the interrupt writes to sprite 7 at the top of the frame.
spr_ship_take:
    lda sz_back_ready       ; a released list not swapped in yet: it and its ship stay as they are
    bne @done
    lda s_vld
    beq @off
    lda sr_y
    sta sz_new_y
    lda sr_xlo
    sta sz_new_x
    lda sr_xhi
    lsr                     ; 9th bit -> carry -> bit 7
    lda #0
    ror
    sta sz_new_xh
    lda sr_ptr
    sta sz_new_ptr
    lda #$80
@off:
    sta sz_new_on
@done:
    rts

sxc_x:  .repeat 40, I
    .byte (I & 31) * 8
.endrepeat
sxc_pg: .repeat 40, I
    .byte (I / 32) * >(SXC_B - SXC_A)
.endrepeat

; strip_gen: makes the two unrolled routines of strip_xor and the table of their blocks
strip_gen:
    lda #<SXC_A
    sta sx_dst
    lda #>SXC_A
    sta sx_dst+1
    lda #<$6000
    sta sx_src              ; here: the bitmap address of the line in column 0
    lda #>$6000
    sta sx_src+1
    ldx #0
@line:
    lda sx_dst
    sta sxb_lo,x
    sta fillp
    lda sx_dst+1
    sta sxb_hi,x
    clc
    adc #>(SXC_B - SXC_A)
    sta fillp+1
    cpx #200
    beq @end
    ldy #0
    lda #$B1                ; lda (sx_src),y
    jsr @both
    lda #<sx_src
    jsr @both
    lda #$5D                ; eor abs,x
    jsr @both
    jsr @addr
    lda #$9D                ; sta abs,x
    jsr @both
    jsr @addr
    lda #$C8                ; iny
    jsr @both
    lda sx_dst
    clc
    adc #9
    sta sx_dst
    bcc :+
    inc sx_dst+1
:   txa
    and #7
    cmp #7
    beq @cell
    inc sx_src
    bne @next
    inc sx_src+1
    bne @next
@cell:
    lda sx_src
    clc
    adc #<313
    sta sx_src
    lda sx_src+1
    adc #>313
    sta sx_src+1
@next:
    inx
    jmp @line
@end:                       ; line 200: only ever the place of the temporary RTS (so it holds what that puts back)
    ldy #0
    lda #$B1
    jmp @both
@addr:                      ; the line's address (column 0 / column 32)
    lda sx_src
    jsr @both
    lda sx_src+1
    sta (sx_dst),y
    clc
    adc #1
    sta (fillp),y
    iny
    rts
@both:
    sta (sx_dst),y
    sta (fillp),y
    iny
    rts

; ---- spr_init: once, at start-up. Takes over the raster interrupt. ------------------------------------------------------------
spr_init:
    sei
    lda #<spr_irq
    sta $FFFE
    lda #>spr_irq
    sta $FFFF
    lda #<spr_nmi
    sta $FFFA
    lda #>spr_nmi
    sta $FFFB
    lda #$FF
    sta $D01C               ; multicolour
    lda #0
    sta $D01B               ; in front of the bitmap
    sta $D017
    sta $D01D
    sta $D010
    sta $D015
    lda #COL_RED
    sta $D025
    lda #COL_WHITE
    sta $D026
    ldx #7
@c: lda #COL_BLUE
    sta $D027,x
    dex
    bpl @c
    ldx #GFX_COUNT - 1      ; the strips' data addresses per chunk and parity
@sp:
    txa
    asl
    tay
    lda strip_lo,x
    clc
    adc gfx_srow0,x
    sta sp_lo,y
    lda strip_hi,x
    adc #0
    sta sp_hi,y
    lda strip_lo,x
    clc
    adc #16
    adc gfx_srow0,x
    sta sp_lo+1,y
    lda strip_hi,x
    adc #0
    sta sp_hi+1,y
    txa                     ; the sprite pointers: the shape for even X, the one for odd X
    clc
    adc #$10
    sta sp_ptr,y
    lda gfx_oddshape,x
    clc
    adc #$10
    sta sp_ptr+1,y
    dex
    bpl @sp
    lda #0                  ; the tables are not in the file: at power-up they hold whatever the RAM does (spr_reset would
    ldy #SPR_ENTRIES-1      ; take 'strips' that were never plotted out of the bitmap)
@z: sta st_rows,y
    sta s_shift,y
    sta pn_rows,y
    sta s_vld,y
    sta s_dirty,y
    dey
    bpl @z
    jsr strip_gen           ; (before anything calls strip_xor)
    jsr spr_reset
    lda #SPR_TOP_LINE
    sta $D012
    lda $D011
    and #$7F
    sta $D011
    lda #1
    sta $D019
    sta $D01A
    cli
    rts

spr_nmi:
    rti

; spr_reset: no objects on screen (title, high scores, a new game). Takes the strips out of the bitmap.
spr_reset:
    lda #0
    sta sz_ship_on
    sta sz_new_on
    sta $D015
    sta dn
    sta sz_nn
    ldy #SPR_ENTRIES-1
@l: sty od_ent
    jsr strip_erase
    ldy od_ent
    lda #0
    sta s_vld,y
    sta s_shift,y
    sta pn_rows,y
    sta s_dirty,y
    dey
    bpl @l
    lda #0
    sta sz_front
    sta sz_fcount
    sta sz_bcount
    sta sz_back_ready
    sta sz_phase
    sta sz_ncount
    rts

; spr_frame: once per pass of the game loop: the ship's values, the sorted sprite list for the next frame; the strips in the bitmap
; are brought up to date (strip_flush) when the beam is in the blank, which may be later than the end of the pass: the pass
; waits for the 'vsync' (the BBC's 50 Hz, every frame on a PAL machine, 5 of 6 on NTSC) and flushes when the blank comes if it
; has not yet. A pass that runs a little long no longer loses a whole frame to wait for the blank: the game loop goes on and the
; next pass's state is what the flush shows. The new list is only released to the interrupt (which swaps at line 30) once the
; strips match it.
spr_frame:
    jsr spr_ship_take
    lda sz_back_ready       ; a list released but not yet swapped in: leave list and strips alone this pass (the next one catches up)
    bne spr_wait
    jsr spr_build
    jsr flush_window
    lda #$80
    sta sz_flp              ; the strips are due
spr_wait:
    jsr spr_present
    lda VSyncMast
    sec
    sbc sz_v0               ; the ticks that have come since the last pass was released
    beq spr_wait
    cmp #4
    bcc @ok
    lda VSyncMast           ; (a long delay: do not try to make up more than 2 ticks)
    sec
    sbc #3
    sta sz_v0
@ok:
    inc sz_v0               ; one tick per pass: after a slow pass the next ones follow at once until the game is back at 50 Hz
    jsr spr_present         ; (the 'vsync' is at line 8: the blank is still on)
spr_frame_done:
    rts

; flush_window: after spr_build, the raster lines at which the strips may be brought up to date (see spr_present)
flush_window:
    lda #0
    sta sz_low              ; here: the lowest line + 32 after any strip that changes, old place or new
    ldx dn
    beq @ship
@l: dex
    ldy dl,x
    beq @n                  ; (the ship: its own rule)
    lda st_rows,y
    beq @new
    clc
    adc st_tp,y
    bcs @max
    cmp sz_low
    bcc @new
    sta sz_low
@new:
    lda pn_rows,y
    beq @n
    clc
    adc pn_tp,y
    bcs @max
    adc s_shift,y
    bcs @max
    cmp sz_low
    bcc @n
    sta sz_low
@n: txa
    bne @l
    beq @ship
@max:
    lda #$FF
    sta sz_low
@ship:
    lda sz_low              ; line + 32 -> raster line (first line = 50)
    clc
    adc #SPR_YOFF - 32
    bcc :+
    lda #$FF
:   sta sz_low
    lda #$FF                ; no ship: nothing to avoid
    sta sz_stop
    sta sz_sbot
    lda sz_ship_on
    and sz_new_on
    beq @done
    lda sz_ship_y           ; the ship, old place and new: from SHIP_LEAD lines above (the time its change takes) to its last line
    cmp sz_new_y
    bcc :+
    lda sz_new_y
:   sec
    sbc #SHIP_LEAD
    sta sz_stop
    lda sz_ship_y
    cmp sz_new_y
    bcs :+
    lda sz_new_y
:   clc
    adc #SPR_DONE_LINES
    bcc :+
    lda #$FF
:   sta sz_sbot
@done:
    rts

; spr_present: bring the strips up to date if they are due and the beam is in the blank (lines 251 .. 28), or below every strip that
; changes, or they have waited 3 frames
spr_present:
    bit sz_flp
    bpl sp_rts
    bit $D011               ; the raster line's bit 8 (PAL lines 256-311): in the blank
    bmi @go
    lda $D012
    cmp #251
    bcs @go
    cmp #29
    bcc @go
    cmp sz_low              ; on the screen: once the beam is below every strip that changes (what it has passed it will show
    bcc @late               ; new together with the sprites, which swap at the top of the next frame) and not on the ship
    cmp sz_stop
    bcc @go
    cmp sz_sbot
    bcs @go
@late:
    lda VSyncMast           ; too late for this frame: the strips come at the next blank (or now if that is 3 frames away)
    sec
    sbc sz_fl0
    cmp #3
    bcc sp_rts
    lda $D012               ; (even then not while the beam is on the ship)
    cmp sz_stop
    bcc @go
    cmp sz_sbot
    bcc sp_rts
@go:
    jsr strip_flush
    lda #1
    sta sz_back_ready       ; strips and list belong together: the interrupt may swap in the list now
spr_released:
    bit $D011               ; the interrupt swaps the list in at line 30: if the beam is already past it but the first sprite
    bmi @done               ; (line 50) is not due yet, run that interrupt again now
    lda $D012
    cmp #SPR_TOP_LINE
    bcc @done
    cmp #SPR_RETOP_MAX
    bcs @done
    php
    sei
    lda #0
    sta sz_phase
    lda $D012
    clc
    adc #2
    sta $D012
    plp
@done:
    lda #0
    sta sz_flp
    lda VSyncMast
    sta sz_fl0
sp_rts:
    rts

; ---- spr_build: the objects' entries -> the sorted list the interrupt reads (from G1) ---------------------------------------------
spr_build:
    lda #0
    sta sz_back_ready       ; the buffer being written is no longer ready: a swap now must keep the front one
    ; One pass makes the list in Y order: last frame's order first (it is nearly sorted), the entries still shown, then the new
    ; ones (nl); each is put in its place as it comes (sb_ins: an insertion sort, equal Y keeps its order).
    ldy #0                  ; read position
    sty sz_oc               ; entries in the list
    sty sz_last             ; the Y of the list's last entry
sb_cmp:
    cpy sz_ncount
    bcs sb_cdone
    ldx s_idx,y
    iny
    lda s_vld,x
    beq sb_cmp              ; gone
    lda sr_y,x
    cmp sz_last
    bcc sb_out              ; out of order
    sta sz_last             ; in order (almost always): it goes on the end
    lda #2
    sta s_vld,x
    txa
    ldx sz_oc
    sta s_idx,x
    inc sz_oc
    jmp sb_cmp
sb_out:
    sty sz_oi
    jsr sb_ins
    ldy sz_oi
    jmp sb_cmp
sb_cdone:
    ; entries not in the list yet (new, or back in range: the interrupt-free list nl)
    ldy #0                  ; read
    sty sz_tmp2             ; kept for the next pass (no room in the list)
sb_app:
    cpy sz_nn
    bcs sb_adone
    ldx nl,y
    iny
    lda s_vld,x
    cmp #1
    bne sb_app              ; (hidden again, or already in the list)
    lda sz_oc
    cmp #SPR_BUF
    bcs sb_keep             ; the list is full: try again next time
    sty sz_oi
    jsr sb_ins
    ldy sz_oi
    jmp sb_app
sb_keep:
    txa
    ldx sz_tmp2
    sta nl,x
    inc sz_tmp2
    jmp sb_app
sb_adone:
    lda sz_tmp2
    sta sz_nn
    lda sz_oc
    sta sz_ncount

    ; final Y (moved down where the sprite or the handler would not be ready), in rank order, into the back buffer.
    ; An object is never earlier than the one before it (that keeps the IRQ chain in order). From the 8th object on it re-uses the
    ; sprite of the one SPR_N before it, so it may not start before that sprite's DMA is over and not before the previous handler
    ; has finished. Anything that would start below SPR_YMAX is dropped.
    lda sz_front
    eor #SPR_BUF
    sta sz_bbase
    ; the first SPR_N: programmed at the top of the frame, so no constraints - in Y order they go as they are
    tay                     ; where the next object goes in the buffer
    ldx #0                  ; input rank = objects placed
sb_f7:
    cpx sz_ncount
    bcs sb_f7end
    cpx #SPR_N
    bcs sb_rest
    stx sz_oi
    lda s_idx,x
    tax
    lda sr_y,x
    cmp #SPR_YMAX+1
    bcs sb_f7stop           ; (this one and all after it are below the screen)
    sta so_ysp,y
    lda s_shift,x
    beq @s0
    lda #0
    jsr sb_shifted
@s0:
    lda #0
    sta so_irq,y
    lda sr_xlo,x
    sta so_x,y
    lda sr_xhi,x
    sta so_xhi,y
    lda sr_ptr,x
    sta so_ptr,y
    iny
    ldx sz_oi
    inx
    bne sb_f7
sb_f7stop:
    ldx sz_oi
sb_f7end:
    stx sz_oc
    jmp sb_filled
sb_rest:
    sty sz_wy
    stx sz_oc               ; objects placed
    stx sz_oi               ; input rank
sb_fl:
    ldx sz_oi
    cpx sz_ncount
    bcs sb_filled
    inc sz_oi
    ldy s_idx,x
    sty sz_rw               ; the entry
    lda sr_y,y              ; its own Y
    ldy sz_wy
    ldx sz_oc
    cmp so_ysp-1,y
    bcs sb_fs1
    lda so_ysp-1,y          ; not earlier than the object before
sb_fs1:
    sta sz_ty
    lda so_ysp-SPR_N,y      ; Y of the object that used this sprite last
    clc
    adc #SPR_DMA_END
    bcs sb_fdrop
    sta sz_tmp2
    lda so_irq-1,y          ; the line of the previous handler
    clc
    adc #SPR_HC*2+1
    bcs sb_fdrop
    cmp sz_tmp2
    bcs sb_fs3
    lda sz_tmp2
sb_fs3:
    cmp sz_ty
    bcs sb_fs2
    lda sz_ty               ; (the earliest line is not later than where it is: it stays)
sb_fs2:
    cmp #SPR_YMAX+1
    bcs sb_fdrop
    sta so_ysp,y
    sta sz_ty
    sec                     ; its handler: SPR_HC + 1 lines before its Y
    sbc #SPR_HC+1
    sta so_irq,y
    ldx sz_rw
    lda so_ysp,y            ; moved down by this much: the strip has to follow
    sec
    sbc sr_y,x
    cmp s_shift,x
    beq @s1
    jsr sb_shifted
@s1:
    lda sr_xlo,x
    sta so_x,y
    lda sr_xhi,x
    sta so_xhi,y
    lda sr_ptr,x
    sta so_ptr,y
    inc sz_oc
    inc sz_wy
sb_fdrop:
    jmp sb_fl
sb_filled:
    lda sz_oc
    sta sz_bcount
    rts                     ; (spr_present releases the list once the strips are up to date)

; sb_shifted: entry X is now shown A lines lower than its place: note it and have strip_flush move its strip. X and Y kept.
sb_shifted:
    sta s_shift,x
    lda s_dirty,x
    bne @d
    lda #1
    sta s_dirty,x
    sty sz_tmp2
    ldy dn
    txa
    sta dl,y
    inc dn
    ldy sz_tmp2
@d: rts

; sb_ins: X = an entry: marks it listed and puts it into s_idx[0 .. sz_oc) by its Y (after those with the same Y)
sb_ins:
    lda #2
    sta s_vld,x
    stx sz_key
    lda sr_y,x
    sta sz_keyy
    ldx sz_oc               ; the hole
    inc sz_oc
    cpx #0
    beq @put
@sh:
    ldy s_idx-1,x
    lda sz_keyy
    cmp sr_y,y
    bcs @put
    tya                     ; move the greater one up
    sta s_idx,x
    dex
    bne @sh
@put:
    lda sz_key
    sta s_idx,x
    rts

; SPR_PROGRAM: X = index of the object, sz_sp = the sprite. A macro (used in two places), to save the call and return.
.macro SPR_PROGRAM
.local lo, st
    lda sz_sp
    asl
    tay
    lda so_ysp,x
    sta $D001,y
    lda so_x,x
    sta $D000,y
    ldy sz_sp
    lda so_xhi,x
    beq lo
    lda $D010
    ora spr_bitm,y
    bne st
lo: lda $D010
    and spr_bitn,y
st: sta $D010
    lda so_ptr,x
    sta SPR_PTRS,y
.endmacro

; ---- raster interrupt ----------------------------------------------------------------------------------------------------------
spr_irq:
    pha
    txa
    pha
    tya
    pha
    cld
    lda #1
    sta $D019
    lda sz_phase
    beq si_top
    cmp #3
    bne @p2
    lda #1                  ; phase 3 (line 251): the vertical blank starts
    sta sz_vb
    lda #2
    sta sz_phase
    lda #SPR_MUSIC_LINE
    sta $D012
    jmp si_out
@p2:
    cmp #2
    bne si_chainj
    ; phase 2 (line SPR_MUSIC_LINE): the 'vsync': the BBC's Event routine
    lda sz_ntsc             ; NTSC: 60 frames a second, the BBC's game runs at 50: every 6th frame is not a 'vsync'
    bpl @tick
    inc sz_ncnt
    lda sz_ncnt
    cmp #6
    bcc @tick
    lda #0
    sta sz_ncnt
    beq @b
@tick:
    inc VSyncMast           ; global, continuous frame counter
    jsr flash_tick
    lda #$80
    sta sz_tick
    lda VSyncCnt
    beq @a
    dec VSyncCnt
@a: lda VSyncCn2
    beq @b
    dec VSyncCn2
@b: lda #0
    sta sz_phase
    lda #SPR_TOP_LINE
    sta $D012
    bit sz_tick
    bpl @nt
    lsr sz_tick
    cli                     ; the music takes up to a few thousand cycles: the sprite interrupt (line 30) nests in it
    jsr music_tick
    sei
@nt:
    jmp si_out
si_chainj:
    jmp si_chain

si_top:
    lda sz_back_ready
    beq si_nosw
    lda sz_front
    eor #SPR_BUF
    sta sz_front
    lda sz_bcount
    sta sz_fcount
    lda #0
    sta sz_back_ready
si_nosw:
    ldx sz_fcount
    cpx #SPR_N+1
    bcc :+
    ldx #SPR_N
:   lda spr_enmask,x
    ora sz_ship_on
    sta $D015
    lda sz_ship_ptr         ; the ship: sprite 7 (its pointer every frame)
    sta SPR_PTRS+7
    lda sz_ship_x
    sta $D00E
    lda sz_ship_y
    sta $D00F
    ; the first SPR_N objects of the list: unrolled, sprite K from object K, entered at the block of the last one there is
    lda sz_front
    clc
    adc sz_fcount
    sta sz_end
    lda sz_ship_xh
    sta sz_d010             ; the 9th X bits of all eight, written once at the end
    ldy sz_fcount
    cpy #SPR_N
    bcc :+
    ldy #SPR_N
:   ldx sz_front
    lda si_ent_hi,y
    pha
    lda si_ent_lo,y
    pha
    rts

si_ent_lo: .byte <(si_p_none-1)
.repeat SPR_N, K
    .byte <(.ident(.sprintf("si_p%d", K))-1)
.endrepeat
si_ent_hi: .byte >(si_p_none-1)
.repeat SPR_N, K
    .byte >(.ident(.sprintf("si_p%d", K))-1)
.endrepeat

.macro SPR_TOP K
.local lo
    lda so_ysp+(K),x
    sta $D001+2*(K)
    lda so_x+(K),x
    sta $D000+2*(K)
    lda so_ptr+(K),x
    sta SPR_PTRS+(K)
    lda so_xhi+(K),x
    beq lo
    lda sz_d010
    ora #(1 << (K))
    sta sz_d010
lo:
.endmacro

.repeat SPR_N, J
.ident(.sprintf("si_p%d", SPR_N-1-J)):
    SPR_TOP SPR_N-1-J
.endrepeat
si_p_none:
    lda sz_d010
    sta $D010
    lda sz_fcount
    cmp #SPR_N+1
    bcs si_more
    jmp si_cdone            ; nothing more to multiplex
si_more:
    lda sz_front
    clc
    adc #SPR_N
    sta sz_ix
    lda #0
    sta sz_sp
    lda #1
    sta sz_phase
    ldx sz_ix               ; (the first SPR_N objects are done: it is the 8th)
    lda so_irq,x
    sta $D012
    jmp si_out

si_chain:
si_cl:
    ldx sz_ix
    SPR_PROGRAM
    inc sz_sp
    lda sz_sp
    cmp #SPR_N
    bcc :+
    lda #0
    sta sz_sp
:   inc sz_ix
    ldx sz_ix
    cpx sz_end
    bcs si_cdone
    lda $D012               ; already due (or within 2 lines of it): do it now rather than risk missing the line
    clc
    adc #2
    cmp so_irq,x
    bcs si_cl
    lda so_irq,x
    sta $D012
    jmp si_out
si_cdone:                   ; the next IRQ is the start of the vertical blank, then the 'vsync', then the top
    lda #3
    sta sz_phase
    lda #SPR_VBLANK_LINE
    sta $D012
si_out:
    pla
    tay
    pla
    tax
    pla
    rti
