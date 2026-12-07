
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.Sect1"
; B%=P%
; [OPT pass

Sect0:
  .byte <(ChMaxAlID)
  .byte 14

  .byte <(InAllDead)
  .byte 6
  .byte <(InAllDead)
  .byte <($80+6)
  .byte <(InAllDead)
  .byte <($80+13)
  .byte <(InAllDead)
  .byte 13
  .byte <(InAllDead)
  .byte 12
  .byte <(InAllDead)
  .byte <($80+12)
  .byte <(InAlDeFlp)
  .byte 11

  .byte <(ChMaxAlID)
  .byte 10
  .byte <(InAllDead)
  .byte <($80+1)
  .byte <(InAllDead)
  .byte 1
  .byte <(InAlDeFlp)
  .byte 1

  .byte <(ChMaxAlID)
  .byte 18
  .byte <(InExhFeat)
  .byte 4
  .byte 6   ; Xtra firepower

  .byte <(CtrlZonEnd)

Sect1:
  .byte <(ChMaxAlID)
  .byte 16

  .byte <(InAllDead)
  .byte <($80+0)
  .byte <(InAllDead)
  .byte 0
  .byte <(InExhFeat)
  .byte 0
  .byte 3   ; No vertical
  .byte <(InAllDead)
  .byte <($80+8)
  .byte <(InAllDead)
  .byte 8
  .byte <(InExhFeat)
  .byte 8
  .byte 8   ; Smart bomb
  .byte <(InAllDead)
  .byte 2
  .byte <(InAllDead)
  .byte <($80+2)
  .byte <(InAlDeFlp)
  .byte 2
  .byte <(InAllDead)
  .byte 23

  .byte <(CtrlZonEnd)

Sect2:
  .byte <(ChMaxAlID)
  .byte 14

  .byte <(CtrlFor)
  .byte 2
  .byte <(InAlDeFlp)
  .byte 3
  .byte <(InAllDead)
  .byte <($80+3)
  .byte <(InAllDead)
  .byte 3
  .byte <(InAllDead)
  .byte 1
  .byte <(InAllDead)
  .byte <($80+1)

  .byte <(ChMaxAlID)
  .byte 8
  .byte <(CtrlNext)

  .byte <(CtrlZonEnd)

Sect3:
  .byte <(ChMaxAlID)
  .byte 24

  .byte <(InExhFeat)
  .byte 13
  .byte 10   ; 1000 pts

  .byte <(ChMaxAlID)
  .byte 16
  .byte <(InAllDead)
  .byte <($80+4)
  .byte <(InAllDead)
  .byte 4
  .byte <(InAllDead)
  .byte 5
  .byte <(InAllDead)
  .byte <($80+5)
  .byte <(InAllDead)
  .byte 7
  .byte <(InAllDead)
  .byte 23

  .byte <(ChMaxAlID)
  .byte 6

  .byte <(WtAllDead)
  .byte <(InAlDeFlp)
  .byte 16
  .byte <(InAlways)
  .byte 42   ; Big ship 1
  .byte <(InAlways)
  .byte 43

  .byte <(ChMaxAlID)
  .byte 17
  .byte <(WtAllDead)
  .byte <(InExhFeat)
  .byte 6
  .byte 8   ; Smart bomb
  .byte <(CtrlZonEnd)

Sect4:
  .byte <(ChMaxAlID)
  .byte 16

  .byte <(CtrlFor)
  .byte 2
  .byte <(InAllDead)
  .byte 10
  .byte <(InAllDead)
  .byte 15
  .byte <(WtAllDead)
  .byte <(InExhFeat)
  .byte 38
  .byte 7   ; Rapid fire
  .byte <(InAllDead)
  .byte <($80+15)
  .byte <(InAllDead)
  .byte <($80+10)
  .byte <(InAllDead)
  .byte 17
  .byte <(WtAllDead)
  .byte <(InExhFeat)
  .byte 38
  .byte 2   ; Slow ship
  .byte <(InAllDead)
  .byte <($80+17)

  .byte <(ChMaxAlID)
  .byte 12
  .byte <(CtrlNext)

  .byte <(CtrlZonEnd)

Sect5:
  .byte <(ChMaxAlID)
  .byte 16

  .byte <(InAllDead)
  .byte 16
  .byte <(InExhFeat)
  .byte <($80+18)
  .byte 10   ; 1000 pts
  .byte <(InAllDead)
  .byte <($80+16)
  .byte <(InExhFeat)
  .byte 18
  .byte 10   ; 1000 pts
  .byte <(InAllDead)
  .byte <($80+41)
  .byte <(WtAllDead)
  .byte <(InExhFeat)
  .byte 31
  .byte 0   ; Reverse controls
  .byte <(InAllDead)
  .byte 41
  .byte <(InAlDeFlp)
  .byte 10
  .byte <(InAllDead)
  .byte <($80+18)
  .byte <(InAllDead)
  .byte 18
  .byte <(InAlDeFlp)
  .byte 3

  .byte <(CtrlZonEnd)

Sect6:
  .byte <(ChMaxAlID)
  .byte 14

  .byte <(InExhFeat)
  .byte 21
  .byte 6   ; Xtra firepower
  .byte <(InAllDead)
  .byte 19
  .byte <(InAllDead)
  .byte <($80+19)
  .byte <(InAllDead)
  .byte <($80+20)
  .byte <(InAllDead)
  .byte 20
  .byte <(InAllDead)
  .byte <($80+13)
  .byte <(InAllDead)
  .byte 13

  .byte <(CtrlFor)
  .byte 2
  .byte <(InAllDead)
  .byte 21
  .byte <(InAllDead)
  .byte <($80+21)
  .byte <(InAllDead)
  .byte 23

  .byte <(CtrlNext)

  .byte <(WtAllDead)
  .byte <(InAlwFeat)
  .byte 29
  .byte 9   ; Xtra life

  .byte <(CtrlZonEnd)

Sect7:
  .byte <(ChMaxAlID)
  .byte 12

  .byte <(InAllDead)
  .byte <($80+22)
  .byte <(InAllDead)
  .byte 22
  .byte <(InAllDead)
  .byte 6
  .byte <(InAllDead)
  .byte <($80+6)
  .byte <(InAllDead)
  .byte 24
  .byte <(InAllDead)
  .byte 0
  .byte <(InAllDead)
  .byte <($80+0)
  .byte <(InAllDead)
  .byte <($80+24)

  .byte <(ChMaxAlID)
  .byte 9

  .byte <(WtAllDead)
  .byte <(InAlways)
  .byte 44   ; 2 * Big ship 1
  .byte <(InAlways)
  .byte 45

  .byte <(CtrlZonEnd)

; ]

; PRINT"Section 1  from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%
; RETURN
