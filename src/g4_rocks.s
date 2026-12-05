;==============================================================================
;  1979  SPACE ROCKS  -  rotate, thrust, fire; big rocks split into medium
;  and small ones; the screen wraps around.  Positions in 1/64 pixel.
;==============================================================================
B4_NROCK	equ	24
B4_NBUL		equ	4
B4_TOP		equ	16
; rock: on.w, size.w (0 big 1 medium 2 small), x.w, y.w, vx.w, vy.w, var.w, - (16 bytes)
RK_ON		equ	0
RK_SZ		equ	2
RK_X		equ	4
RK_Y		equ	6
RK_VX		equ	8
RK_VY		equ	10
RK_VAR		equ	12

	section	code,code
g4_rocks:
	moveq	#0,d0
	lea	song_era4,a1
	bsr	game_setup
	move.w	#3,b4_lives
	move.w	b4_lives,d0
	bsr	hud_lives
	lea	b4_rocks,a0
	move.w	#B4_NROCK*8-1,d0
.cr	clr.w	(a0)+
	dbf	d0,.cr
	lea	b4_bul,a0
	moveq	#B4_NBUL*4-1,d0
.cb	clr.w	(a0)+
	dbf	d0,.cb
	clr.w	b4_count
	; V0.5: big rocks near the edges: 3, 4, 5 - the boss: 2 and the saucer
	lea	b4_lvrocks,a0
	move.w	cur_level,d0
	add.w	d0,d0
	move.w	(a0,d0.w),d7
	subq.w	#1,d7
.nr	moveq	#0,d0
	bsr	b4_new_rock
	move.w	d7,d0
	lsl.w	#1,d0
	lea	b4_start,a1
	move.w	(a1,d0.w),RK_X(a0)
	move.w	10(a1,d0.w),RK_Y(a0)
	dbf	d7,.nr
	clr.w	b4_bhp
	clr.w	b4_esh
	cmp.w	#3,cur_level
	bne	.nboss
	move.w	#6,b4_bhp
	clr.w	b4_bt
	move.w	#90,b4_bfire
.nboss
	bsr	b4_respawn
	clr.w	b4_dead
.loop	bsr	frame_begin
	tst.w	b4_dead
	beq	.alive
	subq.w	#1,b4_dead
	bne	.rocks
	tst.w	b4_lives
	beq	.lost
	bsr	b4_clear		; (V0.4: only back when the middle is free)
	beq	.wait
	bsr	b4_respawn
	bra	.rocks
.wait	move.w	#1,b4_dead
	bra	.rocks
.alive	bsr	b4_ship
.rocks	bsr	b4_move_rocks
	bsr	b4_move_bullets
	bsr	b4_extras
	tst.w	b4_dead
	bne	.dr
	tst.w	b4_inv
	beq	.coll
	subq.w	#1,b4_inv
	bra	.dr
.coll	bsr	b4_ship_hit
	; draw
.dr	tst.w	b4_dead
	bne	.dboom
	tst.w	b4_inv			; blinking while safe
	beq	.ds
	btst	#2,b4_inv+1
	bne	.dn
.ds	move.w	b4_dir,d0
	lsl.w	#2,d0
	lea	b4_shipgfx,a0
	move.l	(a0,d0.w),a0
	move.w	b4_x,d0
	asr.w	#6,d0
	move.w	b4_y,d1
	asr.w	#6,d1
	bsr	bob
	bra	.dn
.dboom	cmp.w	#70,b4_dead
	blo	.dn
	lea	bobs+B_BOOM,a0
	move.w	b4_x,d0
	asr.w	#6,d0
	move.w	b4_y,d1
	asr.w	#6,d1
	addq.w	#2,d1
	bsr	bob
.dn	lea	b4_rocks,a2
	moveq	#B4_NROCK-1,d7
.drk	tst.w	RK_ON(a2)
	beq	.dnr
	move.w	RK_SZ(a2),d0
	add.w	d0,d0
	add.w	RK_VAR(a2),d0
	lsl.w	#2,d0
	lea	b4_rockgfx,a0
	move.l	(a0,d0.w),a0
	move.w	RK_X(a2),d0
	asr.w	#6,d0
	move.w	RK_Y(a2),d1
	asr.w	#6,d1
	bsr	bob
