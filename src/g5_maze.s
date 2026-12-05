;==============================================================================
;  1980  MUNCH MAZE  -  eat every pellet, 4 blobs chase Stronkie,
;  a Power Star lets him chase them for 10 seconds.
;  Positions in pixels inside the maze (16x16 tiles).
;==============================================================================
B5_POWER	equ	500		; 10 seconds
; blob: x, y, dir, state, timer, kind, acc, scared   (16 bytes)
BL_X		equ	0
BL_Y		equ	2
BL_DIR		equ	4
BL_ST		equ	6
BL_T		equ	8
BL_KIND		equ	10
BL_ACC		equ	12
BL_SC		equ	14
ST_HOME		equ	0
ST_LEAVE	equ	1
ST_ROAM		equ	2
ST_EYES		equ	4
ST_ENTER	equ	5
GATE_X		equ	9*16
GATE_Y		equ	5*16
HOME_Y		equ	7*16

	section	code,code
g5_maze:
	moveq	#0,d0
	lea	song_era5,a1
	bsr	game_setup
	lea	maze_map,a0
	lea	g5_map,a1
	move.w	#MZ_W*MZ_H-1,d0
.cp	move.b	(a0)+,(a1)+
	dbf	d0,.cp
	move.w	#MZ_PELLETS,g5_left
	; V0.5: power time and blob speed per level; the boss: King Blob (the red
	; one with a crown) must be eaten 3 times; twist: a freeze gem appears
	lea	g5_ptimes,a0
	move.w	cur_level,d0
	add.w	d0,d0
	move.w	(a0,d0.w),g5_ptime
	clr.w	g5_king
	cmp.w	#3,cur_level
	bne	.nk
	move.w	#2,g5_king		; (eat him twice)
.nk	clr.w	g5_freeze
	clr.w	g5_gem
	clr.w	g5_gemdone
	move.w	#3,g5_lives
	move.w	g5_lives,d0
	bsr	hud_lives
	bsr	g5_reset
.loop	bsr	frame_begin
	addq.w	#1,g5_t
	tst.w	g5_dead
	bne	.dying
	; the player: 2 steps of 1 pixel
	bsr	g5_want_dir
	bsr	g5_player_step
	bsr	g5_player_step
	; the power star
	tst.w	g5_power
	beq	.np
	subq.w	#1,g5_power
	bne	.np
	lea	g5_blobs,a0		; over: nobody is scared any more
	moveq	#3,d0
.ns	clr.w	BL_SC(a0)
	lea	16(a0),a0
	dbf	d0,.ns
.np	tst.w	g5_freeze		; the freeze gem: the blobs stand still
	beq	.mv
	subq.w	#1,g5_freeze
	bra	.nmv
.mv	bsr	g5_blobs_move
.nmv	bsr	g5_gem_go
	bsr	g5_collide
	bra	.draw
.dying	subq.w	#1,g5_dead
	bne	.draw
	tst.w	g5_lives
	beq	.lost
	bsr	g5_reset
.draw	bsr	g5_draw
	bsr	frame_end
	tst.w	g5_left
	beq	.won
	cmp.w	#3,cur_level		; the boss: King Blob eaten 3 times
	bne	.nkw
	tst.w	g5_king
	beq	.won
.nkw
	bsr	common_keys
	tst.w	d0
	beq	.loop
	bmi	.esc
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

; the freeze gem: after 60 pellets at the start place for 10 seconds
g5_gem_go:
	tst.w	g5_gem
	bne	.on
	tst.w	g5_gemdone
	bne	.x
	move.w	#MZ_PELLETS-60,d0
	cmp.w	g5_left,d0
	blo	.x
	move.w	#1,g5_gemdone
	move.w	#500,g5_gem
	rts
.on	subq.w	#1,g5_gem
	move.w	g5_px,d0
	sub.w	#MZ_PX*16-8,d0
	cmp.w	#17,d0
	bhs	.x
	move.w	g5_py,d0
	sub.w	#MZ_PY*16-8,d0
	cmp.w	#17,d0
	bhs	.x
	clr.w	g5_gem
	move.w	#200,g5_freeze
	move.l	#500,d0
	bsr	add_score
	moveq	#SFX_GEM,d0
	bsr	sfx
.x	rts

g5_reset:
	move.w	#MZ_PX*16,g5_px
	move.w	#MZ_PY*16,g5_py
	move.w	#1,g5_pdir		; left
	move.w	#-1,g5_want
	move.w	#1,g5_face
	clr.w	g5_power
	clr.w	g5_dead
	lea	g5_blobs,a0
	lea	g5_start,a1
	moveq	#3,d1
