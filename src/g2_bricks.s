;==============================================================================
;  1976  BRICK BREAKER  -  paddle + ball, break every brick, 3 balls
;  Stronkie rides the paddle.  Ball position in 1/16 pixel.
;==============================================================================
B2_LEFT		equ	16
B2_RIGHT	equ	304
B2_TOP		equ	24
B2_PADY		equ	226		; the surface of the paddle
B2_BOBY		equ	B2_PADY		; the board BOB (paddle, Stronkie under it)
B2_PW		equ	32
B2_NBRICKS	equ	BRICK_COLS*BRICK_ROWS
B2_BOSSY	equ	64
B2_NB		equ	3		; balls (multi-ball capsule)
B2_NBOLT	equ	2		; laser bolts

	section	code,code
g2_bricks:
	moveq	#0,d0
	lea	song_era2,a1
	bsr	game_setup
	lea	b2_bricks,a0
	move.w	#B2_NBRICKS-1,d0
.f	move.b	#1,(a0)+
	dbf	d0,.f
	move.w	#B2_NBRICKS,b2_left
	bsr	b2_layout		; V0.5: the bricks of this level (or the boss)
	move.w	#3,b2_lives
	move.w	b2_lives,d0
	bsr	hud_lives
	move.w	#144,b2_px
	clr.w	b2_cap
	clr.w	b2_fire
	bsr	b2_newball
.loop	bsr	frame_begin
	move.b	joy_held,d1
	btst	#J_LEFT,d1
	beq	.nl
	subq.w	#4,b2_px
.nl	btst	#J_RIGHT,d1
	beq	.nr
	addq.w	#4,b2_px
.nr	cmp.w	#B2_LEFT,b2_px
	bge	.c1
	move.w	#B2_LEFT,b2_px
.c1	move.w	#B2_RIGHT,d0
	sub.w	b2_pw,d0
	cmp.w	b2_px,d0
	bge	.c2
	move.w	#B2_RIGHT,d0
	sub.w	b2_pw,d0
	move.w	d0,b2_px
.c2	bsr	b2_balls_go		; V0.6: up to 3 balls
	tst.w	d0
	beq	.draw
	; every ball is lost
	moveq	#SFX_LOSE,d0
	bsr	sfx
	subq.w	#1,b2_lives
	move.w	b2_lives,d0
	bsr	hud_lives
	tst.w	b2_lives
	beq	.lost
	bsr	b2_newball
.draw	bsr	b2_extras
	tst.w	d0
	beq	.nx
	subq.w	#1,b2_lives		; hit by the boss' fireball
	move.w	b2_lives,d0
	bsr	hud_lives
	moveq	#SFX_LOSE,d0
	bsr	sfx
	tst.w	b2_lives
	beq	.lost
.nx	bsr	b2_laser_go
	lea	bobs+B_BOARD,a0
	cmp.w	#B2_PW,b2_pw
	beq	.nb
	lea	bobs+B_BOARDW,a0
.nb	move.w	b2_px,d0
	move.w	#B2_BOBY,d1
	bsr	bob
	lea	b2_balls,a3		; the balls
	moveq	#B2_NB-1,d7
.db	tst.w	(a3)
	beq	.dn
	lea	bobs+B_BALL2,a0
	move.w	2(a3),d0
	asr.w	#4,d0
	move.w	4(a3),d1
	asr.w	#4,d1
	bsr	bob
.dn	lea	16(a3),a3
	dbf	d7,.db
	bsr	frame_end
	tst.w	b2_left
	bne	.nw
	tst.w	b2_bhp			; (the boss level: the boss must go too)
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
	moveq	#50,d0
	bsr	wait_frames
	moveq	#0,d0
	rts
.esc	moveq	#-1,d0
	rts

b2_newball:
	lea	b2_balls,a0		; one ball on the paddle, the power-ups end
	moveq	#B2_NB*8-1,d0
.c	clr.w	(a0)+
	dbf	d0,.c
	lea	b2_balls,a0
	move.w	#1,(a0)
	move.w	#1,10(a0)		; stuck
	move.w	#12,12(a0)		; on the middle of the paddle
	move.w	#24,6(a0)
	move.w	#-40,8(a0)
	move.w	#B2_PW,b2_pw
	clr.w	b2_laser
	clr.w	b2_catch
	lea	b2_bolts,a0
	moveq	#B2_NBOLT*3-1,d0
