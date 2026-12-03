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

	section	code,code
g2_bricks:
	lea	bg_bricks,a0
	lea	song_era2,a1
	bsr	game_setup
	lea	b2_bricks,a0
	move.w	#B2_NBRICKS-1,d0
.f	move.b	#1,(a0)+
	dbf	d0,.f
	move.w	#B2_NBRICKS,b2_left
	move.w	#3,b2_lives
	move.w	b2_lives,d0
	bsr	hud_lives
	move.w	#144,b2_px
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
.c1	cmp.w	#B2_RIGHT-B2_PW,b2_px
	ble	.c2
	move.w	#B2_RIGHT-B2_PW,b2_px
.c2	tst.w	b2_stuck
	beq	.free
	move.w	b2_px,d0		; the ball sits on the paddle
	add.w	#12,d0
	lsl.w	#4,d0
	move.w	d0,b2_bx
	move.w	#(B2_PADY-8)*16,b2_by
	btst	#J_FIRE,joy_new
	beq	.draw
	clr.w	b2_stuck
	moveq	#SFX_BOUNCE,d0
	bsr	sfx
	bra	.draw
.free	bsr	b2_move
	tst.w	d0
	beq	.draw
	; the ball is lost
	moveq	#SFX_LOSE,d0
	bsr	sfx
	subq.w	#1,b2_lives
	move.w	b2_lives,d0
	bsr	hud_lives
	tst.w	b2_lives
	beq	.lost
	bsr	b2_newball
.draw	lea	bobs+B_BOARD,a0
	move.w	b2_px,d0
	move.w	#B2_BOBY,d1
	bsr	bob
	lea	bobs+B_BALL2,a0
	move.w	b2_bx,d0
	asr.w	#4,d0
	move.w	b2_by,d1
	asr.w	#4,d1
	bsr	bob
	bsr	frame_end
	tst.w	b2_left
	beq	.won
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
	move.w	#1,b2_stuck
	move.w	#24,b2_vx
	move.w	#-40,b2_vy
	move.w	#40,b2_speed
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
	add.w	#B2_PW,d2
	cmp.w	d2,d0
	bgt	.out
	; bounce: the further from the middle, the steeper
	addq.w	#4,d0
	sub.w	b2_px,d0
	sub.w	#B2_PW/2,d0		; -20..20
	muls	#3,d0
	move.w	d0,b2_vx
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
	bsr	fill_rect
	moveq	#SFX_BREAK,d0
	bsr	sfx
	movem.l	(sp)+,d0-d1/d4
	moveq	#BRICK_ROWS,d0		; higher rows score more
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

	section	vars,bss
b2_px		ds.w	1
b2_bx		ds.w	1
b2_by		ds.w	1
b2_vx		ds.w	1
b2_vy		ds.w	1
b2_speed	ds.w	1
b2_stuck	ds.w	1
b2_lives	ds.w	1
b2_left		ds.w	1
b2_bricks	ds.b	B2_NBRICKS
	even
	section	code,code
