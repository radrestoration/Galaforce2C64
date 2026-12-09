
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.Main"
; B%=P%
; [OPT pass

  .byte 71, 97, 108, 97, 102, 111, 114, 99, 101, 32, 50, 32, 118, 101, 114, 32, 49, 46, 48, 48, 48, 48, 32
; EQUS TIME$  \ Date/time stamp the object code
  .byte 32, 70, 114, 105, 44, 48, 51, 32, 74, 117, 108, 32, 49, 57, 57, 56, 46, 49, 50, 58, 52, 56, 58, 48, 49
  .byte 32, 40, 99, 41, 32, 75, 101, 118, 105, 110, 32, 69, 100, 119, 97, 114, 100, 115

; ------------------------------------------------------------

; Re-map EQUS strings for the rest of the source, DO NOT re-map the EQUS strings above!

start:
  lda #26
  jsr oswrch   ; Restore default windows
  lda #12
  jsr oswrch   ; CLS
  jsr InitStars
  sei
  cli
  jsr INITSOUND
  clc
  ror Demo   ; Flag that we're not in demo mode
  clc
  ror NoFx
  jsr HardReset   ; Show 0 for both scores,lives=4,level=1 etc
  jsr ShowLives
  jsr ShowFlags   ; Show 'reset' lives/flags
  ldy #0
  jsr PlotOptB   ; Show P
  ldy #1
  jsr PlotOptB   ; Show S
  ldy #3
  jsr PlotOptB   ; Show 1

; ------------------------------------------------------------

Header:
  ldy #4
  jsr PlayTune
Heade0:
  lda #20
  jsr oswrch   ; Reset palette
  ldx #2
  ldy #5
  jsr vdu19   ; colour 2 to magenta

  jsr DispHead
  jsr title_colours   ; C64: the logo in colour
  jsr WtLoop
  jsr DispHead   ; Main header page
  bit RetPress
  bmi IntoOpt   ; Into options if Return pressed
  bit TimeOut
  bpl NewGame
  ldx #2
  ldy #2
  jsr vdu19   ; colour 2 to green
  ldy #14
  jsr pstring   ; Today's best fighters
  jsr phi
  jsr hs_colours   ; C64: a colour for each rank
  jsr WtLoop
  jsr phi   ; High score table
  ldy #14
  jsr pstring
  bit RetPress
  bmi IntoOpt   ; Into options if Return pressed
  bit TimeOut
  bpl NewGame

IntoDemo:
  ldx #$80
  bmi NeGam0   ; Always, force demo mode
NewGame:
  ldx #0   ; Select non-demo mode
NeGam0:
  stx Demo
  jsr PlayGame
  jsr ShowFlags   ; C64: back on the title the flags show galaxy 1 (the BBC left the last game's or demo's there): erase,
  lda #1
  sta level   ; (PlayGame erases them using 'level', so it must match what's drawn)
  jsr ShowFlags   ; and redraw
  jmp Header

IntoOpt:
  jsr Options   ; Cheat option/skip level etc..
  jmp Heade0

; ------------------------------------------------------------

WtLoop:
  clc
  ror TimeOut   ; Clear time out flag
  clc
  ror RetPress   ; Clear 'Return pressed' flag
  lda #250
  sta LoopA   ; Delay in frames before time out
  lda #0
  sta fire_up   ; C64: fire counts once it has been seen up
WtLo0:
  dec LoopA
  beq WtLo2   ; Time-out has occured
  jsr testspc
  beq WtLo3   ; If space pressed, use selected num of players
  jsr new_fire   ; C64: or the joystick's button
  beq WtLo3
  ldx #$B6
  jsr check_key
  beq WtLo1
  jsr fx19
  jsr TryStars
  jsr Extras
  ldx #3
  jsr OpKeysB   ; Check P S K and CTRL!
  jmp WtLo0

WtLo2:
  sec
  ror TimeOut   ; Timed out, space wasn't pressed
  rts

WtLo3:
  jsr TryStars
  jsr spc_or_fire
  beq WtLo3   ; Wait until space released!
  rts

WtLo1:
  sec
  ror RetPress   ; Flag 'Return' pressed
  rts

; ]

; PRINT"Main loop  from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%
; RETURN