.dnr	lea	16(a2),a2
	dbf	d7,.drk
	lea	b4_bul,a2
	moveq	#B4_NBUL-1,d7
.dbl	tst.w	(a2)
	beq	.dnb
	lea	bobs+B_BULLET,a0
	move.w	2(a2),d0
	asr.w	#6,d0
	move.w	4(a2),d1
	asr.w	#6,d1
	bsr	bob
.dnb	addq.l	#8,a2
	dbf	d7,.dbl
	bsr	frame_end
	tst.w	b4_count
	bne	.nw
	tst.w	b4_bhp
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

; b4_clear -> Z set when a rock is near the middle (no respawn yet)
b4_clear:
	movem.l	d0-d1/d7/a0,-(sp)
	lea	b4_rocks,a0
	moveq	#B4_NROCK-1,d7
.l	tst.w	RK_ON(a0)
	beq	.n
	move.w	RK_X(a0),d0
	asr.w	#6,d0
	sub.w	#152-56,d0
	cmp.w	#112+16,d0
	bhs	.n
	move.w	RK_Y(a0),d0
	asr.w	#6,d0
	sub.w	#128-56,d0
	cmp.w	#112+16,d0
	bhs	.n
	moveq	#0,d0			; a rock is there
	bra	.x
.n	lea	16(a0),a0
	dbf	d7,.l
	moveq	#1,d0
.x	movem.l	(sp)+,d0-d1/d7/a0
	rts

b4_respawn:
	move.w	#152*64,b4_x
	move.w	#128*64,b4_y
	clr.w	b4_vx
	clr.w	b4_vy
	clr.w	b4_dir
	move.w	#150,b4_inv
	rts

; the ship: rotate, thrust, fire
b4_ship:
	move.b	joy_held,d1
	addq.w	#1,b4_rot
	move.w	b4_rot,d0
	and.w	#3,d0
	bne	.nrot
	btst	#J_LEFT,d1
	beq	.nl
	subq.w	#1,b4_dir
.nl	btst	#J_RIGHT,d1
	beq	.nr
	addq.w	#1,b4_dir
.nr	and.w	#15,b4_dir
.nrot	btst	#J_UP,d1
	beq	.nth
	move.w	b4_dir,d0
	add.w	d0,d0
	lea	b4_sin,a0
	move.w	(a0,d0.w),d2		; sin * 64
	lea	b4_cos,a0
	move.w	(a0,d0.w),d3
	asr.w	#3,d2			; thrust 8/64 px per frame
	asr.w	#3,d3
	add.w	d2,b4_vx
	sub.w	d3,b4_vy
	move.w	b4_rot,d0
	and.w	#7,d0
	bne	.nth
	moveq	#SFX_THRUST,d0
	bsr	sfx
.nth	; speed limit and a little friction
	move.w	b4_rot,d0
	and.w	#3,d0
	bne	.nf
	move.w	b4_vx,d0
	asr.w	#5,d0
	sub.w	d0,b4_vx
	move.w	b4_vy,d0
	asr.w	#5,d0
	sub.w	d0,b4_vy
.nf	move.w	#240,d2
	lea	b4_vx,a0
	bsr	.clamp
	lea	b4_vy,a0
	bsr	.clamp
	move.w	b4_vx,d0
	add.w	d0,b4_x
	move.w	b4_vy,d0
	add.w	d0,b4_y
	lea	b4_x,a0
	moveq	#16,d0
	moveq	#16,d1
	bsr	b4_wrap
	; V0.5 twist: down = hyperspace (somewhere else, a moment safe)
	btst	#J_DOWN,joy_new
	beq	.nhy
	move.w	#288,d1
	bsr	rnd_range
	lsl.w	#6,d0
	move.w	d0,b4_x
	move.w	#200,d1
	bsr	rnd_range
	add.w	#B4_TOP+8,d0
	lsl.w	#6,d0
	move.w	d0,b4_y
	clr.w	b4_vx
	clr.w	b4_vy
	move.w	#40,b4_inv
	moveq	#SFX_WARP,d0
	bsr	sfx
