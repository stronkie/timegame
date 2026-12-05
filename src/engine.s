;==============================================================================
;  engine.s - Stronkie's Time Arcade engine
;  Screen: 320x256, 32 colours, interleaved bitplanes (row: plane 0..4).
;  Two screens (double buffer) and a clean background (bgbuf); BOBs are
;  cookie-cut with the blitter and restored from bgbuf the next time.
;==============================================================================

CUSTOM		equ	$dff000
SCRW		equ	40
PLANES		equ	5
ROWB		equ	SCRW*PLANES	; 200
SCRSIZE		equ	ROWB*256	; 51200
MAXBOBS		equ	80

; joystick / key bits (joy_held, joy_new)
J_UP		equ	0
J_DOWN		equ	1
J_LEFT		equ	2
J_RIGHT		equ	3
J_FIRE		equ	4

; raw keys
K_ESC		equ	$45
K_SPACE		equ	$40
K_RETURN	equ	$44
K_ENTER		equ	$43
K_UP		equ	$4c
K_DOWN		equ	$4d
K_RIGHT		equ	$4e
K_LEFT		equ	$4f
K_P		equ	$19
K_M		equ	$37
K_N		equ	$36
K_D		equ	$22
K_HELP		equ	$5f
K_CTRL		equ	$63
K_LSHIFT	equ	$60
K_RSHIFT	equ	$61
K_LALT		equ	$64
K_RALT		equ	$65

_LVOForbid	equ	-132
_LVOPermit	equ	-138
_LVOFindTask	equ	-294
_LVOGetMsg	equ	-372
_LVOReplyMsg	equ	-378
_LVOWaitPort	equ	-384
_LVOCloseLibrary equ	-414
_LVOOpenLibrary	equ	-552
_LVOLoadView	equ	-222
_LVOWaitBlit	equ	-228
_LVOWaitTOF	equ	-270
_LVOOwnBlitter	equ	-456
_LVODisownBlitter equ	-462
_LVOOpen	equ	-30
_LVOClose	equ	-36
_LVORead	equ	-42
_LVOWrite	equ	-48
_LVODelay	equ	-198

	section	code,code

;==============================================================================
;  start-up and shut-down
;==============================================================================
start:
	move.l	sp,stacksave
	cmp.l	#'WHDL',d6		; started by the WHDLoad slave?
	bne	.nwhd
	st	whdload
	move.b	d5,whd_quitkey
.nwhd	move.l	4.w,a6
	sub.l	a1,a1
	jsr	_LVOFindTask(a6)
	move.l	d0,a4
	cmp.b	#13,8(a4)		; a process: no DOS requesters (a write
	bne	.npr			; protected disk must not stop the game)
	move.l	184(a4),old_winptr
	move.l	#-1,184(a4)
	move.l	a4,my_proc
.npr	cmp.l	#'TIME',d7		; started by the loader: it owns the WB message
	beq	.cli
	tst.l	172(a4)
	bne	.cli
	lea	92(a4),a0
	jsr	_LVOWaitPort(a6)
	lea	92(a4),a0
	jsr	_LVOGetMsg(a6)
	move.l	d0,wbmsg
.cli	lea	gfxname,a1
	moveq	#0,d0
	jsr	_LVOOpenLibrary(a6)
	move.l	d0,gfxbase
	beq	st_exit
	lea	dosname,a1
	moveq	#0,d0
	jsr	_LVOOpenLibrary(a6)
	move.l	d0,dosbase
	beq	st_closegfx
	lea	ciaaname,a1		; (for ciaa_serve)
	jsr	-498(a6)		; OpenResource
	move.l	d0,ciaa_res

	move.l	gfxbase,a6
	move.l	34(a6),oldview
	sub.l	a1,a1
	jsr	_LVOLoadView(a6)
	jsr	_LVOWaitTOF(a6)
	jsr	_LVOWaitTOF(a6)
	bsr	build_copper
	bsr	hw_takeover
	move.l	sp,main_sp
	bsr	game_main
shutdown:
	move.l	main_sp,sp
	bsr	stop_all_sound
	bsr	hw_restore
	move.l	gfxbase,a6
	move.l	oldview,a1
	jsr	_LVOLoadView(a6)
	jsr	_LVOWaitTOF(a6)
	jsr	_LVOWaitTOF(a6)
	move.l	38(a6),CUSTOM+$80
	move.l	my_proc,d0
	beq	.nwp
	move.l	d0,a0
	move.l	old_winptr,184(a0)
.nwp	move.l	4.w,a6
	move.l	dosbase,a1
	jsr	_LVOCloseLibrary(a6)
st_closegfx
	move.l	4.w,a6
	move.l	gfxbase,a1
	jsr	_LVOCloseLibrary(a6)
st_exit	tst.l	wbmsg
	beq	.ret
	move.l	4.w,a6
	jsr	_LVOForbid(a6)
	move.l	wbmsg,a1
	jsr	_LVOReplyMsg(a6)
.ret	move.l	stacksave,sp
	moveq	#0,d0
	rts

quit_now:				; from anywhere: back to Workbench
	bra	shutdown

hw_takeover:
	move.l	gfxbase,a6
	jsr	_LVOOwnBlitter(a6)
	jsr	_LVOWaitBlit(a6)
	move.l	4.w,a6
	jsr	_LVOForbid(a6)
	lea	CUSTOM,a5
	move.w	$1c(a5),old_intena
	move.w	$02(a5),old_dmacon
	move.w	$10(a5),old_adkcon
	move.b	$bfe201,old_ddra	; the fire buttons must be inputs
	and.b	#$3f,$bfe201
	move.w	#$7fff,$9a(a5)
	move.w	#$7fff,$9c(a5)
	move.l	$6c.w,old_vbl
	move.l	#vbl_irq,$6c.w
	bsr	wait_vbl
	move.w	#$07ff,$96(a5)		; all DMA off but the master bit
	move.w	#$00ff,$9e(a5)		; ADKCON: no modulation
	moveq	#0,d0
	move.w	d0,$a8(a5)
	move.w	d0,$b8(a5)
	move.w	d0,$c8(a5)
	move.w	d0,$d8(a5)
	lea	$140(a5),a0		; sprites off
	moveq	#7,d1
.spr	move.w	d0,4(a0)
	move.w	d0,6(a0)
	addq.l	#8,a0
	dbf	d1,.spr
	bsr	set_bpl_ptrs
	move.l	#copperlist,$80(a5)
	move.w	d0,$88(a5)
	move.w	#$83c0,$96(a5)		; master, bitplanes, copper, blitter
	move.w	#$800f,$96(a5)		; audio
	clr.w	irq_off_cnt
	st	irq_installed
	move.w	#$c020,$9a(a5)		; vertical blank interrupt on
	rts

