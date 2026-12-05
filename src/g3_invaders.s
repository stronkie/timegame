;==============================================================================
;  1978  STAR INVADERS  -  rows of invaders march left-right and come down
;  The invaders live in the background (moved one or two per frame, like
;  the real thing); the ship, shots and bombs are BOBs.
;==============================================================================
B3_COLS		equ	8
B3_ROWS		equ	5
B3_N		equ	B3_COLS*B3_ROWS
B3_SHIPY	equ	220
B3_LAND		equ	214		; an invader this low has landed
B3_NBOMB	equ	3
B3_GEMY		equ	20
B3_BOSSY	equ	18
; invader: x.w, y.w, alive.b, frame.b, type.w  (8 bytes)
IV_X		equ	0
IV_Y		equ	2
IV_ON		equ	4
IV_FR		equ	5
IV_T		equ	6

	section	code,code
g3_invaders:
	moveq	#0,d0
	lea	song_era3,a1
	bsr	game_setup
	move.w	#3,b3_lives
	move.w	b3_lives,d0
	bsr	hud_lives
	; the formation
	lea	b3_lvrows,a0
	move.w	cur_level,d0
	add.w	d0,d0
	move.w	(a0,d0.w),b3_firstrow
	clr.w	b3_alive
	clr.w	b3_bhp
	clr.w	b3_gem
	move.w	#400,b3_gemt
	cmp.w	#3,cur_level
	bne	.nboss
	move.w	#10,b3_bhp		; the boss: the mothership (10 hits)
	move.w	#40,b3_bossx
	move.w	#1,b3_bossd
	move.w	#60,b3_bfire
.nboss	lea	b3_inv,a0
	moveq	#0,d1			; row
.r	moveq	#0,d0			; column
.c	move.w	d0,d2
	mulu	#24,d2
	add.w	#40,d2
	move.w	d2,IV_X(a0)
	move.w	d1,d2
	mulu	#18,d2
	add.w	#36,d2
	move.w	d2,IV_Y(a0)
	move.b	#1,IV_ON(a0)
	clr.b	IV_FR(a0)
	moveq	#2,d2			; type: 0 top (orange), 1 purple, 2 green
	cmp.w	#3,d1
	bhs	.t
	moveq	#1,d2
	tst.w	d1
	bne	.t
	moveq	#0,d2
.t	move.w	d2,IV_T(a0)
	cmp.w	b3_firstrow,d1		; V0.5: fewer rows in the early levels
	bhs	.on
	clr.b	IV_ON(a0)
	bra	.off
.on	movem.l	d0-d1/a0,-(sp)
	bsr	b3_draw_inv
	movem.l	(sp)+,d0-d1/a0
	addq.w	#1,b3_alive
.off
	addq.l	#8,a0
	addq.w	#1,d0
	cmp.w	#B3_COLS,d0
	blo	.c
	addq.w	#1,d1
	cmp.w	#B3_ROWS,d1
	blo	.r
	clr.w	b3_next
	move.w	#4,b3_dx
	clr.w	b3_down
	clr.w	b3_reverse
	clr.w	b3_cycle_t
	move.w	#152,b3_x
	clr.w	b3_shot
	clr.w	b3_dead
	clr.w	b3_boom
	lea	b3_bombs,a0
	moveq	#B3_NBOMB*4-1,d0
.cb	clr.w	(a0)+
	dbf	d0,.cb
	move.w	#90,b3_bombt

.loop	bsr	frame_begin
	bsr	b3_march
	bsr	b3_march
	tst.w	d0
	bne	.lost			; landed
	; explosion of an invader (in the background)
	tst.w	b3_boom
	beq	.nbm
	subq.w	#1,b3_boom
	bne	.nbm
	move.w	b3_boomx,d0
	move.w	b3_boomy,d1
	moveq	#16,d2
	moveq	#12,d3
	moveq	#0,d4
	bsr	restore_rect
.nbm	; the ship
	tst.w	b3_dead
	beq	.alive
	subq.w	#1,b3_dead
	bne	.shots
	tst.w	b3_lives
	beq	.lost
	bra	.shots
.alive	move.b	joy_held,d1
	btst	#J_LEFT,d1
	beq	.nl
	subq.w	#2,b3_x
.nl	btst	#J_RIGHT,d1
	beq	.nr
	addq.w	#2,b3_x
.nr	cmp.w	#8,b3_x
	bge	.x1
	move.w	#8,b3_x
