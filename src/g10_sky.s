;==============================================================================
;  1985  SKY FIGHTER  -  the secret era (all 9 gold medals)
;  A vertical shooter: waves of jets swoop down, then the big bomber.
;  Stronkie flies the 1978 ship; clouds rush past to show the speed.
;==============================================================================
S10_NCL		equ	6		; clouds
S10_NSH		equ	6		; Stronkie's shots
S10_NJ		equ	8		; jets in a wave
S10_NE		equ	8		; enemy shots
S10_NB		equ	6		; explosions
S10_WAVES	equ	6
S10_BOSSHP	equ	40
; jet: on, x, y, t, base x, kind (6 words)
JT_ON		equ	0
JT_X		equ	2
JT_Y		equ	4
JT_T		equ	6
JT_BX		equ	8
JT_K		equ	10
JT_SIZE		equ	12

	section	code,code
g10_sky:
	moveq	#0,d0
	lea	song_era4,a1
	bsr	game_setup
	move.w	#3,s10_lives
	move.w	s10_lives,d0
	bsr	hud_lives
	move.w	#152,s10_px
	move.w	#210,s10_py
	clr.w	s10_inv
	clr.w	s10_cool
	clr.w	s10_power
	clr.w	s10_wave
	clr.w	s10_wavet
	clr.w	s10_boss
	clr.w	s10_pwr_on
	clr.w	s10_t
	clr.w	s10_won
	clr.w	s10_wint
	clr.w	s10_kills
	clr.w	s10_bflash
	lea	s10_shots,a0
	move.w	#S10_NSH*3+S10_NE*5+S10_NB*3+S10_NJ*JT_SIZE/2-1,d0
.c	clr.w	(a0)+
	dbf	d0,.c
	lea	s10_clouds,a0		; clouds: x, y, speed
	moveq	#S10_NCL-1,d7
.cl	move.w	#288,d1
	bsr	rnd_range
	move.w	d0,(a0)+
	move.w	#240,d1
	bsr	rnd_range
	add.w	#16,d0
	move.w	d0,(a0)+
	moveq	#3,d1
	bsr	rnd_range
	addq.w	#2,d0
	move.w	d0,(a0)+
	dbf	d7,.cl
	lea	str_s10go,a0
	moveq	#11,d2
	bsr	mid_message
	moveq	#60,d0
	bsr	wait_frames
	move.w	#118,d0
	moveq	#10,d1
	bsr	restore_band

.loop	bsr	frame_begin
	addq.w	#1,s10_t
	bsr	s10_clouds_go
	bsr	s10_player
	bsr	s10_shots_go
	bsr	s10_enemies
	bsr	s10_eshots_go
	bsr	s10_power_go
	bsr	s10_draw
	bsr	frame_end
	tst.w	s10_won
	bne	.won
	tst.w	s10_lives
	beq	.lost
	bsr	common_keys
	tst.w	d0
	beq	.loop
	bmi	.esc
.won	bsr	win_pause
	moveq	#1,d0
	rts
.lost	bsr	stop_music
	moveq	#40,d0
	bsr	wait_frames
	moveq	#0,d0
	rts
.esc	moveq	#-1,d0
	rts

; ---------------------------------------------------------------- clouds
s10_clouds_go:
	lea	s10_clouds,a0
	moveq	#S10_NCL-1,d7
.l	move.w	4(a0),d0
	add.w	d0,2(a0)
	cmp.w	#256,2(a0)
	blt	.n
	move.w	#-10,2(a0)		; back to the top, somewhere else
	move.w	#288,d1
	bsr	rnd_range
	move.w	d0,(a0)
.n	addq.l	#6,a0
	dbf	d7,.l
	rts

; ---------------------------------------------------------------- Stronkie
s10_player:
	move.b	joy_held,d1
	btst	#J_LEFT,d1
	beq	.nl
	subq.w	#3,s10_px
.nl	btst	#J_RIGHT,d1
	beq	.nr
	addq.w	#3,s10_px
.nr	btst	#J_UP,d1
	beq	.nu
	subq.w	#2,s10_py
.nu	btst	#J_DOWN,d1
	beq	.nd
	addq.w	#2,s10_py
.nd	tst.w	s10_px
	bpl	.x0
	clr.w	s10_px
.x0	cmp.w	#304,s10_px
	ble	.x1
	move.w	#304,s10_px
.x1	cmp.w	#110,s10_py
	bge	.y0
	move.w	#110,s10_py
.y0	cmp.w	#236,s10_py
	ble	.y1
	move.w	#236,s10_py
