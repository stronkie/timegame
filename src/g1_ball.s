;==============================================================================
;  1972  STRONK-BALL  -  2 paddles, 1 glowing ball, first to 5 wins
;  Stronkie is the left paddle, a robot the right one.
;  Positions in 1/16 pixel.
;==============================================================================
B1_TOP		equ	24		; playfield (between the walls)
B1_BOT		equ	248
B1_PH		equ	40		; paddle height
B1_PX		equ	24		; Stronkie's paddle (4 wide)
B1_RX		equ	292		; the robot's paddle
B1_BALL		equ	7		; ball size
B1_WIN		equ	5

	section	code,code
g1_ball:
	moveq	#0,d0
	lea	song_era1,a1
	bsr	game_setup
	moveq	#0,d0
	bsr	hud_lives
	; V0.5 levels: first to 3 (levels 1-3), the boss Mega Robot: first to 5,
	; a paddle of 64; from level 2 a x2 gem at the net
	move.w	#3,b1_win
	move.w	#B1_PH,b1_rph
	move.w	cur_level,d0
	mulu	#7,d0
	move.w	d0,b1_lvsp
	cmp.w	#3,cur_level
	bne	.nbs
	move.w	#5,b1_win
	move.w	#64,b1_rph
	add.w	#6,b1_lvsp
.nbs	clr.w	b1_double
	clr.w	b1_gem
	bsr	b1_newgem
	move.w	#(B1_TOP+B1_BOT-B1_PH)/2,b1_py
	move.w	#(B1_TOP+B1_BOT-B1_PH)/2*16,b1_ry
	clr.w	b1_ps
	clr.w	b1_rs
	bsr	b1_scores
	moveq	#1,d0
	bsr	b1_serve
.loop	bsr	frame_begin
	; Stronkie's paddle
	move.b	joy_held,d1
	btst	#J_UP,d1
	beq	.nu
	subq.w	#3,b1_py
.nu	btst	#J_DOWN,d1
	beq	.nd
	addq.w	#3,b1_py
.nd	cmp.w	#B1_TOP,b1_py
	bge	.c1
	move.w	#B1_TOP,b1_py
.c1	cmp.w	#B1_BOT-B1_PH,b1_py
	ble	.c2
	move.w	#B1_BOT-B1_PH,b1_py
.c2	bsr	b1_robot
	tst.w	b1_wait
	beq	.move
	subq.w	#1,b1_wait
	bra	.draw
.move	bsr	b1_ball
	tst.w	d0
	beq	.draw
	bmi	.rpoint
	; Stronkie scores
	addq.w	#1,b1_ps
	tst.w	b1_double		; the x2 gem: this point counts twice
	beq	.n2
	clr.w	b1_double
	addq.w	#1,b1_ps
	move.w	b1_win,d0
	cmp.w	b1_ps,d0
	bge	.n2
	move.w	d0,b1_ps
.n2	bsr	b1_newgem
	move.l	#100,d0
	bsr	add_score
	moveq	#SFX_WIN,d0
	bsr	sfx
	bsr	b1_scores
	move.w	b1_win,d0
	cmp.w	b1_ps,d0
	ble	.won
	moveq	#1,d0
	bsr	b1_serve
	bra	.draw
.rpoint	addq.w	#1,b1_rs
	moveq	#SFX_LOSE,d0
	bsr	sfx
	bsr	b1_scores
	move.w	b1_win,d0
	cmp.w	b1_rs,d0
	ble	.lost
	bsr	b1_newgem
	moveq	#-1,d0
	bsr	b1_serve
.draw	lea	bobs+B_PADDLE_L,a0
	move.w	#B1_PX-1,d0
	move.w	b1_py,d1
	bsr	bob
	lea	bobs+B_ST_STAND_R,a0
	moveq	#4,d0
	move.w	b1_py,d1
	add.w	#12,d1
	bsr	bob
	lea	bobs+B_PADDLE_R,a0
	move.w	#B1_RX-3,d0
	move.w	b1_ry,d1
	asr.w	#4,d1
	bsr	bob
	cmp.w	#B1_PH,b1_rph		; the boss: a longer paddle
	beq	.np2
	add.w	#24,d1
	bsr	bob