.x1	cmp.w	#296,b3_x
	ble	.x2
	move.w	#296,b3_x
.x2	tst.w	b3_shot
	bne	.shots
	btst	#J_FIRE,joy_new
	beq	.shots
	move.w	b3_x,d0
	addq.w	#6,d0
	move.w	d0,b3_sx
	move.w	#B3_SHIPY-4,b3_sy
	move.w	#1,b3_shot
	moveq	#SFX_SHOOT,d0
	bsr	sfx
.shots	bsr	b3_shot_move
	bsr	b3_bombs_move
	bsr	b3_extras
	; draw
	tst.w	b3_dead
	bne	.dd
	lea	bobs+B_SHIP,a0
	move.w	b3_x,d0
	move.w	#B3_SHIPY,d1
	bsr	bob
	bra	.ds
.dd	cmp.w	#70,b3_dead
	blo	.ds
	lea	bobs+B_BOOM,a0
	move.w	b3_x,d0
	move.w	#B3_SHIPY+2,d1
	bsr	bob
.ds	tst.w	b3_shot
	beq	.db
	lea	bobs+B_SHOT,a0
	move.w	b3_sx,d0
	move.w	b3_sy,d1
	bsr	bob
.db	lea	b3_bombs,a2
	moveq	#B3_NBOMB-1,d7
.bd	tst.w	(a2)
	beq	.bn
	lea	bobs+B_BOMB,a0
	move.w	2(a2),d0
	move.w	4(a2),d1
	bsr	bob
.bn	addq.l	#8,a2
	dbf	d7,.bd
	bsr	frame_end
	tst.w	b3_alive
	bne	.nw
	tst.w	b3_bhp			; (the mothership must go too)
	beq	.won
.nw
	bsr	common_keys
	tst.w	d0
	beq	.loop
	bmi	.esc
.won	bsr	win_pause
	moveq	#1,d0
	rts
.lost	bsr	stop_music
	moveq	#SFX_LOSE,d0
	bsr	sfx
	moveq	#60,d0
	bsr	wait_frames
	moveq	#0,d0
	rts
.esc	moveq	#-1,d0
	rts

; b3_extras: the bonus gem (levels 2-3, shoot it: a life) and the mothership
b3_extras:
	tst.w	b3_bhp
	bne	.boss
	cmp.w	#1,cur_level
	blo	.x
	tst.w	b3_gem
	bne	.gm
	subq.w	#1,b3_gemt
	bgt	.x
	move.w	#900,b3_gemt
	move.w	#1,b3_gem
	move.w	#-16,b3_gemx
.gm	addq.w	#2,b3_gemx
	cmp.w	#320,b3_gemx
	blt	.gs
	clr.w	b3_gem
	bra	.x
.gs	tst.w	b3_shot			; shot?
	beq	.gd
	move.w	b3_sx,d0
	sub.w	b3_gemx,d0
	cmp.w	#16,d0
	bhs	.gd
	move.w	b3_sy,d0
	sub.w	#B3_GEMY,d0
	cmp.w	#14,d0
	bhs	.gd
	clr.w	b3_shot
	clr.w	b3_gem
	move.l	#300,d0
	bsr	add_score
	moveq	#SFX_LIFE,d0
	bsr	sfx
	cmp.w	#5,b3_lives
	bhs	.x
	addq.w	#1,b3_lives
	move.w	b3_lives,d0
	bra	hud_lives
.gd	tst.w	b3_gemx
	bmi	.x
	lea	bobs+B_GEM,a0
	move.w	b3_gemx,d0
	move.w	#B3_GEMY,d1
	bra	bob
.boss	move.w	b3_bossd,d0		; the mothership: left-right above the formation
	add.w	d0,b3_bossx
	cmp.w	#4,b3_bossx
	bgt	.b1
	neg.w	b3_bossd
.b1	cmp.w	#268,b3_bossx
	blt	.b2
	neg.w	b3_bossd
.b2	subq.w	#1,b3_bfire		; a bomb from its middle
	bgt	.bh
	move.w	#45,b3_bfire
	lea	b3_bombs,a2
	moveq	#B3_NBOMB-1,d7
.bf	tst.w	(a2)
	beq	.bg
	addq.l	#8,a2
	dbf	d7,.bf
	bra	.bh
.bg	move.w	#1,(a2)
	move.w	b3_bossx,d0
	add.w	#22,d0
	move.w	d0,2(a2)
	move.w	#B3_BOSSY+24,4(a2)
