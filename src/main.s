;------------------------------------------------------------------------------
;  Stronkie's Time Arcade  -  Amiga 500
;
;  A Time Rift has scattered 9 Time Crystals across video game history.
;  Stronkie jumps from 1972 to 1984 through the portals of the Time Arcade,
;  beats the arcade challenge of every era and brings the crystals home.
;
;  Amiga 500, 68000, Kickstart 3.1 / Workbench 3.1, 1 MB chip.  68000 only.
;  Created By Mark Stronks, Stronkie Soft (c) 2026
;  All graphics, music and sounds are original (tools/make_gfx.py,
;  tools/make_sound.py, tools/art.py).
;
;  Build: sh tools/build.sh
;------------------------------------------------------------------------------

	ifnd	DEMO
DEMO	equ	0
	endc

	include	"engine.s"

;==============================================================================
;  the game
;==============================================================================
game_main:
	move.w	#$1be,sky_reg
	lea	game_pal,a0
	bsr	set_pal
	moveq	#0,d0
	bsr	set_fade
	move.l	#$12345678,seed
	ifd	TESTERA
	move.w	#TESTERA-1,progress	; (test builds: the hub, dev mode on)
	st	dev_on
	clr.l	score
	clr.l	play_time
	move.w	#4,hub_x
	bra	.hub
	endc
.title	sf	timer_on
	bsr	title_screen
	tst.w	d0
	bmi	.quit
	clr.w	progress
	clr.l	score
	clr.l	play_time
	clr.w	hub_x
.hub	bsr	hub
	tst.w	d0
	bmi	.title
	move.w	d0,cur_era
	bsr	run_era
	tst.w	d0
	beq	.hub
	move.w	cur_era,d0
	cmp.w	progress,d0
	bne	.hub			; (a replay: no new crystal)
	addq.w	#1,progress
	cmp.w	#9,progress
	beq	.end
	ifne	DEMO
	cmp.w	#3,progress
	bne	.hub
	bsr	demo_end
	bra	.title
	endc
	bra	.hub
.end	bsr	ending
	bra	.title
.quit	rts

;------------------------------------------------------------------------------
;  title screen (and the story page)
;------------------------------------------------------------------------------
title_screen:
	bsr	fade_out
	bsr	bars_off
	lea	pic_title,a0
	bsr	show_bg
	lea	title_pal,a0
	bsr	set_pal
	moveq	#8,d0
	move.w	#232,d1
	moveq	#18,d2
	lea	str_version,a0
	bsr	print_sh
	ifne	DEMO
	moveq	#8,d0
	move.w	#220,d1
	moveq	#9,d2
	lea	str_demo,a0
	bsr	print_sh
	endc
	move.w	#246,d1
	moveq	#6,d2
	lea	str_credit,a0
	bsr	cprint_sh
	bsr	show_dev
	lea	song_title,a0
	bsr	play_song
	bsr	fade_in
	clr.l	title_t
.l	bsr	wait_frame
	bsr	read_input
	bsr	check_keys
	addq.l	#1,title_t
	move.l	title_t,d0
	and.w	#3,d0
	bne	.nc
	bsr	cycle_cols
.nc	move.l	title_t,d0		; PRESS FIRE TO START blinks
	and.w	#31,d0
	bne	.nb
	move.w	#234,d1
	moveq	#11,d2
	btst	#5,title_t+3
	beq	.on
	moveq	#2,d2
.on	lea	str_pressfire,a0
	bsr	cprint_sh
.nb	btst	#J_FIRE,joy_new
	bne	.start
	move.b	key_hit,d0
	cmp.b	#K_ESC,d0
	beq	.quit
	cmp.b	#K_HELP,d0
	beq	.story
	cmp.b	#K_D,d0
	bne	.nd
	lea	keyheld,a0
	tst.b	K_CTRL(a0)
	beq	.nd
	move.b	K_LSHIFT(a0),d0
	or.b	K_RSHIFT(a0),d0
	or.b	K_LALT(a0),d0
	or.b	K_RALT(a0),d0
	beq	.nd
	not.b	dev_on
	moveq	#SFX_SELECT,d0
	bsr	sfx
	bsr	show_dev
.nd	cmp.l	#50*20,title_t
	blo	.l
.story	bsr	story
	bra	title_screen
.start	move.l	frames,d0		; a new random start every game
	swap	d0
	move.w	CUSTOM+6,d0
	eor.l	d0,seed
	moveq	#SFX_WARP,d0
	bsr	sfx
	bsr	fade_out
	bsr	stop_music
	moveq	#0,d0
	rts
.quit	bsr	fade_out
	moveq	#-1,d0
	rts

show_dev:
	movem.l	d0-d4/a0,-(sp)
	move.w	#232,d0
	move.w	#220,d1
	moveq	#80,d2
	moveq	#8,d3
	moveq	#2,d4
	bsr	fill_rect
	tst.b	dev_on
	beq	.x
	move.w	#232,d0
	moveq	#14,d2
	lea	str_devon,a0
	bsr	print_sh
.x	movem.l	(sp)+,d0-d4/a0
	rts

story:
	bsr	fade_out
	moveq	#0,d0
	bsr	clear_all
	lea	story_text,a2
	moveq	#8,d1
.l	tst.b	(a2)
	bmi	.done
	move.b	(a2)+,d2		; colour
	move.l	a2,a0
	bsr	cprint_sh
.s	tst.b	(a2)+
	bne	.s
	add.w	#10,d1
	bra	.l
.done	bsr	fade_in
	move.l	#50*25,d0
	bsr	wait_fire
	rts

