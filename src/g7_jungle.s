;==============================================================================
;  1982  JUNGLE JUMP  -  run right through 10 jungle areas, jump over pits,
;  thorny vines, snakes and rolling logs, collect the 10 Star Gems and reach
;  the temple.
;==============================================================================
; jg_screens: 32 words per area:
;  0-5 pits (x0,x1)*3, 6-8 vines x, 9 snake x, 10 log, 11-16 ledges (x0,x1,y)*2,
;  17,18 gem x,y, 19 temple
JS_PITS		equ	0
JS_VINES	equ	12
JS_SNAKE	equ	18
JS_LOG		equ	20
JS_LEDGES	equ	22
JS_GEM		equ	34
JS_TEMPLE	equ	38
B7_NSCR		equ	10

	section	code,code
g7_jungle:
	; V0.5: level 1 = areas 1-3, level 2 = 4-6, level 3 = 7-9 (find their 3
	; gems, then run on), the boss: the temple guardian (3 gems, fireballs)
	move.w	cur_level,d0
	mulu	#3,d0
	move.w	d0,g7_scr
	move.w	d0,g7_first
	addq.w	#2,d0
	move.w	d0,g7_last
	cmp.w	#3,cur_level
	bne	.nb
	move.w	#9,g7_first
	move.w	#9,g7_last
.nb	clr.w	g7_bgem
	clr.w	g7_fire
	move.w	#80,g7_firet
	clr.w	g7_gems
	clr.w	g7_ngems
	clr.w	g7_said
	move.w	#3,g7_lives
	move.w	#8,g7_x
	move.w	#8,g7_entry
	bsr	g7_load
	lea	song_era7,a0
	bsr	play_song
	bsr	fade_in
	bsr	g7_spawn
.loop	bsr	frame_begin
	addq.w	#1,g7_t
	tst.w	g7_dead
	beq	.alive
	subq.w	#1,g7_dead
	bne	.haz
	tst.w	g7_lives
	beq	.lost
	bsr	g7_spawn
	bra	.haz
.alive	bsr	g7_player
	tst.w	d0
	bne	.won
.haz	bsr	g7_log
	tst.w	g7_dead
	bne	.draw
	tst.w	g7_inv
	beq	.hit
	subq.w	#1,g7_inv
	bra	.gem
.hit	bsr	g7_hazards
.gem	bsr	g7_gem
	bsr	g7_boss
.draw	bsr	g7_draw
	bsr	frame_end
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

; g7_load: the background of area g7_scr, the HUD
g7_load:
	move.w	g7_scr,d0
	bsr	era_bg
	bsr	hud_score
	move.w	g7_lives,d0
	bsr	hud_lives
	bsr	g7_hud_gems
	bsr	level_hud
	tst.b	dev_on
	beq	.nd
	moveq	#56,d0
	moveq	#4,d1
	moveq	#14,d2
	lea	str_dev,a0
	bsr	print
.nd	move.w	g7_scr,d0
	lsl.w	#6,d0
	lea	jg_screens,a0
	add.w	d0,a0
	move.l	a0,g7_data
	move.w	#300*16,g7_logx
	clr.w	g7_logw
	clr.w	g7_said
	rts

g7_hud_gems:
	movem.l	d0-d4/a0-a1,-(sp)
	moveq	#8,d0
	move.w	#240,d1
	moveq	#80,d2
	moveq	#8,d3
	moveq	#19,d4
	bsr	restore_rect
	lea	linebuf,a1
	lea	str_gems,a0
	bsr	strcpy
	moveq	#0,d0
	move.w	g7_ngems,d0
	moveq	#2,d1
	bsr	num_str
	bsr	num_trim
	cmp.b	#' ',(a0)
	bne	.c
	addq.l	#1,a0
.c	bsr	strcpy
	move.b	#'/',(a1)+
	move.b	#'3',(a1)+
	clr.b	(a1)
	lea	linebuf,a0
	moveq	#8,d0
	move.w	#240,d1
	moveq	#11,d2
	bsr	print_sh
	movem.l	(sp)+,d0-d4/a0-a1
	rts

g7_spawn:
	move.w	g7_entry,g7_x
	move.w	#JG_GROUND*16,g7_y16
	clr.w	g7_vy
	move.w	#1,g7_ground
	move.w	#80,g7_inv
	clr.w	g7_dead
	rts

; g7_support: d0 = x (middle), d1 = surface y to test -> Z clear if solid there
; g7_floor: d0 = middle x, d1 = old feet, d2 = new feet -> d3 = surface or -1
g7_floor:
	movem.l	d0-d2/d4-d6/a0,-(sp)
	move.l	g7_data,a0
	moveq	#-1,d3
	; ledges
	moveq	#1,d6
	lea	JS_LEDGES(a0),a1