.bh	tst.w	b3_shot			; hit by the shot?
	beq	.bd
	move.w	b3_sx,d0
	sub.w	b3_bossx,d0
	cmp.w	#48,d0
	bhs	.bd
	move.w	b3_sy,d0
	sub.w	#B3_BOSSY,d0
	cmp.w	#24,d0
	bhs	.bd
	clr.w	b3_shot
	move.w	#4,b3_bflash
	subq.w	#1,b3_bhp
	move.l	#100,d0
	bsr	add_score
	moveq	#SFX_HIT,d0
	bsr	sfx
	tst.w	b3_bhp
	bne	.bd
	move.l	#3000,d0
	bsr	add_score
	moveq	#SFX_BOOM,d0
	bsr	sfx
	bra	.x
.bd	tst.w	b3_bflash
	beq	.bdr
	subq.w	#1,b3_bflash
	btst	#0,b3_bflash+1
	bne	.x
.bdr	lea	bobs+B_BOSS,a0
	move.w	b3_bossx,d0
	move.w	#B3_BOSSY,d1
	bra	bob
.x	rts

; b3_draw_inv: a0 = invader -> drawn into the background and the screens
b3_draw_inv:
	move.w	IV_T(a0),d2
	add.w	d2,d2
	moveq	#0,d3
	move.b	IV_FR(a0),d3
	add.w	d3,d2
	lsl.w	#2,d2
	lea	b3_invgfx,a1
	move.l	(a1,d2.w),a1
	move.w	IV_X(a0),d0
	move.w	IV_Y(a0),d1
	move.l	a1,a0
	bra	bob_static

; b3_march: move the next invader -> d0 = 1 when one has landed
b3_march:
	moveq	#0,d0
	tst.w	b3_alive
	beq	.x
	tst.w	b3_hold			; (a short wait at the end of a cycle)
	beq	.go
	subq.w	#1,b3_hold
	moveq	#0,d0
	rts
.go	lea	b3_inv,a0
	move.w	b3_next,d1
.find	cmp.w	#B3_N,d1
	blo	.f1
	; a cycle is over: the edges decide what comes next
	bsr	b3_cycle_end
	moveq	#0,d1
	tst.w	b3_hold
	bne	.save
.f1	move.w	d1,d2
	lsl.w	#3,d2
	; from the bottom row up: index -> row (4 - d1/8), column d1 & 7
	move.w	d1,d3
	lsr.w	#3,d3
	moveq	#B3_ROWS-1,d4
	sub.w	d3,d4
	lsl.w	#3,d4
	move.w	d1,d3
	and.w	#7,d3
	add.w	d3,d4
	lsl.w	#3,d4
	lea	(a0,d4.w),a1
	addq.w	#1,d1
	tst.b	IV_ON(a1)
	beq	.find
	move.w	d1,b3_next
	; erase, move, draw
	move.l	a1,-(sp)
	move.w	IV_X(a1),d0
	move.w	IV_Y(a1),d1
	moveq	#16,d2
	moveq	#12,d3
	moveq	#0,d4
	bsr	restore_rect
	move.l	(sp)+,a1
	tst.w	b3_down
	beq	.side
	addq.w	#8,IV_Y(a1)
	bra	.moved
.side	move.w	b3_dx,d0
	add.w	d0,IV_X(a1)
.moved	eor.b	#1,IV_FR(a1)
	move.l	a1,a0
	move.l	a1,-(sp)
	bsr	b3_draw_inv
	move.l	(sp)+,a1
	moveq	#0,d0
	cmp.w	#B3_LAND,IV_Y(a1)
	blo	.x
	moveq	#1,d0
.x	rts
.save	move.w	d1,b3_next
	moveq	#0,d0
	rts

b3_cycle_end:
	movem.l	d0-d2/a0,-(sp)
	tst.w	b3_down			; after a step down: the other way
	beq	.chk
	clr.w	b3_down
	neg.w	b3_dx
	bra	.wait
.chk	lea	b3_inv,a0		; does anyone touch an edge?
	moveq	#B3_N-1,d2
.l	tst.b	IV_ON(a0)
	beq	.n
	move.w	IV_X(a0),d0
	tst.w	b3_dx
	bmi	.left
	cmp.w	#296,d0
	blt	.n
	bra	.edge
.left	cmp.w	#12,d0
	bgt	.n
.edge	move.w	#1,b3_down
	bra	.wait
.n	addq.l	#8,a0
	dbf	d2,.l