;------------------------------------------------------------------------------
;  the hub: THE TIME ARCADE
;------------------------------------------------------------------------------
HUB_Y		equ	HUB_FLOOR-32

hub:
	bsr	fade_out
	bsr	bars_off
	bsr	hub_show
	bsr	hub_portals
	bsr	hub_stats
	lea	str_hubhint,a0
	tst.b	dev_on
	beq	.h
	lea	str_hubdev,a0
.h	move.w	#240,d1
	moveq	#18,d2
	bsr	cprint_sh
	lea	song_hub,a0
	bsr	play_song
	st	timer_on
	tst.w	hub_x
	bne	.px
	move.w	#4,hub_x
.px	clr.w	hub_dir
	clr.w	hub_anim
	bsr	fade_in
	clr.l	title_t
.loop	bsr	frame_begin
	addq.l	#1,title_t
	move.l	title_t,d0
	and.w	#3,d0
	bne	.nc
	bsr	cycle_cols
.nc	move.l	title_t,d0
	divu	#50,d0
	swap	d0
	tst.w	d0
	bne	.nt
	bsr	hub_stats
.nt	; walk
	move.b	joy_held,d1
	moveq	#0,d2
	btst	#J_LEFT,d1
	beq	.nl
	moveq	#-2,d2
	move.w	#1,hub_dir
.nl	btst	#J_RIGHT,d1
	beq	.nr
	moveq	#2,d2
	clr.w	hub_dir
.nr	add.w	d2,hub_x
	tst.w	hub_x
	bpl	.x0
	clr.w	hub_x
.x0	cmp.w	#288,hub_x
	ble	.x1
	move.w	#288,hub_x
.x1	tst.w	d2
	beq	.still
	addq.w	#1,hub_anim
	bra	.draw
.still	clr.w	hub_anim
.draw	bsr	hub_frame
	move.w	hub_x,d0
	move.w	#HUB_Y,d1
	bsr	bob
	bsr	frame_end
	cmp.b	#K_ESC,key_hit
	beq	.esc
	tst.b	dev_on			; dev: keys 1-9 jump into that portal
	beq	.nk
	moveq	#0,d0
	move.b	key_hit,d0
	beq	.nk
	subq.w	#1,d0
	cmp.w	#9,d0
	bhs	.nk
	move.w	d0,d7
	mulu	#PORTAL_DX,d0
	add.w	#PORTAL_X0,d0
	move.w	d0,hub_x
	bra	.go
.nk	btst	#J_UP,joy_new
	bne	.up
	btst	#J_FIRE,joy_new
	beq	.loop
.up	bsr	hub_portal_at
	bmi	.loop
	move.w	d0,d7
	bsr	can_enter
	beq	.locked
.go	; jump into the portal
	moveq	#SFX_WARP,d0
	bsr	sfx
	move.w	d7,d0
	mulu	#PORTAL_DX,d0
	add.w	#PORTAL_X0,d0
	move.w	d0,d6
	moveq	#44,d5
.j	bsr	frame_begin
	lea	bobs+B_BIG_JUMP_R,a0
	move.w	d6,d0
	move.w	hub_x,d1
	sub.w	d0,d1
	asr.w	#2,d1
	sub.w	d1,hub_x
	move.w	hub_x,d0
	move.w	d5,d1
	add.w	#PORTAL_Y+4,d1
	bsr	bob
	bsr	frame_end
	subq.w	#1,d5
	bpl	.j
	bsr	fade_out
	bsr	stop_music
	move.w	d7,d0
	rts
.locked	moveq	#SFX_LOSE,d0
	bsr	sfx
	bra	.loop
.esc	bsr	fade_out
	bsr	sky_off
	bsr	stop_music
	sf	timer_on
	moveq	#-1,d0
	rts

hub_show:				; the hall, its palette and the copper wall glow
	lea	bg_hub,a0
	bsr	show_bg
	lea	hub_pal,a0
	bsr	set_pal
	move.w	#$1bc,sky_reg		; colour 30
	lea	hub_sky,a0
	bsr	sky_set
	move.w	#$1be,sky_reg
	rts

hub_frame:				; -> a0 = Stronkie frame
	move.w	hub_anim,d0
	lsr.w	#3,d0
	and.w	#3,d0
	lea	hub_walk,a0
	tst.w	hub_dir
	beq	.r
	lea	hub_walk_l,a0
.r	add.w	d0,d0
	add.w	d0,d0
	move.l	(a0,d0.w),a0
	tst.w	hub_anim		; standing: blink now and then
	bne	.x
	move.l	title_t,d0
	and.w	#127,d0
	cmp.w	#6,d0
	bhs	.x
	lea	bobs+B_BIG_BLINK_R,a0
	tst.w	hub_dir
	beq	.x
	lea	bobs+B_BIG_BLINK_L,a0
.x	rts

; hub_portal_at -> d0 = portal under Stronkie, or -1
hub_portal_at:
	move.w	hub_x,d0
	add.w	#16,d0
	sub.w	#PORTAL_X0,d0
	bmi	.no
	ext.l	d0
	divu	#PORTAL_DX,d0
	move.l	d0,d1
	swap	d1
	cmp.w	#32,d1
	bhs	.no
	cmp.w	#9,d0
	bhs	.no
	tst.w	d0
	rts
.no	moveq	#-1,d0
	rts

; can_enter: d0 = portal -> Z clear = may enter
can_enter:
	movem.l	d0,-(sp)
	ifne	DEMO
	cmp.w	#3,d0
	bhs	.no
	endc
	tst.b	dev_on
	bne	.yes
	cmp.w	progress,d0
	bhi	.no
.yes	moveq	#1,d0
	movem.l	(sp)+,d0
	moveq	#1,d1
	rts
