;==============================================================================
;  1983  PIPE BROS.  -  Stronkie and his brother; enemies come out of the
;  pipes; bump the platform under one to flip it, then kick it away.
;  3 rounds.  The brother is a computer helper, or player 2 (joystick in
;  port 1: press its fire to join).
;==============================================================================
B8_NEN		equ	8
; entity (Stronkie, brother): x, y16, vy, ground, dir, anim, state, timer
E_X		equ	0
E_Y		equ	2
E_VY		equ	4
E_GR		equ	6
E_DIR		equ	8
E_ANIM		equ	10
E_ST		equ	12
E_T		equ	14
; enemy: on, x16, y16, vy, dir, state, timer, speed
EN_ON		equ	0
EN_X		equ	2
EN_Y		equ	4
EN_VY		equ	6
EN_DIR		equ	8
EN_ST		equ	10
EN_T		equ	12
EN_SP		equ	14
EN_WALK		equ	0
EN_FALL		equ	1
EN_FLIP		equ	2
EN_KICK		equ	3
EN_WAIT		equ	4

	section	code,code
g8_pipes:
	moveq	#0,d0
	lea	song_era8,a1
	bsr	game_setup
	move.w	#3,g8_lives
	move.w	g8_lives,d0
	bsr	hud_lives
	clr.w	g8_p2
	; V0.5: level 1-3 = round 1-3, the boss = King Crab (round 4: 3 crabs
	; one after another, faster every time, with a crown); the coin twist:
	; every kicked crab drops a coin (+200)
	move.w	cur_level,d0
	addq.w	#1,d0
	move.w	d0,g8_round
	clr.w	g8_coin
.round	bsr	g8_start_round
.loop	bsr	frame_begin
	addq.w	#1,g8_t
	; Stronkie
	lea	g8_pl,a2
	tst.w	E_ST(a2)
	beq	.pa
	subq.w	#1,E_T(a2)
	bne	.bro
	tst.w	g8_lives
	beq	.lost
	bsr	g8_place_player
	bra	.bro
.pa	move.b	joy_held,d7
	move.b	joy_new,d6
	bsr	g8_entity
	; fire: kick a flipped enemy close by
	btst	#J_FIRE,joy_new
	beq	.bro
	bsr	g8_kick_near
.bro	; the brother
	btst	#6,$bfe001		; fire on port 1: player 2 joins
	bne	.np2
	move.w	#1,g8_p2
.np2	lea	g8_br,a2
	tst.w	E_ST(a2)
	beq	.ba
	subq.w	#1,E_T(a2)
	bne	.en
	bsr	g8_place_bro
	bra	.en
.ba	tst.w	g8_p2
	beq	.ai
	move.b	joy2_held,d7
	move.b	d7,d6
	move.b	g8_j2old,d0
	move.b	d7,g8_j2old
	not.b	d0
	and.b	d0,d6
	bra	.bm
.ai	bsr	g8_bro_ai
.bm	bsr	g8_entity
	tst.w	g8_p2
	beq	.en
	btst	#J_FIRE,d6
	beq	.en
	bsr	g8_kick_near
.en	bsr	g8_enemies
	bsr	g8_collide
	bsr	g8_draw
	bsr	g8_coin_go
	bsr	frame_end
	move.w	g8_killed,d0
	cmp.w	g8_total,d0
	beq	.clear
	bsr	common_keys
	tst.w	d0
	beq	.loop
	bmi	.esc
	bra	.won
.clear	; round clear
	lea	linebuf,a1
	lea	str_round,a0
	bsr	strcpy
	move.w	g8_round,d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	lea	str_clear,a0
	bsr	strcpy
	lea	linebuf,a0
	moveq	#11,d2
	bsr	mid_message
	moveq	#SFX_WIN,d0
	bsr	sfx
	moveq	#80,d0
	bsr	wait_frames
	move.w	#118,d0
	moveq	#10,d1
	bsr	restore_band
.won	bsr	win_pause
	moveq	#1,d0
	rts
