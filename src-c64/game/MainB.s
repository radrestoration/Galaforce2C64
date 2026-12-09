
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.MainB"
; B%=P%
; [OPT pass

PlayGame:
  jsr TryStars
  ldx #2
  ldy #4
  jsr vdu19   ; colour 2 to blue
  jsr ShowLives
  jsr ShowFlags   ; Remove 'last game' flags/lives left!

  jsr HardReset   ; Init player 1/2 variables, 0 scores etc.
  lda #0
  sta Player   ; Make player 1 the first to start
  jsr ReadPlyr
  jsr TryStars

NextLife:
  jsr TryStars
  jsr ClrArrows   ; Erase both arrows
  jsr PutArrow   ; Show next player's arrow
  jsr ShowLives
  jsr ShowFlags   ; Show next player's lives/level
  jsr reset
  jsr InitLev
  jsr TryStars
  jsr InitMe
  jsr wave_palette   ; C64: each wave has its own colours

  lda Player
  clc
  adc #'1'-32
  sta TxPlyr
  lda level
  jsr HunTenUn
  ora #'0'-32
  sta TxGalax+2
  tya
  ora #'0'-32
  sta TxGalax+1
  txa
  ora #'0'-32
  sta TxGalax+0

  ldy #2
  jsr pstring
  jsr galaxy_fade   ; C64: the border fades up and down (effects.s)
  sec
  ror NoFx   ; Disable FXs so tune can be played!
  ldy #10
  jsr PlayTune
  ldy #3
  jsr frame_delay
  lda #220
  jsr MoveMeDelay   ; 220 frame delay or spc and allow me move/fire
  ldy #2
  jsr pstring
  clc
  ror NoFx   ; Enable FXs, tune is over!

; ------------------------------------------------------------

main_loop:
  bit Escape
  bmi Main2   ; Don't check Esc if already handling Escape
  lda ObjSt+0
  bpl Main2   ; Or if dead/exploding
  lsr A
  bcs Main2

  bit Demo
  bpl Main4   ; If not demo mode
  jsr spc_or_fire   ; C64: fire too
  beq Main5   ; space bar has same effect as Escape in demo mode

Main4:
  ldx #$8F
  jsr check_key
  bne Main2   ; If Escape not pressed
Main5:
  lda #$80
  sta Escape   ; We are now in the 'Escape' phase
  jsr ExplNoB
  jsr DestrAll   ; Tell processing code to explode ALL objects

Main2:
  lda counter
  and #$F
  bne Main6
  jsr EorArrow   ; Flash arrow on/off

Main6:
  cli
  inc counter
  jsr TryStars
  jsr TryMe
  jsr BullAlienCol
  jsr MeAlienCol
  jsr TryStars
  jsr TryMe
  jsr MeAlBmbCol
  jsr DoSmart
  jsr ProcessAliens
  jsr InitInit
  jsr ProcessMyBombs
  jsr TryStars
  jsr TryMe
  jsr ProcessAlBombs
  jsr OpKeys
  jsr spr_frame   ; C64: the sprite list for the next frame, then wait for it (pass = 1 frame for now)

  lda ObjSt+0
  bmi main_loop   ; If my ID hasn't been killed off
  lda ActAliens
  ora ActBullets
  ora ActAlBombs
  bne main_loop

  bit Demo
  bmi Main0
  lda level
  cmp HighestLev
  bcc Main0   ; Not >= to highest level reached
Main1:
  sta HighestLev

Main0:
  bit Escape
  bpl Main3   ; If 'Escape' wasn't the cause of my death
  rts

Main3:
  dec DieDelay
  beq HasDied
  jmp main_loop

; ------------------------------------------------------------

HasDied:
  jsr PutArrow   ; Show player's arrow
  jsr ShowLives   ; Erase current player's lives
  dec lives
  jsr ShwLiv   ; Show lives as digit
  jsr SavePlyr   ; Save player's info in their private w/space
  lda lives
  bne HasDi2
  jsr pgamovr
  ldy #22
  jsr PlayTune
  ldy #250
  jsr frame_delay
  ldy #50
  jsr frame_delay
  jsr pgamovr
  jsr hig   ; See if score is a new high
  jmp SkpTun

HasDi2:
  ldy #16
  jsr PlayTune
  ldy #100
  jsr frame_delay
SkpTun:
  jsr ShowFlags   ; Erase current player's level
  bit FnumPlyr
  bpl HasDi0

; Process if 2 players

  lda P1lives
  ora P2lives
  beq HasDi1   ; Both players are now dead
  lda Player
  eor #1
  sta Player
  jsr ReadPlyr   ; Get other player's info
  lda lives
  bne HasDi3   ; Let him play if he's still got lives left
  lda Player
  eor #1
  sta Player   ; Otherwise re-select last player again
  jsr ReadPlyr
HasDi3:
  jmp NextLife

; Process if 1 player

HasDi0:
  lda lives
  beq HasDi1
  jmp NextLife

HasDi1:
  jsr ShowLives
  jsr ShowFlags   ; Re-show lives/level flags for last player
  rts   ; Back to 'Main' routine

; ]

; PRINT"Main loopB from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%
; RETURN