.le	move.w	4(a1),d4		; y
	beq	.ln
	cmp.w	(a1),d0
	blt	.ln
	cmp.w	2(a1),d0
	bge	.ln
	cmp.w	d4,d1
	bgt	.ln
	cmp.w	d4,d2
	blt	.ln
	move.w	d4,d3
	bra	.x
.ln	addq.l	#6,a1
	dbf	d6,.le
	; the ground (not over a pit)
	move.w	#JG_GROUND,d4
	cmp.w	d4,d1
	bgt	.x
	cmp.w	d4,d2
	blt	.x
	lea	JS_PITS(a0),a1
	moveq	#2,d6
.p	move.w	2(a1),d5
	beq	.pn
	cmp.w	(a1),d0
	blt	.pn
	cmp.w	d5,d0
	blt	.x			; over the pit
.pn	addq.l	#4,a1
	dbf	d6,.p
	move.w	d4,d3
.x	movem.l	(sp)+,d0-d2/d4-d6/a0
	rts

; g7_player -> d0 = 1 when he enters the temple with all gems
g7_player:
	move.b	joy_held,d1
	moveq	#0,d2
	btst	#J_LEFT,d1
	beq	.nl
	moveq	#-2,d2
	move.w	#1,g7_dir
.nl	btst	#J_RIGHT,d1
	beq	.nr
	moveq	#2,d2
	clr.w	g7_dir
.nr	add.w	d2,g7_x
	tst.w	d2
	beq	.st
	addq.w	#1,g7_anim
	bra	.edge
.st	clr.w	g7_anim
.edge	; to the next / previous area
	cmp.w	#304,g7_x
	ble	.e1
	move.w	g7_scr,d0
	cmp.w	g7_last,d0
	bne	.next
	move.w	#304,g7_x
	cmp.w	#3,cur_level		; the end of the level: with its 3 gems
	beq	.e1
	cmp.w	#3,g7_ngems
	blo	.need3
	moveq	#1,d0
	rts
.need3	tst.w	g7_said
	bne	.e1
	move.w	#1,g7_said
	lea	str_need3,a0
	moveq	#9,d2
	bsr	mid_message
	moveq	#SFX_LOSE,d0
	bsr	sfx
	bra	.e1
.next	addq.w	#1,g7_scr
	move.w	#2,g7_x
	move.w	#8,g7_entry
	bsr	g7_load
	bra	.e2
.e1	tst.w	g7_x
	bpl	.e2
	move.w	g7_scr,d0
	cmp.w	g7_first,d0
	bne	.prev
	clr.w	g7_x
	bra	.e2
.prev	subq.w	#1,g7_scr
	move.w	#302,g7_x
	move.w	#296,g7_entry
	bsr	g7_load
.e2	; jump
	tst.w	g7_ground
	beq	.air
	move.b	joy_new,d1
	and.b	#(1<<J_FIRE)|(1<<J_UP),d1
	beq	.sup
	clr.w	g7_ground
	move.w	#-66,g7_vy
	moveq	#SFX_JUMP,d0
	bsr	sfx
	bra	.air
.sup	; still standing on something?
	move.w	g7_x,d0
	addq.w	#8,d0
	move.w	g7_y16,d1
	asr.w	#4,d1
	move.w	d1,d2
	bsr	g7_floor
	tst.w	d3
	bpl	.temple
	clr.w	g7_ground
	clr.w	g7_vy
.air	move.w	g7_vy,d0
	addq.w	#3,d0
	cmp.w	#72,d0
	ble	.a1
	moveq	#72,d0
.a1	move.w	d0,g7_vy
	move.w	g7_y16,d1
	asr.w	#4,d1			; old feet
	add.w	d0,g7_y16
	move.w	g7_y16,d2
	asr.w	#4,d2			; new feet
	tst.w	d0
	bmi	.x
	move.w	g7_x,d0
	addq.w	#8,d0
	bsr	g7_floor
	tst.w	d3
	bmi	.fallen
	lsl.w	#4,d3
	move.w	d3,g7_y16
	move.w	#1,g7_ground
	clr.w	g7_vy
	bra	.temple
.fallen	cmp.w	#252,d2			; down the pit
	blt	.x
	bsr	g7_die
	bra	.x
.temple	move.l	g7_data,a0
	tst.w	JS_TEMPLE(a0)
	beq	.x
	move.w	g7_x,d0
	addq.w	#8,d0
	cmp.w	#252,d0
	blt	.x
	cmp.w	#276,d0
	bgt	.x
	cmp.w	#3,g7_bgem		; the boss: 3 guardian gems open the temple
	bhs	.in
	tst.w	g7_said
	bne	.x
	move.w	#1,g7_said
	lea	str_need,a0
	moveq	#9,d2
	bsr	mid_message
	moveq	#SFX_LOSE,d0
	bsr	sfx
