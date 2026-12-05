;==============================================================================
;  1981  BARREL BEAST  -  climb ladders and girders to the friend at the top,
;  jump over the barrels the big friendly beast rolls down, the hammer
;  smashes them for a while.
;==============================================================================
B6_NBAR		equ	8
B6_TOP		equ	BB_NLEV-1	; the level of the friend
; levels (bb_levels): y, x0, x1, dir  (8 bytes); ladders: x, from level (4 bytes)
; barrel: on, x, y16, lv, state, vy, scored, -  (16 bytes)
BR_ON		equ	0
BR_X		equ	2
BR_Y		equ	4
BR_LV		equ	6
BR_ST		equ	8
BR_VY		equ	10
BR_SC		equ	12
P_WALK		equ	0
P_JUMP		equ	1
P_CLIMB		equ	2
P_FALL		equ	3
P_DEAD		equ	4

	section	code,code
g6_barrel:
	moveq	#0,d0
	lea	song_era6,a1
	bsr	game_setup
	move.w	#3,g6_lives
	move.w	g6_lives,d0
	bsr	hud_lives
	clr.w	g6_hamtaken
	; V0.5: the beast throws faster in every level; from level 3 the barrels
	; roll faster; the boss: climb to the top 3 times to beat the beast
	lea	g6_lvthrow,a0
	move.w	cur_level,d0
	add.w	d0,d0
	move.w	(a0,d0.w),g6_tbase
	clr.w	g6_bhp
	cmp.w	#3,cur_level
	bne	.nb
	move.w	#2,g6_bhp		; (2 climbs)
	bsr	g6_show_bhp
.nb	bsr	g6_reset
	; the hammer lies on its girder
	bsr	g6_draw_hammer_bg
.loop	bsr	frame_begin
	addq.w	#1,g6_t
	cmp.w	#P_DEAD,g6_state
	bne	.alive
	subq.w	#1,g6_dead
	bne	.bar
	tst.w	g6_lives
	beq	.lost
	bsr	g6_reset
	bra	.bar
.alive	bsr	g6_player
	cmp.w	#B6_TOP,g6_lv
	bne	.bar
	cmp.w	#1,g6_bhp		; the boss: up 3 times
	bls	.won
	subq.w	#1,g6_bhp
	bsr	g6_show_bhp
	moveq	#SFX_WIN,d0
	bsr	sfx
	move.l	#1000,d0
	bsr	add_score
	bsr	g6_reset
.bar	bsr	g6_beast
	bsr	g6_barrels
	cmp.w	#P_DEAD,g6_state
	beq	.draw
	bsr	g6_collide
.draw	bsr	g6_draw
	bsr	frame_end
	bsr	common_keys
	tst.w	d0
	beq	.loop
	bmi	.esc
	bra	.win2
.won	bsr	g6_draw
	bsr	frame_end
.win2	; the friend is happy
	bsr	stop_music
	moveq	#SFX_WIN,d0
	bsr	sfx
	lea	str_hero,a0
	moveq	#112,d0
	moveq	#30,d1
	moveq	#9,d2
	bsr	print_sh
	moveq	#90,d0
	bsr	wait_frames
	moveq	#1,d0
	rts
.lost	bsr	stop_music
	moveq	#30,d0
	bsr	wait_frames
	moveq	#0,d0
	rts
.esc	moveq	#-1,d0
	rts

g6_reset:
	move.w	#24,g6_x
	clr.w	g6_lv
	move.w	bb_levels,d0
	lsl.w	#4,d0
	move.w	d0,g6_y16
	move.w	#P_WALK,g6_state
	clr.w	g6_dir
	clr.w	g6_ham
	lea	g6_bar,a0
	move.w	#B6_NBAR*8-1,d0
.c	clr.w	(a0)+
	dbf	d0,.c
	move.w	#60,g6_throw
	clr.w	g6_arms
	rts

g6_draw_hammer_bg:
	tst.w	g6_hamtaken
	bne	.x
	lea	bobs+B_HAMMER,a0
	move.w	#BB_HAMX,d0
	lea	bb_levels+BB_HAMLV*8,a1
	move.w	(a1),d1
	sub.w	#12,d1
	bra	bob_static
.x	rts

; level a1 = bb_levels + lv*8
g6_level:
	lea	bb_levels,a1
	move.w	d0,-(sp)
	lsl.w	#3,d0
	add.w	d0,a1
	move.w	(sp)+,d0
	rts