.cb	clr.w	(a0)+
	dbf	d0,.cb
	ifd	TESTCAP
	move.w	#B2_PW+16,b2_pw		; (test: wide board, laser, 3 balls)
	move.w	#1,b2_laser
	lea	b2_balls,a0
	clr.w	10(a0)
	move.w	#144*16,2(a0)
	move.w	#200*16,4(a0)
	bsr	b2_multi
	endc
	move.w	cur_level,d0		; faster in the later levels
	lsl.w	#2,d0
	add.w	#40,d0
	move.w	d0,b2_speed
	rts

; b2_layout: level 1 the lower 3 rows, level 2 a checker board, level 3 all,
; the boss: no bricks but the Brick Boss (12 hits)
b2_layout:
	clr.w	b2_bhp
	move.w	cur_level,d0
	cmp.w	#2,d0
	beq	.x
	moveq	#0,d6			; row
.r	moveq	#0,d5			; column
.c	move.w	cur_level,d0
	beq	.l1
	cmp.w	#1,d0
	beq	.l2
	bra	.del			; the boss: every brick goes
.l1	cmp.w	#3,d6
	bhs	.keep
	bra	.del
.l2	move.w	d5,d0
	add.w	d6,d0
	btst	#0,d0
	beq	.keep
.del	move.w	d6,d0
	mulu	#BRICK_COLS,d0
	add.w	d5,d0
	lea	b2_bricks,a0
	clr.b	(a0,d0.w)
	subq.w	#1,b2_left
	move.w	d5,d0
	mulu	#BRICK_W,d0
	add.w	#BRICK_X0,d0
	move.w	d6,d1
	mulu	#BRICK_H,d1
	add.w	#BRICK_Y0,d1
	moveq	#BRICK_W-1,d2
	moveq	#BRICK_H-1,d3
	bsr	restore_rect
.keep	addq.w	#1,d5
	cmp.w	#BRICK_COLS,d5
	blo	.c
	addq.w	#1,d6
	cmp.w	#BRICK_ROWS,d6
	blo	.r
	cmp.w	#3,cur_level
	bne	.x
	move.w	#8,b2_bhp		; (V0.5.1: 8 hits, was 12)
	move.w	#144,b2_bossx
	move.w	#1,b2_bossd
	move.w	#90,b2_firet
.x	rts

; b2_extras: the boss, his fireball, the capsules -> d0 = 1 when the fireball hit Stronkie
b2_extras:
	moveq	#0,d7
	tst.w	b2_bhp
	beq	.cap
	; the boss moves left and right, shoots now and then
	move.w	b2_bossd,d0
	add.w	d0,b2_bossx
	cmp.w	#B2_LEFT,b2_bossx
	bgt	.b1
	neg.w	b2_bossd
.b1	cmp.w	#B2_RIGHT-32,b2_bossx
	blt	.b2
	neg.w	b2_bossd
.b2	subq.w	#1,b2_firet
	bgt	.bh
	move.w	#120,b2_firet
	tst.w	b2_fire
	bne	.bh
	move.w	#1,b2_fire
	move.w	b2_bossx,d0
	add.w	#14,d0
	move.w	d0,b2_firex
	move.w	#B2_BOSSY+24,b2_firey
	moveq	#SFX_SHOOT,d0
	bsr	sfx
.bh
.bd2	lea	bobs+B_BRICKBOSS,a0
	move.w	b2_bossx,d0
	move.w	#B2_BOSSY,d1
	bsr	bob
.cap	; the fireball
	tst.w	b2_fire
	beq	.nf
	addq.w	#2,b2_firey
	cmp.w	#240,b2_firey
	blt	.f1
	clr.w	b2_fire
	bra	.nf
.f1	move.w	b2_firey,d1
	cmp.w	#B2_PADY-6,d1
	blt	.fd
	cmp.w	#B2_PADY+12,d1
	bgt	.fd
	move.w	b2_firex,d0
	sub.w	b2_px,d0
	addq.w	#4,d0
	move.w	b2_pw,d2
	addq.w	#4,d2
	cmp.w	d2,d0
	bhs	.fd
	clr.w	b2_fire
	moveq	#1,d7
	bra	.nf
.fd	lea	bobs+B_ESHOT,a0
	move.w	b2_firex,d0
	move.w	b2_firey,d1
	bsr	bob