.nhy	; fire
	btst	#J_FIRE,joy_new
	beq	.x
	lea	b4_bul,a2
	moveq	#B4_NBUL-1,d7
.f	tst.w	(a2)
	beq	.got
	addq.l	#8,a2
	dbf	d7,.f
	rts
.got	move.w	#36,(a2)		; life time
	move.w	b4_dir,d0
	add.w	d0,d0
	lea	b4_sin,a0
	move.w	(a0,d0.w),d2
	lea	b4_cos,a0
	move.w	(a0,d0.w),d3
	move.w	b4_x,d0
	add.w	#7*64,d0
	move.w	d2,d4
	asl.w	#3,d4
	add.w	d4,d0
	move.w	d0,2(a2)
	move.w	b4_y,d0
	add.w	#7*64,d0
	move.w	d3,d4
	asl.w	#3,d4
	sub.w	d4,d0
	move.w	d0,4(a2)
	muls	#6,d2			; 6 pixels per frame, straight out of the nose
	muls	#6,d3
	neg.w	d3			; (up = minus y)
	move.w	d2,6(a2)
	move.w	d3,b4_bvy-b4_bul(a2)
	moveq	#SFX_SHOOT,d0
	bsr	sfx
.x	rts
.clamp	cmp.w	(a0),d2
	bge	.c1
	move.w	d2,(a0)
.c1	neg.w	d2
	cmp.w	(a0),d2
	ble	.c2
	move.w	d2,(a0)
.c2	neg.w	d2
	rts

; b4_wrap: a0 = x,y (1/64), d0 = width, d1 = height
b4_wrap:
	movem.l	d0-d3,-(sp)
	move.w	#320,d2			; room for x: 320 - 16*(words-1)
	sub.w	d0,d2
	lsl.w	#6,d2
	move.w	(a0),d3
	bpl	.x1
	add.w	d2,d3
.x1	cmp.w	d2,d3
	blt	.x2
	sub.w	d2,d3
.x2	move.w	d3,(a0)
	move.w	#256-B4_TOP,d2
	sub.w	d1,d2
	lsl.w	#6,d2
	move.w	2(a0),d3
	sub.w	#B4_TOP*64,d3
	bpl	.y1
	add.w	d2,d3
.y1	cmp.w	d2,d3
	blt	.y2
	sub.w	d2,d3
.y2	add.w	#B4_TOP*64,d3
	move.w	d3,2(a0)
	movem.l	(sp)+,d0-d3
	rts

; b4_new_rock: d0 = size -> a0 = the rock (random speed), or a0 = 0
b4_new_rock:
	lea	b4_rocks,a0
	moveq	#B4_NROCK-1,d1
.f	tst.w	RK_ON(a0)
	beq	.got
	lea	16(a0),a0
	dbf	d1,.f
	sub.l	a0,a0
	rts
.got	movem.l	d0-d2,-(sp)
	move.w	#1,RK_ON(a0)
	move.w	d0,RK_SZ(a0)
	addq.w	#1,b4_count
	moveq	#2,d1
	bsr	rnd_range
	move.w	d0,RK_VAR(a0)
	move.w	2(sp),d2		; size (the low word of the saved d0!): small
	addq.w	#3,d2			; ones a little faster (3/4/5)
	moveq	#41,d1
	bsr	rnd_range
	add.w	#24,d0
	mulu	d2,d0
	lsr.w	#3,d0			; (V0.4: half as fast)
	move.w	d0,RK_VX(a0)
	bsr	rnd
	btst	#4,d0
	beq	.p1
	neg.w	RK_VX(a0)
.p1	moveq	#41,d1
	bsr	rnd_range
	add.w	#24,d0
	mulu	d2,d0
	lsr.w	#3,d0			; (V0.4: half as fast)
	move.w	d0,RK_VY(a0)
	bsr	rnd
	btst	#5,d0
	beq	.p2
	neg.w	RK_VY(a0)
.p2	movem.l	(sp)+,d0-d2
	rts

b4_move_rocks:
	lea	b4_rocks,a2
	moveq	#B4_NROCK-1,d7