.b	move.w	(a1)+,BL_X(a0)
	move.w	(a1)+,BL_Y(a0)
	move.w	(a1)+,BL_ST(a0)
	move.w	(a1)+,BL_T(a0)
	move.w	#1,BL_DIR(a0)
	moveq	#3,d0
	sub.w	d1,d0
	move.w	d0,BL_KIND(a0)
	clr.w	BL_ACC(a0)
	clr.w	BL_SC(a0)
	lea	16(a0),a0
	dbf	d1,.b
	rts

g5_want_dir:
	move.b	joy_held,d1
	btst	#J_RIGHT,d1
	beq	.1
	clr.w	g5_want
.1	btst	#J_LEFT,d1
	beq	.2
	move.w	#1,g5_want
.2	btst	#J_UP,d1
	beq	.3
	move.w	#2,g5_want
.3	btst	#J_DOWN,d1
	beq	.4
	move.w	#3,g5_want
.4	; turning round is allowed at once
	move.w	g5_pdir,d0
	bmi	.x
	eor.w	#1,d0
	cmp.w	g5_want,d0
	bne	.x
	move.w	d0,g5_pdir
.x	rts

; tile: d0 = tile x, d1 = tile y -> d2 = map byte, a0 = its address
g5_tile:
	move.w	d1,d2
	mulu	#MZ_W,d2
	add.w	d0,d2
	lea	g5_map,a0
	add.w	d2,a0
	moveq	#0,d2
	move.b	(a0),d2
	rts

; open: d0/d1 tile, d3 = dir -> Z clear when the tile in that direction is open
g5_open:
	movem.l	d0-d2/a0,-(sp)
	add.w	d3,d3
	lea	g5_dx,a0
	add.w	(a0,d3.w),d0
	lea	g5_dy,a0
	add.w	(a0,d3.w),d1
	lsr.w	#1,d3
	bsr	g5_tile
	cmp.b	#1,d2
	beq	.no
	cmp.b	#4,d2
	beq	.no
	cmp.b	#5,d2
	beq	.no
	movem.l	(sp)+,d0-d2/a0
	moveq	#1,d2			; (Z clear)
	rts
.no	movem.l	(sp)+,d0-d2/a0
	moveq	#0,d2
	rts

g5_player_step:
	move.w	g5_px,d0
	move.w	g5_py,d1
	move.w	d0,d2
	or.w	d1,d2
	and.w	#15,d2
	bne	.move
	; at the middle of a tile: eat, turn, stop
	lsr.w	#4,d0
	lsr.w	#4,d1
	bsr	g5_eat
	move.w	g5_want,d3
	bmi	.keep
	bsr	g5_open
	beq	.keep
	move.w	d3,g5_pdir
	bra	.go
.keep	move.w	g5_pdir,d3
	bmi	.x
	bsr	g5_open
	bne	.go
	move.w	#-1,g5_pdir
	rts
.go
.move	move.w	g5_pdir,d3
	bmi	.x
	cmp.w	#2,d3
	bhs	.v
	move.w	d3,g5_face
.v	add.w	d3,d3
	lea	g5_dx,a0
	move.w	(a0,d3.w),d0
	add.w	d0,g5_px
	lea	g5_dy,a0
	move.w	(a0,d3.w),d0
	add.w	d0,g5_py
	addq.w	#1,g5_anim
.x	rts

; g5_eat: d0/d1 = tile of the player
g5_eat:
	movem.l	d0-d4/a0,-(sp)
	bsr	g5_tile
	cmp.b	#2,d2
	beq	.pellet
	cmp.b	#3,d2
	beq	.power
	bra	.x
.pellet	clr.b	(a0)
	subq.w	#1,g5_left
	lsl.w	#4,d0
	add.w	#MZ_X+6,d0
	lsl.w	#4,d1
	add.w	#MZ_Y+6,d1
	moveq	#4,d2
	moveq	#4,d3
	moveq	#2,d4
	bsr	restore_rect
	moveq	#10,d0
	bsr	add_score
	not.b	g5_eatsnd
	beq	.x
	moveq	#SFX_EAT,d0
	bsr	sfx
	bra	.x
.power	clr.b	(a0)
	subq.w	#1,g5_left
	lsl.w	#4,d0
	add.w	#MZ_X,d0
	lsl.w	#4,d1
	add.w	#MZ_Y+1,d1
	moveq	#16,d2
	moveq	#14,d3
	moveq	#2,d4
	bsr	restore_rect
	moveq	#50,d0
	bsr	add_score
	moveq	#SFX_POWER,d0
	bsr	sfx
	move.w	g5_ptime,g5_power
	move.w	#200,g5_chain
	lea	g5_blobs,a0		; everybody out there is scared and turns round
	moveq	#3,d0