g6_player:
	move.w	g6_state,d0
	cmp.w	#P_JUMP,d0
	beq	g6_p_air
	cmp.w	#P_FALL,d0
	beq	g6_p_air
	cmp.w	#P_CLIMB,d0
	beq	g6_p_climb
	; walking
	move.b	joy_held,d1
	moveq	#0,d2
	btst	#J_LEFT,d1
	beq	.nl
	moveq	#-1,d2
	move.w	#1,g6_dir
.nl	btst	#J_RIGHT,d1
	beq	.nr
	moveq	#1,d2
	clr.w	g6_dir
.nr	move.w	d2,g6_jx
	tst.w	d2
	beq	.still
	add.w	d2,g6_x
	btst	#0,g6_t+1		; 1.5 pixels per frame
	beq	.n2
	add.w	d2,g6_x
.n2	addq.w	#1,g6_anim
	bra	.lim
.still	clr.w	g6_anim
.lim	cmp.w	#4,g6_x
	bge	.l1
	move.w	#4,g6_x
.l1	cmp.w	#300,g6_x
	ble	.l2
	move.w	#300,g6_x
.l2	; the hammer
	tst.w	g6_hamtaken
	bne	.nh
	cmp.w	#BB_HAMLV,g6_lv
	bne	.nh
	move.w	g6_x,d0
	sub.w	#BB_HAMX,d0
	bpl	.h1
	neg.w	d0
.h1	cmp.w	#10,d0
	bgt	.nh
	move.w	#1,g6_hamtaken
	move.w	#500,g6_ham
	move.w	#BB_HAMX,d0
	lea	bb_levels+BB_HAMLV*8,a1
	move.w	(a1),d1
	sub.w	#12,d1
	moveq	#16,d2
	moveq	#12,d3
	moveq	#2,d4
	bsr	restore_rect
	moveq	#SFX_POWER,d0
	bsr	sfx
.nh	tst.w	g6_ham
	beq	.noham
	subq.w	#1,g6_ham
	bra	.edge			; with the hammer: no jumping, no ladders
.noham	; ladders
	move.b	joy_held,d1
	btst	#J_UP,d1
	beq	.nup
	move.w	g6_lv,d0
	bsr	g6_find_ladder
	bmi	.nup
	bra	.climb
.nup	btst	#J_DOWN,d1
	beq	.ndn
	move.w	g6_lv,d0
	subq.w	#1,d0
	bmi	.ndn
	bsr	g6_find_ladder
	bmi	.ndn
.climb	move.w	d0,g6_lad
	lsl.w	#2,d0
	lea	bb_ladders,a0
	move.w	(a0,d0.w),g6_x
	move.w	#P_CLIMB,g6_state
	rts
.ndn	; jump
	btst	#J_FIRE,joy_new
	beq	.edge
	move.w	#P_JUMP,g6_state
	move.w	#-46,g6_vy
	move.w	g6_y16,g6_fall0
	moveq	#SFX_JUMP,d0
	bsr	sfx
	rts
.edge	; walked off the girder?
	move.w	g6_lv,d0
	bsr	g6_level
	move.w	g6_x,d0
	addq.w	#8,d0
	cmp.w	2(a1),d0
	blt	.fall
	cmp.w	4(a1),d0
	bgt	.fall
	rts
.fall	move.w	#P_FALL,g6_state
	clr.w	g6_vy
	move.w	g6_y16,g6_fall0
	rts

; g6_find_ladder: d0 = from level -> d0 = ladder index near the player, or -1
g6_find_ladder:
	movem.l	d1-d3/a0,-(sp)
	lea	bb_ladders,a0
	moveq	#0,d3
.l	cmp.w	2(a0),d0
	bne	.n
	move.w	(a0),d1
	sub.w	g6_x,d1
	bpl	.a
	neg.w	d1
.a	cmp.w	#5,d1
	bgt	.n
	move.w	d3,d0
	movem.l	(sp)+,d1-d3/a0
	tst.w	d0
	rts
.n	addq.l	#4,a0
	addq.w	#1,d3
	cmp.w	#BB_NLAD,d3
	blo	.l
	moveq	#-1,d0
	movem.l	(sp)+,d1-d3/a0
	rts

g6_p_climb:
	move.w	g6_lad,d0
	lsl.w	#2,d0
	lea	bb_ladders,a0
	move.w	2(a0,d0.w),d0		; from level
	move.w	d0,d5
	bsr	g6_level
	move.w	(a1),d6			; bottom y
	move.w	8(a1),d7		; top y
	move.w	g6_y16,d4
	asr.w	#4,d4
	move.b	joy_held,d1
	btst	#J_UP,d1
	beq	.nu
	subq.w	#1,d4
	addq.w	#1,g6_anim
	cmp.w	d7,d4
	bgt	.set
	move.w	d7,d4			; at the top
	addq.w	#1,d5
	move.w	d5,g6_lv
	move.w	#P_WALK,g6_state
	bra	.set