.l	tst.w	RK_ON(a2)
	beq	.n
	move.w	RK_VX(a2),d0
	add.w	d0,RK_X(a2)
	move.w	RK_VY(a2),d0
	add.w	d0,RK_Y(a2)
	move.w	RK_SZ(a2),d0
	add.w	d0,d0
	lea	b4_sizes,a0
	move.w	(a0,d0.w),d0		; width of the BOB
	move.w	d0,d1
	cmp.w	#16,d1
	bge	.h
	moveq	#8,d1
.h	lea	RK_X(a2),a0
	bsr	b4_wrap
.n	lea	16(a2),a2
	dbf	d7,.l
	rts

; bullets: [life.w, x.w, y.w, vx.w] + vy in b4_bvy
b4_move_bullets:
	lea	b4_bul,a2
	moveq	#B4_NBUL-1,d7
.l	tst.w	(a2)
	beq	.n
	subq.w	#1,(a2)
	beq	.n
	move.w	6(a2),d0
	add.w	d0,2(a2)
	move.w	b4_bvy-b4_bul(a2),d0
	add.w	d0,4(a2)
	lea	2(a2),a0
	moveq	#16,d0
	moveq	#3,d1
	bsr	b4_wrap
	; hits a rock?
	move.w	2(a2),d4
	asr.w	#6,d4
	addq.w	#1,d4			; centre
	move.w	4(a2),d5
	asr.w	#6,d5
	addq.w	#1,d5
	lea	b4_rocks,a3
	moveq	#B4_NROCK-1,d6
.r	tst.w	RK_ON(a3)
	beq	.rn
	move.w	RK_SZ(a3),d0
	add.w	d0,d0
	lea	b4_hit,a0
	move.w	(a0,d0.w),d3		; size of the rock
	move.w	RK_X(a3),d0
	asr.w	#6,d0
	cmp.w	d0,d4
	blt	.rn
	add.w	d3,d0
	cmp.w	d0,d4
	bge	.rn
	move.w	RK_Y(a3),d1
	asr.w	#6,d1
	cmp.w	d1,d5
	blt	.rn
	add.w	d3,d1
	cmp.w	d1,d5
	bge	.rn
	clr.w	(a2)
	movem.l	d6-d7/a2,-(sp)
	move.l	a3,a0
	bsr	b4_split
	movem.l	(sp)+,d6-d7/a2
	bra	.n
.rn	lea	16(a3),a3
	dbf	d6,.r
.n	addq.l	#8,a2
	dbf	d7,.l
	rts

; b4_split: a0 = rock: score, split in two smaller ones (or gone)
b4_split:
	clr.w	RK_ON(a0)
	subq.w	#1,b4_count
	move.w	RK_SZ(a0),d0
	add.w	d0,d0
	lea	b4_points,a1
	moveq	#0,d1
	move.w	(a1,d0.w),d1
	move.l	a0,-(sp)
	move.l	d1,d0
	bsr	add_score
	moveq	#SFX_BOOM,d0
	bsr	sfx
	move.l	(sp)+,a1
	move.w	RK_SZ(a1),d6
	cmp.w	#2,d6
	beq	.x
	addq.w	#1,d6
	moveq	#1,d5
.two	move.w	d6,d0
	bsr	b4_new_rock
	move.l	a0,d0
	beq	.x
	move.w	RK_X(a1),d0		; in the middle of the old one
	move.w	RK_SZ(a1),d1
	cmp.w	#0,d1
	bne	.m
	add.w	#8*64,d0
	move.w	d0,RK_X(a0)
	move.w	RK_Y(a1),d0
	add.w	#8*64,d0
	move.w	d0,RK_Y(a0)
	bra	.nx
.m	add.w	#4*64,d0
	move.w	d0,RK_X(a0)
	move.w	RK_Y(a1),d0
	add.w	#4*64,d0
	move.w	d0,RK_Y(a0)
.nx	dbf	d5,.two
.x	rts

; the ship touches a rock?
b4_ship_hit:
	move.w	b4_x,d4
	asr.w	#6,d4
	addq.w	#8,d4
	move.w	b4_y,d5
	asr.w	#6,d5
	addq.w	#8,d5
	lea	b4_rocks,a3
	moveq	#B4_NROCK-1,d6