.no	movem.l	(sp)+,d0
	moveq	#0,d1
	rts

hub_portals:				; the screens of the 9 cabinets
	moveq	#0,d7
.p	move.w	d7,d0
	mulu	#PORTAL_DX,d0
	add.w	#PORTAL_X0+CAB_SX,d0
	move.w	d0,d6			; screen left
	move.w	d7,d0
	ifne	DEMO
	cmp.w	#3,d0
	bhs	.lock
	endc
	cmp.w	progress,d0
	blo	.done
	beq	.open
	tst.b	dev_on
	bne	.open
.lock	move.w	d6,d0
	move.w	#CAB_SY,d1
	moveq	#CAB_SW,d2
	moveq	#CAB_SH,d3
	moveq	#2,d4
	bsr	fill_rect
	move.w	d6,d0
	addq.w	#7,d0
	and.w	#$fff8,d0
	move.w	#CAB_SY+7,d1
	moveq	#17,d2
	lea	str_lock,a0
	bsr	print
	bra	.next
.open	moveq	#0,d5			; bands of the cycling colours
.b	move.w	d6,d0
	move.w	d5,d1
	add.w	d1,d1
	add.w	#CAB_SY,d1
	moveq	#CAB_SW,d2
	moveq	#2,d3
	move.w	d5,d4
	and.w	#3,d4
	lea	cyc_idx,a0
	move.b	(a0,d4.w),d4
	bsr	fill_rect
	addq.w	#1,d5
	cmp.w	#CAB_SH/2,d5
	blo	.b
	bra	.next
.done	move.w	d6,d0
	move.w	#CAB_SY,d1
	moveq	#CAB_SW,d2
	moveq	#CAB_SH,d3
	moveq	#3,d4
	bsr	fill_rect
	lea	bobs+B_CRYSTAL,a0
	move.w	d6,d0
	addq.w	#3,d0
	move.w	#CAB_SY+3,d1
	bsr	bob_static
.next	addq.w	#1,d7
	cmp.w	#9,d7
	blo	.p
	rts

hub_stats:				; "CRYSTALS 0/9  SCORE 000000  TIME 00:00"
	movem.l	d0-d4/a0-a1,-(sp)
	moveq	#0,d0
	moveq	#44,d1
	move.w	#320,d2
	moveq	#8,d3
	moveq	#2,d4
	bsr	restore_rect
	lea	linebuf,a1
	lea	str_crystals,a0
	bsr	strcpy
	move.w	progress,d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	move.b	#'/',(a1)+
	move.b	#'9',(a1)+
	lea	str_score2,a0
	bsr	strcpy
	move.l	score,d0
	moveq	#6,d1
	bsr	num_str_l
	bsr	strcpy
	lea	str_time2,a0
	bsr	strcpy
	move.l	play_time,d0
	bsr	time_str
	bsr	strcpy
	clr.b	(a1)
	lea	linebuf,a0
	moveq	#44,d1
	moveq	#7,d2
	bsr	cprint_sh
	movem.l	(sp)+,d0-d4/a0-a1
	rts

strcpy:					; a0 -> a1 (a1 ends on the 0, not past it)
.l	move.b	(a0)+,(a1)+
	bne	.l
	subq.l	#1,a1
	rts

;------------------------------------------------------------------------------
;  one era: the time jump, the picture, the game, the crystal
;------------------------------------------------------------------------------
run_era:
	bsr	warp_scene
	bsr	era_picture
	tst.w	d0
	bmi	.out
.retry	clr.b	joy_new
	st	timer_on
	move.w	cur_era,d0
	add.w	d0,d0
	add.w	d0,d0
	lea	game_table,a0
	move.l	(a0,d0.w),a0
	jsr	(a0)
	move.w	d0,-(sp)
	bsr	stop_music
	bsr	bars_off
	move.w	(sp)+,d0
	tst.w	d0
	bmi	.out
	bne	.won
	bsr	try_again
	tst.w	d0
	bgt	.retry
.out	sf	timer_on
	moveq	#0,d0
	rts
.won	sf	timer_on
	bsr	crystal_screen
	moveq	#1,d0
	rts

; warp_scene: the time tunnel, YEAR xxxx, then load the era picture
warp_scene:
	bsr	fade_out
	moveq	#0,d0
	bsr	clear_all
	lea	game_pal,a0
	bsr	set_pal
	moveq	#0,d6
	bsr	warp_bars
	move.w	cur_era,d0
	mulu	#6,d0
	lea	era_years,a0
	add.w	d0,a0
	lea	linebuf,a1
	move.l	#'YEAR',(a1)+
	move.b	#' ',(a1)+
	move.b	(a0)+,(a1)+
	move.b	(a0)+,(a1)+
	move.b	(a0)+,(a1)+
	move.b	(a0)+,(a1)+
	clr.b	(a1)
	lea	str_timejump,a0
	moveq	#56,d1
	moveq	#1,d2
	bsr	cprint_sh
	lea	linebuf,a0
	move.w	#150,d1
	moveq	#11,d2
	bsr	cprint2_sh
	move.w	cur_era,d0
	add.w	d0,d0
	add.w	d0,d0
	lea	era_names,a0
	move.l	(a0,d0.w),a0
	move.w	#176,d1
	moveq	#6,d2
	bsr	cprint_sh
	moveq	#SFX_WARP,d0
	bsr	sfx
	bsr	fade_in
	move.w	#-16,d5			; Stronkie flies through the tunnel
	moveq	#0,d6