.nu	btst	#J_DOWN,d1
	beq	.set
	addq.w	#1,d4
	addq.w	#1,g6_anim
	cmp.w	d6,d4
	blt	.set
	move.w	d6,d4			; at the bottom
	move.w	d5,g6_lv
	move.w	#P_WALK,g6_state
.set	lsl.w	#4,d4
	move.w	d4,g6_y16
	rts

; jumping or falling
g6_p_air:
	move.w	g6_jx,d0
	add.w	d0,g6_x
	cmp.w	#4,g6_x
	bge	.a1
	move.w	#4,g6_x
.a1	cmp.w	#300,g6_x
	ble	.a2
	move.w	#300,g6_x
.a2	move.w	g6_vy,d0
	addq.w	#3,d0
	cmp.w	#64,d0
	ble	.a3
	moveq	#64,d0
.a3	move.w	d0,g6_vy
	move.w	g6_y16,d1
	add.w	d0,d1
	move.w	d1,g6_y16
	tst.w	d0
	bmi	.x
	; landing on a girder (the first one at or below the feet)
	asr.w	#4,d1
	move.w	g6_x,d2
	addq.w	#8,d2
	lea	bb_levels,a1
	moveq	#0,d3
.l	move.w	(a1),d4
	cmp.w	d4,d1
	blt	.n
	move.w	g6_y16,d5
	sub.w	g6_vy,d5
	asr.w	#4,d5
	cmp.w	d4,d5			; was above it last frame?
	bgt	.n
	cmp.w	2(a1),d2
	blt	.n
	cmp.w	4(a1),d2
	bgt	.n
	; landed
	move.w	d4,d5
	lsl.w	#4,d5
	move.w	d5,g6_y16
	sub.w	g6_fall0,d5
	cmp.w	#24*16,d5		; fell too far
	bgt	g6_die
	move.w	d3,g6_lv
	move.w	#P_WALK,g6_state
	rts
.n	addq.l	#8,a1
	addq.w	#1,d3
	cmp.w	#BB_NLEV,d3
	blo	.l
	cmp.w	#250,d1			; off the bottom
	bgt	g6_die
.x	rts

g6_die:
	move.w	#P_DEAD,g6_state
	move.w	#80,g6_dead
	subq.w	#1,g6_lives
	move.w	g6_lives,d0
	bsr	hud_lives
	moveq	#SFX_LOSE,d0
	bra	sfx

g6_show_bhp:				; BEAST <<< (top left, under the HUD)
	movem.l	d0-d4/a0,-(sp)
	moveq	#8,d0
	moveq	#20,d1
	moveq	#80,d2
	moveq	#8,d3
	bsr	restore_rect
	tst.w	g6_bhp
	beq	.x
	lea	str_beast,a0
	moveq	#8,d0
	moveq	#20,d1
	moveq	#14,d2
	bsr	print_sh
	move.w	g6_bhp,d3
	subq.w	#1,d3
	moveq	#56,d0
	lea	str_heart,a0
	moveq	#9,d2
.l	bsr	print
	addq.w	#8,d0
	dbf	d3,.l
.x	movem.l	(sp)+,d0-d4/a0
	rts

g6_beast:
	tst.w	g6_arms
	beq	.t
	subq.w	#1,g6_arms
	cmp.w	#8,g6_arms
	bne	.x
	; let go of a barrel
	lea	g6_bar,a0
	moveq	#B6_NBAR-1,d0
.f	tst.w	BR_ON(a0)
	beq	.got
	lea	16(a0),a0
	dbf	d0,.f
	rts
.got	move.w	#1,BR_ON(a0)
	move.w	#44,BR_X(a0)
	move.w	#5,BR_LV(a0)
	lea	bb_levels+5*8,a1
	move.w	(a1),d0
	lsl.w	#4,d0
	move.w	d0,BR_Y(a0)
	clr.w	BR_ST(a0)
	clr.w	BR_VY(a0)
	clr.w	BR_SC(a0)
	rts
.t	subq.w	#1,g6_throw
	bgt	.x
	move.w	#24,g6_arms
	moveq	#41,d1
	bsr	rnd_range
	add.w	g6_tbase,d0
	move.w	d0,g6_throw
.x	rts