.x	moveq	#0,d0
	rts
.in	moveq	#1,d0
	rts

; the boss: the guardian's fireballs roll from the temple door to the left
g7_boss:
	cmp.w	#3,cur_level
	bne	.x
	tst.w	g7_fire
	bne	.mv
	subq.w	#1,g7_firet
	bgt	.x
	move.w	#110,g7_firet
	move.w	#1,g7_fire
	move.w	#246,g7_firex
	moveq	#SFX_SHOOT,d0
	bsr	sfx
	rts
.mv	subq.w	#3,g7_firex
	bpl	.hit
	clr.w	g7_fire
	rts
.hit	tst.w	g7_dead
	bne	.x
	tst.w	g7_inv
	bne	.x
	move.w	g7_firex,d0
	sub.w	g7_x,d0
	add.w	#4,d0
	cmp.w	#14,d0
	bhs	.x
	move.w	g7_y16,d0
	asr.w	#4,d0
	cmp.w	#JG_GROUND-6,d0		; jumped over it?
	blo	.x
	clr.w	g7_fire
	bra	g7_die
.x	rts

g7_boss_draw:
	cmp.w	#3,g7_bgem
	bhs	.nf
	move.w	g7_bgem,d0
	lsl.w	#2,d0
	lea	g7_bgpos,a0
	move.w	2(a0,d0.w),d1
	move.w	(a0,d0.w),d0
	lea	bobs+B_GEM,a0
	bsr	bob
.nf	tst.w	g7_fire
	beq	.x
	lea	bobs+B_ESHOT,a0
	move.w	g7_firex,d0
	move.w	#JG_GROUND-6,d1
	bra	bob
.x	rts

g7_die:
	move.w	#70,g7_dead
	subq.w	#1,g7_lives
	move.w	g7_lives,d0
	bsr	hud_lives
	moveq	#SFX_LOSE,d0
	bra	sfx

g7_log:
	move.l	g7_data,a0
	tst.w	JS_LOG(a0)
	beq	.x
	tst.w	g7_logw
	beq	.roll
	subq.w	#1,g7_logw
	bne	.x
	move.w	#300*16,g7_logx
.roll	sub.w	#22,g7_logx
	bpl	.x
	clr.w	g7_logx
	move.w	#40,g7_logw
.x	rts

; touching a vine, the snake or the log?
g7_hazards:
	move.l	g7_data,a2
	move.w	g7_x,d4
	addq.w	#3,d4			; player box d4..d4+9, d5-14..d5
	move.w	g7_y16,d5
	asr.w	#4,d5
	lea	JS_VINES(a2),a1
	moveq	#2,d7
.v	move.w	(a1)+,d0
	beq	.vn
	move.w	#JG_GROUND-9,d1
	moveq	#15,d2
	moveq	#9,d3
	bsr	.box
.vn	dbf	d7,.v
	move.w	JS_SNAKE(a2),d0
	beq	.nsn
	addq.w	#2,d0
	move.w	#JG_GROUND-12,d1
	moveq	#11,d2
	moveq	#12,d3
	bsr	.box
.nsn	tst.w	JS_LOG(a2)
	beq	.x
	tst.w	g7_logw
	bne	.x
	move.w	g7_logx,d0
	asr.w	#4,d0
	addq.w	#1,d0
	move.w	#JG_GROUND-13,d1
	moveq	#13,d2
	moveq	#13,d3
	bsr	.box
.x	rts
.box	; d0,d1 = box, d2,d3 = size
	move.w	d0,d6
	add.w	d2,d6
	cmp.w	d4,d6
	blt	.bx
	move.w	d4,d6
	add.w	#9,d6
	cmp.w	d0,d6
	blt	.bx
	move.w	d1,d6
	add.w	d3,d6
	move.w	d5,d0
	sub.w	#14,d0
	cmp.w	d0,d6
	blt	.bx
	cmp.w	d5,d1
	bgt	.bx
	addq.l	#4,sp			; hit: out of g7_hazards
	bra	g7_die
.bx	rts

g7_gem:
	cmp.w	#3,cur_level
	bne	.ng
	cmp.w	#3,g7_bgem		; the boss: the next of 3 gems
	bhs	.x
	move.w	g7_bgem,d0
	lsl.w	#2,d0
	lea	g7_bgpos,a0
	move.w	2(a0,d0.w),d1
	move.w	(a0,d0.w),d0
	bra	.chk
.ng	move.w	g7_scr,d0
	move.w	g7_gems,d1
	btst	d0,d1
	bne	.x
	move.l	g7_data,a0
	move.w	JS_GEM(a0),d0
	move.w	JS_GEM+2(a0),d1		; top
