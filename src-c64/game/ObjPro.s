
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.ObjPro"
; B%=P%
; [OPT pass

TryMe:
  lda VSyncCn2
  beq TryMe0

TryMe1:
  rts

TryMe0:
  jsr controls
  lda Feature
  cmp #2
  bne TryMe2
  lda VSyncMast
  and #3
  beq TryMe2
  lda #0
  sta XIndex
  sta YIndex

TryMe2:
  ldx #1
  stx VSyncCn2
  dex
  stx CurrId
  lda ObjSt+0
  bpl TryMe1   ; Not if I don't exist

; Drop through and process me (ID=0)


; 'ObjectProcess' erases, processes and re-displays a given object
; On Entry  CurrId = ID of object to be processed

; If the object processing wishes to init another alien it must
; set the object's info up and place the corresponding ID in the
; variable 'NewAlID'. If non-zero after 'JSR ActObjPro' then a
; 'put sprite' will be performed using that ID to display the object

ObjectProcess:
  lda #0
  sta NewAlID   ; 0 to indicate that no new object is to be init
  jsr ActObjPro   ; The necessary move code (C64: no erase/re-plot, ObjDraw updates the sprites)
  ldx NewAlID
  beq ObjPrEx   ; If no new object is to be init
  jmp ObjDraw   ; show the new object
ObjPrEx:
  rts

; C64: the BBC erased, moved and re-plotted the object here. The sprites show the object arrays directly:
; this moves the object and then ObjDraw (sprite.s) brings its sprite (and bitmap strip) up to date.
ActObjPro:
  ldx CurrId
  jsr Animate   ; Animate graphic
  ldx CurrId
  lda ObjSt,X
  bpl ObjGone   ; If alien ID has been killed (erase it)

  lda ObjDestr,X
  bpl ObPro1   ; If collision hasn't caused death!
  jsr KillObj   ; Change object into exploding graphic
  jmp ObjShow

ObPro1:
  jsr MoveObject   ; Move object according to pattern data
  lda ObjSt,X
  bpl ObjGone   ; If ID has been killed by pattern prog.

ObjShow:
  ldx CurrId
  jmp ObjDraw

ObjGone:
  ldx CurrId
  jmp ObjErase

Animate:
  lda ObjSt,X
  bpl Anim0
  lda ObjInfo,X
  and #8
  bne Anim0
  dec ObjFrm,X
  bpl Anim0
  lda ObjSt,X
  lsr A
  bcc Anim1   ; If not dying
  lda ObjGTyp,X
  bne Anim1   ; If not exploding graphic

Anim2:
  lda #0
  sta ObjSt,X   ; Remove use of ID
  txa
  beq Anim0   ; If my ID
  dec ActAliens
  rts

Anim1:
  lda ObjNumFrm,X
  sta ObjFrm,X
Anim0:
  rts

; ]

; PRINT"Obj.Proc.  from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%
; RETURN