.lost	bsr	stop_music
	moveq	#30,d0
	bsr	wait_frames
	moveq	#0,d0
	rts
.esc	moveq	#-1,d0
	rts

; the coin: stays a while, Stronkie (or his brother) picks it up
g8_coin_go:
	tst.w	g8_coin
	beq	.x
	subq.w	#1,g8_coin
	lea	g8_pl,a2
	bsr	.take
	lea	g8_br,a2
	bsr	.take
	tst.w	g8_coin
	beq	.x
	lea	bobs+B_COIN,a0
	move.w	g8_coinx,d0
	move.w	g8_coiny,d1
	bra	bob
.take	tst.w	g8_coin
	beq	.t
	move.w	E_X(a2),d0
	sub.w	g8_coinx,d0
	add.w	#12,d0
	cmp.w	#24,d0
	bhs	.t
	move.w	E_Y(a2),d0
	asr.w	#4,d0
	sub.w	g8_coiny,d0
	cmp.w	#26,d0
	bhs	.t
	clr.w	g8_coin
	move.l	#200,d0
	bsr	add_score
	moveq	#SFX_GEM,d0
	bsr	sfx
.t	rts
.x	rts

g8_start_round:
	lea	g8_en,a0
	move.w	#B8_NEN*8-1,d0
.c	clr.w	(a0)+
	dbf	d0,.c
	move.w	g8_round,d0
	add.w	d0,d0
	addq.w	#2,d0			; 4, 6, 8 enemies
	cmp.w	#4,g8_round
	bne	.nk
	moveq	#3,d0			; King Crab: 3 times
.nk	move.w	d0,g8_total
	clr.w	g8_killed
	clr.w	g8_spawned
	move.w	#60,g8_spawnt
	clr.w	g8_side
	bsr	g8_place_player
	bsr	g8_place_bro
	; the round number
	lea	linebuf,a1
	lea	str_round,a0
	bsr	strcpy
	move.w	g8_round,d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	clr.b	(a1)
	lea	linebuf,a0
	moveq	#11,d2
	bsr	mid_message
	moveq	#60,d0
	bsr	wait_frames
	move.w	#118,d0
	moveq	#10,d1
	bra	restore_band

g8_place_player:
	lea	g8_pl,a2
	move.w	#100,E_X(a2)
	move.w	#232*16,E_Y(a2)
	clr.w	E_VY(a2)
	move.w	#1,E_GR(a2)
	clr.w	E_DIR(a2)
	clr.w	E_ST(a2)
	move.w	#90,g8_inv
	rts

g8_place_bro:
	lea	g8_br,a2
	move.w	#204,E_X(a2)
	move.w	#232*16,E_Y(a2)
	clr.w	E_VY(a2)
	move.w	#1,E_GR(a2)
	move.w	#1,E_DIR(a2)
	clr.w	E_ST(a2)
	rts

; g8_floor: d0 = middle x, d1 = old feet, d2 = new feet -> d3 = surface or -1
g8_floor:
	movem.l	d4-d5/a0,-(sp)
	moveq	#-1,d3
	lea	pb_plat,a0
	moveq	#PB_NPLAT-1,d5
.l	move.w	(a0),d4
	cmp.w	d4,d1
	bgt	.n
	cmp.w	d4,d2
	blt	.n
	cmp.w	2(a0),d0
	blt	.n
	cmp.w	4(a0),d0
	bgt	.n
	move.w	d4,d3
	bra	.x
.n	addq.l	#6,a0
	dbf	d5,.l
.x	movem.l	(sp)+,d4-d5/a0
	rts

; g8_entity: a2 = Stronkie or the brother, d7 = held, d6 = new presses
g8_entity:
	moveq	#0,d2
	btst	#J_LEFT,d7
	beq	.nl
	moveq	#-2,d2
	move.w	#1,E_DIR(a2)
.nl	btst	#J_RIGHT,d7
	beq	.nr
	moveq	#2,d2
	clr.w	E_DIR(a2)
.nr	add.w	d2,E_X(a2)
	tst.w	d2
	beq	.st
	addq.w	#1,E_ANIM(a2)
	bra	.lim