hw_restore:
	lea	CUSTOM,a5
	bsr	wait_blit
	bsr	wait_vbl
	move.w	#$7fff,$9a(a5)
	move.w	#$7fff,$9c(a5)
	sf	irq_installed
	move.w	#$000f,$96(a5)
	move.l	old_vbl,$6c.w
	move.b	old_ddra,$bfe201
	moveq	#0,d0
	move.w	d0,$a8(a5)
	move.w	d0,$b8(a5)
	move.w	d0,$c8(a5)
	move.w	d0,$d8(a5)
	move.w	#$7fff,$9e(a5)
	move.w	old_adkcon,d0
	or.w	#$8000,d0
	move.w	d0,$9e(a5)
	move.w	#$07ff,$96(a5)
	move.w	old_dmacon,d0
	or.w	#$8000,d0
	move.w	d0,$96(a5)
	move.w	old_intena,d0
	or.w	#$c000,d0
	move.w	d0,$9a(a5)
	move.l	gfxbase,a6
	jsr	_LVODisownBlitter(a6)
	move.l	4.w,a6
	jsr	_LVOPermit(a6)
	bra	ciaa_serve

; os_on / os_off: give the system back for a moment to load a file, keep
; our copper list (the picture stays on the screen)
os_on:
	movem.l	d0-d1/a0-a1/a5-a6,-(sp)
	lea	CUSTOM,a5
	bsr	wait_blit
	bsr	wait_vbl
	move.w	#$7fff,$9a(a5)
	sf	irq_installed
	move.w	#$000f,$96(a5)		; audio off
	moveq	#0,d0
	move.w	d0,$a8(a5)
	move.w	d0,$b8(a5)
	move.w	d0,$c8(a5)
	move.w	d0,$d8(a5)
	move.l	old_vbl,$6c.w
	move.w	old_dmacon,d0		; the OS DMA (disk) as well as ours
	and.w	#$ffd0,d0		; (no sprites, no sound)
	or.w	#$8000,d0
	move.w	d0,$96(a5)
	move.w	#$a008,$9c(a5)		; let the system read both CIAs: a timer
	move.w	old_intena,d0		; that ran out while we had the machine
	or.w	#$c000,d0		; (drive motor, timer.device) gets served
	move.w	d0,$9a(a5)
	move.l	gfxbase,a6
	jsr	_LVODisownBlitter(a6)
	move.l	4.w,a6
	jsr	_LVOPermit(a6)
	bsr	ciaa_serve
	movem.l	(sp)+,d0-d1/a0-a1/a5-a6
	rts

; ciaa_serve: our keyboard poll reads the CIA-A ICR, which also clears the
; timer flags the system's timer.device waits for. Without them every Delay,
; drive motor timeout and filesystem flush hangs after we gave the machine
; back (the save on disk froze the game). Hand the flags we ate to the
; system through ciaa.resource SetICR, so its handlers still run.
ciaa_serve:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	move.l	ciaa_res,d1
	beq	.x
	move.w	#$4000,CUSTOM+$9a
	moveq	#0,d0
	move.b	ciaa_eaten,d0
	sf	ciaa_eaten
	move.w	#$c000,CUSTOM+$9a
	tst.b	d0
	beq	.x
	or.b	#$80,d0
	move.l	d1,a6
	jsr	-24(a6)			; SetICR
.x	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts
os_off:
	movem.l	d0-d1/a0-a1/a5-a6,-(sp)
	move.l	gfxbase,a6
	jsr	_LVOOwnBlitter(a6)
	jsr	_LVOWaitBlit(a6)
	move.l	4.w,a6
	jsr	_LVOForbid(a6)
	lea	CUSTOM,a5
	move.w	#$7fff,$9a(a5)
	move.w	#$5ff5,$9c(a5)		; keep pending CIA (ports, exter) and
	move.l	#vbl_irq,$6c.w		; disk-block irqs for the system
	move.l	#copperlist,$80(a5)
	move.w	#$07ef,$96(a5)		; never cut the disk DMA mid-transfer
	move.w	#$83c0,$96(a5)
	move.w	#$800f,$96(a5)
	st	irq_installed
	move.w	#$c020,$9a(a5)
	bsr	restart_waves
	movem.l	(sp)+,d0-d1/a0-a1/a5-a6
	rts

; load_file: a0 = name, a1 = buffer, d0 = max bytes -> d0 = bytes read (0 = failed)
load_file:
	movem.l	d1-d7/a0-a6,-(sp)
	move.l	a0,d5
	move.l	a1,d6
	move.l	d0,d7
	tst.b	whdload
	bne	.whd
	bsr	os_on
.whd	move.l	dosbase,a6
	move.l	d5,d1
	move.l	#1005,d2		; MODE_OLDFILE
	jsr	_LVOOpen(a6)
	move.l	d0,d4
	beq	.fail
	move.l	d4,d1
	move.l	d6,d2
	move.l	d7,d3
	jsr	_LVORead(a6)
	move.l	d0,d5
	move.l	d4,d1
	jsr	_LVOClose(a6)
	tst.l	d5
	bpl	.done
.fail	moveq	#0,d5
.done	tst.b	whdload
	bne	.x
	bsr	os_off
.x	move.l	d5,d0
	movem.l	(sp)+,d1-d7/a0-a6
	rts

; save_file: a0 = name, a1 = buffer, d0 = bytes -> d0 = bytes written (0 = failed)
save_file:
	movem.l	d1-d7/a0-a6,-(sp)
	move.l	a0,d5
	move.l	a1,d6
	move.l	d0,d7
	tst.b	whdload
	bne	.whd
	bsr	os_on
.whd	move.l	dosbase,a6
	move.l	d5,d1
	move.l	#1006,d2		; MODE_NEWFILE
	jsr	_LVOOpen(a6)
	move.l	d0,d4
	beq	.fail
	move.l	d4,d1
	move.l	d6,d2
	move.l	d7,d3
	jsr	_LVOWrite(a6)
	move.l	d0,d5
	move.l	d4,d1
	jsr	_LVOClose(a6)
	tst.l	d5
	bpl	.done
.fail	moveq	#0,d5
.done	tst.b	whdload
	bne	.x
	bsr	os_off
.x	move.l	d5,d0
	movem.l	(sp)+,d1-d7/a0-a6
	rts

wait_vbl:
.w1	move.l	CUSTOM+4,d0
	and.l	#$1ff00,d0
	cmp.l	#303<<8,d0
	bne	.w1
.w2	move.l	CUSTOM+4,d0
	and.l	#$1ff00,d0
	cmp.l	#303<<8,d0
	beq	.w2
	rts

wait_lines:				; d3 = raster lines
	movem.l	d0/d3,-(sp)
	subq.w	#1,d3
.l	move.b	CUSTOM+6,d0
.w	cmp.b	CUSTOM+6,d0
	beq	.w
	dbf	d3,.l
	movem.l	(sp)+,d0/d3
	rts

wait_blit:
	tst.w	CUSTOM+2
.w	btst	#6,CUSTOM+2
	bne	.w
	rts

;==============================================================================
;  copper list and the vertical blank interrupt
;==============================================================================
build_copper:
	lea	cop_bars,a0
	move.w	#$2c,d0			; first display line
	move.w	#255,d1
.l	cmp.w	#$100,d0
	bne	.n
	move.l	#$ffdffffe,(a0)+
.n	move.w	d0,d2
	lsl.w	#8,d2
	or.w	#$07,d2
	move.w	d2,(a0)+
	move.w	#$fffe,(a0)+
	move.w	#$1fe,(a0)+		; (off: a no-op register)
	clr.w	(a0)+
	addq.w	#1,d0
	dbf	d1,.l
	move.l	#$fffffffe,(a0)+
	move.l	#screen0,front_ptr
	move.l	#screen1,back_ptr
	move.l	#rlist1,cur_rlist
	clr.w	rcount0
	clr.w	rcount1
	rts

