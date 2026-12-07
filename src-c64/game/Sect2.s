
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.Sect2"
; B%=P%
; [OPT pass

Sect8:
  .byte <(ChMaxAlID)
  .byte 14

  .byte <(InAllDead)
  .byte 25
  .byte <(InAllDead)
  .byte <($80+25)
  .byte <(InAlDeFlp)
  .byte 8
  .byte <(InAllDead)
  .byte 26
  .byte <(InAllDead)
  .byte <($80+26)
  .byte <(WtAllDead)
  .byte <(InExhFeat)
  .byte 28
  .byte 5   ; Explosive container!
  .byte <(InAllDead)
  .byte 2
  .byte <(InAllDead)
  .byte <($80+2)
  .byte <(InAllDead)
  .byte 27
  .byte <(WtAllDead)
  .byte <(InExhFeat)
  .byte 16
  .byte 10   ; 1000 pts
  .byte <(InAllDead)
  .byte <($80+27)

  .byte <(CtrlZonEnd)

Sect9:
  .byte <(ChMaxAlID)
  .byte 16

  .byte <(InAllDead)
  .byte 28
  .byte <(InAllDead)
  .byte <($80+28)
  .byte <(InAllDead)
  .byte <($80+29)
  .byte <(InAllDead)
  .byte 19
  .byte <(InAllDead)
  .byte <($80+19)
  .byte <(InAllDead)
  .byte 29
  .byte <(InAllDead)
  .byte 12
  .byte <(InAllDead)
  .byte <($80+12)
  .byte <(InAllDead)
  .byte 21
  .byte <(WtAllDead)
  .byte <(InExhFeat)
  .byte 27
  .byte 9   ; Xtra life
  .byte <(WtAllDead)
  .byte <(InExhFeat)
  .byte <($80+27)
  .byte 1   ; No Firepower

  .byte <(CtrlZonEnd)

Sect10:
  .byte <(ChMaxAlID)
  .byte 14

  .byte <(InAllDead)
  .byte 30
  .byte <(InAllDead)
  .byte <($80+30)
  .byte <(WtAllDead)
  .byte <(InExhFeat)
  .byte 29
  .byte 6   ; Xtra firepower
  .byte <(InAllDead)
  .byte 9
  .byte <(InAllDead)
  .byte <($80+9)
  .byte <(InAllDead)
  .byte <($80+31)
  .byte <(InAllDead)
  .byte 31
  .byte <(WtAllDead)
  .byte <(InExhFeat)
  .byte 33
  .byte 4   ; No horizontal
  .byte <(InAllDead)
  .byte <($80+11)
  .byte <(InAllDead)
  .byte 11

  .byte <(CtrlZonEnd)

Sect11:
  .byte <(ChMaxAlID)
  .byte 14

  .byte <(InAlDeFlp)
  .byte 11
  .byte <(InAllDead)
  .byte <($80+15)
  .byte <(InAllDead)
  .byte 15
  .byte <(InAllDead)
  .byte 33
  .byte <(InAllDead)
  .byte <($80+33)

  .byte <(ChMaxAlID)
  .byte 7

  .byte <(WtAllDead)
  .byte <(InAlways)
  .byte 46   ; 2 * Big ship 1
  .byte <(InAlways)
  .byte 47

  .byte <(ChMaxAlID)
  .byte 20
  .byte <(WtAllDead)
  .byte <(InExhFeat)
  .byte 30
  .byte 10   ; 1000 pts
  .byte <(InExhFeat)
  .byte <($80+30)
  .byte 8   ; Smart bomb

  .byte <(CtrlZonEnd)

Sect12:
  .byte <(ChMaxAlID)
  .byte 16

  .byte <(InAllDead)
  .byte 14
  .byte <(WtAllDead)
  .byte <(InExhFeat)
  .byte 5
  .byte 2   ; Slow ship
  .byte <(InAllDead)
  .byte 34
  .byte <(InAllDead)
  .byte <($80+34)
  .byte <(InAllDead)
  .byte <($80+22)
  .byte <(InAllDead)
  .byte 22
  .byte <(InAllDead)
  .byte <($80+35)
  .byte <(InAllDead)
  .byte 35
  .byte <(InAllDead)
  .byte 25
  .byte <(InAllDead)
  .byte <($80+25)

  .byte <(CtrlZonEnd)

Sect13:
  .byte <(ChMaxAlID)
  .byte 32

  .byte <(WtAllDead)
  .byte <(InExhFeat)
  .byte 3
  .byte 10   ; 1000 pts
  .byte <(WtAllDead)
  .byte <(InExhFeat)
  .byte <($80+3)
  .byte 10   ; 1000 pts

  .byte <(WtAllDead)
  .byte <(InAlways)
  .byte 23
  .byte <(InAlways)
  .byte 32

  .byte <(ChMaxAlID)
  .byte 12

  .byte <(InAllDead)
  .byte 37
  .byte <(InAllDead)
  .byte <($80+37)
  .byte <(InAllDead)
  .byte 17
  .byte <(InAllDead)
  .byte <($80+17)
  .byte <(InAllDead)
  .byte <($80+36)
  .byte <(InAllDead)
  .byte 36
  .byte <(InAlDeFlp)
  .byte 20

  .byte <(WtAllDead)
  .byte <(InExhFeat)
  .byte 25
  .byte 1   ; No fire
  .byte <(WtAllDead)
  .byte <(InExhFeat)
  .byte <($80+25)
  .byte 8   ; Smart bomb
  .byte <(CtrlZonEnd)

Sect14:
  .byte <(ChMaxAlID)
  .byte 16

  .byte <(InAllDead)
  .byte 38
  .byte <(InAllDead)
  .byte <($80+38)
  .byte <(InAlDeFlp)
  .byte 26
  .byte <(InAllDead)
  .byte <($80+18)
  .byte <(InAllDead)
  .byte 18
  .byte <(InAllDead)
  .byte 39
  .byte <(InAllDead)
  .byte <($80+39)
  .byte <(InAlDeFlp)
  .byte 16

  .byte <(WtAllDead)
  .byte <(InExhFeat)
  .byte 35
  .byte 8   ; Smart bomb
  .byte <(WtAllDead)
  .byte <(InExhFeat)
  .byte <($80+35)
  .byte 6   ; Xtra firepower

  .byte <(CtrlZonEnd)

Sect15:
  .byte <(ChMaxAlID)
  .byte 16

  .byte <(InAlDeFlp)
  .byte 24
  .byte <(InAllDead)
  .byte 40
  .byte <(InAllDead)
  .byte <($80+40)
  .byte <(InAlDeFlp)
  .byte 27
  .byte <(InAlDeFlp)
  .byte 29

  .byte <(ChMaxAlID)
  .byte 8

  .byte <(WtAllDead)
  .byte <(InAlDeFlp)
  .byte 50
  .byte <(InAlways)
  .byte 48   ; 1 * Big ship 2
  .byte <(InAlways)
  .byte 49

  .byte <(ChMaxAlID)
  .byte 16
  .byte <(WtAllDead)
  .byte <(InExhFeat)
  .byte 37
  .byte 11   ; Protective shield

  .byte <(CtrlZonEnd)

; ]

; PRINT"Section 2  from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%
; RETURN