.st	clr.w	E_ANIM(a2)
.lim	tst.w	E_X(a2)
	bpl	.l1
	clr.w	E_X(a2)
.l1	cmp.w	#304,E_X(a2)
	ble	.l2
	move.w	#304,E_X(a2)
.l2	tst.w	E_GR(a2)
	beq	.air
	btst	#J_UP,d6
	beq	.sup
	clr.w	E_GR(a2)
	move.w	#-86,E_VY(a2)
	moveq	#SFX_JUMP,d0
	bsr	sfx
	bra	.air
.sup	move.w	E_X(a2),d0
	addq.w	#8,d0
	move.w	E_Y(a2),d1
	asr.w	#4,d1
	move.w	d1,d2
	bsr	g8_floor
	tst.w	d3
	bpl	.x
	clr.w	E_GR(a2)
	clr.w	E_VY(a2)
.air	move.w	E_VY(a2),d0
	addq.w	#4,d0
	cmp.w	#80,d0
	ble	.a1
	moveq	#80,d0
.a1	move.w	d0,E_VY(a2)
	move.w	E_Y(a2),d1
	asr.w	#4,d1			; old feet
	add.w	d0,E_Y(a2)
	move.w	E_Y(a2),d2
	asr.w	#4,d2			; new feet
	tst.w	d0
	bpl	.down
	; going up: the head bumps the underside of a platform
	move.w	E_X(a2),d0
	addq.w	#8,d0
	lea	pb_plat,a0
	moveq	#PB_NPLAT-1,d5
.b	move.w	(a0),d4
	addq.w	#8,d4			; underside
	move.w	d1,d3
	sub.w	#16,d3			; old head
	cmp.w	d4,d3
	blt	.bn
	move.w	d2,d3
	sub.w	#16,d3			; new head
	cmp.w	d4,d3
	bge	.bn
	cmp.w	2(a0),d0
	blt	.bn
	cmp.w	4(a0),d0
	bgt	.bn
	; bump!
	add.w	#16,d4
	lsl.w	#4,d4
	move.w	d4,E_Y(a2)
	move.w	#8,E_VY(a2)
	move.w	(a0),d1			; the platform
	bsr	g8_bump
	bra	.x
.bn	addq.l	#6,a0
	dbf	d5,.b
	bra	.x
.down	move.w	E_X(a2),d0
	addq.w	#8,d0
	bsr	g8_floor
	tst.w	d3
	bmi	.x
	lsl.w	#4,d3
	move.w	d3,E_Y(a2)
	move.w	#1,E_GR(a2)
	clr.w	E_VY(a2)
.x	rts

; g8_bump: d0 = x of the head, d1 = surface y of the bumped platform
g8_bump:
	movem.l	d0-d4/a0,-(sp)
	moveq	#SFX_KICK,d0
	bsr	sfx
	movem.l	(sp),d0-d1
	lea	g8_en,a0
	moveq	#B8_NEN-1,d4
.l	tst.w	EN_ON(a0)
	beq	.n
	move.w	EN_ST(a0),d2
	cmp.w	#EN_WALK,d2
	beq	.c
	cmp.w	#EN_FLIP,d2
	bne	.n
.c	move.w	EN_Y(a0),d3
	asr.w	#4,d3
	cmp.w	d1,d3
	bne	.n
	move.w	EN_X(a0),d3
	asr.w	#4,d3
	addq.w	#8,d3
	sub.w	d0,d3
	bpl	.a
	neg.w	d3
.a	cmp.w	#22,d3
	bgt	.n
	cmp.w	#EN_FLIP,d2
	beq	.un
	move.w	#EN_FLIP,EN_ST(a0)
	move.w	#400,EN_T(a0)
	movem.l	d0-d1,-(sp)
	moveq	#10,d0
	bsr	add_score
	movem.l	(sp)+,d0-d1
	bra	.n
.un	move.w	#EN_WALK,EN_ST(a0)	; bumped again: back on its feet
.n	lea	16(a0),a0
	dbf	d4,.l
	movem.l	(sp)+,d0-d4/a0
	rts