.nf	; the capsule: H a ball more, S slower, L laser, E wide board,
	; C catch, M 3 balls
	tst.w	b2_cap
	beq	.x
	addq.w	#1,b2_capy
	cmp.w	#240,b2_capy
	blt	.c1
	clr.w	b2_cap
	bra	.x
.c1	move.w	b2_capy,d1
	cmp.w	#B2_PADY-8,d1
	blt	.cd
	cmp.w	#B2_PADY+4,d1
	bgt	.cd
	move.w	b2_capx,d0
	sub.w	b2_px,d0
	add.w	#12,d0
	move.w	b2_pw,d2
	add.w	#12,d2
	cmp.w	d2,d0
	bhs	.cd
	clr.w	b2_cap
	moveq	#SFX_POWER,d0
	bsr	sfx
	move.l	#100,d0
	bsr	add_score
	move.w	b2_capt,d0
	add.w	d0,d0
	move.w	.jt(pc,d0.w),d0
	jmp	.jt(pc,d0.w)
.jt	dc.w	.life-.jt,.slow-.jt,.las-.jt,.wide-.jt,.cat-.jt,.multi-.jt
.life	cmp.w	#5,b2_lives
	bhs	.x
	addq.w	#1,b2_lives
	move.w	b2_lives,d0
	bsr	hud_lives
	bra	.x
.slow	move.w	#36,b2_speed
	bra	.x
.las	move.w	#1,b2_laser
	clr.w	b2_catch
	bra	.x
.wide	move.w	#B2_PW+16,b2_pw
	move.w	#B2_RIGHT-B2_PW-16,d0	; (still inside the walls)
	cmp.w	b2_px,d0
	bge	.x
	move.w	d0,b2_px
	bra	.x
.cat	move.w	#1,b2_catch
	clr.w	b2_laser
	bra	.x
.multi	bsr	b2_multi
	bra	.x
.cd	move.w	b2_capt,d0
	lsl.w	#2,d0
	lea	b2_capbobs,a0
	move.l	(a0,d0.w),a0
	move.w	b2_capx,d0
	move.w	b2_capy,d1
	bsr	bob
.x	move.w	d7,d0
	rts

; b2_move -> d0 = 1 when the ball fell out
b2_move:
	; x
	move.w	b2_vx,d0
	add.w	d0,b2_bx
	move.w	b2_bx,d0
	asr.w	#4,d0
	cmp.w	#B2_LEFT,d0
	bge	.x1
	move.w	#B2_LEFT*16,b2_bx
	neg.w	b2_vx
	bsr	.wall
.x1	cmp.w	#B2_RIGHT-8,d0
	ble	.x2
	move.w	#(B2_RIGHT-8)*16,b2_bx
	neg.w	b2_vx
	bsr	.wall
.x2	bsr	b2_bricks_hit
	tst.w	d0
	beq	.y
	neg.w	b2_vx
	move.w	b2_vx,d0		; step back
	add.w	d0,b2_bx
.y	move.w	b2_vy,d0
	add.w	d0,b2_by
	move.w	b2_by,d1
	asr.w	#4,d1
	cmp.w	#B2_TOP,d1
	bge	.y1
	move.w	#B2_TOP*16,b2_by
	neg.w	b2_vy
	bsr	.wall
.y1	bsr	b2_bricks_hit
	tst.w	d0
	beq	.pad
	neg.w	b2_vy
	move.w	b2_vy,d0
	add.w	d0,b2_by
.pad	; the paddle
	tst.w	b2_vy
	bmi	.out
	move.w	b2_by,d1
	asr.w	#4,d1
	addq.w	#8,d1			; bottom of the ball
	cmp.w	#B2_PADY,d1
	blt	.out
	cmp.w	#B2_PADY+6,d1
	bgt	.out
	move.w	b2_bx,d0
	asr.w	#4,d0
	move.w	b2_px,d2
	move.w	d0,d3
	addq.w	#8,d3
	cmp.w	d2,d3
	blt	.out
	add.w	b2_pw,d2
	cmp.w	d2,d0
	bgt	.out
	; bounce: the further from the middle, the steeper
	addq.w	#4,d0
	sub.w	b2_px,d0
	move.w	b2_pw,d2
	lsr.w	#1,d2
	sub.w	d2,d0			; -20..20 (-28..28 wide)
	muls	#3,d0
	cmp.w	#60,d0
	ble	.v1
	moveq	#60,d0
.v1	cmp.w	#-60,d0
	bge	.v2
	moveq	#-60,d0