.np2	tst.w	b1_gem
	beq	.ng
	lea	bobs+B_GEM,a0
	move.w	#152,d0
	move.w	b1_gemy,d1
	bsr	bob
.ng
	lea	bobs+B_ROBOT,a0
	move.w	#300,d0
	move.w	b1_ry,d1
	asr.w	#4,d1
	add.w	#12,d1
	bsr	bob
	tst.w	b1_wait
	beq	.db
	btst	#2,b1_wait+1		; the ball blinks before the serve
	bne	.nb
.db	lea	bobs+B_BALL,a0
	move.w	b1_bx,d0
	asr.w	#4,d0
	move.w	b1_by,d1
	asr.w	#4,d1
	bsr	bob
.nb	bsr	frame_end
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

; b1_serve: d0 = direction (1 = to the robot, -1 = to Stronkie)
b1_serve:
	move.w	#160*16-3*16,b1_bx
	move.w	#136*16,b1_by
	move.w	#40,b1_speed
	move.w	d0,d1
	muls	#40,d1
	move.w	d1,b1_vx
	moveq	#41,d1
	bsr	rnd_range
	sub.w	#20,d0
	move.w	d0,b1_vy
	move.w	#60,b1_wait
	rts

; b1_ball: move -> d0 = 0, 1 (Stronkie scored), -1 (robot scored)
b1_ball:
	move.w	b1_vx,d0
	add.w	d0,b1_bx
	move.w	b1_vy,d0
	add.w	d0,b1_by
	tst.w	b1_gem			; through the x2 gem (only on Stronkie's shot)
	beq	.ng
	tst.w	b1_vx
	ble	.ng
	move.w	b1_bx,d0
	asr.w	#4,d0
	sub.w	#148,d0
	cmp.w	#18,d0
	bhs	.ng
	move.w	b1_by,d0
	asr.w	#4,d0
	sub.w	b1_gemy,d0
	add.w	#6,d0
	cmp.w	#18,d0
	bhs	.ng
	clr.w	b1_gem
	move.w	#1,b1_double
	movem.l	d0-d1,-(sp)
	moveq	#SFX_GEM,d0
	bsr	sfx
	movem.l	(sp)+,d0-d1
.ng
	; walls
	move.w	b1_by,d1
	asr.w	#4,d1
	cmp.w	#B1_TOP,d1
	bge	.w1
	move.w	#B1_TOP*16,b1_by
	neg.w	b1_vy
	bsr	.bounce
.w1	cmp.w	#B1_BOT-B1_BALL,d1
	ble	.w2
	move.w	#(B1_BOT-B1_BALL)*16,b1_by
	neg.w	b1_vy
	bsr	.bounce
.w2	move.w	b1_bx,d0
	asr.w	#4,d0			; ball x
	move.w	b1_by,d1
	asr.w	#4,d1			; ball y
	; Stronkie's paddle
	tst.w	b1_vx
	bpl	.right
	cmp.w	#B1_PX+4,d0
	bgt	.out
	cmp.w	#B1_PX-6,d0
	blt	.out
	move.w	b1_py,d2
	moveq	#B1_PH,d5
	bsr	.hitr
	tst.w	d3
	beq	.out
	move.w	#(B1_PX+5)*16,b1_bx
	bsr	.faster
	move.w	b1_speed,b1_vx
	; the robot aims somewhere new
	moveq	#33,d1
	bsr	rnd_range
	sub.w	#16,d0
	move.w	d0,b1_err
	bra	.out
.right	cmp.w	#B1_RX-B1_BALL,d0
	blt	.out
	cmp.w	#B1_RX+2,d0
	bgt	.out
	move.w	b1_ry,d2
	asr.w	#4,d2
	move.w	b1_rph,d5
	bsr	.hitr
	tst.w	d3
	beq	.out
	move.w	#(B1_RX-B1_BALL-1)*16,b1_bx
	bsr	.faster
	move.w	b1_speed,d0
	neg.w	d0
	move.w	d0,b1_vx
.out	move.w	b1_bx,d0
	asr.w	#4,d0
	cmp.w	#2,d0
	bge	.o1
	moveq	#-1,d0
	rts
.o1	cmp.w	#310,d0
	ble	.o2
	moveq	#1,d0
	rts
.o2	moveq	#0,d0
	rts
.hitr	; d1 = ball y, d2 = paddle top, d5 = height -> d3 = 1 hit (and the new vy)
	moveq	#0,d3
	move.w	d1,d4
	add.w	#B1_BALL,d4
	cmp.w	d2,d4
	blt	.hx
	move.w	d2,d4
	add.w	d5,d4
	cmp.w	d4,d1
	bgt	.hx
	moveq	#1,d3
	move.w	d1,d4			; offset from the middle of the paddle
	add.w	#B1_BALL/2,d4
	sub.w	d2,d4
	lsr.w	#1,d5
	sub.w	d5,d4
	muls	#3,d4
	cmp.w	#80,d4
	ble	.h1
	moveq	#80,d4
.h1	cmp.w	#-80,d4
	bge	.h2
	moveq	#-80,d4
.h2	move.w	d4,b1_vy
	movem.l	d0-d1,-(sp)
	moveq	#SFX_HIT,d0
	bsr	sfx
	movem.l	(sp)+,d0-d1
.hx	rts
.faster	addq.w	#4,b1_speed
	cmp.w	#110,b1_speed
	ble	.f
	move.w	#110,b1_speed
.f	rts
.bounce	movem.l	d0-d1,-(sp)
	moveq	#SFX_BOUNCE,d0
	bsr	sfx
	movem.l	(sp)+,d0-d1
	rts

; the robot: follows the ball (when it comes his way), not too fast
b1_robot:
	move.w	#(B1_TOP+B1_BOT)/2,d1	; target: the middle
	tst.w	b1_vx
	ble	.t
	move.w	b1_by,d1
	asr.w	#4,d1
	add.w	b1_err,d1
.t	move.w	b1_rph,d2
	lsr.w	#1,d2
	sub.w	d2,d1
	lsl.w	#4,d1
	sub.w	b1_ry,d1		; distance (1/16)
	move.w	#36,d2			; max speed: a bit faster later (and per level)
	add.w	b1_lvsp,d2
	add.w	b1_ps,d2
	add.w	b1_ps,d2
	add.w	b1_ps,d2
	cmp.w	d2,d1
	ble	.a
	move.w	d2,d1
.a	neg.w	d2
	cmp.w	d2,d1
	bge	.b
	move.w	d2,d1
.b	add.w	d1,b1_ry
	cmp.w	#B1_TOP*16,b1_ry
	bge	.c
	move.w	#B1_TOP*16,b1_ry
.c	move.w	#B1_BOT,d0
	sub.w	b1_rph,d0
	lsl.w	#4,d0
	cmp.w	b1_ry,d0
	bge	.d
	move.w	d0,b1_ry
.d	rts

b1_newgem:				; the x2 gem at the net (from level 2)
	clr.w	b1_gem
	tst.w	cur_level
	beq	.x
	tst.w	b1_double
	bne	.x
	move.w	#B1_BOT-B1_TOP-40,d1
	bsr	rnd_range
	add.w	#B1_TOP+12,d0
	move.w	d0,b1_gemy
	move.w	#1,b1_gem
.x	rts

b1_scores:				; big digits: Stronkie left, robot right
	moveq	#112,d0
	moveq	#30,d1
	moveq	#16,d2
	moveq	#16,d3
	moveq	#0,d4
	bsr	restore_rect
	move.w	#192,d0
	bsr	restore_rect
	lea	linebuf,a0
	move.w	b1_ps,d0
	add.b	#'0',d0
	move.b	d0,(a0)
	clr.b	1(a0)
	moveq	#112,d0
	moveq	#30,d1
	moveq	#6,d2
	bsr	print2
	move.w	b1_rs,d0
	add.b	#'0',d0
	move.b	d0,(a0)
	move.w	#192,d0
	moveq	#18,d2
	bsr	print2
	rts

	section	vars,bss
b1_py		ds.w	1
b1_ry		ds.w	1
b1_bx		ds.w	1
b1_by		ds.w	1
b1_vx		ds.w	1
b1_vy		ds.w	1
b1_speed	ds.w	1
b1_ps		ds.w	1
b1_rs		ds.w	1
b1_wait		ds.w	1
b1_err		ds.w	1
b1_win		ds.w	1
b1_rph		ds.w	1
b1_lvsp		ds.w	1
b1_double	ds.w	1
b1_gem		ds.w	1
b1_gemy		ds.w	1
	section	code,code