.wait	; a few invaders left: they must not get too fast
	move.w	b3_alive,d0
	cmp.w	#8,d0
	bhs	.x
	moveq	#8,d1
	sub.w	d0,d1
	lsr.w	#1,d1
	move.w	d1,b3_hold
.x	movem.l	(sp)+,d0-d2/a0
	rts

; the shot goes up: invaders, shields, top
b3_shot_move:
	tst.w	b3_shot
	beq	.x
	subq.w	#5,b3_sy
	cmp.w	#18,b3_sy
	bge	.inv
	clr.w	b3_shot
	rts
.inv	move.w	b3_sx,d0
	addq.w	#1,d0			; the tip
	move.w	b3_sy,d1
	lea	b3_inv,a0
	moveq	#B3_N-1,d7
.l	tst.b	IV_ON(a0)
	beq	.n
	move.w	IV_X(a0),d2
	cmp.w	d2,d0
	blt	.n
	add.w	#15,d2
	cmp.w	d2,d0
	bgt	.n
	move.w	IV_Y(a0),d2
	move.w	d1,d3
	addq.w	#5,d3
	cmp.w	d2,d3
	blt	.n
	add.w	#11,d2
	cmp.w	d2,d1
	bgt	.n
	; hit
	clr.b	IV_ON(a0)
	subq.w	#1,b3_alive
	clr.w	b3_shot
	move.w	IV_T(a0),d2		; 30, 20, 10 points
	moveq	#3,d0
	sub.w	d2,d0
	mulu	#10,d0
	bsr	add_score
	move.w	IV_X(a0),d0
	move.w	IV_Y(a0),d1
	move.l	a0,-(sp)
	moveq	#16,d2
	moveq	#12,d3
	moveq	#0,d4
	bsr	restore_rect
	tst.w	b3_boom			; the last explosion goes away now
	beq	.nb
	movem.l	d0-d1,-(sp)
	move.w	b3_boomx,d0
	move.w	b3_boomy,d1
	bsr	restore_rect
	movem.l	(sp)+,d0-d1
.nb	move.w	d0,b3_boomx
	move.w	d1,b3_boomy
	lea	bobs+B_BOOM,a0
	bsr	bob_static
	move.w	#10,b3_boom
	moveq	#SFX_BOOM,d0
	bsr	sfx
	move.l	(sp)+,a0
	rts
.n	addq.l	#8,a0
	dbf	d7,.l
	; shields
	move.w	b3_sx,d0
	addq.w	#1,d0
	move.w	b3_sy,d1
	bsr	b3_shield_hit
	tst.w	d0
	beq	.x
	clr.w	b3_shot
.x	rts

; b3_shield_hit: d0 = x, d1 = y -> d0 = 1 if a shield was hit (and a hole made)
b3_shield_hit:
	cmp.w	#SHIELD_Y,d1
	blt	.no
	cmp.w	#SHIELD_Y+16,d1
	bge	.no
	movem.l	d1-d4/a0,-(sp)
	bsr	bg_pixel
	tst.w	d2
	beq	.none
	subq.w	#2,d0
	subq.w	#2,d1
	moveq	#5,d2
	moveq	#5,d3
	moveq	#0,d4
	bsr	restore_rect
	movem.l	(sp)+,d1-d4/a0
	moveq	#1,d0
	rts
.none	movem.l	(sp)+,d1-d4/a0
.no	moveq	#0,d0
	rts

; bg_pixel: d0 = x, d1 = y -> d2 = colour of the background there, 0 when it
; is the clean background (a shield pixel is in bgbuf only)
bg_pixel:
	movem.l	d0-d1/d3-d4/a0-a1,-(sp)
	lea	bgbuf,a0
	lea	cleanbuf,a1
	mulu	#ROWB,d1
	add.l	d1,a0
	add.l	d1,a1
	move.w	d0,d3
	lsr.w	#3,d3
	add.w	d3,a0
	add.w	d3,a1
	not.w	d0
	and.w	#7,d0			; bit
	moveq	#0,d2
	moveq	#0,d4
	moveq	#PLANES-1,d3
	lea	PLANES*SCRW(a0),a0
	lea	PLANES*SCRW(a1),a1
.p	lea	-SCRW(a0),a0
	lea	-SCRW(a1),a1
	add.w	d2,d2
	add.w	d4,d4
	btst	d0,(a0)
	beq	.z
	addq.w	#1,d2
.z	btst	d0,(a1)
	beq	.y
	addq.w	#1,d4