.s	cmp.w	#ST_ROAM,BL_ST(a0)
	bne	.sn
	move.w	#1,BL_SC(a0)
	tst.w	BL_DIR(a0)
	bmi	.sn
	eor.w	#1,BL_DIR(a0)
.sn	lea	16(a0),a0
	dbf	d0,.s
.x	movem.l	(sp)+,d0-d4/a0
	rts

g5_blobs_move:
	lea	g5_blobs,a2
	moveq	#3,d7
.b	move.w	BL_ST(a2),d0
	cmp.w	#ST_HOME,d0
	beq	.home
	cmp.w	#ST_LEAVE,d0
	beq	.leave
	cmp.w	#ST_ENTER,d0
	beq	.enter
	; roam / eyes: steps per frame
	moveq	#1,d6
	cmp.w	#ST_EYES,d0
	bne	.ne
	moveq	#3,d6
	bra	.steps
.ne	tst.w	BL_SC(a2)
	bne	.steps			; scared: 1 per frame
	moveq	#2,d6			; King Blob: always 2
	cmp.w	#3,cur_level
	bne	.nkg
	tst.w	BL_KIND(a2)
	beq	.steps
.nkg	moveq	#1,d6
	addq.w	#1,BL_ACC(a2)		; normal: 1 or 2 steps, more 2s in later levels
	move.w	BL_ACC(a2),d0
	and.l	#$ffff,d0
	divu	#3,d0
	swap	d0			; 0..2
	move.w	cur_level,d1
	cmp.w	#2,d1
	bls	.lv
	moveq	#2,d1
.lv	cmp.w	d1,d0
	bhi	.steps
	moveq	#2,d6
.steps	subq.w	#1,d6
.st	bsr	g5_blob_step
	dbf	d6,.st
	bra	.next
.home	addq.w	#1,BL_ACC(a2)		; bob up and down
	subq.w	#1,BL_T(a2)
	bgt	.next
	move.w	#ST_LEAVE,BL_ST(a2)
	bra	.next
.leave	move.w	BL_X(a2),d0		; to the gate column, then up
	cmp.w	#GATE_X,d0
	beq	.up
	blt	.r
	subq.w	#1,BL_X(a2)
	bra	.next
.r	addq.w	#1,BL_X(a2)
	bra	.next
.up	subq.w	#1,BL_Y(a2)
	cmp.w	#GATE_Y,BL_Y(a2)
	bgt	.next
	move.w	#ST_ROAM,BL_ST(a2)
	moveq	#2,d1
	bsr	rnd_range
	move.w	d0,BL_DIR(a2)
	bra	.next
.enter	addq.w	#2,BL_Y(a2)
	cmp.w	#HOME_Y,BL_Y(a2)
	blt	.next
	move.w	#HOME_Y,BL_Y(a2)
	move.w	#ST_HOME,BL_ST(a2)
	move.w	#60,BL_T(a2)
	clr.w	BL_SC(a2)
.next	lea	16(a2),a2
	dbf	d7,.b
	rts

; one pixel for the blob a2 (roam or eyes)
g5_blob_step:
	movem.l	d0-d6/a0,-(sp)
	bsr	g5_blob_step1
	movem.l	(sp)+,d0-d6/a0
	rts
g5_blob_step1:
	move.w	BL_X(a2),d0
	move.w	BL_Y(a2),d1
	move.w	d0,d2
	or.w	d1,d2
	and.w	#15,d2
	bne	.move
	cmp.w	#ST_EYES,BL_ST(a2)
	bne	.choose
	cmp.w	#GATE_X,d0		; eyes at the gate: in you go
	bne	.choose
	cmp.w	#GATE_Y,d1
	bne	.choose
	move.w	#ST_ENTER,BL_ST(a2)
	rts
.choose	lsr.w	#4,d0
	lsr.w	#4,d1
	bsr	g5_target		; d4/d5 = target tile, d6 bit 31: random
	bsr	g5_pick
	move.w	d3,BL_DIR(a2)
.move	move.w	BL_DIR(a2),d3
	bmi	.x
	add.w	d3,d3
	lea	g5_dx,a0
	move.w	(a0,d3.w),d0
	add.w	d0,BL_X(a2)
	lea	g5_dy,a0
	move.w	(a0,d3.w),d0
	add.w	d0,BL_Y(a2)
.x	rts