.l	bsr	frame_begin
	addq.w	#1,d6
	bsr	warp_bars
	lea	bobs+B_ST_JUMP_R,a0
	move.w	d5,d0
	bmi	.nb
	move.w	d6,d1
	lsl.w	#3,d1
	and.w	#$1fe,d1
	lea	sin_tab,a1
	move.w	(a1,d1.w),d1
	asr.w	#3,d1
	add.w	#100,d1
	bsr	bob
.nb	addq.w	#3,d5
	bsr	frame_end
	cmp.w	#320,d5
	blt	.l
	bsr	fade_out
	bsr	bars_off
	; load the picture of the era (the screen is black meanwhile)
	move.w	cur_era,d0
	addq.w	#1,d0
	add.b	#'0',d0
	lea	era_fname,a0
	move.b	d0,3(a0)
	lea	era_buf,a1
	move.l	#ERA_MAXSIZE,d0
	bsr	load_file
	move.l	d0,era_loaded
	rts

warp_bars:				; d6 = time: colour 0 per line
	movem.l	d0-d3/a0-a1,-(sp)
	lea	barbuf,a0
	lea	warp_cols,a1
	move.w	#255,d1
	moveq	#0,d2
.l	move.w	d2,d0
	sub.w	#128,d0
	bpl	.a
	neg.w	d0
.a	lsr.w	#2,d0			; distance from the middle
	move.w	d6,d3
	add.w	d3,d0
	and.w	#15,d0
	add.w	d0,d0
	move.w	(a1,d0.w),(a0)+
	addq.w	#1,d2
	dbf	d1,.l
	lea	barbuf,a0
	bsr	bars_set
	movem.l	(sp)+,d0-d3/a0-a1
	rts

; era_picture -> d0 = 0 (fire) or -1 (Esc)
era_picture:
	tst.l	era_loaded
	beq	.none
	lea	era_buf,a0
	add.l	(a0),a0			; the picture
	bsr	set_pal
	lea	64(a0),a0
	lea	bgbuf,a1
	lea	SCRSIZE(a1),a2
	bsr	unpack
	bsr	screen_flush
	bra	.show
.none	moveq	#0,d0			; no picture file: the era name only
	bsr	clear_all
	lea	game_pal,a0
	bsr	set_pal
	move.w	cur_era,d0
	add.w	d0,d0
	add.w	d0,d0
	lea	era_names,a0
	move.l	(a0,d0.w),a0
	moveq	#100,d1
	moveq	#11,d2
	bsr	cprint_sh
	lea	str_pressfire,a0
	move.w	#140,d1
	moveq	#1,d2
	bsr	cprint_sh
.show	lea	song_j_start,a0
	bsr	play_song
	bsr	fade_in
	moveq	#0,d0
	bsr	wait_fire
	move.w	d0,-(sp)
	bsr	fade_out
	bsr	wait_release
	move.w	(sp)+,d0
	bmi	.x
	moveq	#0,d0
.x	rts

; crystal_screen: TIME CRYSTAL xxxx RECOVERED!
crystal_screen:
	bsr	fade_out
	moveq	#0,d0
	bsr	clear_all
	lea	game_pal,a0
	bsr	set_pal
	lea	str_tcrystal,a0
	moveq	#40,d1
	moveq	#7,d2
	bsr	cprint2_sh
	move.w	cur_era,d0
	mulu	#6,d0
	lea	era_years,a0
	add.w	d0,a0
	lea	linebuf,a1
	move.b	(a0)+,(a1)+
	move.b	(a0)+,(a1)+
	move.b	(a0)+,(a1)+
	move.b	(a0)+,(a1)+
	clr.b	(a1)
	lea	linebuf,a0
	moveq	#64,d1
	moveq	#11,d2
	bsr	cprint2_sh
	lea	str_recovered,a0
	moveq	#88,d1
	moveq	#7,d2
	bsr	cprint2_sh
	; the bonus
	move.l	#1000,d0
	bsr	add_score
	lea	str_bonus,a0
	move.w	#190,d1
	moveq	#13,d2
	bsr	cprint_sh
	lea	linebuf,a1
	lea	str_crystals,a0
	bsr	strcpy
	move.w	progress,d0
	cmp.w	cur_era,d0
	bne	.r2
	addq.w	#1,d0
.r2	add.b	#'0',d0
	move.b	d0,(a1)+
	move.b	#'/',(a1)+
	move.b	#'9',(a1)+
	clr.b	(a1)
	lea	linebuf,a0
	move.w	#206,d1
	moveq	#1,d2
	bsr	cprint_sh
	bsr	fade_in
	lea	song_j_crystal,a0
	bsr	play_song
	moveq	#0,d6
.l	bsr	frame_begin
	addq.w	#1,d6
	lea	bobs+B_CRYSTAL,a0
	move.w	#152,d0
	move.w	d6,d1
	lsl.w	#3,d1
	and.w	#$1fe,d1
	lea	sin_tab,a1
	move.w	(a1,d1.w),d1
	asr.w	#4,d1
	add.w	#140,d1
	bsr	bob
	bsr	frame_end
	cmp.w	#50,d6
	blo	.l
	btst	#J_FIRE,joy_new
	bne	.x
	cmp.w	#50*6,d6
	blo	.l
.x	bsr	stop_music
	bsr	fade_out
	rts

