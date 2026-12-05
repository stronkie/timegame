;------------------------------------------------------------------------------
;  install.s - Stronkie's Time Arcade hard disk installer
;
;  Double click Install-HD on the game disk (or type Install-HD in a CLI).
;  It asks where to put the game, makes a drawer StronkiesTimeArcade there
;  and copies the game, its icons and the ReadMe into it.  A save file on
;  the floppy comes along when the drawer has none yet.
;  Created By Mark Stronks, Stronkie Soft 2026
;------------------------------------------------------------------------------

_LVOForbid	equ	-132
_LVOFindTask	equ	-294
_LVOGetMsg	equ	-372
_LVOReplyMsg	equ	-378
_LVOWaitPort	equ	-384
_LVOAllocMem	equ	-198
_LVOFreeMem	equ	-210
_LVOCloseLibrary equ	-414
_LVOOpenLibrary	equ	-552
; dos
_LVOOpen	equ	-30
_LVOClose	equ	-36
_LVORead	equ	-42
_LVOWrite	equ	-48
_LVOLock	equ	-84
_LVOUnLock	equ	-90
_LVOCreateDir	equ	-120

MODE_OLDFILE	equ	1005
MODE_NEWFILE	equ	1006
SHARED_LOCK	equ	-2
BUFSIZE		equ	32768
F_OPTIONAL	equ	1		; copy only when it is there (and not at the other end)
F_TOBASE	equ	2		; goes next to the drawer (its icon)

	section	code,code
start:
	move.l	sp,stacksave
	move.l	4.w,a6
	sub.l	a1,a1
	jsr	_LVOFindTask(a6)
	move.l	d0,a4
	tst.l	172(a4)			; from the CLI?
	bne.s	.cli
	lea	92(a4),a0		; from Workbench: its message
	jsr	_LVOWaitPort(a6)
	lea	92(a4),a0
	jsr	_LVOGetMsg(a6)
	move.l	d0,wbmsg
.cli	lea	dosname,a1
	moveq	#0,d0
	jsr	_LVOOpenLibrary(a6)
	move.l	d0,dosbase
	beq	exit
	move.l	#BUFSIZE,d0
	moveq	#1,d1			; MEMF_PUBLIC
	jsr	_LVOAllocMem(a6)
	move.l	d0,buffer
	beq	closedos
	move.l	dosbase,a6
	move.l	#conname,d1
	move.l	#MODE_OLDFILE,d2
	jsr	_LVOOpen(a6)
	move.l	d0,con
	beq	freebuf

	lea	str_intro,a0
	bsr	print

ask:	lea	str_where,a0
	bsr	print
	bsr	readline		; -> line, d0 = length
	tst.w	d0
	beq	cancel
	move.l	#line,d1		; is it there?
	moveq	#SHARED_LOCK,d2
	jsr	_LVOLock(a6)
	tst.l	d0
	bne.s	.there
	lea	str_notthere1,a0
	bsr	print
	lea	line,a0
	bsr	print
	lea	str_notthere2,a0
	bsr	print
	bra	ask
.there	move.l	d0,d1
	jsr	_LVOUnLock(a6)
	; base = the line, with a / when it does not end in : or /
	lea	line,a0
	lea	base,a1
.cp	move.b	(a0)+,(a1)+
	bne.s	.cp
	subq.l	#1,a1
	move.b	-1(a1),d0
	cmp.b	#':',d0
	beq.s	.sep
	cmp.b	#'/',d0
	beq.s	.sep
	move.b	#'/',(a1)+
.sep	clr.b	(a1)
	move.l	a1,base_end
	; drawer = base + StronkiesTimeArcade
	lea	base,a0
	lea	drawer,a1
	bsr	strcpy
	lea	drawername,a0
	bsr	strcpy
	move.l	#drawer,d1
	moveq	#SHARED_LOCK,d2
	jsr	_LVOLock(a6)
	tst.l	d0
	beq.s	.make
	move.l	d0,d1
	jsr	_LVOUnLock(a6)
	lea	str_update,a0
	bsr	print
	bra.s	.copy