; g8_kick_near: a2 = who kicks: a flipped enemy close by on the same level
g8_kick_near:
	move.w	E_X(a2),d4
	move.w	E_Y(a2),d5
	asr.w	#4,d5
	lea	g8_en,a0
	moveq	#B8_NEN-1,d7
.l	tst.w	EN_ON(a0)
	beq	.n
	cmp.w	#EN_FLIP,EN_ST(a0)
	bne	.n
	move.w	EN_Y(a0),d1
	asr.w	#4,d1
	cmp.w	d5,d1
	bne	.n
	move.w	EN_X(a0),d0
	asr.w	#4,d0
	sub.w	d4,d0
	move.w	d0,d1
	bpl	.a
	neg.w	d1
.a	cmp.w	#26,d1
	bgt	.n
	bsr	g8_kicked
.n	lea	16(a0),a0
	dbf	d7,.l
	rts

; g8_kicked: a0 = enemy, d0 = its x - the kicker's x (direction)
g8_kicked:
	move.w	#EN_KICK,EN_ST(a0)
	move.w	#-50,EN_VY(a0)
	moveq	#1,d1
	tst.w	d0
	bpl	.r
	moveq	#-1,d1
.r	move.w	d1,EN_DIR(a0)
	addq.w	#1,g8_killed
	movem.l	d0-d1/a0,-(sp)
	tst.w	g8_coin			; a coin drops where it was kicked
	bne	.nc
	move.w	#150,g8_coin
	move.w	EN_X(a0),d0
	asr.w	#4,d0
	move.w	d0,g8_coinx
	move.w	EN_Y(a0),d0
	asr.w	#4,d0
	sub.w	#16,d0
	move.w	d0,g8_coiny
.nc	move.l	#500,d0
	bsr	add_score
	moveq	#SFX_BREAK,d0
	bsr	sfx
	movem.l	(sp)+,d0-d1/a0
	rts

g8_enemies:
	; a new one out of a top pipe
	move.w	g8_spawned,d0
	cmp.w	g8_total,d0
	bhs	.move
	cmp.w	#4,g8_round		; King Crab: the next only when the last is gone
	bne	.ns
	cmp.w	g8_killed,d0
	bne	.move
.ns	subq.w	#1,g8_spawnt
	bgt	.move
	lea	g8_en,a0
	moveq	#B8_NEN-1,d1
.f	tst.w	EN_ON(a0)
	beq	.got
	lea	16(a0),a0
	dbf	d1,.f
	bra	.move
.got	addq.w	#1,g8_spawned
	move.w	#110,g8_spawnt
	move.w	#1,EN_ON(a0)
	bsr	g8_out_of_pipe
.move	lea	g8_en,a2
	moveq	#B8_NEN-1,d7
.e	tst.w	EN_ON(a2)
	beq	.next
	move.w	EN_ST(a2),d0
	cmp.w	#EN_WAIT,d0
	beq	.wait
	cmp.w	#EN_FLIP,d0
	beq	.flip
	cmp.w	#EN_KICK,d0
	beq	.kick
	cmp.w	#EN_FALL,d0
	beq	.fall
	; walking
	move.w	EN_SP(a2),d0
	muls	EN_DIR(a2),d0
	add.w	d0,EN_X(a2)
	move.w	EN_X(a2),d0
	asr.w	#4,d0
	move.w	EN_Y(a2),d1
	asr.w	#4,d1
	cmp.w	#232,d1			; on the floor: the bottom pipes
	bne	.up
	cmp.w	#2,d0
	blt	.pipe
	cmp.w	#302,d0
	bgt	.pipe
	bra	.sup
.up	tst.w	d0			; upper platforms: turn at the edges of the screen
	bgt	.u1
	move.w	#1,EN_DIR(a2)
	clr.w	EN_X(a2)
.u1	cmp.w	#304,d0
	blt	.sup
	move.w	#-1,EN_DIR(a2)
	move.w	#304*16,EN_X(a2)