; try_again -> d0 = 1 retry, -1 back to the arcade
try_again:
	lea	song_j_lose,a0
	bsr	play_song
	move.w	#72,d0
	move.w	#96,d1
	move.w	#176,d2
	moveq	#60,d3
	moveq	#30,d4
	bsr	fill_rect
	move.w	#74,d0
	move.w	#98,d1
	move.w	#172,d2
	moveq	#56,d3
	moveq	#3,d4
	bsr	fill_rect
	lea	str_ohno,a0
	move.w	#104,d1
	moveq	#9,d2
	bsr	cprint_sh
	lea	str_retry,a0
	move.w	#122,d1
	moveq	#1,d2
	bsr	cprint_sh
	lea	str_back,a0
	move.w	#136,d1
	moveq	#18,d2
	bsr	cprint_sh
	bsr	wait_release
	moveq	#0,d0
	bsr	wait_fire
	move.w	d0,-(sp)
	bsr	stop_music
	bsr	fade_out
	bsr	wait_release
	move.w	(sp)+,d0
	rts

;------------------------------------------------------------------------------
;  the ending
;------------------------------------------------------------------------------
ending:
	; back in the Time Arcade: all crystals home, the rift closes
	bsr	fade_out
	bsr	hub_show
	bsr	hub_portals
	lea	str_rift,a0
	move.w	#236,d1
	moveq	#11,d2
	bsr	cprint_sh
	bsr	fade_in
	moveq	#SFX_WARP,d0
	bsr	sfx
	moveq	#0,d6
.l	bsr	frame_begin
	addq.w	#1,d6
	move.w	d6,d0
	and.w	#1,d0
	bne	.nc
	bsr	cycle_cols
.nc	lea	bobs+B_BIG_STAND_R,a0
	cmp.w	#60,d6
	blo	.s
	lea	bobs+B_BIG_JUMP_R,a0
.s	move.w	#144,d0
	move.w	#HUB_Y,d1
	cmp.w	#60,d6
	blo	.s2
	move.w	d6,d2
	and.w	#15,d2
	cmp.w	#8,d2
	blo	.s3
	moveq	#16,d3
	sub.w	d2,d3
	move.w	d3,d2
.s3	sub.w	d2,d1
.s2	bsr	bob
	bsr	frame_end
	cmp.w	#90,d6
	bne	.nw
	moveq	#SFX_WIN,d0
	bsr	sfx
.nw	cmp.w	#150,d6
	blo	.l
	; white flash
	lea	white_pal,a0
	bsr	set_pal
	moveq	#25,d0
.w	bsr	wait_frame
	dbf	d0,.w
	bsr	fade_out
	; the ending picture
	lea	pic_ending,a0
	bsr	show_bg
	bsr	sky_off
	lea	title_pal,a0
	bsr	set_pal
	lea	str_saved,a0
	moveq	#4,d1
	moveq	#11,d2
	bsr	cprint2_sh
	lea	linebuf,a1
	lea	str_score3,a0
	bsr	strcpy
	move.l	score,d0
	moveq	#6,d1
	bsr	num_str_l
	bsr	strcpy
	lea	str_time3,a0
	bsr	strcpy
	move.l	play_time,d0
	bsr	time_str
	bsr	strcpy
	clr.b	(a1)
	lea	linebuf,a0
	move.w	#216,d1
	moveq	#1,d2
	bsr	cprint_sh
	lea	str_c99,a0
	move.w	#228,d1
	moveq	#7,d2
	bsr	cprint_sh
	lea	str_universe,a0
	move.w	#242,d1
	moveq	#6,d2
	bsr	cprint_sh
	lea	song_ending,a0
	bsr	play_song
	bsr	fade_in
	move.w	#50*4,d6
.e	bsr	wait_frame
	move.w	d6,d0
	and.w	#3,d0
	bne	.e2
	bsr	cycle_cols
.e2	subq.w	#1,d6
	bne	.e
	bsr	wait_release
.e3	bsr	wait_frame
	bsr	read_input
	bsr	check_keys
	addq.w	#1,d6
	move.w	d6,d0
	and.w	#3,d0
	bne	.e4
	bsr	cycle_cols
.e4	btst	#J_FIRE,joy_new
	bne	.thanks
	cmp.b	#K_ESC,key_hit
	bne	.e3
.thanks	bsr	fade_out
	moveq	#0,d0
	bsr	clear_all
	lea	thanks_text,a2
	moveq	#40,d1
.t	tst.b	(a2)
	bmi	.td
	move.b	(a2)+,d2
	move.l	a2,a0
	bsr	cprint_sh
.ts	tst.b	(a2)+
	bne	.ts
	add.w	#12,d1
	bra	.t
.td	bsr	fade_in
	move.l	#50*15,d0
	bsr	wait_fire
	bsr	stop_music
	rts

	ifne	DEMO
demo_end:
	bsr	fade_out
	moveq	#0,d0
	bsr	clear_all
	lea	game_pal,a0
	bsr	set_pal
	lea	demo_text,a2
	moveq	#12,d1
.t	tst.b	(a2)
	bmi	.td
	move.b	(a2)+,d2
	move.l	a2,a0
	bsr	cprint_sh
.ts	tst.b	(a2)+
	bne	.ts
	add.w	#11,d1
	bra	.t
.td	lea	song_ending,a0
	bsr	play_song
	bsr	fade_in
	bsr	wait_release
	move.l	#50*40,d0
	bsr	wait_fire
	bsr	stop_music
	rts
	endc

;==============================================================================
;  things the games share
;==============================================================================
; game_setup: a0 = background, a1 = song: show it, HUD, fade in
game_setup:
	move.l	a1,-(sp)
	bsr	era_bg
	bsr	hud_score
	tst.b	dev_on
	beq	.nd
	moveq	#56,d0
	moveq	#4,d1
	moveq	#14,d2
	lea	str_dev,a0
	bsr	print
.nd	move.l	(sp)+,a0
	bsr	play_song
	bsr	fade_in
	clr.b	joy_new
	rts