.y1	tst.w	s10_inv
	beq	.ni
	subq.w	#1,s10_inv
.ni	tst.w	s10_cool
	beq	.f
	subq.w	#1,s10_cool
	rts
.f	btst	#J_FIRE,joy_held	; hold fire: autofire
	beq	.x
	move.w	#7,s10_cool
	move.w	s10_px,d0
	addq.w	#6,d0
	tst.w	s10_power
	beq	.one
	subq.w	#5,d0			; the power-up: two shots
	bsr	s10_newshot
	add.w	#10,d0
.one	bsr	s10_newshot
	moveq	#SFX_SHOOT,d0
	bsr	sfx
.x	rts

s10_newshot:				; d0 = x
	movem.l	d1/a0,-(sp)
	lea	s10_shots,a0
	moveq	#S10_NSH-1,d1
.f	tst.w	(a0)
	beq	.ok
	addq.l	#6,a0
	dbf	d1,.f
	bra	.x
.ok	move.w	#1,(a0)
	move.w	d0,2(a0)
	move.w	s10_py,4(a0)
	subq.w	#4,4(a0)
.x	movem.l	(sp)+,d1/a0
	rts

s10_shots_go:
	lea	s10_shots,a0
	moveq	#S10_NSH-1,d7
.l	tst.w	(a0)
	beq	.n
	subq.w	#7,4(a0)
	cmp.w	#18,4(a0)
	bgt	.hit
	clr.w	(a0)
	bra	.n
.hit	bsr	s10_shot_hits		; a0 = the shot
.n	addq.l	#6,a0
	dbf	d7,.l
	rts

; s10_shot_hits: a0 = shot: jets and the boss
s10_shot_hits:
	movem.l	d0-d7/a1,-(sp)
	move.w	2(a0),d0		; shot x (3 wide), y
	move.w	4(a0),d1
	lea	s10_jets,a1
	moveq	#S10_NJ-1,d7
.j	tst.w	JT_ON(a1)
	beq	.nj
	move.w	JT_X(a1),d2
	move.w	JT_Y(a1),d3
	move.w	d0,d4
	sub.w	d2,d4
	addq.w	#2,d4
	cmp.w	#18,d4
	bhs	.nj
	move.w	d1,d4
	sub.w	d3,d4
	cmp.w	#12,d4
	bhs	.nj
	; hit
	clr.w	(a0)
	clr.w	JT_ON(a1)
	move.w	d2,d0
	move.w	d3,d1
	bsr	s10_boom
	addq.w	#1,s10_kills
	move.l	#100,d0
	bsr	add_score
	moveq	#SFX_BOOM,d0
	bsr	sfx
	cmp.w	#S10_NJ,s10_kills	; the whole wave: a power capsule (waves 2 and 4)
	bne	.x
	move.w	s10_wave,d0
	cmp.w	#2,d0
	beq	.pw
	cmp.w	#4,d0
	bne	.x
.pw	tst.w	s10_power
	bne	.x
	move.w	#1,s10_pwr_on
	move.w	d2,s10_pwr_x
	move.w	d3,s10_pwr_y
	bra	.x
.nj	lea	JT_SIZE(a1),a1
	dbf	d7,.j
	tst.w	s10_boss
	beq	.x
	move.w	d0,d4			; the boss: 48 x 25
	sub.w	s10_bx,d4
	cmp.w	#48,d4
	bhs	.x
	move.w	d1,d4
	sub.w	s10_by,d4
	cmp.w	#22,d4
	bhs	.x
	clr.w	(a0)
	move.w	#4,s10_bflash
	moveq	#SFX_HIT,d0
	bsr	sfx
	subq.w	#1,s10_bhp
	bgt	.x
	; the boss is down
	move.l	#5000,d0
	bsr	add_score
	moveq	#SFX_BOOM,d0
	bsr	sfx
	move.w	s10_bx,d0
	move.w	s10_by,d1
	bsr	s10_boom
	add.w	#24,d0
	bsr	s10_boom
	add.w	#8,d1
	sub.w	#12,d0
	bsr	s10_boom
	clr.w	s10_boss
	move.w	#60,s10_wint
.x	movem.l	(sp)+,d0-d7/a1
	rts

s10_boom:				; d0 = x, d1 = y: an explosion (12 frames)
	movem.l	d2/a0,-(sp)
	lea	s10_booms,a0
	moveq	#S10_NB-1,d2
.f	tst.w	(a0)
	beq	.ok
	addq.l	#6,a0
	dbf	d2,.f
	bra	.x