; bars_on: a0 = 256 colour words for colour 0 (one per line), bars_off
bars_set:
	movem.l	d0-d1/a0-a1,-(sp)
	sf	sky_on
	lea	cop_bars,a1
	move.w	#255,d1
.l	cmp.l	#$ffdffffe,(a1)
	bne	.n
	addq.l	#4,a1
.n	move.w	#$180,4(a1)
	move.w	(a0)+,6(a1)
	addq.l	#8,a1
	dbf	d1,.l
	movem.l	(sp)+,d0-d1/a0-a1
	rts
sky_off:
bars_off:
	movem.l	d1/a1,-(sp)
	sf	sky_on
	lea	cop_bars,a1
	move.w	#255,d1
.l	cmp.l	#$ffdffffe,(a1)
	bne	.n
	addq.l	#4,a1
.n	move.w	#$1fe,4(a1)
	addq.l	#8,a1
	dbf	d1,.l
	movem.l	(sp)+,d1/a1
	rts

set_bpl_ptrs:				; front_ptr -> copper list
	movem.l	d0-d1/a0,-(sp)
	move.l	front_ptr,d0
	lea	cop_bpl+2,a0
	moveq	#PLANES-1,d1
.p	swap	d0
	move.w	d0,(a0)
	swap	d0
	move.w	d0,4(a0)
	add.l	#SCRW,d0
	addq.l	#8,a0
	dbf	d1,.p
	movem.l	(sp)+,d0-d1/a0
	rts

vbl_irq:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	CUSTOM,a5
	move.w	$1e(a5),d0
	btst	#5,d0
	beq	.x
	move.w	#$0020,$9c(a5)
	move.w	#$0020,$9c(a5)
	bsr	set_bpl_ptrs
	bsr	update_colours
	addq.l	#1,frames
	tst.b	timer_on
	beq	.nt
	addq.l	#1,play_time
.nt	bsr	poll_keys
	bsr	music_tick
.x	movem.l	(sp)+,d0-d7/a0-a6
	rte

; colours: cur_pal x fade_level/16 -> copper list (only when changed)
update_colours:
	tst.b	pal_dirty
	beq	.x
	sf	pal_dirty
	lea	cur_pal,a0
	lea	cop_cols+2,a1
	move.w	fade_level,d4
	cmp.w	#16,d4
	bhs	.full
	moveq	#31,d7
.c	move.w	(a0)+,d0
	move.w	d0,d1
	lsr.w	#8,d1
	and.w	#15,d1
	mulu	d4,d1
	lsr.w	#4,d1
	move.w	d0,d2
	lsr.w	#4,d2
	and.w	#15,d2
	mulu	d4,d2
	lsr.w	#4,d2
	and.w	#15,d0
	mulu	d4,d0
	lsr.w	#4,d0
	lsl.w	#8,d1
	lsl.w	#4,d2
	or.w	d2,d0
	or.w	d1,d0
	move.w	d0,(a1)
	addq.l	#4,a1
	dbf	d7,.c
	bra	sky_colours
.x	rts
.full	moveq	#31,d7
.f	move.w	(a0)+,(a1)
	addq.l	#4,a1
	dbf	d7,.f
	bra	sky_colours

; sky_colours: the copper sky (colour 31 per line) at the fade level
sky_colours:
	tst.b	sky_on
	beq	.x
	move.l	sky_src,a0
	lea	cop_bars,a1
	move.w	fade_level,d4
	move.w	#255,d7
	cmp.w	#16,d4
	bhs	.full
	; a table: value 0..15 -> faded
	lea	fade_tab,a2
	moveq	#15,d1
.t	move.w	d1,d0
	mulu	d4,d0
	lsr.w	#4,d0
	move.b	d0,(a2,d1.w)
	dbf	d1,.t
.l	cmp.l	#$ffdffffe,(a1)
	bne	.n
	addq.l	#4,a1
.n	move.w	(a0)+,d0
	move.w	d0,d1
	lsr.w	#8,d1
	and.w	#15,d1
	move.b	(a2,d1.w),d1
	lsl.w	#8,d1
	move.w	d0,d2
	lsr.w	#4,d2
	and.w	#15,d2
	move.b	(a2,d2.w),d2
	lsl.w	#4,d2
	and.w	#15,d0
	move.b	(a2,d0.w),d0
	or.w	d1,d0
	or.w	d2,d0
	move.w	d0,6(a1)
	addq.l	#8,a1
	dbf	d7,.l
.x	rts
.full
.fl	cmp.l	#$ffdffffe,(a1)
	bne	.fn
	addq.l	#4,a1
.fn	move.w	(a0)+,6(a1)
	addq.l	#8,a1
	dbf	d7,.fl
	rts

; sky_set: a0 = 256 colour words for colour 31 (one per line); sky_off
sky_set:
	movem.l	d1/a0-a1,-(sp)
	move.l	a0,sky_src
	lea	cop_bars,a1
	move.w	#255,d1
.l	cmp.l	#$ffdffffe,(a1)
	bne	.n
	addq.l	#4,a1
.n	move.w	sky_reg,4(a1)
	clr.w	6(a1)
	addq.l	#8,a1
	dbf	d1,.l
	st	sky_on
	st	pal_dirty
	movem.l	(sp)+,d1/a0-a1
	rts

;==============================================================================
;  palette
;==============================================================================
set_pal:				; a0 = 32 colour words
	movem.l	d0/a0-a1,-(sp)
	lea	cur_pal,a1
	moveq	#31,d0
.c	move.w	(a0)+,(a1)+
	dbf	d0,.c
	st	pal_dirty
	movem.l	(sp)+,d0/a0-a1
	rts

set_fade:				; d0 = 0..16
	move.w	d0,fade_level
	st	pal_dirty
	rts

fade_in:
	movem.l	d0-d1,-(sp)
	moveq	#0,d1
.l	move.w	d1,d0
	bsr	set_fade
	bsr	wait_frame
	bsr	wait_frame
	addq.w	#2,d1
	cmp.w	#16,d1
	bls	.l
	moveq	#16,d0
	bsr	set_fade
	movem.l	(sp)+,d0-d1
	rts

fade_out:
	movem.l	d0-d1,-(sp)
	moveq	#16,d1
.l	move.w	d1,d0
	bsr	set_fade
	bsr	wait_frame
	bsr	wait_frame
	subq.w	#2,d1
	bpl	.l
	moveq	#0,d0
	bsr	set_fade
	bsr	wait_frame
	movem.l	(sp)+,d0-d1
	rts

; cycle 4 palette entries CYC0..CYC3 (portals): d0 = 4 colours table pointer a0, called every few frames
cycle_cols:
	movem.l	d0-d1/a0,-(sp)
	lea	cur_pal,a0
	move.w	CYC3*2(a0),d1
	move.w	CYC2*2(a0),CYC3*2(a0)
	move.w	CYC1*2(a0),CYC2*2(a0)
	move.w	CYC0*2(a0),CYC1*2(a0)
	move.w	d1,CYC0*2(a0)
	st	pal_dirty
	movem.l	(sp)+,d0-d1/a0
	rts

