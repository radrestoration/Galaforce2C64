
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.PatDat1"
; B%=P%

ToNewInd = $80
ToFor = $81
ToNext = $82
ToDie = $83
ToInitA = $84
ToRndPat = $85
ToBotSeg = $86
ToNewGra = $87
ToHomeIn = $88
ToRInitA = $89
ToNewPat = $8A
ToTopSeg = $8B

; [OPT pass

PtD0:
  .byte 22
  .byte $3
  .byte 8
  .byte $22
  .byte 10
  .byte $30
  .byte 8
  .byte $2A
  .byte 24
  .byte $B
  .byte <(ToDie)

PtD1:
  .byte 10
  .byte $B3
  .byte 2
  .byte $C2
  .byte 2
  .byte $C0
  .byte 2
  .byte $CA
  .byte 2
  .byte $C
  .byte 2
  .byte $4A
  .byte 2
  .byte $40
  .byte 2
  .byte $42
  .byte 2
  .byte $2
  .byte 2
  .byte $4
  .byte 4
  .byte $B3
  .byte 10
  .byte $D5
  .byte <(ToDie)

PtD2:
  .byte 13
  .byte $3
  .byte <(ToFor)
  .byte 4
  .byte 6
  .byte $30
  .byte 3
  .byte $0
  .byte 6
  .byte $A
  .byte <(ToNext)
  .byte 28
  .byte $94
  .byte <(ToDie)

PtD3:
  .byte 17
  .byte $43
  .byte 5
  .byte 3
  .byte 12
  .byte $CB
  .byte 12
  .byte $C
  .byte <(ToDie)

PtD4:
  .byte 6
  .byte $40
  .byte 6
  .byte $3A
  .byte 5
  .byte $B
  .byte 3
  .byte $39
  .byte 2
  .byte $40
  .byte 3
  .byte $31
  .byte 20
  .byte $24
  .byte <(ToDie)

PtD5:
  .byte 4
  .byte 3
  .byte 14
  .byte $51
  .byte 4
  .byte $43
  .byte 3
  .byte $22
  .byte 2
  .byte $2
  .byte 3
  .byte $A2
  .byte 4
  .byte $C3
  .byte 14
  .byte $D1
  .byte 4
  .byte 3
  .byte <(ToDie)

PtD6:
  .byte 3
  .byte 3
  .byte 14
  .byte $D0
  .byte 6
  .byte $B0
  .byte 2
  .byte $A0
  .byte 5
  .byte $21
  .byte 8
  .byte $43
  .byte 2
  .byte 4
  .byte 8
  .byte $C3
  .byte 5
  .byte $A1
  .byte 2
  .byte $20
  .byte 6
  .byte $30
  .byte 14
  .byte $50
  .byte 3
  .byte 3
  .byte <(ToDie)

PtD7:
  .byte 26
  .byte $14
  .byte 26
  .byte $1C
  .byte <(ToNewInd)
  .byte 0

PtD8:
  .byte 18
  .byte $30
  .byte 1
  .byte $4
  .byte 24
  .byte $20
  .byte 20
  .byte $D4
  .byte <(ToDie)

PtD9:
  .byte 3
  .byte $4
  .byte <(ToFor)
  .byte 5
  .byte 3
  .byte $4
  .byte <(ToInitA)
  .byte 10
  .byte 2
  .byte <(ToNext)
  .byte 7
  .byte $4
  .byte <(ToDie)

PtD10:
  .byte 3
  .byte $1
  .byte 2
  .byte $10
  .byte 3
  .byte $9
  .byte 2
  .byte $90
  .byte <(ToNewInd)
  .byte 0

PtD11:
  .byte 10
  .byte $C1
  .byte 4
  .byte $B2
  .byte 2
  .byte $93
  .byte 2
  .byte $13
  .byte 2
  .byte $33
  .byte 4
  .byte $51
  .byte 10
  .byte $60
  .byte 5
  .byte $50
  .byte 8
  .byte $DA
  .byte 12
  .byte $CB
  .byte <(ToDie)

PtD12:
  .byte 8
  .byte $D3
  .byte 3
  .byte $C2
  .byte 2
  .byte $B0
  .byte 2
  .byte $A9
  .byte 2
  .byte $AA
  .byte 2
  .byte $A
  .byte 2
  .byte $1A
  .byte 2
  .byte $3A
  .byte 2
  .byte $39
  .byte 2
  .byte $30
  .byte 3
  .byte $31
  .byte 3
  .byte $42
  .byte 4
  .byte $54
  .byte 8
  .byte $45
  .byte 4
  .byte $35
  .byte <(ToDie)

PtD13:
  .byte 2
  .byte $30
  .byte 12
  .byte $13
  .byte 3
  .byte $23
  .byte 2
  .byte $32
  .byte 2
  .byte $30
  .byte 2
  .byte $3A
  .byte 3
  .byte $2B
  .byte 19
  .byte $1C
  .byte <(ToDie)

PtD14:
  .byte 5
  .byte $C1
  .byte 2
  .byte $C2
  .byte 1
  .byte $B3
  .byte 1
  .byte $A4
  .byte 1
  .byte $4
  .byte 1
  .byte $24
  .byte 1
  .byte $33
  .byte 18
  .byte $42
  .byte 1
  .byte $33
  .byte 1
  .byte $24
  .byte 1
  .byte $4
  .byte 1
  .byte $A4
  .byte 1
  .byte $B3
  .byte 2
  .byte $C2
  .byte 5
  .byte $C1
  .byte <(ToDie)

PtD15:
  .byte 4
  .byte 3
  .byte <(ToFor)
  .byte 5
  .byte 4
  .byte 3
  .byte <(ToInitA)
  .byte 16
  .byte 1
  .byte <(ToNext)
  .byte <(ToFor)
  .byte 5
  .byte 4
  .byte $B
  .byte <(ToInitA)
  .byte 16
  .byte 2
  .byte <(ToNext)
  .byte <(ToNewInd)
  .byte 2

PtD16:
  .byte 3
  .byte $30
  .byte 3
  .byte 3
  .byte 3
  .byte $30
  .byte 3
  .byte $B
  .byte <(ToNewInd)
  .byte 0

PtD17:
  .byte 7
  .byte $53
  .byte <(ToFor)
  .byte 2
  .byte 1
  .byte $24
  .byte 1
  .byte $4
  .byte 1
  .byte $A4
  .byte 1
  .byte $C3
  .byte 1
  .byte $D2
  .byte 2
  .byte $D0
  .byte 1
  .byte $DA
  .byte 1
  .byte $CB
  .byte 1
  .byte $AC
  .byte 1
  .byte $C
  .byte 1
  .byte $2C
  .byte 1
  .byte $4C
  .byte 1
  .byte $5A
  .byte 2
  .byte $50
  .byte 1
  .byte $52
  .byte 1
  .byte $44
  .byte 6
  .byte $53
  .byte <(ToNext)
  .byte 1
  .byte $34
  .byte 4
  .byte $14
  .byte 4
  .byte 4
  .byte <(ToDie)

PtD18:
  .byte 10
  .byte $40
  .byte 2
  .byte $49
  .byte 2
  .byte $3A
  .byte 2
  .byte $1B
  .byte 2
  .byte $9B
  .byte 2
  .byte $BA
  .byte 2
  .byte $C9
  .byte 2
  .byte $C1
  .byte 2
  .byte $B2
  .byte 2
  .byte $A3
  .byte 2
  .byte $3
  .byte 2
  .byte $23
  .byte 18
  .byte $43
  .byte <(ToDie)

PtD19:
  .byte 21
  .byte $D1
  .byte 1
  .byte $C2
  .byte 1
  .byte $A3
  .byte 1
  .byte $3
  .byte 1
  .byte $23
  .byte 1
  .byte $42
  .byte 10
  .byte $51
  .byte 10
  .byte $D1
  .byte 1
  .byte $C2
  .byte 1
  .byte $A3
  .byte 1
  .byte $3
  .byte 1
  .byte $23
  .byte 1
  .byte $42
  .byte 21
  .byte $51
  .byte <(ToDie)

PtD20:
  .byte 6
  .byte $4B
  .byte 2
  .byte $5A
  .byte 1
  .byte $59
  .byte 1
  .byte $50
  .byte 1
  .byte $51
  .byte 1
  .byte $52
  .byte 3
  .byte $53
  .byte 3
  .byte $44
  .byte 8
  .byte $34
  .byte 8
  .byte $15
  .byte <(ToDie)


; ]

; PRINT"Pat Data 1 from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%
; RETURN