.make	move.l	#drawer,d1
	jsr	_LVOCreateDir(a6)
	tst.l	d0
	bne.s	.made
	lea	str_nomake,a0
	bsr	print
	bra	ask
.made	move.l	d0,d1
	jsr	_LVOUnLock(a6)
	lea	str_made1,a0
	bsr	print
	lea	drawer,a0
	bsr	print
	lea	str_nl,a0
	bsr	print

.copy	lea	files,a5		; source, name, flags
.f	move.l	(a5)+,d0
	beq	done
	move.l	d0,a3			; source
	move.l	(a5)+,a4		; name at the other end
	move.l	(a5)+,d7		; flags
	lea	target,a1		; target path
	lea	base,a0
	btst	#1,d7
	bne.s	.tb
	lea	drawer,a0
.tb	bsr	strcpy
	btst	#1,d7			; (into the drawer: add the /)
	bne.s	.nt
	move.b	#'/',(a1)+
.nt	move.l	a4,a0
	bsr	strcpy
	btst	#0,d7			; optional: only a save that is not there yet
	beq.s	.go
	move.l	a3,d1
	bsr	exists
	beq	.f			; not on the floppy
	move.l	#target,d1
	bsr	exists
	bne	.f			; there already: keep it
.go	lea	str_copying,a0
	bsr	print
	move.l	a4,a0
	bsr	print
	lea	str_dots,a0
	bsr	print
	move.l	a3,d6
	bsr	copyfile
	tst.l	d0
	beq.s	.fail
	lea	str_ok,a0
	bsr	print
	bra	.f
.fail	lea	str_failed,a0
	bsr	print
	lea	str_failhelp,a0
	bsr	print
	bra	waitclose

done:	lea	str_done1,a0
	bsr	print
	lea	drawer,a0
	bsr	print
	lea	str_done2,a0
	bsr	print
	bra	waitclose

cancel:	lea	str_cancel,a0
	bsr	print
waitclose:
	lea	str_return,a0
	bsr	print
	bsr	readline
	move.l	con,d1
	jsr	_LVOClose(a6)
freebuf	move.l	4.w,a6
	move.l	buffer,a1
	move.l	#BUFSIZE,d0
	jsr	_LVOFreeMem(a6)
closedos
	move.l	4.w,a6
	move.l	dosbase,a1
	jsr	_LVOCloseLibrary(a6)
exit:	tst.l	wbmsg
	beq.s	.r
	move.l	4.w,a6
	jsr	_LVOForbid(a6)
	move.l	wbmsg,a1
	jsr	_LVOReplyMsg(a6)
.r	move.l	stacksave,sp
	moveq	#0,d0
	rts

;------------------------------------------------------------------------------
; print: a0 = text (0 at the end) to the window
print:	movem.l	d0-d3/a0-a1/a6,-(sp)
	move.l	a0,a1
.l	tst.b	(a1)+
	bne.s	.l
	subq.l	#1,a1
	sub.l	a0,a1
	move.l	a1,d3
	beq.s	.x
	move.l	con,d1
	move.l	a0,d2
	move.l	dosbase,a6
	jsr	_LVOWrite(a6)
.x	movem.l	(sp)+,d0-d3/a0-a1/a6
	rts

; readline: a line from the window into line (spaces and Return taken off)
; -> d0 = its length
readline:
	movem.l	d1-d3/a0/a6,-(sp)
	move.l	con,d1
	move.l	#line,d2
	move.l	#120,d3
	move.l	dosbase,a6
	jsr	_LVORead(a6)
	tst.l	d0
	bpl.s	.ok
	moveq	#0,d0
.ok	lea	line,a0
	add.l	d0,a0
.t	cmp.l	#line,a0		; take off Return and spaces at the end
	beq.s	.e
	move.b	-1(a0),d1
	cmp.b	#' ',d1
	bhi.s	.e
	subq.l	#1,a0
	bra.s	.t