; era_bg: d0 = image of the era file -> background, both screens, the clean
; background (cleanbuf), the era palette and the copper sky
era_bg:
	movem.l	d0-d7/a0-a6,-(sp)
	move.w	d0,d6
	tst.l	era_loaded
	beq	.none
	lea	era_buf,a3
	add.l	4(a3),a3		; the bg block
	move.w	(a3),d7			; flags
	lea	4(a3),a0
	bsr	set_pal
	lea	68(a3),a4		; after the palette
	btst	#0,d7
	beq	.nsky
	move.l	a4,a0
	bsr	sky_set
	lea	512(a4),a4
	bra	.offs
.nsky	bsr	sky_off
.offs	moveq	#0,d5			; the patch row (jungle)
	btst	#2,d7
	beq	.np
	move.w	(a4)+,d5
.np	; a4 = the offsets: images, then the clean one
	tst.w	d5
	beq	.full
	tst.w	d6
	beq	.full
	move.l	(a4),a0			; patch mode: screen 1, then rows d5.. of this one
	add.l	a3,a0
	bsr	wait_blit
	lea	bgbuf,a1
	lea	SCRSIZE(a1),a2
	bsr	unpack
	move.w	d6,d0
	lsl.w	#2,d0
	move.l	(a4,d0.w),a0
	add.l	a3,a0
	lea	bgbuf,a1
	mulu	#ROWB,d5
	add.l	d5,a1
	lea	bgbuf,a2
	add.l	#SCRSIZE,a2
	bsr	unpack
	bra	.unp
.full	move.w	d6,d0
	lsl.w	#2,d0
	move.l	(a4,d0.w),a0
	add.l	a3,a0
	bsr	wait_blit
	lea	bgbuf,a1
	lea	SCRSIZE(a1),a2
	bsr	unpack
.unp
	btst	#1,d7
	beq	.copy
	move.w	2(a3),d0		; images
	lsl.w	#2,d0
	move.l	(a4,d0.w),a0
	add.l	a3,a0
	lea	cleanbuf,a1
	lea	SCRSIZE(a1),a2
	bsr	unpack
	bra	.show
.copy	lea	bgbuf,a0		; no clean image: a copy of the background
	lea	cleanbuf,a1
	move.w	#SCRSIZE/4-1,d0
.c	move.l	(a0)+,(a1)+
	dbf	d0,.c
.show	bsr	screen_flush
	movem.l	(sp)+,d0-d7/a0-a6
	rts
.none	bsr	sky_off
	moveq	#2,d0
	bsr	clear_all
	lea	cleanbuf,a1
	move.w	#SCRSIZE/4-1,d0
.z	clr.l	(a1)+
	dbf	d0,.z
	lea	game_pal,a0
	bsr	set_pal
	movem.l	(sp)+,d0-d7/a0-a6
	rts

add_score:				; d0.l
	add.l	d0,score
hud_score:
	movem.l	d0-d4/a0,-(sp)
	moveq	#0,d0
	moveq	#4,d1
	moveq	#48,d2
	moveq	#8,d3
	moveq	#3,d4
	bsr	restore_rect
	move.l	score,d0
	moveq	#6,d1
	bsr	num_str_l
	moveq	#0,d0
	moveq	#4,d1
	moveq	#1,d2
	bsr	print
	movem.l	(sp)+,d0-d4/a0
	rts

hud_lives:				; d0 = lives (hearts at the right)
	movem.l	d0-d4/a0,-(sp)
	move.w	d0,-(sp)
	move.w	#256,d0
	moveq	#4,d1
	moveq	#56,d2
	moveq	#8,d3
	moveq	#3,d4
	bsr	restore_rect
	move.w	(sp)+,d3
	beq	.x
	cmp.w	#7,d3
	bls	.n
	moveq	#7,d3
.n	move.w	#312,d0
	moveq	#4,d1
	moveq	#9,d2
	lea	str_heart,a0
	subq.w	#1,d3
.l	bsr	print
	subq.w	#8,d0
	dbf	d3,.l
.x	movem.l	(sp)+,d0-d4/a0
	rts

; common_keys (after frame_end): d0 = 0 go on, 1 win (dev: N), -1 Esc
common_keys:
	moveq	#0,d0
	move.b	key_hit,d1
	cmp.b	#K_ESC,d1
	bne	.ne
	moveq	#-1,d0
	rts
.ne	tst.b	dev_on
	beq	.x
	cmp.b	#K_N,d1
	bne	.x
	moveq	#1,d0
.x	rts

; message in the middle of the playfield, on the screens only (not in the
; background: restore_band 118,10 takes it away): a0 = text, d2 = colour
mid_message:
	movem.l	d0-d4/a0-a1,-(sp)
	lea	draw_targets,a1
	move.l	(a1),-(sp)
	move.l	4(a1),(a1)
	move.w	#118,d1
	bsr	cprint_sh
	lea	draw_targets,a1
	move.l	(sp)+,(a1)
	movem.l	(sp)+,d0-d4/a0-a1
	rts

; wait_frames: d0 = frames (the screens keep showing)
wait_frames:
	move.l	d0,-(sp)
	subq.w	#1,d0
.l	bsr	wait_frame
	dbf	d0,.l
	move.l	(sp)+,d0
	rts

; win_pause: the win sound and a short wait
win_pause:
	bsr	stop_music
	moveq	#SFX_WIN,d0
	bsr	sfx
	moveq	#60,d0
	bra	wait_frames

; sign: d0 -> d0 = -1, 0, 1
sign:	tst.w	d0
	beq	.x
	bmi	.m
	moveq	#1,d0
	rts