.y	dbf	d3,.p
	cmp.w	d2,d4
	bne	.x
	moveq	#0,d2
.x	movem.l	(sp)+,d0-d1/d3-d4/a0-a1
	rts

; bombs: [on.w, x.w, y.w, -]
b3_bombs_move:
	subq.w	#1,b3_bombt
	bgt	.move
	; a new bomb from the lowest invader of a random column
	move.w	b3_alive,d1
	lsr.w	#1,d1
	add.w	#20,d1
	move.w	cur_level,d0
	lsl.w	#2,d0
	sub.w	d0,d1
	move.w	d1,b3_bombt
	lea	b3_bombs,a2
	moveq	#B3_NBOMB-1,d7
.free	tst.w	(a2)
	beq	.got
	addq.l	#8,a2
	dbf	d7,.free
	bra	.move
.got	moveq	#B3_COLS,d1
	bsr	rnd_range
	move.w	d0,d5			; column
	moveq	#B3_ROWS-1,d6
.row	move.w	d6,d0
	lsl.w	#3,d0
	add.w	d5,d0
	lsl.w	#3,d0
	lea	b3_inv,a0
	add.w	d0,a0
	tst.b	IV_ON(a0)
	bne	.drop
	dbf	d6,.row
	bra	.move
.drop	move.w	#1,(a2)
	move.w	IV_X(a0),d0
	addq.w	#6,d0
	move.w	d0,2(a2)
	move.w	IV_Y(a0),d0
	add.w	#12,d0
	move.w	d0,4(a2)
.move	lea	b3_bombs,a2
	moveq	#B3_NBOMB-1,d7
.l	tst.w	(a2)
	beq	.n
	move.w	4(a2),d1
	addq.w	#2,d1
	cmp.w	#B3_N/2,b3_alive	; faster bombs later
	bhs	.sp
	addq.w	#1,d1
.sp	move.w	d1,4(a2)
	cmp.w	#232,d1
	blt	.sh
	clr.w	(a2)
	bra	.n
.sh	move.w	2(a2),d0
	addq.w	#2,d0
	addq.w	#5,d1			; the bottom tip
	bsr	b3_shield_hit
	tst.w	d0
	beq	.ship
	clr.w	(a2)
	bra	.n
.ship	tst.w	b3_dead			; hits the ship?
	bne	.n
	move.w	2(a2),d0
	addq.w	#2,d0
	move.w	4(a2),d1
	addq.w	#5,d1
	cmp.w	#B3_SHIPY+4,d1
	blt	.n
	cmp.w	#B3_SHIPY+15,d1
	bgt	.n
	move.w	b3_x,d2
	addq.w	#1,d2
	cmp.w	d2,d0
	blt	.n
	add.w	#13,d2
	cmp.w	d2,d0
	bgt	.n
	; the ship is hit
	clr.w	(a2)
	move.w	#100,b3_dead
	subq.w	#1,b3_lives
	move.w	b3_lives,d0
	bsr	hud_lives
	moveq	#SFX_BOOM,d0
	bsr	sfx
	clr.w	b3_shot
.n	addq.l	#8,a2
	dbf	d7,.l
	rts

	section	data,data
b3_lvrows	dc.w	2,1,0,3			; first row per level (the boss: the bottom 2)
b3_invgfx:	dc.l	bobs+B_INV_C1,bobs+B_INV_C2,bobs+B_INV_B1,bobs+B_INV_B2,bobs+B_INV_A1,bobs+B_INV_A2

	section	vars,bss
b3_firstrow	ds.w	1
b3_bhp		ds.w	1
b3_bossx	ds.w	1
b3_bossd	ds.w	1
b3_bfire	ds.w	1
b3_bflash	ds.w	1
b3_gem		ds.w	1
b3_gemx		ds.w	1
b3_gemt		ds.w	1
b3_inv		ds.b	8*B3_N
b3_bombs	ds.w	4*B3_NBOMB
b3_alive	ds.w	1
b3_next		ds.w	1
b3_dx		ds.w	1
b3_down		ds.w	1
b3_reverse	ds.w	1
b3_cycle_t	ds.w	1
b3_hold		ds.w	1
b3_x		ds.w	1
b3_sx		ds.w	1
b3_sy		ds.w	1
b3_shot		ds.w	1
b3_dead		ds.w	1
b3_lives	ds.w	1
b3_bombt	ds.w	1
b3_boom		ds.w	1
b3_boomx	ds.w	1
b3_boomy	ds.w	1
	section	code,code