.v2	move.w	d0,b2_vx
	tst.w	b2_catch		; the catch capsule: the ball sticks
	beq	.nct
	move.w	#1,b2_stuck
	move.w	b2_bx,d0
	asr.w	#4,d0
	sub.w	b2_px,d0
	bpl	.s1
	moveq	#0,d0
.s1	move.w	b2_pw,d2
	subq.w	#8,d2
	cmp.w	d2,d0
	ble	.s2
	move.w	d2,d0
.s2	move.w	d0,b2_soff
.nct
	move.w	b2_speed,d0
	neg.w	d0
	move.w	d0,b2_vy
	move.w	#(B2_PADY-8)*16,b2_by
	moveq	#SFX_BOUNCE,d0
	bsr	sfx
.out	move.w	b2_by,d1
	asr.w	#4,d1
	cmp.w	#246,d1
	blt	.in
	moveq	#1,d0
	rts
.in	moveq	#0,d0
	rts
.wall	movem.l	d0-d1,-(sp)
	moveq	#SFX_HIT,d0
	bsr	sfx
	movem.l	(sp)+,d0-d1
	rts

; b2_bricks_hit: the four corners of the ball -> d0 = 1 when a brick broke
b2_bricks_hit:
	movem.l	d1-d7/a0,-(sp)
	moveq	#0,d7
	move.w	b2_bx,d5
	asr.w	#4,d5
	move.w	b2_by,d6
	asr.w	#4,d6
	moveq	#3,d4
.c	move.w	d5,d0
	move.w	d6,d1
	btst	#0,d4
	beq	.cx
	addq.w	#7,d0
.cx	btst	#1,d4
	beq	.cy
	addq.w	#7,d1
.cy	sub.w	#BRICK_X0,d0
	bmi	.n
	sub.w	#BRICK_Y0,d1
	bmi	.n
	ext.l	d0
	divu	#BRICK_W,d0
	cmp.w	#BRICK_COLS,d0
	bhs	.n
	ext.l	d1
	divu	#BRICK_H,d1
	cmp.w	#BRICK_ROWS,d1
	bhs	.n
	move.w	d1,d2
	mulu	#BRICK_COLS,d2
	add.w	d0,d2
	lea	b2_bricks,a0
	tst.b	(a0,d2.w)
	beq	.n
	clr.b	(a0,d2.w)
	moveq	#1,d7
	subq.w	#1,b2_left
	movem.l	d0-d1/d4,-(sp)
	; clear it from the screen
	mulu	#BRICK_W,d0
	add.w	#BRICK_X0,d0
	mulu	#BRICK_H,d1
	add.w	#BRICK_Y0,d1
	moveq	#BRICK_W-1,d2
	moveq	#BRICK_H-1,d3
	moveq	#2,d4
	bsr	restore_rect
	moveq	#SFX_BREAK,d0
	bsr	sfx
	movem.l	(sp)+,d0-d1/d4
	tst.w	b2_cap		; V0.6: now and then a capsule falls out
	bne	.nc
	movem.l	d0-d1,-(sp)
	moveq	#5,d1
	bsr	rnd_range
	move.w	d0,d2
	movem.l	(sp)+,d0-d1
	tst.w	d2
	bne	.nc
	move.w	#1,b2_cap
	move.w	d0,d2
	mulu	#BRICK_W,d2
	add.w	#BRICK_X0+4,d2
	move.w	d2,b2_capx
	move.w	d1,d2
	mulu	#BRICK_H,d2
	add.w	#BRICK_Y0,d2
	move.w	d2,b2_capy
	bsr	b2_capkind
.nc	moveq	#BRICK_ROWS,d0		; higher rows score more
	sub.w	d1,d0
	mulu	#10,d0
	bsr	add_score
	; a little faster every 8 bricks
	move.w	b2_left,d0
	and.w	#7,d0
	bne	.n
	cmp.w	#64,b2_speed
	bge	.n
	addq.w	#3,b2_speed
.n	dbf	d4,.c
	move.w	d7,d0
	movem.l	(sp)+,d1-d7/a0
	rts