.m	moveq	#-1,d0
.x	rts

	include	"g1_ball.s"
	include	"g2_bricks.s"
	include	"g3_invaders.s"
	ifeq	DEMO
	include	"g4_rocks.s"
	include	"g5_maze.s"
	include	"g6_barrel.s"
	include	"g7_jungle.s"
	include	"g8_pipes.s"
	include	"g9_blocks.s"
	else				; (the free demo has only the first three eras)
g4_rocks:
g5_maze:
g6_barrel:
g7_jungle:
g8_pipes:
g9_blocks:
	moveq	#-1,d0
	rts
	endc

;==============================================================================
;  data
;==============================================================================
	section	data,data

game_table:	dc.l	g1_ball,g2_bricks,g3_invaders,g4_rocks,g5_maze
		dc.l	g6_barrel,g7_jungle,g8_pipes,g9_blocks

walk_frames:	dc.l	bobs+B_ST_STAND_R,bobs+B_ST_WALK1_R,bobs+B_ST_STAND_R,bobs+B_ST_WALK2_R
walk_frames_l:	dc.l	bobs+B_ST_STAND_L,bobs+B_ST_WALK1_L,bobs+B_ST_STAND_L,bobs+B_ST_WALK2_L
hub_walk:	dc.l	bobs+B_BIG_STAND_R,bobs+B_BIG_WALK1_R,bobs+B_BIG_WALK2_R,bobs+B_BIG_WALK3_R
hub_walk_l:	dc.l	bobs+B_BIG_STAND_L,bobs+B_BIG_WALK1_L,bobs+B_BIG_WALK2_L,bobs+B_BIG_WALK3_L

cyc_idx:	dc.b	CYC0,CYC1,CYC2,CYC3
era_years:	dc.b	'1972',0,0,'1976',0,0,'1978',0,0,'1979',0,0,'1980',0,0
		dc.b	'1981',0,0,'1982',0,0,'1983',0,0,'1984',0,0
era_names:	dc.l	en1,en2,en3,en4,en5,en6,en7,en8,en9
en1	dc.b	'STRONK-BALL',0
en2	dc.b	'BRICK BREAKER',0
en3	dc.b	'STAR INVADERS',0
en4	dc.b	'SPACE ROCKS',0
en5	dc.b	'MUNCH MAZE',0
en6	dc.b	'BARREL BEAST',0
en7	dc.b	'JUNGLE JUMP',0
en8	dc.b	'PIPE BROS.',0
en9	dc.b	'BLOCK DROP',0
era_fname	dc.b	'Era1.pic',0

gfxname		dc.b	'graphics.library',0
dosname		dc.b	'dos.library',0
	include	"version.i"
str_demo	dc.b	'FREE DEMO',0
str_credit	dc.b	'CREATED BY MARK STRONKS, STRONKIE SOFT',0
str_pressfire	dc.b	'PRESS FIRE TO START',0
str_devon	dc.b	'DEV MODE',0
str_dev		dc.b	'DEV',0
str_paused	dc.b	'  PAUSED  ',0
str_hubhint	dc.b	'WALK TO A PORTAL AND PUSH UP',0
str_hubdev	dc.b	'DEV: KEYS 1-9 = PORTAL, N = WIN A GAME',0
str_lock	dc.b	'>',0
str_heart	dc.b	'<',0
str_crystals	dc.b	'CRYSTALS ',0
str_score2	dc.b	'  SCORE ',0
str_time2	dc.b	'  TIME ',0
str_score3	dc.b	'SCORE ',0
str_time3	dc.b	'   TIME ',0
str_timejump	dc.b	'TIME JUMP!',0
str_tcrystal	dc.b	'TIME CRYSTAL',0
str_recovered	dc.b	'RECOVERED!',0
str_bonus	dc.b	'CRYSTAL BONUS  +1000',0
str_ohno	dc.b	'OH NO!',0
str_retry	dc.b	'FIRE: TRY AGAIN',0
str_back	dc.b	'ESC: BACK TO ARCADE',0
str_rift	dc.b	'THE TIME RIFT IS CLOSING...',0
str_saved	dc.b	'YOU SAVED TIME!',0
str_c99		dc.b	'CRYSTALS: 9/9',0
str_universe	dc.b	'THE STRONKIE UNIVERSE IS SAVED!',0

; story / how to play (colour, text) ... -1
story_text:
	dc.b	11,"Stronkie's Time Arcade",0
	dc.b	1,' ',0
	dc.b	6,'A TIME RIFT HAS SCATTERED NINE',0
	dc.b	6,'TIME CRYSTALS ACROSS VIDEO GAME',0
	dc.b	6,'HISTORY. STRONKIE MUST JUMP FROM',0
	dc.b	6,'1972 TO 1984, BEAT THE ARCADE',0
	dc.b	6,'CHALLENGE OF EVERY ERA AND BRING',0
	dc.b	6,'ALL THE CRYSTALS HOME.',0
	dc.b	1,' ',0
	dc.b	11,'HOW TO PLAY',0
	dc.b	18,'JOYSTICK IN PORT 2 OR THE KEYBOARD:',0
	dc.b	18,'CURSOR KEYS AND SPACE (FIRE).',0
	dc.b	18,'IN THE ARCADE: WALK TO THE OPEN',0
	dc.b	18,'PORTAL AND PUSH UP.',0
	dc.b	18,'THE PORTALS OPEN ONE BY ONE.',0
	dc.b	1,' ',0
	dc.b	7,'P PAUSE   M MUSIC   ESC BACK',0
	dc.b	1,' ',0
	dc.b	9,'CREATED BY MARK STRONKS',0
	dc.b	9,'STRONKIE SOFT ~ 2026',0
	dc.b	-1
