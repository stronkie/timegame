;------------------------------------------------------------------------------
;  whdload.s - WHDLoad slave for Stronkie's Time Arcade
;
;  Loads TimeArcade.dat (the game, linked by tools/make_whd.py) into chip and
;  fast memory, fixes its addresses and starts it.  The few OS calls the game
;  makes are answered here, so no Kickstart image is needed:
;    exec      OpenLibrary, CloseLibrary, FindTask, Forbid, Permit, messages
;    graphics  LoadView, WaitTOF, WaitBlit, OwnBlitter, DisownBlitter
;    dos       Open, Close, Read (the era pictures)
;  Quit key: F10 (or the QuitKey tooltype).
;  Created By Mark Stronks, Stronkie Soft 2026
;------------------------------------------------------------------------------

; WHDLoad
WHDLF_NoError	equ	2
WHDLF_NoKbd	equ	$40		; the game reads the keyboard itself (A1200 fix)
WHDLF_ClearMem	equ	4096
resload_Abort	equ	4
resload_LoadFile equ	8
resload_SaveFile equ	12
resload_FlushCache equ	32
resload_GetFileSize equ	36
resload_LoadFileOffset equ 76
TDREASON_OK	equ	-1

; the low chip memory of the slave
EXECBASE	equ	$700		; (jump tables below each base)
GFXBASE		equ	$a00
DOSBASE		equ	$d00
COPPER		equ	$e00
FAKETASK	equ	$e40
FMODE		equ	$f40		; the save file: 0, 1 = reading, 2 = writing
FPOS		equ	$f44
FLEN		equ	$f48
FNAME		equ	$f4c
FILEBUF		equ	$f60		; 256 bytes
HDR		equ	$1100		; the header of TimeArcade.dat
CHIPBASE	equ	$2000		; the chip part of the game
NLVO		equ	100

_base:	moveq	#-1,d0			; ws_Security
	rts
	dc.b	'WHDLOADS'
	dc.w	10			; ws_Version
	dc.w	WHDLF_NoError|WHDLF_NoKbd|WHDLF_ClearMem ; ws_Flags
	dc.l	$100000			; ws_BaseMemSize: 1 MB chip
	dc.l	0			; ws_ExecInstall
	dc.w	_start-_base		; ws_GameLoader
	dc.w	0			; ws_CurrentDir
	dc.w	0			; ws_DontCache
	dc.b	0			; ws_keydebug
_keyexit dc.b	$59			; ws_keyexit: F10
_expmem	dc.l	$20000			; ws_ExpMem: 128K (code and data)
	dc.w	_name-_base		; ws_name
	dc.w	_copy-_base		; ws_copy
	dc.w	_info-_base		; ws_info

	include	"whd_info.i"		; _name, _copy, _info, datname (made by make_whd.py)
	even
_resload dc.l	0

;------------------------------------------------------------------------------
_start:					; a0 = resident loader
	lea	_resload(pc),a1
	move.l	a0,(a1)
	move.l	a0,a2
	move.l	_expmem(pc),a5		; the fast part
	move.l	#CHIPBASE,a4		; the chip part
	; the header
	moveq	#32,d0
	moveq	#0,d1
	lea	datname(pc),a0
	move.l	#HDR,a1
	jsr	resload_LoadFileOffset(a2)
	; the chip part
	move.l	HDR+8,d0
	moveq	#32,d1
	lea	datname(pc),a0
	move.l	a4,a1
	jsr	resload_LoadFileOffset(a2)
	; the fast part
	move.l	HDR+16,d0
	moveq	#32,d1
	add.l	HDR+8,d1
	lea	datname(pc),a0
	move.l	a5,a1
	jsr	resload_LoadFileOffset(a2)
	; the relocations: behind the chip part
	move.l	a4,a3
	add.l	HDR+4,a3
	move.l	HDR+20,d0
	lsl.l	#2,d0
	moveq	#32,d1
	add.l	HDR+8,d1
	add.l	HDR+16,d1
	lea	datname(pc),a0
	move.l	a3,a1
	jsr	resload_LoadFileOffset(a2)
	; empty memory (bss) after what was loaded
	move.l	a4,a0
	add.l	HDR+8,a0
	move.l	HDR+4,d0
	sub.l	HDR+8,d0
	bsr	clear
	move.l	a5,a0
	add.l	HDR+16,a0
	move.l	HDR+12,d0
	sub.l	HDR+16,d0
	bsr	clear
	; fix the addresses
	move.l	HDR+20,d7
	beq.s	.rd
.r	move.l	(a3)+,d0
	move.l	d0,d1
	and.l	#$3fffffff,d1
	move.l	a4,a0
	btst	#31,d0
	beq.s	.rl
	move.l	a5,a0
.rl	add.l	d1,a0
	move.l	a4,d2
	btst	#30,d0
	beq.s	.rt
	move.l	a5,d2
.rt	add.l	d2,(a0)
	subq.l	#1,d7
	bne.s	.r
.rd	jsr	resload_FlushCache(a2)
	bsr	make_os
	; start the game
	move.l	HDR+24,d0
	move.l	a4,a0
	bclr	#31,d0
	beq.s	.e
	move.l	a5,a0
.e	add.l	d0,a0
	move.l	#'TIME',d7		; (like the loader: no Workbench message)
	move.l	#'WHDL',d6
	moveq	#0,d5
	move.b	_keyexit(pc),d5
	jsr	(a0)
	; the game has ended: back to Workbench
	pea	TDREASON_OK
	move.l	_resload(pc),-(a7)
	addq.l	#resload_Abort,(a7)
	rts

