
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.Vectors1"
; B%=P%
; [OPT pass

TSecLo:
  .byte <Sect0
  .byte <Sect1
  .byte <Sect2
  .byte <Sect3
  .byte <Sect4
  .byte <Sect5
  .byte <Sect6
  .byte <Sect7
  .byte <Sect8
  .byte <Sect9
  .byte <Sect10
  .byte <Sect11
  .byte <Sect12
  .byte <Sect13
  .byte <Sect14
  .byte <Sect15

TSecHi:
  .byte >Sect0
  .byte >Sect1
  .byte >Sect2
  .byte >Sect3
  .byte >Sect4
  .byte >Sect5
  .byte >Sect6
  .byte >Sect7
  .byte >Sect8
  .byte >Sect9
  .byte >Sect10
  .byte >Sect11
  .byte >Sect12
  .byte >Sect13
  .byte >Sect14
  .byte >Sect15

TPatInLo:
  .byte <PtI0
  .byte <PtI1
  .byte <PtI2
  .byte <PtI3
  .byte <PtI4
  .byte <PtI5
  .byte <PtI6
  .byte <PtI7
  .byte <PtI8
  .byte <PtI9
  .byte <PtI10
  .byte <PtI11
  .byte <PtI12
  .byte <PtI13
  .byte <PtI14
  .byte <PtI15
  .byte <PtI16
  .byte <PtI17
  .byte <PtI18
  .byte <PtI19
  .byte <PtI20
  .byte <PtI21
  .byte <PtI22
  .byte <PtI23
  .byte <PtI24
  .byte <PtI25
  .byte <PtI26
  .byte <PtI27
  .byte <PtI28
  .byte <PtI29
  .byte <PtI30
  .byte <PtI31
  .byte <PtI32
  .byte <PtI33
  .byte <PtI34
  .byte <PtI35
  .byte <PtI36
  .byte <PtI37
  .byte <PtI38
  .byte <PtI39
  .byte <PtI40
  .byte <PtI41
  .byte <PtI42
  .byte <PtI43
  .byte <PtI44
  .byte <PtI45
  .byte <PtI46
  .byte <PtI47
  .byte <PtI48
  .byte <PtI49
  .byte <PtI50
  .byte <PtI51

TPatInHi:
  .byte >PtI0
  .byte >PtI1
  .byte >PtI2
  .byte >PtI3
  .byte >PtI4
  .byte >PtI5
  .byte >PtI6
  .byte >PtI7
  .byte >PtI8
  .byte >PtI9
  .byte >PtI10
  .byte >PtI11
  .byte >PtI12
  .byte >PtI13
  .byte >PtI14
  .byte >PtI15
  .byte >PtI16
  .byte >PtI17
  .byte >PtI18
  .byte >PtI19
  .byte >PtI20
  .byte >PtI21
  .byte >PtI22
  .byte >PtI23
  .byte >PtI24
  .byte >PtI25
  .byte >PtI26
  .byte >PtI27
  .byte >PtI28
  .byte >PtI29
  .byte >PtI30
  .byte >PtI31
  .byte >PtI32
  .byte >PtI33
  .byte >PtI34
  .byte >PtI35
  .byte >PtI36
  .byte >PtI37
  .byte >PtI38
  .byte >PtI39
  .byte >PtI40
  .byte >PtI41
  .byte >PtI42
  .byte >PtI43
  .byte >PtI44
  .byte >PtI45
  .byte >PtI46
  .byte >PtI47
  .byte >PtI48
  .byte >PtI49
  .byte >PtI50
  .byte >PtI51


; ]

; PRINT"Vectors 1  from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%
; RETURN