.e	clr.b	(a0)
	move.l	a0,d0
	sub.l	#line,d0
	lea	line,a0			; and the spaces at the start
.s	cmp.b	#' ',(a0)
	bne.s	.x
	addq.l	#1,a0
	subq.l	#1,d0
	bra.s	.s
.x	tst.l	d0
	beq.s	.r
	lea	line,a1			; (move it to the front)
	cmp.l	a1,a0
	beq.s	.r
.mv	move.b	(a0)+,(a1)+
	bne.s	.mv
.r	movem.l	(sp)+,d1-d3/a0/a6
	rts

; strcpy: a0 -> a1 (a1 ends on the 0)
strcpy:	move.b	(a0)+,(a1)+
	bne.s	strcpy
	subq.l	#1,a1
	rts

; exists: d1 = name -> Z clear when it is there
exists:	movem.l	d1-d2/a6,-(sp)
	move.l	dosbase,a6
	moveq	#SHARED_LOCK,d2
	jsr	_LVOLock(a6)
	tst.l	d0
	beq.s	.x
	move.l	d0,d1
	jsr	_LVOUnLock(a6)
	moveq	#1,d0
.x	movem.l	(sp)+,d1-d2/a6
	tst.l	d0
	rts

; copyfile: d6 = source name, target = the new file -> d0 = 0 when it failed
copyfile:
	movem.l	d1-d7/a6,-(sp)
	move.l	dosbase,a6
	moveq	#0,d4			; in
	moveq	#0,d5			; out
	moveq	#0,d7			; result
	move.l	d6,d1
	move.l	#MODE_OLDFILE,d2
	jsr	_LVOOpen(a6)
	move.l	d0,d4
	beq.s	.x
	move.l	#target,d1
	move.l	#MODE_NEWFILE,d2
	jsr	_LVOOpen(a6)
	move.l	d0,d5
	beq.s	.x
.l	move.l	d4,d1
	move.l	buffer,d2
	move.l	#BUFSIZE,d3
	jsr	_LVORead(a6)
	tst.l	d0
	bmi.s	.x
	beq.s	.ok
	move.l	d0,d3
	move.l	d5,d1
	move.l	buffer,d2
	jsr	_LVOWrite(a6)
	cmp.l	d3,d0
	bne.s	.x
	lea	str_dot,a0
	bsr	print
	bra.s	.l
.ok	moveq	#1,d7
.x	tst.l	d5
	beq.s	.c1
	move.l	d5,d1
	jsr	_LVOClose(a6)
.c1	tst.l	d4
	beq.s	.c2
	move.l	d4,d1
	jsr	_LVOClose(a6)
.c2	move.l	d7,d0
	movem.l	(sp)+,d1-d7/a6
	rts

;------------------------------------------------------------------------------
	section	data,data
files	dc.l	src_game,nm_game,0
	dc.l	src_data,nm_data,0
	dc.l	src_icon,nm_icon,0
	dc.l	src_readme,nm_readme,0
	dc.l	src_e1,nm_e1,0
	dc.l	src_e2,nm_e2,0
	dc.l	src_e3,nm_e3,0
	dc.l	src_e4,nm_e4,0
	dc.l	src_e5,nm_e5,0
	dc.l	src_e6,nm_e6,0
	dc.l	src_e7,nm_e7,0
	dc.l	src_e8,nm_e8,0
	dc.l	src_e9,nm_e9,0
	dc.l	src_e10,nm_e10,0
	dc.l	src_sav,nm_sav,0
	dc.l	src_dicon,nm_dicon,F_TOBASE
	dc.l	0