;==============================================================================
;  frames: begin (restore the BOBs of the back screen), end (show it)
;==============================================================================
wait_frame:				; just wait for the next vertical blank
	move.l	d0,-(sp)
	move.l	frames,d0
.w	cmp.l	frames,d0
	beq	.w
	move.l	(sp)+,d0
	rts

frame_begin:
	movem.l	d0-d4/a0-a5,-(sp)
	lea	CUSTOM,a5
	move.l	cur_rlist,a2
	move.w	(a2)+,d4		; count
	beq	.x
	subq.w	#1,d4
	move.l	back_ptr,a1
	lea	bgbuf,a0
	bsr	wait_blit
	move.l	#$09f00000,$40(a5)
	move.l	#$ffffffff,$44(a5)
.l	moveq	#0,d0
	move.w	(a2)+,d0		; offset
	move.w	(a2)+,d1		; bltsize
	move.w	(a2)+,d2		; modulo
	lea	(a0,d0.l),a3
	lea	(a1,d0.l),a4
.wb	btst	#6,2(a5)
	bne	.wb
	move.w	d2,$64(a5)
	move.w	d2,$66(a5)
	move.l	a3,$50(a5)
	move.l	a4,$54(a5)
	move.w	d1,$58(a5)
	dbf	d4,.l
	move.l	cur_rlist,a2
	clr.w	(a2)
.x	movem.l	(sp)+,d0-d4/a0-a5
	rts

frame_end:
	movem.l	d0-d1/a0,-(sp)
	bsr	wait_blit
	move.l	back_ptr,d0
	move.l	front_ptr,back_ptr
	move.l	d0,front_ptr
	move.l	cur_rlist,a0
	cmp.l	#rlist0,a0
	beq	.r1
	move.l	#rlist0,cur_rlist
	bra	.r
.r1	move.l	#rlist1,cur_rlist
.r	bsr	wait_frame
	bsr	read_input
	bsr	check_keys
	movem.l	(sp)+,d0-d1/a0
	rts

; screen_flush: show the background on both screens, empty the BOB lists
screen_flush:
	clr.w	rlist0
	clr.w	rlist1
	bra	bg_to_screens

;==============================================================================
;  BOBs
;==============================================================================
; bob: a0 = BOB (words, rows, gfx, mask), d0 = x, d1 = y (top left)
; off the screen = not drawn (no clipping)
bob:
	movem.l	d0-d7/a0-a5,-(sp)
	lea	CUSTOM,a5
	move.w	(a0)+,d2		; words
	move.w	(a0)+,d3		; rows
	tst.w	d1
	bmi	.x
	move.w	d1,d4
	add.w	d3,d4
	cmp.w	#256,d4
	bhi	.x
	tst.w	d0
	bmi	.x
	move.w	d2,d4
	subq.w	#1,d4
	lsl.w	#4,d4
	add.w	d0,d4
	cmp.w	#320,d4
	bhi	.x
	; offset
	mulu	#ROWB,d1
	move.w	d0,d4
	lsr.w	#4,d4
	add.w	d4,d4
	ext.l	d4
	add.l	d4,d1			; d1 = offset
	and.w	#15,d0
	ror.w	#4,d0			; shift in bits 12-15
	move.w	d3,d5
	mulu	#PLANES,d5		; rows*5
	move.w	d2,d6
	mulu	d5,d6
	add.l	d6,d6			; gfx bytes
	lea	(a0,d6.l),a1		; mask
	lsl.w	#6,d5
	or.w	d2,d5			; bltsize
	moveq	#SCRW,d7
	sub.w	d2,d7
	sub.w	d2,d7			; modulo
	move.l	back_ptr,a2
	add.l	d1,a2
.wb	btst	#6,2(a5)
	bne	.wb
	move.w	d0,d4
	or.w	#$0fca,d4
	move.w	d4,$40(a5)
	move.w	d0,$42(a5)
	move.l	#$ffffffff,$44(a5)
	move.l	a1,$50(a5)		; A = mask
	move.l	a0,$4c(a5)		; B = gfx
	move.l	a2,$48(a5)		; C
	move.l	a2,$54(a5)		; D
	clr.w	$64(a5)
	clr.w	$62(a5)
	move.w	d7,$60(a5)
	move.w	d7,$66(a5)
	move.w	d5,$58(a5)
	; remember it for the restore
	move.l	cur_rlist,a3
	move.w	(a3),d4
	cmp.w	#MAXBOBS,d4
	bhs	.x
	addq.w	#1,(a3)
	mulu	#6,d4
	lea	2(a3,d4.w),a3
	move.w	d1,(a3)+
	move.w	d5,(a3)+
	move.w	d7,(a3)+
.x	movem.l	(sp)+,d0-d7/a0-a5
	rts

; bob_static: like bob but into the background and both screens (stays)
bob_static:
	movem.l	d0-d7/a0-a5,-(sp)
	lea	CUSTOM,a5
	move.w	(a0)+,d2
	move.w	(a0)+,d3
	tst.w	d1
	bmi	.x
	move.w	d1,d4
	add.w	d3,d4
	cmp.w	#256,d4
	bhi	.x
	tst.w	d0
	bmi	.x
	mulu	#ROWB,d1
	move.w	d0,d4
	lsr.w	#4,d4
	add.w	d4,d4
	ext.l	d4
	add.l	d4,d1
	and.w	#15,d0
	ror.w	#4,d0
	move.w	d3,d5
	mulu	#PLANES,d5
	move.w	d2,d6
	mulu	d5,d6
	add.l	d6,d6
	lea	(a0,d6.l),a1
	lsl.w	#6,d5
	or.w	d2,d5
	moveq	#SCRW,d7
	sub.w	d2,d7
	sub.w	d2,d7
	lea	draw_targets,a4
	moveq	#2,d6
.t	move.l	(a4)+,a2
	add.l	d1,a2
.wb	btst	#6,2(a5)
	bne	.wb
	move.w	d0,d4
	or.w	#$0fca,d4
	move.w	d4,$40(a5)
	move.w	d0,$42(a5)
	move.l	#$ffffffff,$44(a5)
	move.l	a1,$50(a5)
	move.l	a0,$4c(a5)
	move.l	a2,$48(a5)
	move.l	a2,$54(a5)
	clr.w	$64(a5)
	clr.w	$62(a5)
	move.w	d7,$60(a5)
	move.w	d7,$66(a5)
	move.w	d5,$58(a5)
	dbf	d6,.t
.x	bsr	wait_blit
	movem.l	(sp)+,d0-d7/a0-a5
	rts

draw_targets:	dc.l	bgbuf,screen0,screen1