.ok	move.w	#12,(a0)
	move.w	d0,2(a0)
	move.w	d1,4(a0)
.x	movem.l	(sp)+,d2/a0
	rts

; ---------------------------------------------------------------- the jets and the boss
s10_enemies:
	tst.w	s10_wint		; the boss is down: a moment, then won
	beq	.nw
	subq.w	#1,s10_wint
	bne	.nw
	move.w	#1,s10_won
.nw	tst.w	s10_boss
	bne	s10_boss_go
	; any jets left?
	lea	s10_jets,a0
	moveq	#S10_NJ-1,d7
	moveq	#0,d6
.c	tst.w	JT_ON(a0)
	beq	.cn
	addq.w	#1,d6
.cn	lea	JT_SIZE(a0),a0
	dbf	d7,.c
	tst.w	d6
	bne	.move
	tst.w	s10_wint
	bne	.x
	; the next wave (after a short pause)
	addq.w	#1,s10_wavet
	cmp.w	#50,s10_wavet
	blo	.x
	clr.w	s10_wavet
	cmp.w	#S10_WAVES,s10_wave
	bhs	.boss
	addq.w	#1,s10_wave
	clr.w	s10_kills
	lea	s10_jets,a0
	moveq	#0,d7
.s	move.w	#1,JT_ON(a0)
	move.w	d7,d0			; a column of 8, coming in one after another
	mulu	#22,d0
	neg.w	d0
	sub.w	#16,d0
	move.w	d0,JT_Y(a0)
	move.w	#200,d1
	bsr	rnd_range
	add.w	#40,d0
	move.w	s10_wave,d1
	btst	#0,d1
	beq	.bx
	move.w	#152,d0			; odd waves: all down the middle, swinging wide
.bx	move.w	d0,JT_BX(a0)
	move.w	d0,JT_X(a0)
	move.w	d7,d0
	lsl.w	#5,d0
	move.w	d0,JT_T(a0)
	move.w	s10_wave,JT_K(a0)
	lea	JT_SIZE(a0),a0
	addq.w	#1,d7
	cmp.w	#S10_NJ,d7
	blo	.s
	rts
.boss	move.w	#1,s10_boss
	move.w	#136,s10_bx
	move.w	#-30,s10_by
	move.w	#S10_BOSSHP,s10_bhp
	clr.w	s10_bt
	lea	str_s10boss,a0
	moveq	#14,d2
	bsr	mid_message
	moveq	#50,d0
	bsr	wait_frames
	move.w	#118,d0
	moveq	#10,d1
	bsr	restore_band
	rts
.move	lea	s10_jets,a0
	moveq	#S10_NJ-1,d7
.m	tst.w	JT_ON(a0)
	beq	.mn
	addq.w	#4,JT_T(a0)
	move.w	s10_wave,d0		; faster with every wave
	lsr.w	#1,d0
	addq.w	#1,d0
	add.w	d0,JT_Y(a0)
	cmp.w	#256,JT_Y(a0)
	blt	.in
	clr.w	JT_ON(a0)		; it got away
	bra	.mn
.in	move.w	JT_T(a0),d0		; x = base + sin(t) * swing
	and.w	#$ff,d0
	add.w	d0,d0
	lea	sin_tab,a1
	move.w	(a1,d0.w),d0
	muls	#56,d0
	asr.l	#8,d0
	add.w	JT_BX(a0),d0
	cmp.w	#0,d0
	bge	.l0
	moveq	#0,d0
.l0	cmp.w	#304,d0
	ble	.l1
	move.w	#304,d0
.l1	move.w	d0,JT_X(a0)
	; touching Stronkie?
	move.w	d0,d1
	sub.w	s10_px,d1
	add.w	#12,d1
	cmp.w	#24,d1
	bhs	.nt
	move.w	JT_Y(a0),d1
	sub.w	s10_py,d1
	add.w	#10,d1
	cmp.w	#20,d1
	bhs	.nt
	clr.w	JT_ON(a0)
	move.w	JT_X(a0),d0
	move.w	JT_Y(a0),d1
	bsr	s10_boom
	bsr	s10_hurt
	bra	.mn
.nt	; fire now and then (only on the screen, above Stronkie)
	tst.w	JT_Y(a0)
	bmi	.mn
	move.w	JT_Y(a0),d0
	cmp.w	s10_py,d0
	bge	.mn
	move.w	#140,d1
	bsr	rnd_range
	tst.w	d0
	bne	.mn
	move.w	JT_X(a0),d0
	addq.w	#6,d0
	move.w	JT_Y(a0),d1
	add.w	#10,d1
	bsr	s10_aimshot
