.zeropage

; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.ZpWork"
; P%=0:O%=&800
; [OPT 6

; (dropped) ORG &0

temp1:
  .word 0
temp2:
  .word 0

SpInf:
temp3:
  .word 0
temp4:
  .word 0
temp5:
  .dword 0   ; Double!

SpInf2:
  .dword 0
  .dword 0   ; Variable area for destination sprite info

seed:
  .word 0
  .byte 0

CurrId:
  .byte 0
LoopA:
  .byte 0
LoopB:
  .byte 0
LoopC:
  .byte 0

StarInfo:
  .res NumStars*3

ObjSt:
  .res TotObj

; ]

; PRINT"Zero page from 0 to &" ~P%-1
; (dropped) PRINT"Zero page from 0 to ", ~P%-1

; IFP%>&9F VDU7:PRINT'"Warning, ZP w/space! &";~P%'
; PAGE=PG%
; RETURN

; DEFFNres0(gap%)
; P%=P%+gap%:O%=O%+gap%
; =6