;==============================================================================
;  filling, copying
;==============================================================================
; fill_rect: d0 = x, d1 = y, d2 = width, d3 = height, d4 = colour
; into the background and both screens
fill_rect:
	movem.l	d0-d7/a0-a2/a5,-(sp)
	tst.w	d2
	ble	.x
	tst.w	d3
	ble	.x
	lea	CUSTOM,a5
	mulu	#ROWB,d1
	move.w	d0,d5
	lsr.w	#4,d5
	move.w	d5,d6
	add.w	d6,d6
	ext.l	d6
	add.l	d6,d1			; d1 = offset
	move.w	d0,d6
	and.w	#15,d6
	moveq	#-1,d7
	lsr.w	d6,d7			; first word mask
	swap	d7
	add.w	d2,d0
	subq.w	#1,d0
	move.w	d0,d6
	lsr.w	#4,d6
	sub.w	d5,d6
	addq.w	#1,d6			; words
	and.w	#15,d0
	moveq	#15,d2
	sub.w	d0,d2
	moveq	#-1,d0
	lsl.w	d2,d0
	move.w	d0,d7			; d7 = first:last mask
	move.w	#ROWB,d2
	sub.w	d6,d2
	sub.w	d6,d2			; modulo
	lsl.w	#6,d3
	or.w	d6,d3			; bltsize
	lea	draw_targets,a2
	moveq	#2,d6
.t	move.l	(a2)+,a1
	add.l	d1,a1
	moveq	#0,d0
.pl	btst	#6,2(a5)
	bne	.pl
	move.w	#$030a,d5		; D = C and not A
	btst	d0,d4
	beq	.z
	move.w	#$03fa,d5		; D = C or A
.z	move.w	d5,$40(a5)
	clr.w	$42(a5)
	move.l	d7,$44(a5)
	move.w	#$ffff,$74(a5)		; A data
	move.w	d2,$60(a5)
	move.w	d2,$66(a5)
	move.l	a1,$48(a5)
	move.l	a1,$54(a5)
	move.w	d3,$58(a5)
	lea	SCRW(a1),a1
	addq.w	#1,d0
	cmp.w	#PLANES,d0
	blo	.pl
	dbf	d6,.t
	bsr	wait_blit
.x	movem.l	(sp)+,d0-d7/a0-a2/a5
	rts

; restore_rect: d0 = x, d1 = y, d2 = width, d3 = height (d4 ignored):
; the clean background (cleanbuf) -> the background and both screens
restore_rect:
	movem.l	d0-d7/a0-a2/a5,-(sp)
	tst.w	d2
	ble	.x
	tst.w	d3
	ble	.x
	lea	CUSTOM,a5
	mulu	#ROWB,d1
	move.w	d0,d5
	lsr.w	#4,d5
	move.w	d5,d6
	add.w	d6,d6
	ext.l	d6
	add.l	d6,d1			; d1 = offset
	move.w	d0,d6
	and.w	#15,d6
	moveq	#-1,d7
	lsr.w	d6,d7			; first word mask
	swap	d7
	add.w	d2,d0
	subq.w	#1,d0
	move.w	d0,d6
	lsr.w	#4,d6
	sub.w	d5,d6
	addq.w	#1,d6			; words
	and.w	#15,d0
	moveq	#15,d2
	sub.w	d0,d2
	moveq	#-1,d0
	lsl.w	d2,d0
	move.w	d0,d7			; d7 = first:last mask
	moveq	#SCRW,d2
	sub.w	d6,d2
	sub.w	d6,d2			; modulo (all 5 planes of a row in one go)
	mulu	#PLANES,d3
	lsl.w	#6,d3
	or.w	d6,d3			; bltsize
	lea	cleanbuf,a0
	add.l	d1,a0
	lea	draw_targets,a2
	moveq	#2,d6
.t	move.l	(a2)+,a1
	add.l	d1,a1
.w	btst	#6,2(a5)
	bne	.w
	move.l	#$07ca0000,$40(a5)	; D = A.B + !A.C (A = the masks)
	move.l	d7,$44(a5)
	move.w	#$ffff,$74(a5)
	move.w	d2,$62(a5)
	move.w	d2,$60(a5)
	move.w	d2,$66(a5)
	move.l	a0,$4c(a5)
	move.l	a1,$48(a5)
	move.l	a1,$54(a5)
	move.w	d3,$58(a5)
	dbf	d6,.t
	bsr	wait_blit
.x	movem.l	(sp)+,d0-d7/a0-a2/a5
	rts

; clear_all: d0 = colour: background and both screens filled
clear_all:
	movem.l	d0-d4,-(sp)
	move.w	d0,d4
	moveq	#0,d0
	moveq	#0,d1
	move.w	#320,d2
	move.w	#256,d3
	bsr	fill_rect
	clr.w	rlist0
	clr.w	rlist1
	movem.l	(sp)+,d0-d4
	rts

; bg_to_screens: copy the background into both screens
bg_to_screens:
	movem.l	d0-d1/a0-a2/a5,-(sp)
	lea	CUSTOM,a5
	lea	draw_targets+4,a2
	moveq	#1,d1
.s	move.l	(a2)+,a1
	lea	bgbuf,a0
	moveq	#1,d0
.h	bsr	wait_blit
	move.l	#$09f00000,$40(a5)
	move.l	#$ffffffff,$44(a5)
	clr.w	$64(a5)
	clr.w	$66(a5)
	move.l	a0,$50(a5)
	move.l	a1,$54(a5)
	move.w	#(640<<6)|20,$58(a5)	; 640 rows of 40 bytes = half the screen
	add.l	#SCRSIZE/2,a0
	add.l	#SCRSIZE/2,a1
	dbf	d0,.h
	dbf	d1,.s
	bsr	wait_blit
	movem.l	(sp)+,d0-d1/a0-a2/a5
	rts

; restore_band: d0 = first row, d1 = rows: background -> both screens (CPU)
restore_band:
	movem.l	d0-d2/a0-a2,-(sp)
	bsr	wait_blit
	mulu	#ROWB,d0
	lea	bgbuf,a0
	add.l	d0,a0
	lea	screen0,a1
	add.l	d0,a1
	lea	screen1,a2
	add.l	d0,a2
	mulu	#ROWB/4,d1
	subq.l	#1,d1
.l	move.l	(a0),(a1)+
	move.l	(a0)+,(a2)+
	subq.l	#1,d1
	bpl	.l
	movem.l	(sp)+,d0-d2/a0-a2
	rts

; show_bg: a0 = packed background (lz) -> bgbuf and both screens
show_bg:
	movem.l	d0-d7/a0-a6,-(sp)
	bsr	wait_blit
	lea	bgbuf,a1
	lea	SCRSIZE(a1),a2
	bsr	unpack
	lea	bgbuf,a0		; the clean background = this one
	lea	cleanbuf,a1
	move.w	#SCRSIZE/4-1,d0