; b2_boss_hit: the current ball (b2_bx..) against the Brick Boss
b2_boss_hit:
	movem.l	d0-d1,-(sp)
	tst.w	b2_bhp
	beq	.x

	move.w	b2_bx,d0
	asr.w	#4,d0
	addq.w	#8,d0
	sub.w	b2_bossx,d0
	cmp.w	#40,d0
	bhs	.no
	move.w	b2_by,d0
	asr.w	#4,d0
	addq.w	#8,d0
	sub.w	#B2_BOSSY,d0
	cmp.w	#31,d0
	bhs	.no
	tst.w	b2_bhit			; (once per touch)
	bne	.x
	move.w	#1,b2_bhit
	neg.w	b2_vy
	move.w	b2_vy,d0
	add.w	d0,b2_by
	add.w	d0,b2_by
	subq.w	#1,b2_bhp
	move.l	#200,d0
	bsr	add_score
	tst.w	b2_cap			; (a capsule now and then)
	bne	.ncb
	moveq	#3,d1
	bsr	rnd_range
	tst.w	d0
	bne	.ncb
	move.w	#1,b2_cap
	move.w	b2_bossx,d0
	addq.w	#8,d0
	move.w	d0,b2_capx
	move.w	#B2_BOSSY+24,b2_capy
	bsr	b2_capkind
.ncb
	moveq	#SFX_BREAK,d0
	bsr	sfx
	tst.w	b2_bhp
	bne	.x
	move.l	#3000,d0
	bsr	add_score
	moveq	#SFX_WIN,d0
	bsr	sfx
	bra	.x
.no	clr.w	b2_bhit
.x	movem.l	(sp)+,d0-d1
	rts

; b2_capkind -> b2_capt: L E C M twice as likely as S, a heart is rare
b2_capkind:
	movem.l	d0-d1/a0,-(sp)
	moveq	#12,d1
	bsr	rnd_range
	lea	b2_captab,a0
	moveq	#0,d1
	move.b	(a0,d0.w),d1
	move.w	d1,b2_capt
	movem.l	(sp)+,d0-d1/a0
	rts

; b2_balls_go: every ball moves (or rides the paddle) -> d0 = 1 when all are lost
b2_balls_go:
	movem.l	d1-d7/a0-a3,-(sp)
	moveq	#0,d5
	lea	b2_balls,a3
	moveq	#B2_NB-1,d7
.l	tst.w	(a3)
	beq	.n
	lea	2(a3),a0		; this ball -> b2_bx..b2_soff
	lea	b2_bx,a1
	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	tst.w	b2_stuck
	beq	.mv
	move.w	b2_px,d0		; it rides the paddle
	add.w	b2_soff,d0
	lsl.w	#4,d0
	move.w	d0,b2_bx
	move.w	#(B2_PADY-8)*16,b2_by
	btst	#J_FIRE,joy_new
	beq	.back
	clr.w	b2_stuck
	move.w	b2_speed,d0
	neg.w	d0
	move.w	d0,b2_vy
	moveq	#SFX_BOUNCE,d0
	bsr	sfx
	bra	.back
.mv	movem.l	d5/d7/a3,-(sp)
	bsr	b2_move
	bsr	b2_boss_hit
	movem.l	(sp)+,d5/d7/a3
	tst.w	d0
	beq	.back
	clr.w	(a3)			; this one fell out
	bra	.n
.back	addq.w	#1,d5
	lea	2(a3),a0
	lea	b2_bx,a1
	move.l	(a1)+,(a0)+
	move.l	(a1)+,(a0)+
	move.l	(a1)+,(a0)+
.n	lea	16(a3),a3
	dbf	d7,.l
	moveq	#0,d0
	tst.w	d5
	bne	.x
	moveq	#1,d0
.x	movem.l	(sp)+,d1-d7/a0-a3
	rts

; b2_multi: 3 balls from the first one that is in play
b2_multi:
	movem.l	d0-d3/a0-a1,-(sp)
	lea	b2_balls,a0
	moveq	#B2_NB-1,d0
.f	tst.w	(a0)
	bne	.got
	lea	16(a0),a0
	dbf	d0,.f
	bra	.x
.got	clr.w	10(a0)			; (a stuck ball goes)
	move.w	b2_speed,d3
	neg.w	d3
	move.w	d3,8(a0)
	lea	b2_balls,a1
	moveq	#-40,d2			; the new ones: left and right
	moveq	#B2_NB-1,d0
.m	tst.w	(a1)
	bne	.nm
	move.w	#1,(a1)
	move.w	2(a0),2(a1)
	move.w	4(a0),4(a1)
	move.w	d2,6(a1)
	move.w	d3,8(a1)
	clr.w	10(a1)
	add.w	#80,d2
.nm	lea	16(a1),a1
	dbf	d0,.m
