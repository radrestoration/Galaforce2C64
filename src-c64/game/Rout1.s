
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.Rout1"
; B%=P%
; [OPT pass

; C64: no keyboard buffer to flush; fx19 (wait for the next frame) and check_key are in hal.s
; C64: flush (the BBC's FX 15) is in sound.s

chkp:
  ldx #$C8

; check_key: in hal.s (X = the BBC's negative INKEY number, returns Z set if that key is down)

xycalc:
  lda #0
  sta temp1+1
  tya
  and #7
  sta temp1
  tya
  lsr A
  lsr A
  lsr A
  tay
  lda rowmap,Y   ; C64: the BBC's 32 character rows onto the C64's 25
  tay
  txa
  and #$FE
  asl A   ; No ROL temp1+1 as X should always be between 0 and 79 on entry
  asl A
  rol temp1+1
  ora temp1
  adc rowlow,Y
  tax
  lda temp1+1
  adc rowhi,Y
xycal0:
  rts

rowlow:
  .repeat 25, n
  .byte <(.lobyte( ScrBase + ( n * $140 ) ))
  .endrepeat

rowhi:
  .repeat 25, n
  .byte <(.hibyte( ScrBase + ( n * $140 ) ))
  .endrepeat

; BBC character row -> C64 character row (text, score, lives, flags). The C64's screen is 25 rows, not 32: rows 0-20 stay where
; they are (the score, the text pages), the rows below are packed up into what is left, and the lives/flags (BBC rows 30-31,
; a flag is two rows high) become the last two rows, 23-24.
rowmap:
  .byte 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16
  .byte 17,18,19,20,20,21,19,21,21,22,22,23,23,23,24

; xycalcG: the same for what moves on the game screen (bullets, bombs): the BBC's 240 lines scaled onto 200 as the sprites are,
; so a shot is in step with the aliens: C64 row = BBC row * 0.8326
xycalcG:
  lda #0
  sta temp1+1
  tya
  and #7
  sta temp1
  tya
  lsr A
  lsr A
  lsr A
  tay
  lda rowmapG,Y
  tay
  txa
  and #$FE
  asl A
  asl A
  rol temp1+1
  ora temp1
  adc rowlow,Y
  tax
  lda temp1+1
  adc rowhi,Y
  rts

rowmapG:
  .byte 0,1,1,2,3,4,4,5,6,7,8,9,10,10,11,12,13,14,15,15,16,17,18,19,20,20,21,22,23,24,24,24

reset:
  jsr spr_reset   ; C64: no sprites, no strips
  ldx #$FF
  stx Feature

  inx
  stx FireDel
  stx SectOff
  stx VSyncCn2
  stx Escape
  stx ActAliens
  stx ActBullets
  stx ActInits
  stx ActAlBombs
  stx DemoCnt
  stx SmartFlg
  stx ShipInfo

  inx
  stx UptoID
  stx MaxAlID
  stx DieDelay

  lda #0
  ldx #TotObj-1
rese0:
  sta ObjSt,X
  dex
  bpl rese0

  ldx #MaxInit-1
rese1:
  sta InitSt,X
  dex
  bpl rese1

  ldx #MaxMyBmb-1
rese2:
  sta MyBmbSt,X
  dex
  bpl rese2

  ldx #MaxAlBmb-1
rese3:
  sta AlBmbSt,X
  dex
  bpl rese3

  lda $D012   ; C64: a raster line for the seed (the BBC used a zero page byte the OS keeps changing)
  sta seed
  eor #$FD
  sta seed+1
  eor #$63
  sta seed+2
  rts

StrtLev:
  .byte 1   ; Default start level
HighestLev:
  .byte 1   ; Default highest level reached (nromally 1)

HardReset:

  ldx StrtLev
  bit Demo
  bpl HrdR0   ; If not in demo mode

  jsr rand
  and #7
  tax
  inx   ; Fudge so between 1 and 8

HrdR0:
  stx level

; Drop through to reset score/lives

ResetInfo:
  ldx #6
  lda #0
ResIn0:
  sta score,X
  dex
  bpl ResIn0
  lda #1
  sta smarts
  lda #3
  sta lives
  lda #0
  jsr SavePlyrB   ; Copy info into player 1 & 2 variable area
  lda #1
  jsr SavePlyrB
  lda #0
  jsr ShwLivB   ; Show 'lives' variable in both Player live positions
  lda #1
  jsr ShwLivB
  jmp ZeroInf   ; Display 0000000 in both score areas

controls:
  ldx #0
  lda Feature
  bne contr5
  inx
contr5:
  stx XIndex
  stx YIndex
  bit Demo
  bpl contr2

  dec DemoCnt
  bpl contr4
  jsr rand
  sta DemoDir
  and #$1F
  sta DemoCnt

contr4:
  ldx #2
  lda DemoDir
  bpl contr3
  dex
contr3:
  stx XIndex
  lda #0
  sta YIndex
  jmp contr0

contr2:
  ; C64: the keys and the joystick together (the BBC had one or the other, chosen with K). Each ROL takes C = pressed.
  ldx #$9E
  jsr check_key
  beq contrL
  ldx #1
  jsr chkjoy
contrL:
  rol XIndex
  ldx #$BD
  jsr check_key
  beq contrR
  ldx #1
  jsr chkjoy2
contrR:
  rol XIndex
  ldx #$B7
  jsr check_key
  beq contrU
  ldx #2
  jsr chkjoy
contrU:
  rol YIndex
  ldx #$97
  jsr check_key
  beq contrD
  ldx #2
  jsr chkjoy2
contrD:
  rol YIndex

contr0:
  ldy Feature
  ldx YIndex
  cpy #3
  bne contr6
  ldx #0   ; Always gets 0 from table
contr6:
  lda TRelY,X
  sta YIndex

  ldx XIndex
  cpy #4
  bne contr7
  ldx #0
contr7:
  lda TRelX,X
  sta XIndex
  rts

TRelX:
  .byte 0
  .byte 1
  .byte <(-1)
  .byte 0
  .byte 0
  .byte <(-1)
  .byte 1
  .byte 0

TRelY:
  .byte 0
  .byte 4
  .byte <(-4)
  .byte 0
  .byte 0
  .byte <(-4)
  .byte 4
  .byte 0

; chkjoy/chkjoy2/RxJoyBut: in hal.s (the C64's joystick is digital)

frame_delay:
  sty temp3
framdel:
  jsr TryStars
  jsr fx19
  dec temp3
  bne framdel
  rts

frame_spc:
  sty temp3
framspc:
  jsr testspc
  beq framsp0
  jsr TryStars
  jsr fx19
  dec temp3
  bne framspc
framsp0:
  rts

testspc:
  ldx #$9D
  jmp check_key

; New RND routine with EOR &FC for 'extra randomness'

rand:
  lda seed
  eor $DC04   ; C64: CIA timer for the 'extra randomness' (the BBC used a zero page byte the OS keeps changing)
  ror seed
  ror seed+1
  adc seed+2
  eor seed+1
  sta seed
  eor seed+2
  cmp seed+1
  inc seed+1
  sta seed+2
  rts

; vdu19, RxJoyBut: in hal.s

; ]

; PRINT"Routine 1  from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%
; RETURN

; DEFFNmkscrlo
; IFpass<6 O%=O%+32:P%=P%+32:=pass
; FORL%=ScrBase TO(ScrBase+31*&140)STEP&140
; [OPT pass
; EQUB L% MOD 256
; ]NEXT
; =pass

; DEFFNmkscrhi
; IFpass<6 O%=O%+32:P%=P%+32:=pass
; FORL%=ScrBase TO(ScrBase+31*&140)STEP&140
; [OPT pass
; EQUB L% DIV 256
; ]NEXT
; =pass
