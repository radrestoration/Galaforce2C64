
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.High"
; B%=P%
; [OPT pass

; This routine handles a 6 entry high score where the names are 16 chars.
; long and the score is 7 chars.
; Format is  0000000ABCDEFGHIJKLMNOP for each entry

ti23:
  .byte 0
  .byte 23
  .byte 46
  .byte 69
  .byte 92
  .byte 115

; See if score if good enough for a new high score

hig:
  bit Demo
  bmi higex   ; Ignore high score check in demo mode
  ldx #0
  stx temp2   ; Entry counter
hig0:
  ldy ti23,X
  sty temp2+1   ; Offset start for current entry 0,23,46..
  dey
  ldx #$FF
hig1:
  iny
  inx
  cpx #7
  beq hig3
  lda score,X
  clc
  adc #'0'-32   ; Convert to my ascii
  cmp HSBase,Y
  beq hig1
  bcc hig2
  bne hig3
hig2:
  inc temp2
  ldx temp2   ; Next entry
  cpx #6
  bcc hig0
higex:
  rts   ; score not in high score table, so exit

; Shuffle names down from the new entry position so that the new
; entry can be inserted

hig3:
  lda temp2
  pha   ; Save entry number (0-5) on stack for input routine
  cmp #5
  beq hig5   ; Don't shuffle down if last entry in table
  ldy #5*23   ; point to 1st byte of last entry, the DEY will then adjust ok!
hig4:
  dey
  lda HSBase,Y
  sta HSBase+23,Y   ; Copy names up memory 1 entry
  cpy temp2+1   ; Has start of source offset been copied and reached yet?
  bne hig4

; Copy the new score into the table at the correct position and then
; fill the name field with space characters

hig5:
  ldy temp2+1   ; Read start offset for current entry
  tya
  pha   ; Save start offset for current entry (used by input routine)
  ldx #0
hig6:
  lda #' '-32   ; My ascii for space
  cpx #7
  bcs hig7   ; Branch if accesing the name field
  lda score,X
  clc
  adc #'0'-32   ; Convert score value into my ascii digits
hig7:
  sta HSBase,Y
  iny
  inx
  cpx #23
  bcc hig6

  ldy #12
  jsr pstring   ; 'A NEW HIGH SCORE!'
  jsr phi   ; Display the high score table
  ldy #25
  jsr frame_delay   ; Short delay after tune/time to release space

  pla
  sta LoopA   ; Save start offset for new entry
  pla
  asl A
  asl A
  asl A
  asl A   ; entry value (0-5) times 16
  adc #8*8   ; Add offset to Y position for input
  sta TxEntry+1
  sta TxEnt0+1
  sta TxEnt1+1
  sta TxChar+1
  ldx #28
  stx TxChar   ; Set up position of input char!

  ldx #$FF
  jsr kbdonof   ; Turn kbd irqs on again
  lda #21
  ldx #0
  jsr osbyte   ; Flush kbd buffer only!
  ldy #28
  jsr PlayTune
  jsr pitcur   ; Put on cursor
  lda #0
  sta LoopB   ; Next free name counter
  beq gtn0   ; Always

gtn1:
; LDA #7 JSR oswrch
gtn2:
  stx LoopA
  sty LoopB
gtn0:
  jsr TryStars
  lda #202
  ldx #$20
  ldy #0
  jsr osbyte   ; Caps Lock on/Shift Lock off
  lda #$7E
  jsr osbyte   ; Clear escape condition
  lda #$81
  ldx #1
  ldy #0
  jsr osbyte   ; Get character
  bcs gtn0   ; If time-out or escape detected
  txa   ; Put ascii value of key into A
  ldx LoopA   ; Offset from 'HSBase' for next input character
  ldy LoopB   ; Next free name counter (0-15) if 16 can only delete/return

  cmp #$D
  beq gtnex   ; Return has ended input
  cmp #$7F
  beq gtn3   ; If delete pressed

  cpy #16
  beq gtn1   ; Name 'full', can only press delete or return
  cmp #'Z'+1
  bcs gtn1   ; Beep, invalid char
  sbc #' '-1   ; Subtract ASC " " for my ascii, with fudge because c=0
  bcc gtn1   ; Beep, invalid char
  sta HSBase+7,X   ; Save in table in the name field, NOT in the score part!
  jsr pitcur   ; Erase cursor
  lda HSBase+7,X   ; Restore input character
  sta TxChar+3   ; Save in 'pstring' character position
  jsr pit   ; Print new character

  lda TxChar
  clc
  adc #3
  sta TxChar   ; Move right 6 (3*2) pixels
  lda TxChar+1
  eor #2
  sta TxChar+1
  jsr pitcur   ; Put cursor on
  inx
  iny   ; Increase pointer and counter
  bpl gtn2   ; always

gtn3:
  cpy #0
  beq gtn1   ; Can't delete when no characters entered
  jsr pitcur   ; Erase cursor
  lda TxChar
  sec
  sbc #3
  sta TxChar   ; Move left 6 (3*2) pixels
  lda TxChar+1
  eor #2
  sta TxChar+1
  dex   ; 'HSBase' offset back to last character
  lda HSBase+7,X
  sta TxChar+3   ; Read last char and put in 'pstring' block
  jsr pit   ; Erase last character
  lda #' '-32
  sta HSBase+7,X   ; Put space into erased character place
  jsr pitcur   ; Put cursor on
  dey
  jmp gtn2   ; Branch won't reach!

pitcur:
  lda #'-'-32
  sta TxChar+3   ; Put on cursor
pit:
  txa
  pha
  tya
  pha
  ldy #10
  jsr pstring
  pla
  tay
  pla
  tax
  rts

gtnex:
  ldy #20
  jsr frame_delay
  jsr pitcur   ; Erase cursor
  ldy #12
  jsr pstring   ; Erase 'A NEW HIGH SCORE!'
  jsr phi   ; Erase high score table
  ldx #0   ; Value to disable kbd

kbdonof:
  lda #178
  ldy #0
  jmp osbyte   ; FX 178 disables KBD irqs

phi:
  ldy #8*8
  sty TxEntry+1
  sty TxEnt0+1
  sty TxEnt1+1
  ldx #0
  stx LoopA   ; Entry counter

phi0:
  txa
  clc
  adc #'1'-32   ; Make 0,1,2.. into my ascii chars 1,2,3
  sta TxEntry+3
  ldy ti23,X
  ldx #0
phi1:
  lda HSBase,Y
  sta TxEnt0+3,X
  iny
  inx
  cpx #7
  bcc phi1
  ldx #0
phi2:
  lda HSBase,Y
  sta TxEnt1+3,X
  iny
  inx
  cpx #16
  bcc phi2
  ldy #8
  jsr pstring
  lda TxEntry+1
  clc
  adc #16   ; Down two character rows
  sta TxEntry+1
  sta TxEnt0+1
  sta TxEnt1+1
  inc LoopA
  ldx LoopA
  cpx #6
  bcc phi0
  rts

; ]

; PRINT"High       from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%
; RETURN