; g5_target: blob a2 -> d4, d5 target tile; d2 = 1: choose at random
g5_target:
	moveq	#0,d2
	move.w	g5_px,d4
	lsr.w	#4,d4
	move.w	g5_py,d5
	lsr.w	#4,d5
	cmp.w	#ST_EYES,BL_ST(a2)
	bne	.ne
	moveq	#GATE_X/16,d4
	moveq	#GATE_Y/16,d5
	rts
.ne	tst.w	BL_SC(a2)
	bne	.rand
	move.w	BL_KIND(a2),d3
	beq	.x			; red: straight at Stronkie
	cmp.w	#1,d3
	bne	.ng
	move.w	g5_pdir,d3		; pink: 4 tiles in front of him
	bmi	.x
	add.w	d3,d3
	lea	g5_dx,a0
	move.w	(a0,d3.w),d6
	asl.w	#2,d6
	add.w	d6,d4
	lea	g5_dy,a0
	move.w	(a0,d3.w),d6
	asl.w	#2,d6
	add.w	d6,d5
	rts
.ng	cmp.w	#2,d3
	bne	.rand
	move.w	d4,d6			; green: chases when far away, else his corner
	sub.w	d0,d6
	muls	d6,d6
	move.w	d5,d3
	sub.w	d1,d3
	muls	d3,d3
	add.l	d3,d6
	cmp.l	#36,d6
	bgt	.x
	moveq	#1,d4
	moveq	#12,d5
.x	rts
.rand	moveq	#1,d2			; orange and the scared ones
	rts

; g5_pick: blob a2 at tile d0/d1, target d4/d5 (d2 = 1: random) -> d3 = dir
g5_pick:
	movem.l	d0-d2/d4-d7/a0,-(sp)
	move.w	d4,g5_tx
	move.w	d5,g5_ty
	move.w	d2,g5_rand
	move.w	BL_DIR(a2),d7
	bmi	.nd
	eor.w	#1,d7			; the way back: not allowed
.nd	move.l	#$7fffffff,d6
	moveq	#-1,d5
	moveq	#0,d4
	tst.w	g5_rand
	beq	.s
	movem.l	d0-d1,-(sp)
	moveq	#4,d1
	bsr	rnd_range
	move.w	d0,d4
	movem.l	(sp)+,d0-d1
.s	moveq	#3,d2
.l	move.w	d2,d3
	add.w	d4,d3
	and.w	#3,d3
	cmp.w	d7,d3
	beq	.n
	bsr	g5_open
	beq	.n
	tst.w	g5_rand
	beq	.dist
	move.w	d3,d5
	bra	.done
.dist	movem.l	d0-d1/d3,-(sp)
	add.w	d3,d3
	lea	g5_dx,a0
	add.w	(a0,d3.w),d0
	lea	g5_dy,a0
	add.w	(a0,d3.w),d1
	sub.w	g5_tx,d0
	muls	d0,d0
	sub.w	g5_ty,d1
	muls	d1,d1
	add.l	d1,d0
	move.l	d0,g5_dist
	movem.l	(sp)+,d0-d1/d3
	cmp.l	g5_dist,d6
	ble	.n
	move.l	g5_dist,d6
	move.w	d3,d5
.n	dbf	d2,.l
.done	move.w	d5,d3
	bpl	.ok
	move.w	d7,d3			; a dead end: back
	bpl	.ok
	moveq	#0,d3
.ok	movem.l	(sp)+,d0-d2/d4-d7/a0
	rts

g5_collide:
	lea	g5_blobs,a2
	moveq	#3,d7
.b	cmp.w	#ST_ROAM,BL_ST(a2)
	bne	.n
	move.w	BL_X(a2),d0
	sub.w	g5_px,d0
	bpl	.a
	neg.w	d0
.a	cmp.w	#10,d0
	bge	.n
	move.w	BL_Y(a2),d0
	sub.w	g5_py,d0
	bpl	.c
	neg.w	d0
.c	cmp.w	#10,d0
	bge	.n
	tst.w	BL_SC(a2)
	beq	.dead
	; eaten!
	move.w	#ST_EYES,BL_ST(a2)
	clr.w	BL_SC(a2)
	tst.w	g5_king
	beq	.nkg
	tst.w	BL_KIND(a2)
	bne	.nkg
	subq.w	#1,g5_king
	move.l	#1000,d0
	bsr	add_score
.nkg
	moveq	#0,d0
	move.w	g5_chain,d0
	bsr	add_score
	move.w	g5_chain,d0
	add.w	d0,g5_chain
	moveq	#SFX_KICK,d0
	bsr	sfx
.n	lea	16(a2),a2
	dbf	d7,.b
	rts
.dead	move.w	#80,g5_dead
	subq.w	#1,g5_lives
	move.w	g5_lives,d0
	bsr	hud_lives
	moveq	#SFX_LOSE,d0
	bsr	sfx
	rts