.x	movem.l	(sp)+,d0-d3/a0-a1
	rts

; b2_laser_go: fire shoots two bolts (laser capsule); they break bricks and
; hit the boss
b2_laser_go:
	movem.l	d0-d7/a0-a3,-(sp)
	tst.w	b2_laser
	beq	.mv
	btst	#J_FIRE,joy_new
	beq	.mv
	lea	b2_balls,a0		; (fire frees a stuck ball first)
	moveq	#B2_NB-1,d0
.st	tst.w	(a0)
	beq	.st2
	tst.w	10(a0)
	bne	.mv
.st2	lea	16(a0),a0
	dbf	d0,.st
	lea	b2_bolts,a0
	tst.w	(a0)
	bne	.mv
	tst.w	6(a0)
	bne	.mv
	move.w	#1,(a0)
	move.w	b2_px,d0
	addq.w	#3,d0
	move.w	d0,2(a0)
	move.w	#B2_PADY-6,4(a0)
	move.w	#1,6(a0)
	move.w	b2_px,d0
	add.w	b2_pw,d0
	subq.w	#5,d0
	move.w	d0,8(a0)
	move.w	#B2_PADY-6,10(a0)
	moveq	#SFX_SHOOT,d0
	bsr	sfx
.mv	lea	b2_bolts,a3
	moveq	#B2_NBOLT-1,d7
.l	tst.w	(a3)
	beq	.n
	sub.w	#6,4(a3)
	cmp.w	#B2_TOP,4(a3)
	bge	.in
	clr.w	(a3)
	bra	.n
.in	move.w	2(a3),d0		; a brick? (the ball test with a box round the bolt)
	subq.w	#3,d0
	lsl.w	#4,d0
	move.w	d0,b2_bx
	move.w	4(a3),d0
	lsl.w	#4,d0
	move.w	d0,b2_by
	bsr	b2_bricks_hit
	tst.w	d0
	beq	.boss
	clr.w	(a3)
	bra	.n
.boss	tst.w	b2_bhp
	beq	.draw
	move.w	2(a3),d0
	sub.w	b2_bossx,d0
	cmp.w	#32,d0
	bhs	.draw
	move.w	4(a3),d0
	sub.w	#B2_BOSSY,d0
	cmp.w	#23,d0
	bhs	.draw
	clr.w	(a3)
	subq.w	#1,b2_bhp
	move.l	#200,d0
	bsr	add_score
	moveq	#SFX_BREAK,d0
	bsr	sfx
	tst.w	b2_bhp
	bne	.n
	move.l	#3000,d0
	bsr	add_score
	moveq	#SFX_WIN,d0
	bsr	sfx
	bra	.n
.draw	lea	bobs+B_LASER,a0
	move.w	2(a3),d0
	move.w	4(a3),d1
	bsr	bob
.n	lea	6(a3),a3
	dbf	d7,.l
	movem.l	(sp)+,d0-d7/a0-a3
	rts

	section	data,data
b2_capbobs:	dc.l	bobs+B_HEART,bobs+B_CAP_S,bobs+B_CAP_L,bobs+B_CAP_E,bobs+B_CAP_C,bobs+B_CAP_M
b2_captab:	dc.b	2,2,3,3,4,4,5,5,1,1,0,2
	even

	section	vars,bss
b2_px		ds.w	1
b2_bx		ds.w	1		; the current ball (copied from b2_balls)
b2_by		ds.w	1
b2_vx		ds.w	1
b2_vy		ds.w	1
b2_stuck	ds.w	1
b2_soff		ds.w	1
b2_speed	ds.w	1
b2_pw		ds.w	1
b2_laser	ds.w	1
b2_catch	ds.w	1
b2_balls	ds.w	B2_NB*8		; on, bx, by, vx, vy, stuck, soff, -
b2_bolts	ds.w	B2_NBOLT*3	; on, x, y
b2_lives	ds.w	1
b2_left		ds.w	1
b2_bhp		ds.w	1
b2_bhit		ds.w	1
b2_bossx	ds.w	1
b2_bossd	ds.w	1
b2_firet	ds.w	1
b2_fire		ds.w	1
b2_firex	ds.w	1
b2_firey	ds.w	1
b2_cap		ds.w	1
b2_capx		ds.w	1
b2_capy		ds.w	1
b2_capt		ds.w	1
b2_bricks	ds.b	B2_NBRICKS
	even
	section	code,code
