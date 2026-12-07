
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.PatIn1"
; B%=P%
; [OPT pass

; Order - Pattern number
; Start X,Y position & Rel X,Y start change
; Graphic type to use
; Number of aliens to init
; Delay (in 'all alien moved' cycles) between each alien init

PtI0:
  .byte 0
  .byte 30
  .byte 45
  .byte 0
  .byte 4
  .byte 1
  .byte 12
  .byte 3

PtI1:
  .byte 1
  .byte 30
  .byte 220
  .byte 0
  .byte 0
  .byte 2
  .byte 11
  .byte 2

PtI2:
  .byte 2
  .byte 30
  .byte 30
  .byte 0
  .byte 0
  .byte 3
  .byte 10
  .byte 5

PtI3:
  .byte 3
  .byte 30
  .byte 30
  .byte 0
  .byte 0
  .byte 4
  .byte 10
  .byte 3

PtI4:
  .byte 4
  .byte 70
  .byte 0
  .byte 0
  .byte 0
  .byte 0
  .byte 10
  .byte 2

PtI5:
  .byte 5
  .byte 30
  .byte 30
  .byte 0
  .byte 0
  .byte 1
  .byte 9
  .byte 3

PtI6:
  .byte 6
  .byte 35
  .byte $FF
  .byte 0
  .byte 0
  .byte 3
  .byte 8
  .byte 3

PtI7:
  .byte 7
  .byte 24
  .byte 30
  .byte 0
  .byte 0
  .byte 2
  .byte 10
  .byte 2

PtI8:
  .byte 8
  .byte $F0
  .byte 24
  .byte 0
  .byte 0
  .byte 5
  .byte 18
  .byte 3

PtI9:
  .byte 9
  .byte 28
  .byte 30
  .byte 0
  .byte $20
  .byte 3
  .byte 6
  .byte 50

PtI10:
  .byte 11
  .byte 30
  .byte $80
  .byte 0
  .byte 0
  .byte 4
  .byte 7
  .byte 2


PtI11:
  .byte 12
  .byte 30
  .byte $A0
  .byte 0
  .byte 0
  .byte 2
  .byte 12
  .byte 2

PtI12:
  .byte 13
  .byte $F0
  .byte 24
  .byte 0
  .byte 0
  .byte 1
  .byte 26
  .byte 3

PtI13:
  .byte 14
  .byte 30
  .byte $70
  .byte 0
  .byte 0
  .byte 2
  .byte 14
  .byte 2

PtI14:
  .byte 15
  .byte 32
  .byte $20
  .byte 0
  .byte $28
  .byte 3
  .byte 4
  .byte 50

PtI15:
  .byte 17
  .byte 30
  .byte $20
  .byte 0
  .byte 0
  .byte 2
  .byte 18
  .byte 2

PtI16:
  .byte 18
  .byte 70
  .byte 0
  .byte 0
  .byte 0
  .byte 1
  .byte 16
  .byte 2

PtI17:
  .byte 19
  .byte 33
  .byte $FF
  .byte 0
  .byte 0
  .byte 6
  .byte 18
  .byte 2

PtI18:
  .byte 20
  .byte 60
  .byte 0
  .byte 1
  .byte 0
  .byte 7
  .byte 20
  .byte 2

PtI19:
  .byte 21
  .byte $F0
  .byte 0
  .byte 0
  .byte 0
  .byte 3
  .byte 30
  .byte 3

PtI20:
  .byte 22
  .byte 30
  .byte $48
  .byte 0
  .byte 0
  .byte 6
  .byte 16
  .byte 3

PtI21:
  .byte 23
  .byte 32
  .byte $90
  .byte 0
  .byte 0
  .byte 4
  .byte 24
  .byte 4

PtI22:
  .byte 24
  .byte 30
  .byte $FF
  .byte 0
  .byte <(-32)
  .byte 5
  .byte 2
  .byte 4

PtI23:
  .byte 26
  .byte 30
  .byte $28
  .byte 0
  .byte 0
  .byte 8
  .byte 1
  .byte 4

PtI24:
  .byte 27
  .byte 30
  .byte $38
  .byte 0
  .byte 0
  .byte 1
  .byte 18
  .byte 3

PtI25:
  .byte 28
  .byte 30
  .byte $60
  .byte 0
  .byte 0
  .byte 5
  .byte 8
  .byte 3

PtI26:
  .byte 29
  .byte 31
  .byte $30
  .byte 0
  .byte 0
  .byte 9
  .byte 14
  .byte 4

PtI27:
  .byte 30
  .byte 72
  .byte 0
  .byte 0
  .byte 0
  .byte 0
  .byte 18
  .byte 2

PtI28:
  .byte 31
  .byte 32
  .byte $F8
  .byte 0
  .byte 0
  .byte 7
  .byte 20
  .byte 3

PtI29:
  .byte 32
  .byte 30
  .byte $10
  .byte 0
  .byte 0
  .byte 6
  .byte 22
  .byte 4

PtI30:
  .byte 33
  .byte 30
  .byte $80
  .byte 0
  .byte 0
  .byte 2
  .byte 18
  .byte 3

PtI31:
  .byte 34
  .byte 30
  .byte $50
  .byte 0
  .byte 0
  .byte 5
  .byte 24
  .byte 3

PtI32:
  .byte 35
  .byte 30
  .byte $40
  .byte 0
  .byte 0
  .byte 6
  .byte 70
  .byte 3

PtI33:
  .byte 36
  .byte 30
  .byte $FF
  .byte 0
  .byte 0
  .byte 9
  .byte 20
  .byte 3

PtI34:
  .byte 37
  .byte 70
  .byte 0
  .byte 0
  .byte 0
  .byte 5
  .byte 22
  .byte 4

PtI35:
  .byte 39
  .byte 40
  .byte $FF
  .byte 0
  .byte 0
  .byte 4
  .byte 20
  .byte 3

PtI36:
  .byte 40
  .byte 30
  .byte $FF
  .byte 0
  .byte 0
  .byte 7
  .byte 20
  .byte 3

PtI37:
  .byte 41
  .byte 30
  .byte $20
  .byte 0
  .byte 0
  .byte 1
  .byte 24
  .byte 2

PtI38:
  .byte 42
  .byte 70
  .byte 0
  .byte 0
  .byte 0
  .byte 6
  .byte 22
  .byte 3

PtI39:
  .byte 44
  .byte 30
  .byte $20
  .byte 0
  .byte 0
  .byte 3
  .byte 24
  .byte 2

PtI40:
  .byte 45
  .byte 30
  .byte $20
  .byte 0
  .byte 0
  .byte 6
  .byte 24
  .byte 2

PtI41:
  .byte 46
  .byte 30
  .byte $20
  .byte 0
  .byte 0
  .byte 2
  .byte 20
  .byte 6

PtI42:
  .byte 50
  .byte 73
  .byte 0
  .byte 0
  .byte 0
  .byte 14
  .byte 1
  .byte 1

PtI43:
  .byte 50
  .byte 80
  .byte 0
  .byte 0
  .byte 0
  .byte 15
  .byte 1
  .byte 1

PtI44:
  .byte 50
  .byte 55
  .byte 0
  .byte 36
  .byte 0
  .byte 16
  .byte 2
  .byte 1

PtI45:
  .byte 50
  .byte 62
  .byte 0
  .byte 36
  .byte 0
  .byte 17
  .byte 2
  .byte 1

PtI46:
  .byte 56
  .byte 55
  .byte 0
  .byte 36
  .byte 0
  .byte 14
  .byte 2
  .byte 40

PtI47:
  .byte 56
  .byte 62
  .byte 0
  .byte 36
  .byte 0
  .byte 15
  .byte 2
  .byte 40

PtI48:
  .byte 58
  .byte 73
  .byte 0
  .byte 36
  .byte 0
  .byte 16
  .byte 1
  .byte 1

PtI49:
  .byte 58
  .byte 80
  .byte 0
  .byte 36
  .byte 0
  .byte 17
  .byte 1
  .byte 1

PtI50:
  .byte 59
  .byte 42
  .byte 0
  .byte 0
  .byte 0
  .byte 8
  .byte 1
  .byte 1

PtI51:
  .byte 60
  .byte 80
  .byte 0
  .byte 0
  .byte 0
  .byte 10
  .byte 1
  .byte 1

; ]

; PRINT"Pat Init 1 from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%
; RETURN