; clear: a0 = memory, d0 = bytes (a multiple of 4)
clear:	lsr.l	#2,d0
	beq.s	.x
.c	clr.l	(a0)+
	subq.l	#1,d0
	bne.s	.c
.x	rts

;------------------------------------------------------------------------------
; make_os: three libraries with jump tables, and 4.w
make_os:
	lea	h_none(pc),a1
	move.l	#EXECBASE,a0
	bsr	.table
	move.l	#GFXBASE,a0
	bsr	.table
	move.l	#DOSBASE,a0
	bsr	.table
	lea	lvos(pc),a2		; the calls the game makes
	lea	_base(pc),a3
.p	move.w	(a2)+,d0		; library
	beq.s	.done
	move.w	(a2)+,d1		; offset (negative)
	move.w	(a2)+,d2		; routine
	ext.l	d0
	move.l	d0,a0
	add.w	d1,a0
	move.w	#$4ef9,(a0)		; jmp routine
	lea	(a3,d2.w),a1
	move.l	a1,2(a0)
	bra.s	.p
.done	move.l	#EXECBASE,4.w
	move.l	#$fffffffe,COPPER	; an empty copper list
	move.l	#COPPER,GFXBASE+38	; gb_copinit
	clr.l	GFXBASE+34		; gb_ActiView
	move.l	#FAKETASK,a0		; a process (pr_CLI set: no Workbench message)
	move.w	#255,d0
.t	clr.b	(a0)+
	dbf	d0,.t
	move.l	#1,FAKETASK+172
	clr.l	FMODE
	rts
.table	moveq	#NLVO-1,d0		; every call: does nothing
.tl	subq.l	#6,a0
	move.w	#$4ef9,(a0)
	move.l	a1,2(a0)
	dbf	d0,.tl
	rts

lvos	dc.w	EXECBASE,-552,h_openlib-_base
	dc.w	EXECBASE,-294,h_findtask-_base
	dc.w	GFXBASE,-270,h_waittof-_base
	dc.w	GFXBASE,-228,h_waitblit-_base
	dc.w	DOSBASE,-30,h_open-_base
	dc.w	DOSBASE,-36,h_close-_base
	dc.w	DOSBASE,-42,h_read-_base
	dc.w	DOSBASE,-48,h_write-_base
	dc.w	DOSBASE,-192,h_datestamp-_base
	dc.w	0

h_none:	moveq	#0,d0
	rts

h_findtask:
	move.l	#FAKETASK,d0
	rts

h_openlib:				; a1 = name
	cmp.b	#'g',(a1)
	bne.s	.d
	move.l	#GFXBASE,d0
	rts
.d	cmp.b	#'d',(a1)
	bne.s	h_none
	move.l	#DOSBASE,d0
	rts

h_waittof:				; the next vertical blank
.w1	move.l	$dff004,d0
	and.l	#$1ff00,d0
	cmp.l	#303<<8,d0
	bne.s	.w1
.w2	move.l	$dff004,d0
	and.l	#$1ff00,d0
	cmp.l	#303<<8,d0
	beq.s	.w2
	rts

h_waitblit:
	tst.w	$dff002
.w	btst	#6,$dff002
	bne.s	.w
	rts

h_datestamp:				; d1 = DateStamp: no date (no clock)
	move.l	d1,a0
	clr.l	(a0)+
	clr.l	(a0)+
	clr.l	(a0)
	move.l	d1,d0
	rts

;  files: one at a time, read straight from the WHDLoad data directory
h_open:					; d1 = name, d2 = mode -> d0 = handle
	movem.l	d1-d2/a0-a2,-(sp)
	move.l	d1,FNAME
	clr.l	FPOS
	clr.l	FLEN
	move.l	#1,FMODE
	cmp.l	#1006,d2		; a new file: written in one go by h_write
	bne.s	.rd
	move.l	#2,FMODE
	moveq	#1,d0
	bra.s	.x
.rd
	move.l	d1,a0
	move.l	_resload(pc),a2
	jsr	resload_GetFileSize(a2)
	move.l	d0,FLEN
	beq.s	.x
	moveq	#1,d0
.x	movem.l	(sp)+,d1-d2/a0-a2
	rts

h_read:					; d2 = buffer, d3 = bytes -> d0 = read
	movem.l	d1-d3/a0-a2,-(sp)
	move.l	FLEN,d0
	sub.l	FPOS,d0
	cmp.l	d3,d0
	bls.s	.n
	move.l	d3,d0
.n	tst.l	d0
	beq.s	.x
	move.l	d0,-(sp)
	move.l	FPOS,d1
	move.l	FNAME,a0
	move.l	d2,a1
	move.l	_resload(pc),a2
	jsr	resload_LoadFileOffset(a2)
	move.l	(sp)+,d0
	add.l	d0,FPOS
.x	movem.l	(sp)+,d1-d3/a0-a2
	rts

h_write:				; d2 = buffer, d3 = bytes (the whole file)
	movem.l	d1-d3/a0-a2,-(sp)
	moveq	#0,d0
	cmp.l	#2,FMODE
	bne.s	.x
	move.l	d3,d0
	move.l	FNAME,a0
	move.l	d2,a1
	move.l	_resload(pc),a2
	jsr	resload_SaveFile(a2)
	move.l	(sp),d0
	move.l	8(sp),d0		; d3 = bytes written
.x	movem.l	(sp)+,d1-d3/a0-a2
	rts

h_close:
	moveq	#-1,d0
	rts
