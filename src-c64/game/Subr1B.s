
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.Subr1B"
; B%=P%
; [OPT pass

; Smart bomb

ExplNoD:
  ldx #<FxEx6
  ldy #>FxEx6
  jsr SoundFx
  ldx #<FxEx7
  ldy #>FxEx7
  jmp SoundFx

; Alien 'injured' FX (needs to be shot more)

ExplNoC:
  ldx #<FxEx4
  ldy #>FxEx4
  jsr SoundFx
  ldx #<FxEx5
  ldy #>FxEx5
  jmp SoundFx

; My ship exploding (Also when Escape pressed)

ExplNoB:
  ldx #<FxEx3
  ldy #>FxEx3
  jsr SoundFx
  ldx #<FxEx5
  ldy #>FxEx5
  jmp SoundFx

; Alien exploding FX

ExplNoise:
  ldx #<FxEx1
  ldy #>FxEx1
ExNo0:
  jsr SoundFx
  ldx #<FxEx2
  ldy #>FxEx2
  jmp SoundFx

FxEx1:
  .word $10
  .word (-13) .bitand $FFFF
  .word 7
  .word 4
FxEx2:
  .word $11
  .word 1
  .word 170
  .word 4

FxEx3:
  .word $10
  .word (-13) .bitand $FFFF
  .word 7
  .word 10

FxEx4:
  .word $10
  .word (-9) .bitand $FFFF
  .word 7
  .word 10
FxEx5:
  .word $11
  .word 1
  .word 200
  .word 10

FxEx6:
  .word $10
  .word (-13) .bitand $FFFF
  .word 7
  .word 14
FxEx7:
  .word $11
  .word 1
  .word 240
  .word 14

MeAlienCol:
  lda ObjSt+0
  bpl MeAlCol5   ; I'm dead
  lsr A
  bcc NoFePro   ; I'm not exploding
MeAlCol5:
  jmp MeAlColEx

NoFePro:
  ldx MaxAlID
MeAlCol0:
  lda ObjSt,X
  bpl MeAlColNo
  lsr A
  bcs MeAlColNo
  lda ObjDestr,X
  bmi MeAlColNo
  lda ObjX,X
  sec
  sbc ObjX+0
  bcs MeAlCol1

  eor #$FF
  adc #1
  cmp ObjXWid,X
  bcs MeAlColNo
  bcc MeAlCol2

MeAlCol1:
  cmp ObjXWid+0
  bcs MeAlColNo

MeAlCol2:
  lda ObjY,X
  sec
  sbc ObjY+0
  bcs MeAlCol3

  eor #$FF
  adc #1
  cmp ObjHei+0
  bcs MeAlColNo

MeAlColYes:
  lda ObjInfo,X
  asl A
  bmi MeAlFeat   ; If non-alien object
  lda Feature
  cmp #11
  beq MeAlCol4
  lda #DDVal
  sta DieDelay   ; Del in game cycles AFTER my ship has been era.
  jsr ExplNoB
  jsr flash_ship   ; C64
  jmp DestrAll   ; Make process.code kill all objs

MeAlCol4:
  sec
  ror ObjDestr,X
  txa
  pha
  ldy ObjGTyp,X
  lda TGTypScore,Y
  jsr AddScr
  jsr ExplNoise
  pla
  tax
  jmp MeAlColNo

MeAlFeat:
  jsr FeatPro
  jmp MeAlColNo

MeAlCol3:
  cmp ObjHei,X
  bcc MeAlColYes

MeAlColNo:
  dex
  bne MeAlCol0

MeAlColEx:
  rts

DoSmart:
  bit Demo
  bmi MeAlColEx
  lda ObjSt+0
  bpl MeAlColEx
  lsr A
  bcs MeAlColEx

  ldx #$FF
  jsr check_key
  bne DoSm0

  bit SmartFlg
  bmi MeAlColEx
  lda smarts
  beq MeAlColEx

  ldx #TotObj-1
DoSm2:
  lda ObjSt,X
  bpl DoSm3
  lsr A
  bcs DoSm3
  lda ObjHits,X
  sbc #9
  bcs DoSm4
  lda #0
DoSm4:
  sta ObjHits,X
  bne DoSm3
  lda #$80
  sta ObjDestr,X
DoSm3:
  dex
  bne DoSm2

  jsr ShowLives
  dec smarts
  jsr ShowLives
  jsr ExplNoD
  jsr flash_smart   ; C64
  lda #$FF
  bmi DoSm1

DoSm0:
  lda #0
DoSm1:
  sta SmartFlg
  rts

; 'FeatPro' A=ObjInfo,X << 1

FeatPro:
  asl A
  bmi MeAlFe2   ; If B5=1, object has been collected already
  lda ObjInfo,X
  ora #$20
  sta ObjInfo,X   ; Set 'collected' bit
  ldy ObjFeat,X
  cpy #8
  beq MeAlFe6   ; If smart bomb

  lda Feature
  sty Feature
  cmp #11
  bne NoCh   ; If not protective shield
  lda #1
  sta ShipInfo   ; Change to 2nd ship!

NoCh:
  cpy #11
  beq MeAlFe5   ; Protective shield
  cpy #10
  beq MeAlFe1   ; 1000pts
  cpy #9
  beq MeAlFe3   ; Xtra life
  cpy #5
  beq MeAlFe8   ; Explosive container
  bne MeAlFe4

MeAlFe6:
  txa
  pha
  lda smarts
  cmp #3
  bcs MeAlFe7
  jsr ShowLives
  inc smarts
  jsr ShowLives
  ldx #<FxXtra
  ldy #>FxXtra
  jsr SoundFx
MeAlFe7:
  pla
  tax

MeAlFe4:
  sec
  ror ObjDestr,X   ; Kill obj
MeAlFe2:
  rts

MeAlFe1:
  lda #$80
  sta ObjSt,X
  lda #48
  sta ObjPat,X   ; 1000 gra init patt
  lda #0
  sta ObjPOff,X
  sta ObjDirCnt,X
  txa
  pha
  lda #100
  jsr AddScr
  pla
  tax
  rts

MeAlFe3:
  lda lives
  cmp #5
  bcs MeAlFe4
  lda #$80
  sta ObjSt,X
  txa
  pha
  jsr ShowLives
  inc lives
  jsr ShowLives
  jsr ShwLiv
  ldx #<FxXtra
  ldy #>FxXtra
  jsr SoundFx
  pla
  tax
  lda #49
  sta ObjPat,X
  lda #0
  sta ObjPOff,X
  sta ObjDirCnt,X
  rts

MeAlFe5:
  lda #2
  sta ShipInfo
  bne MeAlFe4   ; Always

MeAlFe8:
  txa
  pha
  jsr ExplNoB
  jsr flash_ship   ; C64
  jsr DestrAll
  lda #DDVal
  sta DieDelay
  pla
  tax
  rts

FxXtra:
  .word $13
  .word 3
  .word 60
  .word 25

DestrAll:
  ldx #TotObj-1
  lda #$80
DesAl0:
  sta ObjDestr,X
  dex
  bpl DesAl0

  lda #$81
  sta ObjSt+0   ; IMMEDIATELY halt Alien init/processing
  rts

; ]

; PRINT"Subr. 1B   from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%:RETURN