.c	move.l	(a0)+,(a1)+
	dbf	d0,.c
	bsr	screen_flush
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; unpack: a0 = packed data, a1 = output, a2 = end of the output
; (the toolkit's lz format, the same unpacker as tools/pack/stub.s)
unpack:	movem.l	d0-d1/d7/a6,-(sp)
	moveq	#-128,d7
.next:	cmp.l	a2,a1
	bhs.s	.done
	add.b	d7,d7
	bne.s	.bit
	move.b	(a0)+,d7
	addx.b	d7,d7
.bit:	bcs.s	.match
	move.b	(a0)+,(a1)+
	bra.s	.next
.match:	moveq	#0,d0
	moveq	#0,d1
	move.b	(a0)+,d0
	bmi.s	.long
	move.b	d0,d1
	lsr.b	#4,d0
	and.w	#15,d1
	lsl.w	#8,d1
	move.b	(a0)+,d1
	bra.s	.copy
.long:	and.w	#$7f,d0
	move.b	(a0)+,d1
	lsl.w	#8,d1
	move.b	(a0)+,d1
.copy:	addq.l	#1,d1
	move.l	a1,a6
	sub.l	d1,a6
	addq.w	#2,d0
.cp:	move.b	(a6)+,(a1)+
	dbf	d0,.cp
	bra.s	.next
.done:	movem.l	(sp)+,d0-d1/d7/a6
	rts

;==============================================================================
;  text (CPU, transparent): into the background and both screens
;==============================================================================
; text: a0 = string (0 ends), d0 = x (pixels, a multiple of 8), d1 = y, d2 = colour
print:
	movem.l	d0-d7/a0-a5,-(sp)
	bsr	wait_blit
	mulu	#ROWB,d1
	lsr.w	#3,d0
	ext.l	d0
	add.l	d0,d1			; offset of the first character
	lea	draw_targets,a4
	moveq	#2,d7
.t	move.l	(a4)+,a3
	add.l	d1,a3
	move.l	a0,a1
.ch	moveq	#0,d3
	move.b	(a1)+,d3
	beq	.nt
	sub.w	#32,d3
	bcs	.skip
	cmp.w	#96,d3
	bhs	.skip
	lsl.w	#3,d3
	lea	font8,a2
	add.w	d3,a2
	move.l	a3,a5
	moveq	#7,d6
.row	move.b	(a2)+,d3		; font row
	move.b	d3,d4
	not.b	d4
	moveq	#0,d5			; plane
.pl	btst	d5,d2
	beq	.clr
	or.b	d3,(a5)
	bra	.np
.clr	and.b	d4,(a5)
.np	lea	SCRW(a5),a5
	addq.w	#1,d5
	cmp.w	#PLANES,d5
	blo	.pl
	dbf	d6,.row
.skip	addq.l	#1,a3
	bra	.ch
.nt	dbf	d7,.t
	movem.l	(sp)+,d0-d7/a0-a5
	rts

; cprint: centred: a0 = string, d1 = y, d2 = colour
cprint:
	movem.l	d0/a0,-(sp)
	moveq	#0,d0
.l	tst.b	(a0)+
	beq	.e
	addq.w	#1,d0
	bra	.l
.e	lsl.w	#3,d0
	neg.w	d0
	add.w	#320,d0
	lsr.w	#1,d0
	and.w	#$fff8,d0
	movem.l	(sp),d3/a0
	bsr	print
	movem.l	(sp)+,d0/a0
	rts

; print_sh: text with a black shadow (1 pixel right and down... by 8 rows: below)
print_sh:
	movem.l	d0-d2,-(sp)
	move.l	d2,-(sp)
	moveq	#0,d2
	addq.w	#1,d1
	bsr	print
	move.l	(sp)+,d2
	subq.w	#1,d1
	bsr	print
	movem.l	(sp)+,d0-d2
	rts

cprint_sh:
	movem.l	d0-d2,-(sp)
	move.l	d2,-(sp)
	moveq	#0,d2
	addq.w	#1,d1
	bsr	cprint
	move.l	(sp)+,d2
	subq.w	#1,d1
	bsr	cprint
	movem.l	(sp)+,d0-d2
	rts

;print2: double size: a0 = string, d0 = x (multiple of 16), d1 = y, d2 = colour
print2:
	movem.l	d0-d7/a0-a6,-(sp)
	bsr	wait_blit
	mulu	#ROWB,d1
	lsr.w	#3,d0
	ext.l	d0
	add.l	d0,d1
	lea	draw_targets,a4
	moveq	#2,d7
.t	move.l	(a4)+,a3
	add.l	d1,a3
	move.l	a0,a1
.ch	moveq	#0,d3
	move.b	(a1)+,d3
	beq	.nt
	sub.w	#32,d3
	bcs	.skip
	cmp.w	#96,d3
	bhs	.skip
	lsl.w	#3,d3
	lea	font8,a2
	add.w	d3,a2
	move.l	a3,a5
	moveq	#7,d6
.row	moveq	#0,d3
	move.b	(a2)+,d3
	add.w	d3,d3
	lea	dbl_tab,a6
	move.w	(a6,d3.w),d3		; the row doubled: 16 pixels
	move.w	d3,d4
	not.w	d4
	moveq	#1,d0			; two screen rows
.rr	moveq	#0,d5
.pl	btst	d5,d2
	beq	.clr
	or.w	d3,(a5)
	bra	.np
.clr	and.w	d4,(a5)
.np	lea	SCRW(a5),a5
	addq.w	#1,d5
	cmp.w	#PLANES,d5
	blo	.pl
	dbf	d0,.rr
	dbf	d6,.row
.skip	addq.l	#2,a3
	bra	.ch
.nt	dbf	d7,.t
	movem.l	(sp)+,d0-d7/a0-a6
	rts

cprint2:					; centred double size text
	movem.l	d0/a0,-(sp)
	moveq	#0,d0
.l	tst.b	(a0)+
	beq	.e
	addq.w	#1,d0
	bra	.l
.e	lsl.w	#4,d0
	neg.w	d0
	add.w	#320,d0
	lsr.w	#1,d0
	and.w	#$fff0,d0
	movem.l	(sp),d3/a0
	bsr	print2
	movem.l	(sp)+,d0/a0
	rts

cprint2_sh:
	movem.l	d0-d2,-(sp)
	move.l	d2,-(sp)
	moveq	#0,d2
	addq.w	#2,d1
	bsr	cprint2
	move.l	(sp)+,d2
	subq.w	#2,d1
	bsr	cprint2
	movem.l	(sp)+,d0-d2
	rts

; numbers: d0.l = value, d1 = digits -> a0 = string (leading zeros)
num_str:
	movem.l	d0-d3/a1,-(sp)
	lea	numbuf+12,a0
	clr.b	(a0)
	subq.w	#1,d1
.l	divu	#10,d0			; (values up to 655359 with 6+ digits: see below)
	swap	d0
	add.b	#'0',d0
	move.b	d0,-(a0)
	clr.w	d0
	swap	d0
	dbf	d1,.l
	movem.l	(sp)+,d0-d3/a1
	rts

; num_str_l: d0.l (any size) d1 = digits
num_str_l:
	movem.l	d0-d4/a1,-(sp)
	lea	numbuf+12,a0
	clr.b	(a0)
	subq.w	#1,d1
.l	moveq	#0,d2			; d0 / 10 (32 bit) with two divu
	move.l	d0,d3
	clr.w	d3
	swap	d3			; high word
	divu	#10,d3
	move.w	d3,d4			; high quotient
	move.w	d0,d3			; remainder:low
	divu	#10,d3
	swap	d4
	move.w	d3,d4			; quotient
	swap	d3
	add.b	#'0',d3
	move.b	d3,-(a0)
	move.l	d4,d0
	dbf	d1,.l
	movem.l	(sp)+,d0-d4/a1
	rts

; spaces instead of leading zeros (last digit stays)
num_trim:
	move.l	a0,-(sp)
.l	cmp.b	#'0',(a0)
	bne	.x
	tst.b	1(a0)
	beq	.x
	move.b	#' ',(a0)+
	bra	.l
.x	move.l	(sp)+,a0
	rts

; time_str: d0.l = frames -> a0 = "MM:SS" (or "H:MM:SS")
time_str:
	movem.l	d0-d3/a1,-(sp)
	lea	timebuf,a1
	divu	#50,d0			; seconds (up to 65535 s)
	and.l	#$ffff,d0
	divu	#60,d0			; minutes : seconds
	move.l	d0,d2
	swap	d2			; seconds
	and.l	#$ffff,d0		; minutes
	cmp.w	#60,d0
	blo	.nh
	divu	#60,d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	move.b	#':',(a1)+
	swap	d0
	and.l	#$ffff,d0
.nh	divu	#10,d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	swap	d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	move.b	#':',(a1)+
	moveq	#0,d0
	move.w	d2,d0
	divu	#10,d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	swap	d0
	add.b	#'0',d0
	move.b	d0,(a1)+
	clr.b	(a1)
	lea	timebuf,a0
	movem.l	(sp)+,d0-d3/a1
	rts

;==============================================================================
;  input
;==============================================================================
; poll_keys (vertical blank): the keyboard (CIA-A serial port)
poll_keys:
	move.b	$bfed01,d1		; (reading the ICR clears every CIA-A
	move.b	d1,d0			; flag: keep the timer ones for the
	and.b	#$17,d0			; system, see ciaa_serve)
	or.b	d0,ciaa_eaten
	btst	#3,d1
	beq	.x
	move.b	$bfec01,d2
	bset	#6,$bfee01		; handshake
	moveq	#2,d3
	bsr	wait_lines
	bclr	#6,$bfee01
	not.b	d2
	ror.b	#1,d2
	and.w	#$ff,d2
	lea	keyheld,a0
	bclr	#7,d2
	beq	.down
	clr.b	(a0,d2.w)
	rts
.down	st	(a0,d2.w)
	move.b	d2,key_queue
	tst.b	whdload
	beq	.x
	cmp.b	whd_quitkey,d2
	bne	.x
	st	quit_flag
.x	rts

; read_input: joystick port 2 + keys -> joy_held, joy_new, key_hit
read_input:
	movem.l	d0-d2/a0,-(sp)
	moveq	#0,d0
	move.w	CUSTOM+$00c,d1
	btst	#1,d1
	beq	.nr
	bset	#J_RIGHT,d0
.nr	btst	#9,d1
	beq	.nl
	bset	#J_LEFT,d0
.nl	move.w	d1,d2
	lsr.w	#1,d2
	eor.w	d1,d2
	btst	#0,d2
	beq	.nd
	bset	#J_DOWN,d0
.nd	btst	#8,d2
	beq	.nu
	bset	#J_UP,d0
.nu	btst	#7,$bfe001
	bne	.nf
	bset	#J_FIRE,d0
.nf	lea	keyheld,a0
	tst.b	K_UP(a0)
	beq	.k1
	bset	#J_UP,d0
.k1	tst.b	K_DOWN(a0)
	beq	.k2
	bset	#J_DOWN,d0
.k2	tst.b	K_LEFT(a0)
	beq	.k3
	bset	#J_LEFT,d0
.k3	tst.b	K_RIGHT(a0)
	beq	.k4
	bset	#J_RIGHT,d0
.k4	tst.b	K_SPACE(a0)
	bne	.kf
	tst.b	K_RETURN(a0)
	bne	.kf
	tst.b	K_ENTER(a0)
	beq	.k5
.kf	bset	#J_FIRE,d0
.k5	move.b	joy_held,d1
	move.b	d0,joy_held
	not.b	d1
	and.b	d1,d0
	move.b	d0,joy_new
	; port 1 (player 2)
	moveq	#0,d0
	move.w	CUSTOM+$00a,d1
	btst	#1,d1
	beq	.r2
	bset	#J_RIGHT,d0
.r2	btst	#9,d1
	beq	.l2
	bset	#J_LEFT,d0
.l2	move.w	d1,d2
	lsr.w	#1,d2
	eor.w	d1,d2
	btst	#0,d2
	beq	.d2
	bset	#J_DOWN,d0
.d2	btst	#8,d2
	beq	.u2
	bset	#J_UP,d0
.u2	btst	#6,$bfe001
	bne	.f2
	bset	#J_FIRE,d0
.f2	move.b	d0,joy2_held
	; the last key pressed
	move.b	key_queue,key_hit
	clr.b	key_queue
	movem.l	(sp)+,d0-d2/a0
	rts

; check_keys (every frame_end): quit (WHDLoad), music on/off, pause
check_keys:
	tst.b	quit_flag
	bne	quit_now
	move.b	key_hit,d0
	cmp.b	#K_M,d0
	bne	.nm
	not.b	music_mute
	bra	.x
.nm	cmp.b	#K_P,d0
	bne	.x
	tst.b	no_pause
	bne	.x
	bsr	pause
.x	rts

pause:
	movem.l	d0-d2/a0-a1,-(sp)
	move.b	timer_on,resume_timer
	sf	timer_on
	st	music_paused
	bsr	silence_music
	move.l	front_ptr,a0		; "PAUSED" on the front screen only
	lea	draw_targets,a1
	move.l	(a1),-(sp)
	move.l	4(a1),-(sp)
	move.l	8(a1),-(sp)
	move.l	a0,(a1)
	move.l	a0,4(a1)
	move.l	a0,8(a1)
	moveq	#120,d0
	move.w	#124,d1
	moveq	#1,d2
	lea	str_paused,a0
	bsr	print_sh
	lea	draw_targets,a1
	move.l	(sp)+,8(a1)
	move.l	(sp)+,4(a1)
	move.l	(sp)+,(a1)
.w	bsr	wait_frame
	bsr	read_input
	tst.b	quit_flag
	bne	quit_now
	move.b	key_hit,d0
	cmp.b	#K_P,d0
	beq	.go
	btst	#J_FIRE,joy_new
	beq	.w
.go	move.w	#124,d0
	moveq	#10,d1
	bsr	restore_band
	sf	music_paused
	move.b	resume_timer,timer_on
	clr.b	joy_new
	movem.l	(sp)+,d0-d2/a0-a1
	rts

; wait_fire: d0 = frames to wait at most (0 = forever) -> d0 = 1 fire, 0 time, -1 Esc
wait_fire:
	movem.l	d1,-(sp)
	move.l	d0,d1
.l	bsr	wait_frame
	bsr	read_input
	bsr	check_keys
	cmp.b	#K_ESC,key_hit
	beq	.esc
	btst	#J_FIRE,joy_new
	bne	.fire
	tst.l	d1
	beq	.l
	subq.l	#1,d1
	bne	.l
	moveq	#0,d0
	bra	.x
.esc	moveq	#-1,d0
	bra	.x
.fire	moveq	#1,d0
.x	movem.l	(sp)+,d1
	rts

wait_release:				; until fire is up
.l	bsr	wait_frame
	bsr	read_input
	btst	#J_FIRE,joy_held
	bne	.l
	clr.b	joy_new
	rts

;==============================================================================
;  random numbers
;==============================================================================
rnd:					; -> d0 random (xorshift32)
	move.l	d1,-(sp)
	move.l	seed,d0
	bne	.nz
	move.l	#$2545f491,d0
.nz	move.l	d0,d1
	lsl.l	#8,d1
	lsl.l	#5,d1
	eor.l	d1,d0			; x ^= x << 13
	move.l	d0,d1
	clr.w	d1
	swap	d1
	lsr.l	#1,d1
	eor.l	d1,d0			; x ^= x >> 17
	move.l	d0,d1
	lsl.l	#5,d1
	eor.l	d1,d0			; x ^= x << 5
	move.l	d0,seed
	move.l	(sp)+,d1
	rts

rnd_range:				; d1 = n -> d0 = 0..n-1
	bsr	rnd
	swap	d0
	mulu	d1,d0
	clr.w	d0
	swap	d0
	rts

;==============================================================================
;  sound: music on channels 0-2, effects on channel 3
;==============================================================================
CH_PTR		equ	0
CH_START	equ	4
CH_WAIT		equ	8
CH_VOL		equ	10
CH_BASE		equ	12
CH_DECAY	equ	13
CH_INST		equ	14
CH_ACT		equ	15
CH_SIZE		equ	16

; play_song: a0 = song
play_song:
	movem.l	d0-d3/a0-a2/a5,-(sp)
	sf	music_on
	lea	CUSTOM,a5
	lea	chans,a1
	lea	$a0(a5),a2
	moveq	#0,d3
.c	move.w	d3,d0
	add.w	d0,d0
	move.w	(a0,d0.w),d0		; stream offset
	lea	(a0,d0.w),a3
	move.l	a3,CH_PTR(a1)
	move.l	a3,CH_START(a1)
	clr.w	CH_WAIT(a1)
	clr.w	CH_VOL(a1)
	move.w	d3,d0
	mulu	#3,d0
	move.b	6(a0,d0.w),CH_INST(a1)
	move.b	7(a0,d0.w),CH_BASE(a1)
	move.b	8(a0,d0.w),CH_DECAY(a1)
	st	CH_ACT(a1)
	clr.w	8(a2)			; volume
	moveq	#0,d0
	move.b	CH_INST(a1),d0
	bsr	set_wave
	lea	CH_SIZE(a1),a1
	lea	16(a2),a2
	addq.w	#1,d3
	cmp.w	#3,d3
	blo	.c
	move.l	a0,cur_song
	st	music_on
	movem.l	(sp)+,d0-d3/a0-a2/a5
	rts

; set_wave: a2 = AUDx registers, d0 = instrument
set_wave:
	movem.l	d0/a3,-(sp)
	mulu	#6,d0
	lea	wave_tab,a3
	add.w	d0,a3
	move.l	(a3)+,(a2)
	move.w	(a3),4(a2)
	movem.l	(sp)+,d0/a3
	rts

restart_waves:				; after the OS had the sound: waves back on
	movem.l	d0-d3/a1-a2,-(sp)
	lea	chans,a1
	lea	CUSTOM+$a0,a2
	moveq	#2,d3
.c	moveq	#0,d0
	move.b	CH_INST(a1),d0
	bsr	set_wave
	clr.w	8(a2)
	lea	CH_SIZE(a1),a1
	lea	16(a2),a2
	dbf	d3,.c
	movem.l	(sp)+,d0-d3/a1-a2
	rts

stop_music:
	sf	music_on
silence_music:
	move.w	#0,CUSTOM+$a8
	move.w	#0,CUSTOM+$b8
	move.w	#0,CUSTOM+$c8
	rts

stop_all_sound:
	bsr	stop_music
	move.w	#0,CUSTOM+$d8
	rts

; song_playing -> Z clear while a channel still plays (for jingles)
song_playing:
	movem.l	d0/a0,-(sp)
	lea	chans,a0
	moveq	#0,d0
	or.b	CH_ACT(a0),d0
	or.b	CH_ACT+CH_SIZE(a0),d0
	or.b	CH_ACT+CH_SIZE*2(a0),d0
	and.b	music_on,d0
	tst.b	d0
	movem.l	(sp)+,d0/a0
	rts

; jingle: a0 = song: play it and wait until it ends (fire skips)
jingle:
	bsr	play_song
.w	bsr	wait_frame
	bsr	song_playing
	bne	.w
	rts

music_tick:				; (vertical blank)
	tst.w	sfx_silence
	beq	.ns
	subq.w	#1,sfx_silence
	bne	.ns
	move.l	#silence,$d0(a5)
	move.w	#1,$d4(a5)
.ns	tst.b	music_on
	beq	.x
	tst.b	music_paused
	bne	.x
	lea	chans,a1
	lea	$a0(a5),a2
	moveq	#2,d7
.c	tst.b	CH_ACT(a1)
	beq	.next
	tst.w	CH_WAIT(a1)
	beq	.read
	subq.w	#1,CH_WAIT(a1)
	moveq	#0,d0
	move.b	CH_DECAY(a1),d0
	lsl.w	#4,d0
	sub.w	d0,CH_VOL(a1)
	bpl	.vol
	clr.w	CH_VOL(a1)
	bra	.vol
.read	move.l	CH_PTR(a1),a0
.ev	moveq	#0,d0
	move.b	(a0)+,d0
	moveq	#0,d1
	move.b	(a0)+,d1
	cmp.b	#$ff,d0
	bne	.n1
	move.l	CH_START(a1),a0
	bra	.ev
.n1	cmp.b	#$fc,d0
	bne	.n2
	sf	CH_ACT(a1)
	clr.w	CH_VOL(a1)
	subq.l	#2,a0
	move.l	a0,CH_PTR(a1)
	bra	.vol
.n2	cmp.b	#$fe,d0
	bne	.n3
	move.b	d1,CH_INST(a1)
	move.w	d1,d0
	bsr	set_wave
	bra	.ev
.n3	cmp.b	#$fd,d0
	bne	.n4
	move.b	d1,CH_BASE(a1)
	bra	.ev
.n4	move.l	a0,CH_PTR(a1)
	subq.w	#1,d1
	bpl	.d
	moveq	#0,d1
.d	move.w	d1,CH_WAIT(a1)
	tst.b	d0
	beq	.rest
	add.w	d0,d0
	lea	periods,a3
	move.w	(a3,d0.w),6(a2)
	moveq	#0,d0
	move.b	CH_BASE(a1),d0
	lsl.w	#8,d0
	move.w	d0,CH_VOL(a1)
	bra	.vol
.rest	clr.w	CH_VOL(a1)
.vol	move.w	CH_VOL(a1),d0
	lsr.w	#8,d0
	tst.b	music_mute
	beq	.v
	moveq	#0,d0
.v	move.w	d0,8(a2)
.next	lea	CH_SIZE(a1),a1
	lea	16(a2),a2
	dbf	d7,.c
.x	rts

; sfx: d0 = SFX_xxx
sfx:
	movem.l	d0-d3/a0/a5,-(sp)
	lea	CUSTOM,a5
	mulu	#6,d0
	lea	sfx_tab,a0
	add.w	d0,a0
	move.w	#$0008,$96(a5)		; channel 3 off
	moveq	#2,d3
	bsr	wait_lines
	move.l	(a0)+,$d0(a5)
	move.w	(a0),$d4(a5)
	move.w	#SFX_PERIOD,$d6(a5)
	move.w	#60,$d8(a5)
	move.w	#$8008,$96(a5)
	move.w	#2,sfx_silence
	movem.l	(sp)+,d0-d3/a0/a5
	rts