g6_barrels:
	lea	g6_bar,a2
	moveq	#B6_NBAR-1,d7
.b	tst.w	BR_ON(a2)
	beq	.next
	move.w	BR_ST(a2),d0
	cmp.w	#1,d0
	beq	.fall
	cmp.w	#2,d0
	beq	.ladder
	; rolling
	move.w	BR_LV(a2),d0
	bsr	g6_level
	move.w	6(a1),d2		; direction
	add.w	d2,BR_X(a2)
	btst	#0,g6_t+1
	beq	.r1
	add.w	d2,BR_X(a2)
.r1	cmp.w	#2,cur_level		; from level 3: 2 pixels a frame
	blo	.r2
	btst	#0,g6_t+1
	bne	.r2
	add.w	d2,BR_X(a2)
.r2	move.w	BR_X(a2),d3
	addq.w	#8,d3
	tst.w	BR_LV(a2)
	bne	.nz
	cmp.w	#12,d3			; into the corner: gone
	bgt	.nz
	clr.w	BR_ON(a2)
	bra	.next
.nz	cmp.w	2(a1),d3
	blt	.edge
	cmp.w	4(a1),d3
	bgt	.edge
	; a ladder going down here? sometimes take it
	move.w	BR_LV(a2),d0
	subq.w	#1,d0
	bmi	.next
	lea	bb_ladders,a0
	moveq	#BB_NLAD-1,d4
.ld	cmp.w	2(a0),d0
	bne	.ln
	move.w	(a0),d5
	sub.w	BR_X(a2),d5
	cmp.w	#1,d5
	bhi	.ln			; (unsigned: 0 or 1 only)
	moveq	#4,d1
	bsr	rnd_range
	tst.w	d0
	bne	.next
	move.w	(a0),BR_X(a2)
	move.w	#2,BR_ST(a2)
	bra	.next
.ln	addq.l	#4,a0
	dbf	d4,.ld
	bra	.next
.edge	move.w	#1,BR_ST(a2)
	clr.w	BR_VY(a2)
	bra	.next
.fall	move.w	BR_VY(a2),d0
	addq.w	#3,d0
	move.w	d0,BR_VY(a2)
	add.w	d0,BR_Y(a2)
	move.w	BR_LV(a2),d0
	subq.w	#1,d0
	bmi	.gone
	bsr	g6_level
	move.w	(a1),d1
	lsl.w	#4,d1
	cmp.w	BR_Y(a2),d1
	bgt	.next
	move.w	d1,BR_Y(a2)
	move.w	d0,BR_LV(a2)
	clr.w	BR_ST(a2)
	clr.w	BR_SC(a2)
	bra	.next
.ladder	add.w	#16,BR_Y(a2)		; down the ladder, 1 pixel per frame
	move.w	BR_LV(a2),d0
	subq.w	#1,d0
	bsr	g6_level
	move.w	(a1),d1
	lsl.w	#4,d1
	cmp.w	BR_Y(a2),d1
	bgt	.next
	move.w	d1,BR_Y(a2)
	move.w	d0,BR_LV(a2)
	clr.w	BR_ST(a2)
	clr.w	BR_SC(a2)
	bra	.next
.gone	clr.w	BR_ON(a2)
.next	lea	16(a2),a2
	dbf	d7,.b
	rts

g6_collide:
	move.w	g6_x,d4
	move.w	g6_y16,d5
	asr.w	#4,d5			; feet
	lea	g6_bar,a2
	moveq	#B6_NBAR-1,d7
.b	tst.w	BR_ON(a2)
	beq	.next
	move.w	BR_X(a2),d0
	move.w	BR_Y(a2),d1
	asr.w	#4,d1			; barrel bottom
	; the hammer smashes it
	tst.w	g6_ham
	beq	.nh
	move.w	d4,d2
	sub.w	#14,d2
	cmp.w	d2,d0
	blt	.nh
	add.w	#42,d2
	cmp.w	d2,d0
	bgt	.nh
	move.w	d5,d2
	sub.w	d1,d2
	cmp.w	#-4,d2
	blt	.nh
	cmp.w	#30,d2
	bgt	.nh
	clr.w	BR_ON(a2)
	move.l	#300,d0
	bsr	add_score
	moveq	#SFX_BREAK,d0
	bsr	sfx
	bra	.next