g5_draw:
	; blobs
	lea	g5_blobs,a2
	moveq	#3,d7
.b	move.w	BL_ST(a2),d0
	cmp.w	#ST_EYES,d0
	beq	.eyes
	cmp.w	#ST_ENTER,d0
	beq	.eyes
	tst.w	BL_SC(a2)
	beq	.col
	lea	bobs+B_SCARED1,a0
	cmp.w	#120,g5_power
	bhs	.d
	btst	#3,g5_t+1
	beq	.d
	lea	bobs+B_SCARED2,a0
	bra	.d
.eyes	lea	bobs+B_EYES,a0
	bra	.d
.col	move.w	BL_KIND(a2),d0
	add.w	d0,d0
	move.w	g5_t,d1
	lsr.w	#3,d1
	and.w	#1,d1
	add.w	d1,d0
	lsl.w	#2,d0
	lea	g5_blobgfx,a0
	move.l	(a0,d0.w),a0
.d	move.w	BL_X(a2),d0
	add.w	#MZ_X,d0
	move.w	BL_Y(a2),d1
	add.w	#MZ_Y,d1
	cmp.w	#ST_HOME,BL_ST(a2)
	bne	.dd
	move.w	BL_ACC(a2),d2		; bobbing at home
	lsr.w	#3,d2
	and.w	#1,d2
	add.w	d2,d1
.dd	bsr	bob
	tst.w	g5_king			; the crown of King Blob
	beq	.ncr
	tst.w	BL_KIND(a2)
	bne	.ncr
	cmp.w	#ST_EYES,BL_ST(a2)
	beq	.ncr
	cmp.w	#ST_ENTER,BL_ST(a2)
	beq	.ncr
	subq.w	#5,d1
	lea	bobs+B_CROWN,a0
	bsr	bob
.ncr	lea	16(a2),a2
	dbf	d7,.b
	tst.w	g5_gem			; the freeze gem
	beq	.ngm
	lea	bobs+B_GEM,a0
	move.w	#MZ_PX*16+MZ_X,d0
	move.w	#MZ_PY*16+MZ_Y,d1
	bsr	bob
.ngm
	; Stronkie
	tst.w	g5_dead
	beq	.alive
	lea	bobs+B_ST_HURT_R,a0
	bra	.ds
.alive	move.w	g5_anim,d0
	lsr.w	#2,d0
	and.w	#3,d0
	lsl.w	#2,d0
	lea	walk_frames,a0
	tst.w	g5_face
	beq	.r
	lea	walk_frames_l,a0
.r	move.l	(a0,d0.w),a0
.ds	move.w	g5_px,d0
	add.w	#MZ_X,d0
	move.w	g5_py,d1
	add.w	#MZ_Y,d1
	bra	bob

	section	data,data
g5_ptimes	dc.w	600,500,400,400
g5_dx		dc.w	1,-1,0,0
g5_dy		dc.w	0,0,-1,1
; start: x, y, state, timer for red, pink, green, orange (kind = order)
g5_start	dc.w	GATE_X,GATE_Y,ST_ROAM,0
		dc.w	9*16,HOME_Y,ST_HOME,100
		dc.w	8*16,HOME_Y,ST_HOME,280
		dc.w	10*16,HOME_Y,ST_HOME,460
g5_blobgfx	dc.l	bobs+B_BLOB_RED1,bobs+B_BLOB_RED2,bobs+B_BLOB_PNK1,bobs+B_BLOB_PNK2
		dc.l	bobs+B_BLOB_GRN1,bobs+B_BLOB_GRN2,bobs+B_BLOB_ORA1,bobs+B_BLOB_ORA2

	section	vars,bss
g5_map		ds.b	MZ_W*MZ_H
	even
g5_blobs	ds.b	16*4
g5_px		ds.w	1
g5_py		ds.w	1
g5_pdir		ds.w	1
g5_want		ds.w	1
g5_face		ds.w	1
g5_anim		ds.w	1
g5_left		ds.w	1
g5_ptime	ds.w	1
g5_king		ds.w	1
g5_freeze	ds.w	1
g5_gem		ds.w	1
g5_gemdone	ds.w	1
g5_lives	ds.w	1
g5_power	ds.w	1
g5_chain	ds.w	1
g5_dead		ds.w	1
g5_t		ds.w	1
g5_rstart	ds.w	1
g5_tx		ds.w	1
g5_ty		ds.w	1
g5_rand		ds.w	1
g5_dist		ds.l	1
g5_eatsnd	ds.b	1
	even
	section	code,code