thanks_text:
	dc.b	11,'THANK YOU FOR PLAYING',0
	dc.b	11,"Stronkie's Time Arcade!",0
	dc.b	1,' ',0
	dc.b	6,'CREATED BY MARK STRONKS',0
	dc.b	6,'STRONKIE SOFT ~ 2026',0
	dc.b	1,' ',0
	dc.b	18,'ALL GRAPHICS, MUSIC AND SOUNDS',0
	dc.b	18,'ARE ORIGINAL.',0
	dc.b	1,' ',0
	dc.b	7,'SEE YOU IN THE NEXT ERA...',0
	dc.b	-1
	ifne	DEMO
demo_text:
	dc.b	11,'THANK YOU FOR PLAYING THE',0
	dc.b	11,'FREE DEMO!',0
	dc.b	1,' ',0
	dc.b	6,'YOU FOUND 3 OF THE 9 CRYSTALS.',0
	dc.b	6,'THE FULL GAME HAS ALL NINE ERAS:',0
	dc.b	1,' ',0
	dc.b	18,'1972 STRONK-BALL   1976 BRICK BREAKER',0
	dc.b	18,'1978 STAR INVADERS 1979 SPACE ROCKS',0
	dc.b	18,'1980 MUNCH MAZE    1981 BARREL BEAST',0
	dc.b	18,'1982 JUNGLE JUMP   1983 PIPE BROS.',0
	dc.b	18,'1984 BLOCK DROP',0
	dc.b	1,' ',0
	dc.b	7,'PLUS THE FINAL ENDING, SCORE AND TIME.',0
	dc.b	1,' ',0
	dc.b	9,'GET IT ON STRONKIE.ITCH.IO',0
	dc.b	1,' ',0
	dc.b	6,'CREATED BY MARK STRONKS, STRONKIE SOFT',0
	dc.b	-1
	endc
	even

warp_cols:	dc.w	$000,$102,$204,$306,$408,$50a,$60c,$70e,$80f,$70e,$60c,$50a,$408,$306,$204,$102
white_pal:	dcb.w	32,$fff

; the doubling table for big text: byte -> 16 bit
dbl_tab:
_b	set	0
	rept	256
_w	set	0
_i	set	0
	rept	8
	if	(_b&(1<<_i))
_w	set	_w|(3<<(_i*2))
	endif
_i	set	_i+1
	endr
	dc.w	_w
_b	set	_b+1
	endr

; sine: 256 words, amplitude 256
sin_tab:
	include	"sin.i"

font8:	incbin	"font8.bin"
	even

	include	"gfx.i"
	include	"sound.i"

	section	bobdata,data_c
bobs:	incbin	"bobs.bin"

;==============================================================================
;  memory
;==============================================================================
	section	vars,bss
stacksave	ds.l	1
main_sp		ds.l	1
wbmsg		ds.l	1
gfxbase		ds.l	1
dosbase		ds.l	1
oldview		ds.l	1
old_vbl		ds.l	1
old_intena	ds.w	1
old_dmacon	ds.w	1
old_adkcon	ds.w	1
irq_off_cnt	ds.w	1
frames		ds.l	1
seed		ds.l	1
front_ptr	ds.l	1
back_ptr	ds.l	1
cur_rlist	ds.l	1
rcount0		ds.w	1
rcount1		ds.w	1
rlist0		ds.w	1+3*MAXBOBS
rlist1		ds.w	1+3*MAXBOBS
cur_pal		ds.w	32
fade_level	ds.w	1
cur_song	ds.l	1
chans		ds.b	CH_SIZE*3
sfx_silence	ds.w	1
score		ds.l	1
play_time	ds.l	1
title_t		ds.l	1
era_loaded	ds.l	1
progress	ds.w	1
cur_era		ds.w	1
hub_x		ds.w	1
hub_dir		ds.w	1
hub_anim	ds.w	1
keyheld		ds.b	128
numbuf		ds.b	14
timebuf		ds.b	12
linebuf		ds.b	64
whdload		ds.b	1
old_ddra	ds.b	1
whd_quitkey	ds.b	1
quit_flag	ds.b	1
irq_installed	ds.b	1
pal_dirty	ds.b	1
sky_on		ds.b	1
fade_tab	ds.b	16
	even
sky_src		ds.l	1
sky_reg		ds.w	1
era_bgp	ds.l	1
timer_on	ds.b	1
resume_timer	ds.b	1
music_on	ds.b	1
music_mute	ds.b	1
music_paused	ds.b	1
no_pause	ds.b	1
dev_on		ds.b	1
joy_held	ds.b	1
joy_new		ds.b	1
joy2_held	ds.b	1
key_hit		ds.b	1
key_queue	ds.b	1
	even
barbuf		ds.w	256

	section	chipmem,bss_c
screen0		ds.b	SCRSIZE
screen1		ds.b	SCRSIZE
bgbuf		ds.b	SCRSIZE
era_buf		ds.b	ERA_MAXSIZE+16
cleanbuf	ds.b	SCRSIZE

	section	copper,data_c
copperlist:
	dc.w	$008e,$2c81,$0090,$2cc1,$0092,$0038,$0094,$00d0
	dc.w	$0100,$5200,$0102,$0000,$0104,$0024,$0108,ROWB-SCRW,$010a,ROWB-SCRW
	dc.w	$01fc,$0000
cop_bpl:
	dc.w	$00e0,0,$00e2,0,$00e4,0,$00e6,0,$00e8,0,$00ea,0,$00ec,0,$00ee,0,$00f0,0,$00f2,0
cop_cols:
_c	set	0
	rept	32
	dc.w	$0180+_c*2,0
_c	set	_c+1
	endr
cop_bars:
	ds.l	2*256+2
