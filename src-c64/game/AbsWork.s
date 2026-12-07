
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.AbsWork"

; P%=&400:B%=P%:O%=&800
; [OPT 6

; Event routine variables, beware!

; (dropped) ORG &400

AbsStartDummy:

VSyncMast:
  .res 1
VSyncCnt:
  .res 1
VSyncCn2:
  .res 1

; Non-Player relevant variables

counter:
  .res 1   ; INC by 1 each game loop
Player:
  .res 1
XIndex:
  .res 1
YIndex:
  .res 1
WhichStar:
  .res 1
FireDel:
  .res 1
SectAddr:
  .res 2
SectOff:
  .res 1
MaxAlID:
  .res 1
UptoID:
  .res 1
Escape:
  .res 1
ActAliens:
  .res 1
ActBullets:
  .res 1
ActInits:
  .res 1
ActAlBombs:
  .res 1
DieDelay:
  .res 1
VInFCnt:
  .res 1
VInFOff:
  .res 1
Demo:
  .res 1
DemoDir:
  .res 1
DemoCnt:
  .res 1
TimeOut:
  .res 1
NewAlID:
  .res 1
RetPress:
  .res 1
Feature:
  .res 1
AlCounter:
  .res 1
SmartFlg:
  .res 1
ShipInfo:
  .res 1
NoFx:
  .res 1

ObjX:
  .res TotObj
ObjY:
  .res TotObj
ObjWid:
  .res TotObj
ObjXWid:
  .res TotObj
ObjHei:
  .res TotObj
ObjGTyp:
  .res TotObj
ObjGra:
  .res TotObj
ObjFrm:
  .res TotObj
ObjNumFrm:
  .res TotObj
ObjPat:
  .res TotObj
ObjPOff:
  .res TotObj
ObjPFlip:
  .res TotObj
ObjDirCnt:
  .res TotObj
ObjRelX:
  .res TotObj
ObjRelY:
  .res TotObj
ObjFOff:
  .res TotObj
ObjFCnt:
  .res TotObj
ObjHits:
  .res TotObj
ObjDestr:
  .res TotObj
ObjInfo:
  .res TotObj
ObjFeat:
  .res TotObj

InitSt:
  .res MaxInit
InitX:
  .res MaxInit
InitY:
  .res MaxInit
InitGTyp:
  .res MaxInit
InitNum:
  .res MaxInit
InitPat:
  .res MaxInit
InitPFlip:
  .res MaxInit
InitDelay:
  .res MaxInit
InitRDelay:
  .res MaxInit
InitRelX:
  .res MaxInit
InitRelY:
  .res MaxInit
InitFeat:
  .res MaxInit

MyBmbSt:
  .res MaxMyBmb
MyBmbX:
  .res MaxMyBmb
MyBmbY:
  .res MaxMyBmb

AlBmbSt:
  .res MaxAlBmb
AlBmbX:
  .res MaxAlBmb
AlBmbY:
  .res MaxAlBmb
AlBmbTyp:
  .res MaxAlBmb

; Player specific variables

PlyrInf:
smarts:
  .res 1
level:
  .res 1
lives:
  .res 1
score:
  .res 7
PlyrEnd:

Plyr1Inf:
P1smarts:
  .res 1
P1level:
  .res 1
P1lives:
  .res 1
P1score:
  .res 7

Plyr2Inf:
P2smarts:
  .res 1
P2level:
  .res 1
P2lives:
  .res 1
P2score:
  .res 7

; ]
; (dropped) PRINT"General workspace from ",~AbsStartDummy," to ",~P%-1

; IFP%>&7FF VDU7:PRINT'"Absolute workspace overflow!"

PlyrSize = PlyrEnd-PlyrInf   ; REM Size (in bytes) of players specfic variables

; PAGE=PG%
; RETURN

; DEFFNres1(gap%)
; P%=P%+gap%:O%=O%+gap%
; =6
