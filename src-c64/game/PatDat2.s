
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.PatDat2"
; B%=P%
; [OPT pass

PtD21:
  .byte 14
  .byte $50
  .byte 2
  .byte $31
  .byte 2
  .byte $22
  .byte 2
  .byte $2
  .byte 2
  .byte $A2
  .byte 2
  .byte $B1
  .byte 14
  .byte $D0
  .byte <(ToDie)

PtD22:
  .byte 7
  .byte $14
  .byte 2
  .byte $23
  .byte 2
  .byte $32
  .byte 2
  .byte $31
  .byte 1
  .byte $30
  .byte 2
  .byte $40
  .byte 2
  .byte $49
  .byte 2
  .byte $3A
  .byte 11
  .byte $2B
  .byte <(ToDie)

PtD23:
  .byte <(ToFor)
  .byte 3
  .byte 5
  .byte $C1
  .byte 4
  .byte $B1
  .byte 3
  .byte $A1
  .byte 2
  .byte $91
  .byte 2
  .byte $1
  .byte 2
  .byte $11
  .byte 3
  .byte $21
  .byte 4
  .byte $31
  .byte 5
  .byte $41
  .byte <(ToNext)
  .byte <(ToDie)

PtD24:
  .byte 18
  .byte $C2
  .byte 1
  .byte $C0
  .byte 1
  .byte $C9
  .byte 4
  .byte $CA
  .byte <(ToFor)
  .byte 40
  .byte 4
  .byte 0
  .byte <(ToInitA)
  .byte 25
  .byte 4
  .byte 4
  .byte $B
  .byte 4
  .byte 0
  .byte <(ToInitA)
  .byte 25
  .byte 4
  .byte 4
  .byte 3
  .byte <(ToNext)
  .byte <(ToDie)

PtD25:
  .byte 12
  .byte $23
  .byte 1
  .byte $32
  .byte 1
  .byte $31
  .byte 1
  .byte $30
  .byte 1
  .byte $39
  .byte 1
  .byte $3A
  .byte 10
  .byte $2B
  .byte 8
  .byte $1C
  .byte <(ToDie)

PtD26:
  .byte 4
  .byte 4
  .byte <(ToFor)
  .byte 8
  .byte 16
  .byte 3
  .byte 5
  .byte 2
  .byte 4
  .byte 1
  .byte 2
  .byte 0
  .byte 16
  .byte $B
  .byte 5
  .byte $A
  .byte 4
  .byte $9
  .byte 2
  .byte 0
  .byte <(ToNext)
  .byte 4
  .byte $C
  .byte <(ToDie)

PtD27:
  .byte 8
  .byte $4
  .byte 1
  .byte $23
  .byte 1
  .byte $32
  .byte 1
  .byte $41
  .byte 20
  .byte $40
  .byte 14
  .byte $CB
  .byte <(ToDie)

PtD28:
  .byte 14
  .byte $A4
  .byte 2
  .byte 4
  .byte 1
  .byte $24
  .byte 1
  .byte $33
  .byte 1
  .byte $42
  .byte 1
  .byte $40
  .byte 1
  .byte $49
  .byte 1
  .byte $4B
  .byte 4
  .byte $2C
  .byte 1
  .byte $4B
  .byte 1
  .byte $59
  .byte 9
  .byte $50
  .byte 10
  .byte $D4
  .byte <(ToDie)

PtD29:
  .byte 3
  .byte $3
  .byte <(ToFor)
  .byte 3
  .byte 3
  .byte $14
  .byte 3
  .byte $13
  .byte 3
  .byte $12
  .byte 3
  .byte $11
  .byte 2
  .byte $10
  .byte 3
  .byte $1C
  .byte 3
  .byte $1B
  .byte 3
  .byte $1A
  .byte 3
  .byte $19
  .byte <(ToNext)
  .byte 4
  .byte $B
  .byte <(ToDie)

PtD30:
  .byte 9
  .byte $40
  .byte 4
  .byte $49
  .byte 4
  .byte $4A
  .byte 3
  .byte $4B
  .byte 3
  .byte $3C
  .byte 3
  .byte $2C
  .byte <(ToDie)

PtD31:
  .byte 16
  .byte $D2
  .byte 4
  .byte $B2
  .byte 3
  .byte $91
  .byte 1
  .byte $2
  .byte 3
  .byte $11
  .byte 4
  .byte $32
  .byte 16
  .byte $52
  .byte <(ToDie)

PtD32:
  .byte 17
  .byte $34
  .byte <(ToFor)
  .byte 5
  .byte 3
  .byte $39
  .byte 2
  .byte $29
  .byte 1
  .byte $19
  .byte 1
  .byte $9
  .byte 1
  .byte $99
  .byte 2
  .byte $A9
  .byte 3
  .byte $B9
  .byte <(ToNext)
  .byte <(ToDie)

PtD33:
  .byte 12
  .byte $24
  .byte 1
  .byte $13
  .byte 1
  .byte 3
  .byte 1
  .byte $93
  .byte 1
  .byte $A3
  .byte 1
  .byte $B2
  .byte 1
  .byte $B1
  .byte 1
  .byte $B0
  .byte 1
  .byte $B9
  .byte 1
  .byte $CA
  .byte 1
  .byte $CB
  .byte 18
  .byte $BB
  .byte <(ToDie)

PtD34:
  .byte 5
  .byte $C3
  .byte 1
  .byte $A3
  .byte 1
  .byte $2
  .byte 1
  .byte $23
  .byte 1
  .byte $43
  .byte 1
  .byte $52
  .byte 10
  .byte $51
  .byte 1
  .byte $52
  .byte 1
  .byte $43
  .byte 1
  .byte $23
  .byte 1
  .byte $2
  .byte 1
  .byte $A3
  .byte 1
  .byte $C3
  .byte 1
  .byte $D2
  .byte 10
  .byte $D1
  .byte 1
  .byte $D2
  .byte 1
  .byte $C3
  .byte 1
  .byte $A3
  .byte 1
  .byte $2
  .byte 1
  .byte $23
  .byte 6
  .byte $43
  .byte <(ToDie)

PtD35:
  .byte <(ToFor)
  .byte 4
  .byte 33
  .byte $3
  .byte 3
  .byte $30
  .byte 33
  .byte $B
  .byte 3
  .byte $30
  .byte <(ToNext)
  .byte <(ToDie)

PtD36:
  .byte 16
  .byte $D1
  .byte 3
  .byte $C1
  .byte 1
  .byte $B1
  .byte 1
  .byte $A1
  .byte 1
  .byte $1
  .byte 1
  .byte $21
  .byte 1
  .byte $31
  .byte 3
  .byte $41
  .byte 16
  .byte $51
  .byte <(ToFor)
  .byte 2
  .byte 5
  .byte $C1
  .byte 4
  .byte $B1
  .byte 3
  .byte $A1
  .byte 2
  .byte $91
  .byte 1
  .byte 1
  .byte 2
  .byte $11
  .byte 3
  .byte $21
  .byte 4
  .byte $31
  .byte 5
  .byte $41
  .byte <(ToNext)
  .byte <(ToDie)

PtD37:
  .byte 8
  .byte $40
  .byte 2
  .byte $39
  .byte 2
  .byte $2A
  .byte 2
  .byte $1B
  .byte 6
  .byte $B
  .byte 2
  .byte $1B
  .byte 2
  .byte $2A
  .byte 2
  .byte $39
  .byte 1
  .byte $40
  .byte 2
  .byte $32
  .byte 2
  .byte $23
  .byte 6
  .byte $13
  .byte <(ToRndPat)
  .byte 38
  .byte 3
  .byte $3
  .byte 8
  .byte $93
  .byte 8
  .byte $A4
  .byte <(ToDie)

PtD38:
  .byte 6
  .byte $24
  .byte 10
  .byte $34
  .byte <(ToDie)

PtD39:
  .byte 11
  .byte $E0
  .byte 6
  .byte $D1
  .byte 2
  .byte $C2
  .byte 2
  .byte $B3
  .byte 2
  .byte $4
  .byte 2
  .byte $33
  .byte 2
  .byte $42
  .byte 6
  .byte $51
  .byte 11
  .byte $60
  .byte <(ToDie)

PtD40:
  .byte 10
  .byte $E1
  .byte 6
  .byte $D1
  .byte 4
  .byte $C1
  .byte 3
  .byte $B1
  .byte 3
  .byte $A1
  .byte 2
  .byte $91
  .byte 2
  .byte 1
  .byte 8
  .byte $21
  .byte 6
  .byte $31
  .byte 3
  .byte $41
  .byte 3
  .byte $42
  .byte 3
  .byte $43
  .byte 3
  .byte $44
  .byte 9
  .byte $45
  .byte <(ToDie)

; ]

; PRINT"Pat Data 2 from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%
; RETURN
