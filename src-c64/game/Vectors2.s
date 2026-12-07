
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.Vectors2"
; B%=P%
; [OPT pass

TPatDatLo:
  .byte <PtD0
  .byte <PtD1
  .byte <PtD2
  .byte <PtD3
  .byte <PtD4
  .byte <PtD5
  .byte <PtD6
  .byte <PtD7
  .byte <PtD8
  .byte <PtD9
  .byte <PtD10
  .byte <PtD11
  .byte <PtD12
  .byte <PtD13
  .byte <PtD14
  .byte <PtD15
  .byte <PtD16
  .byte <PtD17
  .byte <PtD18
  .byte <PtD19
  .byte <PtD20
  .byte <PtD21
  .byte <PtD22
  .byte <PtD23
  .byte <PtD24
  .byte <PtD25
  .byte <PtD26
  .byte <PtD27
  .byte <PtD28
  .byte <PtD29
  .byte <PtD30
  .byte <PtD31
  .byte <PtD32
  .byte <PtD33
  .byte <PtD34
  .byte <PtD35
  .byte <PtD36
  .byte <PtD37
  .byte <PtD38
  .byte <PtD39
  .byte <PtD40
  .byte <PtD41
  .byte <PtD42
  .byte <PtD43
  .byte <PtD44
  .byte <PtD45
  .byte <PtD46
  .byte <PtD47
  .byte <PtD48
  .byte <PtD49
  .byte <PtD50
  .byte <PtD51
  .byte <PtD52
  .byte <PtD53
  .byte <PtD54
  .byte <PtD55
  .byte <PtD56
  .byte <PtD57
  .byte <PtD58
  .byte <PtD59
  .byte <PtD60

TPatDatHi:
  .byte >PtD0
  .byte >PtD1
  .byte >PtD2
  .byte >PtD3
  .byte >PtD4
  .byte >PtD5
  .byte >PtD6
  .byte >PtD7
  .byte >PtD8
  .byte >PtD9
  .byte >PtD10
  .byte >PtD11
  .byte >PtD12
  .byte >PtD13
  .byte >PtD14
  .byte >PtD15
  .byte >PtD16
  .byte >PtD17
  .byte >PtD18
  .byte >PtD19
  .byte >PtD20
  .byte >PtD21
  .byte >PtD22
  .byte >PtD23
  .byte >PtD24
  .byte >PtD25
  .byte >PtD26
  .byte >PtD27
  .byte >PtD28
  .byte >PtD29
  .byte >PtD30
  .byte >PtD31
  .byte >PtD32
  .byte >PtD33
  .byte >PtD34
  .byte >PtD35
  .byte >PtD36
  .byte >PtD37
  .byte >PtD38
  .byte >PtD39
  .byte >PtD40
  .byte >PtD41
  .byte >PtD42
  .byte >PtD43
  .byte >PtD44
  .byte >PtD45
  .byte >PtD46
  .byte >PtD47
  .byte >PtD48
  .byte >PtD49
  .byte >PtD50
  .byte >PtD51
  .byte >PtD52
  .byte >PtD53
  .byte >PtD54
  .byte >PtD55
  .byte >PtD56
  .byte >PtD57
  .byte >PtD58
  .byte >PtD59
  .byte >PtD60

; ]

; PRINT"Vectors 2  from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%
; RETURN
