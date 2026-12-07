
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.PatDat3"
; B%=P%
; [OPT pass

PtD41:
  .byte 6
  .byte $54
  .byte 2
  .byte $44
  .byte 2
  .byte $34
  .byte 2
  .byte $24
  .byte 2
  .byte $14
  .byte 2
  .byte $4
  .byte 2
  .byte $A4
  .byte 2
  .byte $B3
  .byte 2
  .byte $C2
  .byte 2
  .byte $C0
  .byte 2
  .byte $CA
  .byte 2
  .byte $BB
  .byte 2
  .byte $AC
  .byte 2
  .byte $C
  .byte 2
  .byte $1C
  .byte 2
  .byte $2C
  .byte 2
  .byte $3C
  .byte 2
  .byte $4C
  .byte 8
  .byte $5C
  .byte <(ToDie)

PtD42:
  .byte 7
  .byte $40
  .byte 3
  .byte $43
  .byte 4
  .byte $40
  .byte <(ToRndPat)
  .byte 43
  .byte 17
  .byte $4A
  .byte <(ToDie)

PtD43:
  .byte 17
  .byte $42
  .byte <(ToDie)

PtD44:
  .byte 14
  .byte $53
  .byte 2
  .byte $33
  .byte 2
  .byte $13
  .byte 2
  .byte $93
  .byte 2
  .byte $94
  .byte 2
  .byte $A5
  .byte 10
  .byte $B5
  .byte <(ToDie)

PtD45:
  .byte 14
  .byte $24
  .byte 2
  .byte $33
  .byte 2
  .byte $42
  .byte 2
  .byte $40
  .byte 2
  .byte $4A
  .byte 2
  .byte $3B
  .byte 2
  .byte $2C
  .byte 1
  .byte $C
  .byte 2
  .byte $AC
  .byte 2
  .byte $BB
  .byte 2
  .byte $CA
  .byte 2
  .byte $C0
  .byte 2
  .byte $C2
  .byte 2
  .byte $B3
  .byte 14
  .byte $A4
  .byte <(ToDie)

PtD46:
  .byte 18
  .byte $14
  .byte <(ToFor)
  .byte 3
  .byte 4
  .byte 0
  .byte 3
  .byte $40
  .byte 6
  .byte $B
  .byte 4
  .byte 0
  .byte 3
  .byte $40
  .byte 6
  .byte 3
  .byte <(ToNext)
  .byte 6
  .byte 4
  .byte <(ToDie)

PtD47:
  .byte 2
  .byte $20
  .byte <(ToBotSeg)
  .byte 0
  .byte <(ToFor)
  .byte 8
  .byte 2
  .byte $1
  .byte 2
  .byte $10
  .byte 2
  .byte $9
  .byte 2
  .byte $90
  .byte <(ToNext)
  .byte <(ToDie)

PtD48:
  .byte <(ToNewGra)
  .byte 11   ; Bonus 1000 graphic
  .byte 2
  .byte $A0
  .byte <(ToTopSeg)
  .byte 2
  .byte 10
  .byte 0
  .byte <(ToDie)

PtD49:
  .byte <(ToNewGra)
  .byte 12   ; Small ship graphic
  .byte 2
  .byte $A0
  .byte <(ToTopSeg)
  .byte 2
  .byte 10
  .byte 0
  .byte <(ToDie)

PtD50:
  .byte 36
  .byte $10

  .byte <(ToFor)
  .byte 8
  .byte 1
  .byte $90
  .byte <(ToRInitA)
  .byte 51
  .byte 13
  .byte 4
  .byte 0
  .byte <(ToNext)

  .byte <(ToFor)
  .byte 8
  .byte 1
  .byte $10
  .byte <(ToRInitA)
  .byte 51
  .byte 13
  .byte 4
  .byte 0
  .byte <(ToNext)

  .byte <(ToNewInd)
  .byte 2

PtD51:
  .byte <(ToHomeIn)
  .byte <(ToRndPat)
  .byte 52
  .byte <(ToRndPat)
  .byte 55
  .byte <(ToFor)
  .byte 8
  .byte 4
  .byte $20
  .byte 1
  .byte $21
  .byte <(ToNext)
  .byte <(ToDie)

PtD52:
  .byte <(ToRndPat)
  .byte 53
  .byte <(ToFor)
  .byte 10
  .byte 3
  .byte $20
  .byte 1
  .byte $21
  .byte <(ToNext)
  .byte <(ToDie)

PtD53:
  .byte <(ToRndPat)
  .byte 54
  .byte <(ToFor)
  .byte 13
  .byte 2
  .byte $20
  .byte 1
  .byte $21
  .byte <(ToNext)
  .byte <(ToDie)

PtD54:
  .byte <(ToFor)
  .byte 17
  .byte 1
  .byte $20
  .byte 1
  .byte $21
  .byte <(ToNext)
  .byte <(ToDie)

PtD55:
  .byte 84
  .byte $10
  .byte <(ToDie)

PtD56:
  .byte 36
  .byte $10

  .byte <(ToFor)
  .byte 15
  .byte 1
  .byte $90
  .byte <(ToRInitA)
  .byte 57
  .byte 13
  .byte 3
  .byte 0
  .byte <(ToNext)

  .byte <(ToFor)
  .byte 15
  .byte 1
  .byte $10
  .byte <(ToRInitA)
  .byte 57
  .byte 13
  .byte 3
  .byte 0
  .byte <(ToNext)

  .byte <(ToNewInd)
  .byte 2

PtD57:
  .byte <(ToFor)
  .byte 21
  .byte <(ToHomeIn)
  .byte 1
  .byte $11
  .byte 3
  .byte $10
  .byte <(ToNext)
  .byte <(ToDie)

PtD58:
  .byte 36
  .byte $10

  .byte <(ToFor)
  .byte 15
  .byte 1
  .byte $90
  .byte <(ToRInitA)
  .byte 57
  .byte 13
  .byte 2
  .byte 0
  .byte <(ToNext)

  .byte <(ToFor)
  .byte 15
  .byte 1
  .byte $10
  .byte <(ToRInitA)
  .byte 57
  .byte 13
  .byte 2
  .byte 0
  .byte <(ToNext)

  .byte <(ToNewInd)
  .byte 2

PtD59:
  .byte 16
  .byte $10

  .byte <(ToFor)
  .byte 30
  .byte 14
  .byte 1
  .byte 3
  .byte $19
  .byte 8
  .byte $9
  .byte 3
  .byte $99
  .byte <(ToNext)

  .byte <(ToFor)
  .byte 55
  .byte <(ToHomeIn)
  .byte 1
  .byte $11
  .byte 2
  .byte 0
  .byte 1
  .byte $10
  .byte 2
  .byte 0
  .byte <(ToNext)
  .byte <(ToDie)

PtD60:
  .byte 60
  .byte $20
  .byte 100
  .byte 0
  .byte <(ToDie)


; ]

; PRINT"Pat Data 3 from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%
; RETURN