.mn	lea	JT_SIZE(a0),a0
	dbf	d7,.m
.x	rts

s10_boss_go:
	addq.w	#1,s10_bt
	tst.w	s10_bflash
	beq	.nf
	subq.w	#1,s10_bflash
.nf	cmp.w	#28,s10_by		; comes down, then swings left and right
	bge	.sw
	addq.w	#1,s10_by
	rts
.sw	move.w	s10_bt,d0
	add.w	d0,d0
	and.w	#$ff,d0
	add.w	d0,d0
	lea	sin_tab,a1
	move.w	(a1,d0.w),d0
	muls	#120,d0
	asr.l	#8,d0
	add.w	#136,d0
	move.w	d0,s10_bx
	; fire: a spread of 3 (faster when hurt)
	moveq	#45,d0
	cmp.w	#S10_BOSSHP/2,s10_bhp
	bgt	.r
	moveq	#28,d0
.r	move.w	s10_bt,d1
	ext.l	d1
	divu	d0,d1
	swap	d1
	tst.w	d1
	bne	.x
	move.w	s10_bx,d0
	add.w	#22,d0
	move.w	s10_by,d1
	add.w	#24,d1
	moveq	#-20,d2
	bsr	s10_eshot
	moveq	#0,d2
	bsr	s10_eshot
	moveq	#20,d2
	bsr	s10_eshot
.x	rts

s10_aimshot:				; d0 = x, d1 = y: towards Stronkie
	movem.l	d2,-(sp)
	move.w	s10_px,d2
	sub.w	d0,d2
	asr.w	#3,d2			; a bit of aiming
	cmp.w	#24,d2
	ble	.a
	moveq	#24,d2
.a	cmp.w	#-24,d2
	bge	.b
	moveq	#-24,d2
.b	bsr	s10_eshot
	movem.l	(sp)+,d2
	rts

s10_eshot:				; d0 = x, d1 = y, d2 = dx (1/16 px); dy = 3 px
	movem.l	d3/a0,-(sp)
	lea	s10_eshots,a0
	moveq	#S10_NE-1,d3
.f	tst.w	(a0)
	beq	.ok
	lea	10(a0),a0
	dbf	d3,.f
	bra	.x
.ok	move.w	#1,(a0)
	move.w	d0,d3
	lsl.w	#4,d3
	move.w	d3,2(a0)
	move.w	d1,d3
	lsl.w	#4,d3
	move.w	d3,4(a0)
	move.w	d2,6(a0)
	move.w	#48,8(a0)
.x	movem.l	(sp)+,d3/a0
	rts

s10_eshots_go:
	lea	s10_eshots,a0
	moveq	#S10_NE-1,d7
.l	tst.w	(a0)
	beq	.n
	move.w	6(a0),d0
	add.w	d0,2(a0)
	move.w	8(a0),d0
	add.w	d0,4(a0)
	move.w	4(a0),d1
	asr.w	#4,d1
	cmp.w	#250,d1
	blt	.on
	clr.w	(a0)
	bra	.n
.on	move.w	2(a0),d0
	asr.w	#4,d0
	bmi	.off
	cmp.w	#316,d0
	bhi	.off
	sub.w	s10_px,d0		; hit Stronkie? (the middle of the ship)
	subq.w	#3,d0
	cmp.w	#10,d0
	bhs	.n
	sub.w	s10_py,d1
	subq.w	#3,d1
	cmp.w	#10,d1
	bhs	.n
	clr.w	(a0)
	bsr	s10_hurt
	bra	.n
.off	clr.w	(a0)
.n	lea	10(a0),a0
	dbf	d7,.l
	rts

s10_hurt:
	tst.w	s10_inv
	bne	.x
	tst.b	dev_on
	bne	.x
	move.w	#100,s10_inv
	clr.w	s10_power
	moveq	#SFX_LOSE,d0
	bsr	sfx
	subq.w	#1,s10_lives
	move.w	s10_lives,d0
	bsr	hud_lives
	move.w	s10_px,d0
	move.w	s10_py,d1
	bsr	s10_boom
.x	rts

s10_power_go:
	tst.w	s10_pwr_on
	beq	.x
	addq.w	#1,s10_pwr_y
	cmp.w	#250,s10_pwr_y
	blt	.c
	clr.w	s10_pwr_on
	rts