.r	tst.w	RK_ON(a3)
	beq	.n
	move.w	RK_SZ(a3),d0
	add.w	d0,d0
	lea	b4_hit,a0
	move.w	(a0,d0.w),d3
	move.w	RK_X(a3),d0
	asr.w	#6,d0
	subq.w	#4,d0
	cmp.w	d0,d4
	blt	.n
	add.w	d3,d0
	addq.w	#6,d0
	cmp.w	d0,d4
	bge	.n
	move.w	RK_Y(a3),d1
	asr.w	#6,d1
	subq.w	#4,d1
	cmp.w	d1,d5
	blt	.n
	add.w	d3,d1
	addq.w	#6,d1
	cmp.w	d1,d5
	bge	.n
	; boom
	move.w	#110,b4_dead
	subq.w	#1,b4_lives
	move.w	b4_lives,d0
	bsr	hud_lives
	moveq	#SFX_LOSE,d0
	bsr	sfx
	move.l	a3,a0
	bra	b4_split
.n	lea	16(a3),a3
	dbf	d6,.r
	rts

; b4_extras: the boss saucer: swoops around, shoots at the ship, 10 hits
b4_extras:
	tst.w	b4_bhp
	beq	.esh
	addq.w	#1,b4_bt
	move.w	b4_bt,d0		; x: a slow sine over the screen, y: a faster one
	and.w	#$ff,d0
	add.w	d0,d0
	lea	sin_tab,a0
	move.w	(a0,d0.w),d0
	muls	#130,d0
	asr.l	#8,d0
	add.w	#136,d0
	move.w	d0,b4_bx
	move.w	b4_bt,d0
	lsl.w	#2,d0
	and.w	#$ff,d0
	add.w	d0,d0
	move.w	(a0,d0.w),d0
	muls	#60,d0
	asr.l	#8,d0
	add.w	#110,d0
	move.w	d0,b4_by
	subq.w	#1,b4_bfire
	bgt	.hit
	move.w	#110,b4_bfire
	tst.w	b4_esh
	bne	.hit
	move.w	#90,b4_esh		; a shot towards the ship (90 frames)
	move.w	b4_bx,d0
	add.w	#22,d0
	lsl.w	#4,d0
	move.w	d0,b4_ex
	move.w	b4_by,d0
	add.w	#12,d0
	lsl.w	#4,d0
	move.w	d0,b4_ey
	move.w	b4_x,d0
	asr.w	#6,d0
	sub.w	b4_bx,d0
	sub.w	#16,d0
	asr.w	#2,d0
	move.w	d0,b4_evx
	move.w	b4_y,d0
	asr.w	#6,d0
	sub.w	b4_by,d0
	asr.w	#2,d0
	move.w	d0,b4_evy
	moveq	#SFX_SHOOT,d0
	bsr	sfx
.hit	; the bullets hit the saucer?
	lea	b4_bul,a2
	moveq	#B4_NBUL-1,d7
.b	tst.w	(a2)
	beq	.bn
	move.w	2(a2),d0
	asr.w	#6,d0
	sub.w	b4_bx,d0
	cmp.w	#48,d0
	bhs	.bn
	move.w	4(a2),d0
	asr.w	#6,d0
	sub.w	b4_by,d0
	cmp.w	#24,d0
	bhs	.bn
	clr.w	(a2)
	move.w	#4,b4_bflash
	subq.w	#1,b4_bhp
	move.l	#200,d0
	bsr	add_score
	moveq	#SFX_HIT,d0
	bsr	sfx
	tst.w	b4_bhp
	bne	.bn
	move.l	#3000,d0
	bsr	add_score
	moveq	#SFX_BOOM,d0
	bsr	sfx
	bra	.esh
.bn	addq.l	#8,a2
	dbf	d7,.b
	; touching the ship?
	tst.w	b4_dead
	bne	.dr
	tst.w	b4_inv
	bne	.dr
	move.w	b4_x,d0
	asr.w	#6,d0
	addq.w	#8,d0
	sub.w	b4_bx,d0
	cmp.w	#48,d0
	bhs	.dr
	move.w	b4_y,d0
	asr.w	#6,d0
	addq.w	#8,d0
	sub.w	b4_by,d0
	cmp.w	#24,d0
	bhs	.dr
	bsr	b4_die