.nh	; touching it?
	move.w	d0,d2
	add.w	#13,d2
	move.w	d4,d3
	addq.w	#3,d3
	cmp.w	d3,d2
	blt	.over
	add.w	#9,d3
	move.w	d0,d2
	addq.w	#1,d2
	cmp.w	d3,d2
	bgt	.over
	move.w	d1,d2			; vertical: barrel d1-11..d1, player d5-14..d5
	sub.w	#11,d2
	cmp.w	d5,d2
	bgt	.over2
	move.w	d5,d3
	sub.w	#14,d3
	cmp.w	d1,d3
	bgt	.over2
	bra	g6_die
.over2	; jumped over it: points (once)
	tst.w	BR_SC(a2)
	bne	.next
	cmp.w	#P_JUMP,g6_state
	bne	.next
	move.w	d1,d2
	sub.w	d5,d2
	cmp.w	#28,d2
	bgt	.next
	tst.w	d2
	bmi	.next
	move.w	#1,BR_SC(a2)
	moveq	#100,d0
	bsr	add_score
	moveq	#SFX_SELECT,d0
	bsr	sfx
.over
.next	lea	16(a2),a2
	dbf	d7,.b
	rts

g6_draw:
	; the beast
	lea	bobs+B_BEAST1,a0
	tst.w	g6_arms
	beq	.b
	lea	bobs+B_BEAST2,a0
.b	moveq	#8,d0
	lea	bb_levels+5*8,a1
	move.w	(a1),d1
	sub.w	#26,d1
	bsr	bob
	; barrels
	lea	g6_bar,a2
	moveq	#B6_NBAR-1,d7
.br	tst.w	BR_ON(a2)
	beq	.bn
	lea	bobs+B_BARREL1,a0
	move.w	BR_X(a2),d0
	lsr.w	#2,d0
	btst	#0,d0
	beq	.b1
	lea	bobs+B_BARREL2,a0
.b1	move.w	BR_X(a2),d0
	move.w	BR_Y(a2),d1
	asr.w	#4,d1
	sub.w	#12,d1
	bsr	bob
.bn	lea	16(a2),a2
	dbf	d7,.br
	; Stronkie
	move.w	g6_state,d0
	cmp.w	#P_DEAD,d0
	bne	.nd
	lea	bobs+B_ST_HURT_R,a0
	bra	.ds
.nd	cmp.w	#P_CLIMB,d0
	bne	.nc
	lea	bobs+B_ST_CLIMB1_R,a0
	btst	#3,g6_anim+1
	beq	.ds
	lea	bobs+B_ST_CLIMB2_R,a0
	bra	.ds
.nc	cmp.w	#P_WALK,d0
	beq	.walk
	lea	bobs+B_ST_JUMP_R,a0
	tst.w	g6_dir
	beq	.ds
	lea	bobs+B_ST_JUMP_L,a0
	bra	.ds
.walk	move.w	g6_anim,d0
	lsr.w	#2,d0
	and.w	#3,d0
	lsl.w	#2,d0
	lea	walk_frames,a0
	tst.w	g6_dir
	beq	.r
	lea	walk_frames_l,a0
.r	move.l	(a0,d0.w),a0
.ds	move.w	g6_x,d0
	move.w	g6_y16,d1
	asr.w	#4,d1
	sub.w	#16,d1
	bsr	bob
	; the hammer in his hands
	tst.w	g6_ham
	beq	.x
	lea	bobs+B_HAMMER,a0
	move.w	g6_x,d0
	move.w	g6_y16,d1
	asr.w	#4,d1
	btst	#3,g6_t+1
	beq	.up
	sub.w	#14,d1			; forward
	add.w	#12,d0
	tst.w	g6_dir
	beq	.hd
	sub.w	#24,d0
	bpl	.hd
	moveq	#0,d0
	bra	.hd
.up	sub.w	#28,d1			; above the head
.hd	bsr	bob
.x	rts

	section	data,data
g6_lvthrow	dc.w	110,80,60,40
str_beast	dc.b	'BEAST',0
	even
str_hero	dc.b	'MY HERO!',0
	even

	section	vars,bss
g6_bar		ds.b	16*B6_NBAR
g6_x		ds.w	1
g6_y16		ds.w	1
g6_lv		ds.w	1
g6_state	ds.w	1
g6_vy		ds.w	1
g6_jx		ds.w	1
g6_dir		ds.w	1
g6_anim		ds.w	1
g6_lad		ds.w	1
g6_fall0	ds.w	1
g6_ham		ds.w	1
g6_hamtaken	ds.w	1
g6_lives	ds.w	1
g6_dead		ds.w	1
g6_throw	ds.w	1
g6_tbase	ds.w	1
g6_bhp		ds.w	1
g6_arms		ds.w	1
g6_t		ds.w	1
	section	code,code