.chk
	move.w	g7_x,d2
	sub.w	d0,d2
	cmp.w	#-12,d2
	blt	.x
	cmp.w	#12,d2
	bgt	.x
	move.w	g7_y16,d2
	asr.w	#4,d2
	sub.w	d1,d2			; feet - gem top
	cmp.w	#0,d2
	blt	.x
	cmp.w	#28,d2
	bgt	.x
	cmp.w	#3,cur_level
	bne	.ngm
	addq.w	#1,g7_bgem
	addq.w	#1,g7_ngems
	bra	.sc
.ngm	move.w	g7_scr,d0
	move.w	g7_gems,d1
	bset	d0,d1
	move.w	d1,g7_gems
	addq.w	#1,g7_ngems
.sc
	move.l	#500,d0
	bsr	add_score
	moveq	#SFX_GEM,d0
	bsr	sfx
	bsr	g7_hud_gems
.x	rts

g7_draw:
	move.l	g7_data,a2
	cmp.w	#3,cur_level		; the boss screen: its gem and the fireball
	bne	.nbs
	bsr	g7_boss_draw
	bra	.ng
.nbs	; the gem (bobbing)
	move.w	g7_scr,d0
	move.w	g7_gems,d1
	btst	d0,d1
	bne	.ng
	lea	bobs+B_GEM,a0
	move.w	JS_GEM(a2),d0
	move.w	g7_t,d1
	lsr.w	#3,d1
	and.w	#3,d1
	cmp.w	#2,d1
	bls	.g
	moveq	#1,d1
.g	add.w	JS_GEM+2(a2),d1
	bsr	bob
.ng	; the snake
	move.w	JS_SNAKE(a2),d0
	beq	.nsn
	lea	bobs+B_SNAKE1,a0
	btst	#4,g7_t+1
	beq	.s1
	lea	bobs+B_SNAKE2,a0
.s1	move.w	#JG_GROUND-16,d1
	bsr	bob
.nsn	; the log
	tst.w	JS_LOG(a2)
	beq	.nlog
	tst.w	g7_logw
	bne	.nlog
	lea	bobs+B_LOG1,a0
	btst	#2,g7_t+1
	beq	.l1
	lea	bobs+B_LOG2,a0
.l1	move.w	g7_logx,d0
	asr.w	#4,d0
	move.w	#JG_GROUND-14,d1
	bsr	bob
.nlog	; Stronkie
	tst.w	g7_dead
	beq	.al
	lea	bobs+B_ST_HURT_R,a0
	bra	.ds
.al	tst.w	g7_inv
	beq	.vis
	btst	#2,g7_inv+1
	bne	.x
.vis	tst.w	g7_ground
	bne	.walk
	lea	bobs+B_ST_JUMP_R,a0
	tst.w	g7_dir
	beq	.ds
	lea	bobs+B_ST_JUMP_L,a0
	bra	.ds
.walk	move.w	g7_anim,d0
	lsr.w	#2,d0
	and.w	#3,d0
	lsl.w	#2,d0
	lea	walk_frames,a0
	tst.w	g7_dir
	beq	.r
	lea	walk_frames_l,a0
.r	move.l	(a0,d0.w),a0
.ds	move.w	g7_x,d0
	move.w	g7_y16,d1
	asr.w	#4,d1
	sub.w	#16,d1
	cmp.w	#240,d1			; (in a pit: not below the screen)
	ble	.d
	move.w	#240,d1
.d	bsr	bob
.x	rts

	section	data,data
g7_bgpos	dc.w	70,186,150,186,206,186	; the 3 guardian gems (x, top)
str_gems	dc.b	'GEMS ',0
str_need	dc.b	'FIND THE 3 TEMPLE GEMS!',0
str_need3	dc.b	'FIND THE 3 STAR GEMS FIRST!',0
	even

	section	vars,bss
g7_data		ds.l	1
g7_scr		ds.w	1
g7_first	ds.w	1
g7_last		ds.w	1
g7_bgem		ds.w	1
g7_fire		ds.w	1
g7_firex	ds.w	1
g7_firet	ds.w	1
g7_gems		ds.w	1
g7_ngems	ds.w	1
g7_said		ds.w	1
g7_x		ds.w	1
g7_y16		ds.w	1
g7_vy		ds.w	1
g7_ground	ds.w	1
g7_dir		ds.w	1
g7_anim		ds.w	1
g7_entry	ds.w	1
g7_lives	ds.w	1
g7_inv		ds.w	1
g7_dead		ds.w	1
g7_logx		ds.w	1
g7_logw		ds.w	1
g7_t		ds.w	1
	section	code,code