.sup	move.w	EN_X(a2),d0
	asr.w	#4,d0
	addq.w	#8,d0
	move.w	d1,d2
	bsr	g8_floor
	tst.w	d3
	bpl	.next
	move.w	#EN_FALL,EN_ST(a2)
	clr.w	EN_VY(a2)
	bra	.next
.pipe	move.w	#EN_WAIT,EN_ST(a2)	; in the pipe, out at the top later
	move.w	#80,EN_T(a2)
	bra	.next
.wait	subq.w	#1,EN_T(a2)
	bne	.next
	move.l	a2,a0
	bsr	g8_out_of_pipe
	bra	.next
.flip	subq.w	#1,EN_T(a2)
	bne	.next
	move.w	#EN_WALK,EN_ST(a2)	; back up, and angrier
	add.w	#6,EN_SP(a2)
	bra	.next
.fall	move.w	EN_VY(a2),d0
	addq.w	#4,d0
	cmp.w	#64,d0
	ble	.f1
	moveq	#64,d0
.f1	move.w	d0,EN_VY(a2)
	move.w	EN_Y(a2),d1
	asr.w	#4,d1
	add.w	d0,EN_Y(a2)
	move.w	EN_Y(a2),d2
	asr.w	#4,d2
	move.w	EN_X(a2),d0
	asr.w	#4,d0
	addq.w	#8,d0
	bsr	g8_floor
	tst.w	d3
	bmi	.next
	lsl.w	#4,d3
	move.w	d3,EN_Y(a2)
	move.w	#EN_WALK,EN_ST(a2)
	bra	.next
.kick	add.w	#4,EN_VY(a2)
	move.w	EN_VY(a2),d0
	add.w	d0,EN_Y(a2)
	move.w	EN_DIR(a2),d0
	muls	#48,d0
	add.w	d0,EN_X(a2)
	move.w	EN_X(a2),d0
	asr.w	#4,d0
	bmi	.gone
	cmp.w	#304,d0
	bgt	.gone
	move.w	EN_Y(a2),d0
	asr.w	#4,d0
	cmp.w	#260,d0
	blt	.next
.gone	clr.w	EN_ON(a2)
.next	lea	16(a2),a2
	dbf	d7,.e
	rts

; g8_out_of_pipe: a0 = enemy -> comes out of the next top pipe
g8_out_of_pipe:
	move.w	#EN_WALK,EN_ST(a0)
	move.w	#88*16,EN_Y(a0)
	clr.w	EN_VY(a0)
	move.w	g8_round,d0
	lsl.w	#2,d0
	add.w	#12,d0			; 16, 20, 24 /16 pixel per frame
	cmp.w	#4,g8_round
	bne	.nk
	move.w	g8_killed,d0		; King Crab: 24, 30, 36
	mulu	#6,d0
	add.w	#24,d0
.nk	move.w	d0,EN_SP(a0)
	eor.w	#1,g8_side
	beq	.r
	move.w	#28*16,EN_X(a0)
	move.w	#1,EN_DIR(a0)
	rts
.r	move.w	#276*16,EN_X(a0)
	move.w	#-1,EN_DIR(a0)
	rts

; who touches whom
g8_collide:
	tst.w	g8_inv
	beq	.c
	subq.w	#1,g8_inv
.c	lea	g8_pl,a2
	moveq	#0,d6			; 0 = Stronkie, 1 = brother
.who	tst.w	E_ST(a2)
	bne	.nextw
	move.w	E_X(a2),d4
	move.w	E_Y(a2),d5
	asr.w	#4,d5
	lea	g8_en,a0
	moveq	#B8_NEN-1,d7
.l	tst.w	EN_ON(a0)
	beq	.n
	move.w	EN_ST(a0),d2
	cmp.w	#EN_KICK,d2
	beq	.n
	cmp.w	#EN_WAIT,d2
	beq	.n
	move.w	EN_X(a0),d0
	asr.w	#4,d0
	sub.w	d4,d0
	move.w	d0,d1
	bpl	.a
	neg.w	d1