dosname		dc.b	'dos.library',0
conname		dc.b	"CON:20/12/600/180/Stronkie's Time Arcade - Hard disk installer",0
drawername	dc.b	'StronkiesTimeArcade',0
src_game	dc.b	'TimeArcade:TimeArcade',0
src_data	dc.b	'TimeArcade:TimeArcade.game',0
src_icon	dc.b	'TimeArcade:TimeArcade.info',0
src_readme	dc.b	'TimeArcade:ReadMe.txt',0
src_dicon	dc.b	'TimeArcade:S/Drawer.info',0
src_e1	dc.b	'TimeArcade:Era1.pic',0
src_e2	dc.b	'TimeArcade:Era2.pic',0
src_e3	dc.b	'TimeArcade:Era3.pic',0
src_e4	dc.b	'TimeArcade:Era4.pic',0
src_e5	dc.b	'TimeArcade:Era5.pic',0
src_e6	dc.b	'TimeArcade:Era6.pic',0
src_e7	dc.b	'TimeArcade:Era7.pic',0
src_e8	dc.b	'TimeArcade:Era8.pic',0
src_e9	dc.b	'TimeArcade:Era9.pic',0
src_e10	dc.b	'TimeArcade:Era10.pic',0
src_sav	dc.b	'TimeArcade:TimeArcade.sav',0
nm_e1	dc.b	'Era1.pic',0
nm_e2	dc.b	'Era2.pic',0
nm_e3	dc.b	'Era3.pic',0
nm_e4	dc.b	'Era4.pic',0
nm_e5	dc.b	'Era5.pic',0
nm_e6	dc.b	'Era6.pic',0
nm_e7	dc.b	'Era7.pic',0
nm_e8	dc.b	'Era8.pic',0
nm_e9	dc.b	'Era9.pic',0
nm_e10	dc.b	'Era10.pic',0
nm_sav	dc.b	'TimeArcade.sav',0
nm_game		dc.b	'TimeArcade',0
nm_data		dc.b	'TimeArcade.game',0
nm_icon		dc.b	'TimeArcade.info',0
nm_readme	dc.b	'ReadMe.txt',0
nm_dicon	dc.b	'StronkiesTimeArcade.info',0

str_intro	dc.b	10,' ',$9b,"1mStronkie's Time Arcade - HARD DISK INSTALLER",$9b,'0m',10
		dc.b	' Created By Mark Stronks, Stronkie Soft',10,10
		dc.b	' This copies the full game to your hard disk, into a new',10
		dc.b	' drawer called StronkiesTimeArcade (about 700 KB).',10,0
str_where	dc.b	10,' Where shall I put it?  Type a disk or a drawer, like',10
		dc.b	'   DH0:      Work:      DH1:Games',10
		dc.b	' and press Return (only Return = stop).',10,10
		dc.b	' > ',0
str_notthere1	dc.b	10,' I cannot find "',0
str_notthere2	dc.b	'".  Check the name and try again.',10,0
str_update	dc.b	10,' The drawer is already there: I will update the game.',10,10,0
str_nomake	dc.b	10,' I cannot make the drawer there.  Is that disk full',10
		dc.b	' or write-protected?',10,0
str_made1	dc.b	10,' Made the drawer ',0
str_nl		dc.b	10,10,0
str_copying	dc.b	' Copying ',0
str_dots	dc.b	' ',0
str_dot		dc.b	'.',0
str_ok		dc.b	' OK',10,0
str_failed	dc.b	' FAILED!',10,0
str_failhelp	dc.b	10,' Copying went wrong.  Is the disk full?  Keep the',10
		dc.b	' TimeArcade disk in the drive and try again.',10,0
str_done1	dc.b	10,' ',$9b,'1mAll done!',$9b,'0m  The game is in',10,'   ',0
str_done2	dc.b	10,' Open that drawer and double click TimeArcade.',10
		dc.b	' Have fun!',10,0
str_cancel	dc.b	10,' Nothing was installed.',10,0
str_return	dc.b	10,' Press Return to close this window.',0
	even

;------------------------------------------------------------------------------
	section	bss,bss
stacksave	ds.l	1
wbmsg		ds.l	1
dosbase		ds.l	1
con		ds.l	1
buffer		ds.l	1
base_end	ds.l	1
line		ds.b	128
base		ds.b	140
drawer		ds.b	170
target		ds.b	220