.dr	tst.w	b4_bflash
	beq	.dd
	subq.w	#1,b4_bflash
	btst	#0,b4_bflash+1
	bne	.esh
.dd	lea	bobs+B_BOSS,a0
	move.w	b4_bx,d0
	move.w	b4_by,d1
	bsr	bob
.esh	tst.w	b4_esh			; the saucer's shot
	beq	.x
	subq.w	#1,b4_esh
	move.w	b4_evx,d0
	add.w	d0,b4_ex
	move.w	b4_evy,d0
	add.w	d0,b4_ey
	move.w	b4_ex,d0
	asr.w	#4,d0
	move.w	b4_ey,d1
	asr.w	#4,d1
	cmp.w	#B4_TOP+2,d1
	blt	.eo
	cmp.w	#248,d1
	bgt	.eo
	cmp.w	#312,d0
	bhi	.eo
	tst.w	b4_dead
	bne	.edr
	tst.w	b4_inv
	bne	.edr
	move.w	b4_x,d2
	asr.w	#6,d2
	addq.w	#3,d2
	sub.w	d2,d0
	cmp.w	#10,d0
	bhs	.edr0
	move.w	b4_y,d2
	asr.w	#6,d2
	addq.w	#3,d2
	sub.w	d2,d1
	cmp.w	#10,d1
	bhs	.edr0
	clr.w	b4_esh
	bra	b4_die
.edr0	move.w	b4_ex,d0
	asr.w	#4,d0
	move.w	b4_ey,d1
	asr.w	#4,d1
.edr	lea	bobs+B_ESHOT,a0
	bra	bob
.eo	clr.w	b4_esh
.x	rts

b4_die:					; the ship explodes
	move.w	#110,b4_dead
	subq.w	#1,b4_lives
	move.w	b4_lives,d0
	bsr	hud_lives
	moveq	#SFX_LOSE,d0
	bra	sfx

	section	data,data
b4_shipgfx:
_d	set	0
	rept	16
	dc.l	bobs+B_ROCKET0+_d*(B_ROCKET1-B_ROCKET0)
_d	set	_d+1
	endr
b4_rockgfx:	dc.l	bobs+B_ROCK_B0,bobs+B_ROCK_B1,bobs+B_ROCK_M0,bobs+B_ROCK_M1,bobs+B_ROCK_S0,bobs+B_ROCK_S1
b4_sizes:	dc.w	32,16,16	; BOB widths for the wrap
b4_hit:		dc.w	30,15,8		; size to hit
b4_points:	dc.w	20,50,100
b4_start:	dc.w	16*64,272*64,16*64,272*64,144*64	; x of the first rocks
		dc.w	24*64,24*64,200*64,200*64,24*64		; y
b4_lvrocks:	dc.w	3,4,5,2
; sin/cos * 64 for 16 directions (0 = up, clockwise)
b4_sin:		dc.w	0,24,45,59,64,59,45,24,0,-24,-45,-59,-64,-59,-45,-24
b4_cos:		dc.w	64,59,45,24,0,-24,-45,-59,-64,-59,-45,-24,0,24,45,59

	section	vars,bss
b4_rocks	ds.b	16*B4_NROCK
b4_bul		ds.w	4*B4_NBUL
b4_bvy		ds.w	4*B4_NBUL
b4_bhp		ds.w	1
b4_bt		ds.w	1
b4_bx		ds.w	1
b4_by		ds.w	1
b4_bfire	ds.w	1
b4_bflash	ds.w	1
b4_esh		ds.w	1
b4_ex		ds.w	1
b4_ey		ds.w	1
b4_evx		ds.w	1
b4_evy		ds.w	1
b4_x		ds.w	1
b4_y		ds.w	1
b4_vx		ds.w	1
b4_vy		ds.w	1
b4_dir		ds.w	1
b4_rot		ds.w	1
b4_inv		ds.w	1
b4_dead		ds.w	1
b4_lives	ds.w	1
b4_count	ds.w	1
	section	code,code