.a	cmp.w	#12,d1
	bgt	.n
	move.w	EN_Y(a0),d1
	asr.w	#4,d1
	sub.w	d5,d1
	bpl	.b
	neg.w	d1
.b	cmp.w	#12,d1
	bgt	.n
	cmp.w	#EN_FLIP,d2
	bne	.hurt
	bsr	g8_kicked		; touch a flipped one: kick it away
	bra	.n
.hurt	tst.w	d6
	bne	.bro
	tst.w	g8_inv
	bne	.n
	move.w	#1,E_ST(a2)		; Stronkie loses a life
	move.w	#80,E_T(a2)
	subq.w	#1,g8_lives
	move.w	g8_lives,d0
	bsr	hud_lives
	moveq	#SFX_LOSE,d0
	bsr	sfx
	bra	.nextw
.bro	move.w	#1,E_ST(a2)		; the brother is stunned for a while
	move.w	#150,E_T(a2)
	moveq	#SFX_SPLAT,d0
	bsr	sfx
	bra	.nextw
.n	lea	16(a0),a0
	dbf	d7,.l
.nextw	lea	g8_br,a2
	addq.w	#1,d6
	cmp.w	#2,d6
	blo	.who
	rts

; the brother as a computer helper -> d7 held, d6 new
g8_bro_ai:
	moveq	#0,d7
	moveq	#0,d6
	move.w	E_X(a2),d4
	move.w	E_Y(a2),d5
	asr.w	#4,d5
	move.w	g8_pl+E_X,d3		; default: near Stronkie
	add.w	#28,d3
	clr.w	g8_prio
	lea	g8_en,a0
	moveq	#B8_NEN-1,d1
.l	tst.w	EN_ON(a0)
	beq	.n
	move.w	EN_Y(a0),d0
	asr.w	#4,d0			; its feet
	move.w	EN_X(a0),d2
	asr.w	#4,d2			; its x
	cmp.w	#EN_FLIP,EN_ST(a0)
	bne	.w
	cmp.w	d5,d0			; flipped on my level: go and kick it
	bne	.n
	move.w	d2,d3
	move.w	#3,g8_prio
	bra	.n
.w	cmp.w	#EN_WALK,EN_ST(a0)
	bne	.n
	cmp.w	d5,d0
	bne	.above
	sub.w	d4,d2			; walking on my level and close: jump
	bpl	.p
	neg.w	d2
.p	cmp.w	#30,d2
	bgt	.n
	bset	#J_UP,d6
	bra	.n
.above	add.w	#48,d0			; on the platform right above me: bump it
	cmp.w	d5,d0
	bne	.n
	cmp.w	#2,g8_prio
	bhs	.n
	move.w	#2,g8_prio
	move.w	d2,d3
	sub.w	d4,d2
	bpl	.q
	neg.w	d2
.q	cmp.w	#8,d2
	bgt	.n
	bset	#J_UP,d6
.n	lea	16(a0),a0
	dbf	d1,.l
	; walk to x = d3
	move.w	d3,d0
	sub.w	d4,d0
	cmp.w	#3,d0
	ble	.nr
	bset	#J_RIGHT,d7
.nr	cmp.w	#-3,d0
	bge	.nl
	bset	#J_LEFT,d7
.nl	rts

g8_draw:
	; enemies
	lea	g8_en,a2
	moveq	#B8_NEN-1,d7
.e	tst.w	EN_ON(a2)
	beq	.en
	move.w	EN_ST(a2),d0
	cmp.w	#EN_WAIT,d0
	beq	.en
	move.w	EN_X(a2),d2
	asr.w	#4,d2
	cmp.w	#EN_FLIP,d0
	beq	.fl
	cmp.w	#EN_KICK,d0
	beq	.fl2
	move.w	g8_t,d1
	lsr.w	#3,d1
	and.w	#1,d1
	lea	g8_crabs,a0
	tst.w	EN_DIR(a2)
	bpl	.cr
	addq.w	#2,d1