.c	move.w	s10_pwr_x,d0
	sub.w	s10_px,d0
	add.w	#12,d0
	cmp.w	#24,d0
	bhs	.x
	move.w	s10_pwr_y,d0
	sub.w	s10_py,d0
	add.w	#12,d0
	cmp.w	#24,d0
	bhs	.x
	clr.w	s10_pwr_on
	move.w	#1,s10_power
	moveq	#SFX_POWER,d0
	bsr	sfx
	move.l	#500,d0
	bsr	add_score
.x	rts

; ---------------------------------------------------------------- drawing
s10_draw:
	lea	s10_clouds,a2
	moveq	#S10_NCL-1,d7
.cl	lea	bobs+B_CLOUD,a0
	move.w	(a2),d0
	move.w	2(a2),d1
	cmp.w	#16,d1
	blt	.cn
	cmp.w	#244,d1
	bgt	.cn
	bsr	bob
.cn	addq.l	#6,a2
	dbf	d7,.cl
	tst.w	s10_pwr_on
	beq	.np
	lea	bobs+B_POWER,a0
	move.w	s10_pwr_x,d0
	move.w	s10_pwr_y,d1
	bsr	s10_bob
.np	lea	s10_jets,a2
	moveq	#S10_NJ-1,d7
.j	tst.w	JT_ON(a2)
	beq	.jn
	lea	bobs+B_JET1,a0
	btst	#3,s10_t+1
	beq	.j1
	lea	bobs+B_JET2,a0
.j1	move.w	JT_X(a2),d0
	move.w	JT_Y(a2),d1
	bsr	s10_bob
.jn	lea	JT_SIZE(a2),a2
	dbf	d7,.j
	tst.w	s10_boss
	beq	.nb
	tst.w	s10_bflash		; (blinks when hit)
	beq	.bd
	btst	#0,s10_bflash+1
	bne	.nb
.bd	lea	bobs+B_BOSS,a0
	move.w	s10_bx,d0
	move.w	s10_by,d1
	bsr	s10_bob
.nb	lea	s10_eshots,a2
	moveq	#S10_NE-1,d7
.e	tst.w	(a2)
	beq	.en
	lea	bobs+B_ESHOT,a0
	move.w	2(a2),d0
	asr.w	#4,d0
	move.w	4(a2),d1
	asr.w	#4,d1
	bsr	s10_bob
.en	lea	10(a2),a2
	dbf	d7,.e
	lea	s10_shots,a2
	moveq	#S10_NSH-1,d7
.s	tst.w	(a2)
	beq	.sn
	lea	bobs+B_SHOT,a0
	move.w	2(a2),d0
	move.w	4(a2),d1
	bsr	s10_bob
.sn	addq.l	#6,a2
	dbf	d7,.s
	; Stronkie (blinks while safe after a hit)
	tst.w	s10_inv
	beq	.sd
	btst	#2,s10_inv+1
	bne	.nsd
.sd	lea	bobs+B_SHIP,a0
	move.w	s10_px,d0
	move.w	s10_py,d1
	bsr	s10_bob
.nsd	lea	s10_booms,a2
	moveq	#S10_NB-1,d7
.b	tst.w	(a2)
	beq	.bn
	subq.w	#1,(a2)
	lea	bobs+B_BOOM,a0
	move.w	2(a2),d0
	move.w	4(a2),d1
	bsr	s10_bob
.bn	addq.l	#6,a2
	dbf	d7,.b
	rts

s10_bob:				; bob, but only in the playfield (below the HUD)
	cmp.w	#17,d1
	blt	.x
	bra	bob
.x	rts

	section	data,data
str_s10go	dc.b	'SHOOT DOWN THE SQUADRON!',0
str_s10boss	dc.b	'WARNING: THE BIG BOMBER!',0
	even

	section	bss,bss
s10_lives	ds.w	1
s10_px		ds.w	1
s10_py		ds.w	1
s10_inv		ds.w	1
s10_cool	ds.w	1
s10_power	ds.w	1
s10_wave	ds.w	1
s10_wavet	ds.w	1
s10_kills	ds.w	1
s10_t		ds.w	1
s10_boss	ds.w	1
s10_bx		ds.w	1
s10_by		ds.w	1
s10_bhp		ds.w	1
s10_bt		ds.w	1
s10_bflash	ds.w	1
s10_wint	ds.w	1
s10_won		ds.w	1
s10_pwr_on	ds.w	1
s10_pwr_x	ds.w	1
s10_pwr_y	ds.w	1
s10_clouds	ds.w	S10_NCL*3
s10_shots	ds.w	S10_NSH*3
s10_eshots	ds.w	S10_NE*5
s10_booms	ds.w	S10_NB*3
s10_jets	ds.b	S10_NJ*JT_SIZE
	section	code,code
