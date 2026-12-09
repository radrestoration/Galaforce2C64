
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.Subr1"
; B%=P%
; [OPT pass

DispHead:
  jsr title
  ldy #0
  jsr pstring
  lda #<TxPort   ; C64: the port's credit under Kevin's (XORed on and off with the rest of the page)
  sta temp3
  lda #>TxPort
  sta temp3+1
  jmp pst6

pgamovr:
  ldy #6
  jsr pstring
  ldy #4
  jmp pstring

title:
  lda #0
  sta temp4+1
  lda #$0A   ; C64 pixel packing: the BBC's $30 (colour 2 in the right pixel pair)
  sta temp5
  ldx #6
  ldy #32
  jsr xycalc
  sta temp2+1
  stx temp2
  ldx #6
  ldy #40
  jsr xycalc
  sta temp3+1
  stx temp3

tit0:
  ldx temp4+1
  lda BigName,X
  bmi tit6
  sta temp1
  asl A
  asl A
  clc
  adc temp1
  tax
  lda #5
  sta temp4

tit1:
  lda SpCharSet,X
  sta temp1
  lda #4
  sta temp1+1
  ldy #0

tit2:
  lsr temp1
  bcc tit3
  lda temp5
  eor (temp2),Y
  sta (temp2),Y
  iny
  lda temp5
  eor (temp2),Y
  sta (temp2),Y
  dey
tit3:
  lda #8
  and temp1
  beq tit4
  lda temp5
  eor (temp3),Y
  sta (temp3),Y
  iny
  lda temp5
  eor (temp3),Y
  sta (temp3),Y
  dey
tit4:
  iny
  iny
  dec temp1+1
  bne tit2
  jsr titrig
  inx
  dec temp4
  bne tit1
  jsr titrig
  inc temp4+1
  bne tit0

titrig:
  lda temp5
  eor #($A0 .bitxor $0A)   ; (the BBC's $C0 EOR $30)
  sta temp5
  cmp #$A0
  bne tit6
  lda temp2
  adc #7
  sta temp2
  bcc tit5   ; C=1
  inc temp2+1
tit5:
  lda temp3
  clc
  adc #8
  sta temp3
  bcc tit6
  inc temp3+1
tit6:
  rts

BigName:
; OPT FNmyascii2("GALAFORCE")
base = 55;
  .byte <('G'- base), <('A'- base), <('L'- base), <('A'- base), <('F'- base), <('O'- base), <('R'- base), <('C'- base), <('E'- base)
  .byte 38
  .byte <('2' - '0')
  .byte $FF

ProcessMyBombs:
  ldx #MaxMyBmb-1
PrMyB0:
  lda MyBmbSt,X
  bmi PrMyB1
PrMyB2:
  dex
  bpl PrMyB0
  jmp PrMyB4

PrMyB1:
  jsr PlotBull
  lda MyBmbY,X
  sec
  sbc #8
  cmp #8
  bcc PrMyB3
  ldy Feature
  cpy #7
  bne PrFasFir   ; If not fast fire
  sec
  sbc #8
  cmp #8
  bcc PrMyB3

PrFasFir:
  sta MyBmbY,X
  jsr PlotBull
  jmp PrMyB2

PrMyB3:
  dec ActBullets
  lda #0
  sta MyBmbSt,X
  beq PrMyB2

PlotBull:
  stx temp2   ; Save X
  ; C64: xycalcG inline, for a bullet (its Y is always a multiple of 8)
  lda MyBmbY,X
  lsr A
  lsr A
  lsr A
  tay
  lda rowmapG,Y
  tay
  lda MyBmbX,X
  sec
  sbc #XExcess
  and #$FE
  asl A
  asl A         ; C = the offset's 9th bit
  sta temp1
  lda rowhi,Y
  adc #0
  sta temp1+1
  lda temp1
  clc
  adc rowlow,Y
  sta temp1
  bcc PlBulAd
  inc temp1+1
PlBulAd:
  lda MyBmbX,X
  lsr A
  bcs PlBul0

  ldy #7
  lda (temp1),Y
  eor #BG_A
  sta (temp1),Y
  dey
  lda (temp1),Y
  eor #BG_B
  sta (temp1),Y
  dey
  lda (temp1),Y
  eor #BG_A
  sta (temp1),Y
  dey
  lda (temp1),Y
  eor #BG_A
  sta (temp1),Y
  dey
  lda (temp1),Y
  eor #BG_A
  sta (temp1),Y
  dey
  lda (temp1),Y
  eor #BG_A
  sta (temp1),Y
  dey
  lda (temp1),Y
  eor #BG_A
  sta (temp1),Y
  dey
  lda (temp1),Y
  eor #BG_A
  sta (temp1),Y
  rts

PlBul0:
  ldy #$F
  lda (temp1),Y
  eor #BGO_A
  sta (temp1),Y
  dey
  lda (temp1),Y
  eor #BGO_B
  sta (temp1),Y
  dey
  lda (temp1),Y
  eor #BGO_A
  sta (temp1),Y
  dey
  lda (temp1),Y
  eor #BGO_A
  sta (temp1),Y
  dey
  lda (temp1),Y
  eor #BGO_A
  sta (temp1),Y
  dey
  lda (temp1),Y
  eor #BGO_A
  sta (temp1),Y
  dey
  lda (temp1),Y
  eor #BGO_A
  sta (temp1),Y
  dey
  lda (temp1),Y
  eor #BGO_A
  sta (temp1),Y
  ldy #6
  lda #1
  eor (temp1),Y
  sta (temp1),Y
  rts

PrMyB4:
  lda ObjSt+0
  bpl PrMyBEx
  lsr A
  bcs PrMyBEx
  ldx Feature
  dex
  beq PrMyBEx   ; No fire

  bit Demo
  bmi PrMyBDem   ; Always fire
  jsr RxJoyBut   ; C64: the joystick's button or RETURN, no keyboard/joystick option
  bcs PrMyBDem
  ldx #$B6
  jsr check_key   ; Return
  bne PrMyB5

PrMyBDem:
  lda FireDel
  beq PrMyB6
  dec FireDel

PrMyBEx:
  rts

PrMyB5:
  lda #0
  beq PrMyB9   ; Always

PrMyB6:
  lda ShipInfo
  cmp #1
  bcs PrMyB10
  lda Feature
  cmp #6
  beq PrMyB10   ; Lots of fire
  lda ActBullets
  cmp #9
  bcs PrMyBEx   ; Was 3!

PrMyB10:
  ldx #MaxMyBmb-1
PrMyB7:
  lda MyBmbSt,X
  bpl PrMyB8
  dex
  bpl PrMyB7
  rts

PrMyB8:
  inc ActBullets
  lda #$80
  sta MyBmbSt,X
  lda ObjX+0
  clc
  adc #2
  sta MyBmbX,X
  lda ObjY+0
  sbc #22
  and #$F8
  sta MyBmbY,X
  jsr PlotBull
  ldx #<FxFire
  ldy #>FxFire
  jsr SoundFx
  lda #2

PrMyB9:
  sta FireDel
  rts

FxFire:
  .word $12
  .word 2
  .word 60
  .word 4

; C64: the bullet's graphic (was $22 $22 $22 $22 $22 $22 $07 $22 / $88 ... $0C $88: BBC bytes, converted to C64 multicolour) as equates, so
; PlotBull can XOR immediates
BG_A = $0C
BG_B = $15
BGO_A = $C0
BGO_B = $50
BullGra:
  .byte BG_A, BG_A, BG_A, BG_A, BG_A, BG_A, BG_B, BG_A
BullGra0:
  .byte BGO_A, BGO_A, BGO_A, BGO_A, BGO_A, BGO_A, BGO_B, BGO_A

BullAlienCol:
  ; C64: the aliens a bullet in the air can hit (alive, not exploding, not destroyed, not immune: the tests below; and in reach of the
  ; bullets' columns) are chained once (BuNext: from the highest id down, 0 = end, BuNext+0 = the first) and each bullet walks that
  ; chain instead of every alien; the chain is made again after every hit, so the outcome is the BBC's
  jsr bu_ok     ; BuUse = $80: use the chain ($00 if there is no bullet)
BuAlCoS:
  ldx #MaxMyBmb-1
BuAlCo0:
  lda MyBmbSt,X
  bmi BuAlCB
  jmp BuAlCo2

BuAlCB:
  bit BuUse
  bpl BuAlCB1
  ldy BuNext   ; the first alien that can be hit
  bne BuFud0
  jmp BuAlCo2
BuAlCB1:
  ldy MaxAlID
BuAlCo1:
  lda ObjSt,Y
  bpl BuFud1
  lsr A
  bcs BuFud1
  lda ObjDestr,Y
  bmi BuFud1
  lda ObjInfo,Y
  lsr A
  bcc BuFud0

BuFud1:
  jmp BuAlCo3

BuFud0:
  lda ObjX,Y
  clc
  sbc MyBmbX,X
  bcc BuAlCo4   ; ObjX < BmbX
  bne BuFud1   ; No X collision
  beq BuAlCo6

BuAlCo4:
  eor #$FF
  adc #1
  cmp ObjXWid,Y
  bcs BuFud1   ; No X collision

BuAlCo6:
  lda ObjY,Y
  sec
  sbc MyBmbY,X
  bcs BuAlCo5   ; ObjY >= BmbY

  eor #$FF
  adc #1
  cmp #8
  bcs BuFud1   ; No Y collision
  bcc BuAlCo7   ; collision

BuAlCo5:
  cmp ObjHei,Y
  bcs BuFud1   ; No Y collision

BuAlCo7:
  dec ActBullets
  lda #0
  sta MyBmbSt,X
  stx temp5
  sty temp5+1   ; Save X,Y
  jsr PlotBull   ; Erase bull
  ldx temp5+1   ; X = 'Obj..' ID (no DEC abs,Y)
  lda ObjInfo,X
  and #$F7
  sta ObjInfo,X
  dec ObjHits,X
  beq BuAlCoA   ; Alien dead
  jsr ExplNoC
  jmp BuAlCo8

BuAlCoA:
  ldy temp5+1
  lda ObjInfo,Y
  bpl BuAlCo9   ; Not a special feature alien
  ldx #1
  stx ShipInfo   ; Tell processing to change my ship

BuAlCo9:
  asl A
  bpl BuAlCoB
  ldx temp5+1
  jsr FeatPro
  ldx temp5
  ldy temp5+1
  jmp BuAlCoC

BuAlCoB:
  lda #$80
  sta ObjDestr,Y   ; kill ID
  lda #$81
  sta ObjSt,Y   ; Change status to 'exploding' immediately!

BuAlCoC:
  ldx ObjGTyp,Y
  lda TGTypScore,X
  jsr AddScr
  jsr ExplNoise

BuAlCo8:
  bit BuUse
  bpl BuAlCo8a
  jsr bu_ok   ; C64: the hit changed that alien's state (and, for a feature object, perhaps others')
BuAlCo8a:
  ldx temp5   ; Restore X with Bullet ID (Y no longer req'd)
  bpl BuAlCo2   ; Goes to outer loop as X bomb ID is dead!

BuAlCo3:
  bit BuUse
  bpl BuAlCo3a
  lda BuNext,Y   ; C64: the next alien that can be hit
  tay
  beq BuAlCo2
  jmp BuFud0
BuAlCo3a:
  dey
  beq BuAlCo2
  jmp BuAlCo1
BuAlCo2:
  dex
  bmi BuAlCo10   ; branch
  jmp BuAlCo0
BuAlCo10:
  rts

; bu_ok: chain the aliens that BullAlienCol's tests let a bullet hit: BuNext+0 = the highest id, BuNext,id = the next lower, 0 = the end
bu_ok:
  lda #$FF      ; the bullets' columns: lowest and highest
  sta BuMin
  lda #0
  sta BuMax
  sta BuUse
  ldx #MaxMyBmb-1
BuOkB:
  lda MyBmbSt,X
  bpl BuOkB2
  lda #$80
  sta BuUse
  lda MyBmbX,X
  cmp BuMin
  bcs BuOkB1
  sta BuMin
BuOkB1:
  cmp BuMax
  bcc BuOkB2
  sta BuMax
BuOkB2:
  dex
  bpl BuOkB
  bit BuUse
  bpl BuOkRts
  ; a bullet at column b can only hit an alien with ObjX <= b + 1 and ObjX + ObjXWid >= b + 1 (the tests in BullAlienCol)
  inc BuMin     ; = lowest + 1 (bullets are far from 255)
  inc BuMax     ; = highest + 1
  ldx #0        ; the last one chained
  ldy MaxAlID
BuOk0:
  lda ObjX,Y
  cmp BuMax
  beq BuOk1
  bcs BuOkNo    ; right of them all
BuOk1:
  clc
  adc ObjXWid,Y
  bcs BuOk2
  cmp BuMin
  bcc BuOkNo    ; left of them all
BuOk2:
  lda ObjSt,Y
  bpl BuOkNo
  lsr A
  bcs BuOkNo
  lda ObjDestr,Y
  bmi BuOkNo
  lda ObjInfo,Y
  lsr A
  bcs BuOkNo
  tya
  sta BuNext,X
  tax
BuOkNo:
  dey
  bne BuOk0
  lda #0
  sta BuNext,X
BuOkRts:
  rts

.segment "BSS"
BuNext: .res MaxAlien+1
BuMin:  .res 1
BuMax:  .res 1
BuUse:  .res 1
.segment "CODE"

; ]

; PRINT"Subr. 1    from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%:RETURN

; DEF FNmyascii2(oldasc$)
; IF pass>4 O%=O%+LEN(oldasc$):P%=P%+LEN(oldasc$):=pass
; FORL%=1TOLEN(oldasc$)
; ?(O%+L%-1)=ASC(MID$(oldasc$,L%,1))-55
; NEXT
; O%=O%+LEN(oldasc$):P%=P%+LEN(oldasc$)
; =pass