.cr	lsl.w	#2,d1
	move.l	(a0,d1.w),a0
	bra	.d
.fl	cmp.w	#60,EN_T(a2)		; about to get up: shaking
	bhs	.fl2
	btst	#1,g8_t+1
	beq	.fl2
	addq.w	#1,d2
.fl2	lea	bobs+B_CRAB_FLIP,a0
.d	move.w	d2,d0
	move.w	EN_Y(a2),d1
	asr.w	#4,d1
	sub.w	#14,d1
	bsr	bob
	cmp.w	#4,g8_round		; King Crab wears a crown
	bne	.en
	cmp.w	#EN_KICK,EN_ST(a2)
	beq	.en
	subq.w	#5,d1
	lea	bobs+B_CROWN,a0
	bsr	bob
.en	lea	16(a2),a2
	dbf	d7,.e
	; the brother, Stronkie
	lea	g8_br,a2
	lea	g8_brofr,a3
	bsr	.who
	lea	g8_pl,a2
	lea	g8_stfr,a3
	tst.w	g8_inv
	beq	.who
	btst	#2,g8_inv+1
	bne	.x
.who	tst.w	E_ST(a2)
	beq	.ok
	cmp.l	#g8_br,a2		; a stunned brother is not there
	beq	.x
	move.l	16(a3),a0		; hurt
	bra	.dw
.ok	tst.w	E_GR(a2)
	bne	.walk
	move.l	20(a3),a0		; jump
	tst.w	E_DIR(a2)
	beq	.dw
	move.l	24(a3),a0
	bra	.dw
.walk	move.w	E_ANIM(a2),d0
	lsr.w	#2,d0
	and.w	#3,d0
	tst.w	E_DIR(a2)
	beq	.wr
	addq.w	#7,d0			; (left frames after hurt and jumps)
.wr	lsl.w	#2,d0
	move.l	(a3,d0.w),a0
.dw	move.w	E_X(a2),d0
	move.w	E_Y(a2),d1
	asr.w	#4,d1
	sub.w	#16,d1
	bsr	bob
.x	rts

	section	data,data
g8_crabs	dc.l	bobs+B_CRAB1,bobs+B_CRAB2,bobs+B_CRAB1_L,bobs+B_CRAB2_L
; walk right x4, hurt, jump right, jump left, walk left x4
g8_stfr		dc.l	bobs+B_ST_STAND_R,bobs+B_ST_WALK1_R,bobs+B_ST_STAND_R,bobs+B_ST_WALK2_R
		dc.l	bobs+B_ST_HURT_R,bobs+B_ST_JUMP_R,bobs+B_ST_JUMP_L
		dc.l	bobs+B_ST_STAND_L,bobs+B_ST_WALK1_L,bobs+B_ST_STAND_L,bobs+B_ST_WALK2_L
g8_brofr	dc.l	bobs+B_BRO_STAND_R,bobs+B_BRO_WALK1_R,bobs+B_BRO_STAND_R,bobs+B_BRO_WALK2_R
		dc.l	bobs+B_BRO_HURT_R,bobs+B_BRO_JUMP_R,bobs+B_BRO_JUMP_L
		dc.l	bobs+B_BRO_STAND_L,bobs+B_BRO_WALK1_L,bobs+B_BRO_STAND_L,bobs+B_BRO_WALK2_L
str_round	dc.b	'ROUND ',0
str_clear	dc.b	' CLEAR!',0
	even

	section	vars,bss
g8_en		ds.b	16*B8_NEN
g8_pl		ds.b	16
g8_br		ds.b	16
g8_round	ds.w	1
g8_total	ds.w	1
g8_killed	ds.w	1
g8_spawned	ds.w	1
g8_coin		ds.w	1
g8_coinx	ds.w	1
g8_coiny	ds.w	1
g8_spawnt	ds.w	1
g8_side		ds.w	1
g8_lives	ds.w	1
g8_inv		ds.w	1
g8_p2		ds.w	1
g8_t		ds.w	1
g8_prio		ds.w	1
g8_j2old	ds.b	1
	even
	section	code,code
