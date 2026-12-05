;==============================================================================
;  1984  BLOCK DROP  -  falling blocks of 4 squares in 7 shapes, in
;  Stronkie colours; full lines disappear; clear 10 lines for the final
;  crystal.  The blocks are drawn straight into the background and both
;  screens (no BOBs).
;==============================================================================
B9_W		equ	10
B9_H		equ	WELL_ROWS
B9_RISE		equ	50*9		; boss: a junk row every 9 seconds
B9_NX		equ	254		; the NEXT box
B9_NY		equ	50

	section	code,code
g9_blocks:
	moveq	#0,d0
	lea	song_era9,a1
	bsr	game_setup
	moveq	#0,d0
	bsr	hud_lives
	lea	g9_grid,a0
	move.w	#B9_W*B9_H-1,d0
.c	clr.b	(a0)+
	dbf	d0,.c
	clr.w	g9_lines
	move.w	cur_level,d0		; V0.5: goal and speed per level
	add.w	d0,d0
	lea	g9_goals,a0
	move.w	(a0,d0.w),g9_goal
	lea	g9_bases,a0
	move.w	(a0,d0.w),g9_speed
	clr.w	g9_bt
	cmp.w	#3,cur_level		; the boss: two rows of junk to start
	bne	.nb
	bsr	g9_rise
	bsr	g9_rise
.nb	bsr	g9_hud
	moveq	#7,d1
	bsr	rnd_range
	move.w	d0,g9_next
	bsr	g9_spawn
	tst.w	d0
	bne	.lost
.loop	bsr	frame_begin
	; left / right with repeat
	move.b	joy_held,d1
	moveq	#0,d2
	btst	#J_LEFT,d1
	beq	.nl
	moveq	#-1,d2
.nl	btst	#J_RIGHT,d1
	beq	.nr
	moveq	#1,d2
.nr	tst.w	d2
	bne	.held
	clr.w	g9_rep
	bra	.rot
.held	move.b	joy_new,d1
	and.b	#(1<<J_LEFT)|(1<<J_RIGHT),d1
	bne	.mv
	addq.w	#1,g9_rep
	cmp.w	#12,g9_rep
	blo	.rot
	move.w	g9_rep,d0
	and.w	#3,d0
	bne	.rot
.mv	move.w	g9_x,d0
	add.w	d2,d0
	move.w	g9_y,d1
	move.w	g9_rot,d3
	bsr	g9_fits
	beq	.rot
	bsr	g9_erase
	add.w	d2,g9_x
	bsr	g9_draw
	moveq	#SFX_STEP,d0
	bsr	sfx
.rot	; rotate (fire or up), with a little kick off the walls
	move.b	joy_new,d1
	and.b	#(1<<J_FIRE)|(1<<J_UP),d1
	beq	.drop
	move.w	g9_rot,d3
	addq.w	#1,d3
	and.w	#3,d3
	move.w	g9_y,d1
	lea	g9_kicks,a1
	moveq	#2,d4
.k	move.w	g9_x,d0
	add.w	(a1)+,d0
	bsr	g9_fits
	bne	.rok
	dbf	d4,.k
	bra	.drop
.rok	movem.w	d0/d3,-(sp)
	bsr	g9_erase
	movem.w	(sp)+,d0/d3
	move.w	d0,g9_x
	move.w	d3,g9_rot
	bsr	g9_draw
	moveq	#SFX_ROTATE,d0
	bsr	sfx
.drop	; down: faster
	addq.w	#1,g9_t
	btst	#J_DOWN,joy_held
	beq	.grav
	move.w	g9_t,d0
	and.w	#1,d0
	bne	.grav
	moveq	#1,d0
	bsr	add_score
	bra	.fall
.grav	addq.w	#1,g9_g
	move.w	g9_g,d0
	cmp.w	g9_speed,d0
	blo	.next
.fall	clr.w	g9_g
	move.w	g9_x,d0
	move.w	g9_y,d1
	addq.w	#1,d1
	move.w	g9_rot,d3
	bsr	g9_fits
	beq	.lock
	bsr	g9_erase
	addq.w	#1,g9_y
	bsr	g9_draw
	bra	.next
.lock	bsr	g9_lock
	move.w	g9_lines,d0
	cmp.w	g9_goal,d0
	bhs	.won
	bsr	g9_spawn
	tst.w	d0
	bne	.lost
.next	cmp.w	#3,cur_level		; the boss pushes up a row of junk
	bne	.nr2
	addq.w	#1,g9_bt
	cmp.w	#B9_RISE,g9_bt
	blo	.nr2
	clr.w	g9_bt
	bsr	g9_erase
	bsr	g9_rise
	tst.w	d0
	bne	.lost
	move.w	g9_x,d0			; the piece goes up with it if it must
	move.w	g9_y,d1
	move.w	g9_rot,d3
	bsr	g9_fits
	bne	.pok
	subq.w	#1,g9_y
.pok	bsr	g9_draw
.nr2	bsr	frame_end
	bsr	common_keys
	tst.w	d0
	beq	.loop
	bmi	.esc
.won	bsr	win_pause
	moveq	#1,d0
	rts
.lost	moveq	#SFX_LOSE,d0
	bsr	sfx
	bsr	stop_music
	moveq	#60,d0
	bsr	wait_frames
	moveq	#0,d0
	rts
.esc	moveq	#-1,d0
	rts

; g9_cells: d3 = rotation (type g9_type) -> a0 = 4 cells (x,y bytes)
g9_cells:
	move.w	g9_type,d4
	lsl.w	#2,d4
	add.w	d3,d4
	lsl.w	#3,d4
	lea	g9_shapes,a0
	add.w	d4,a0
	rts

; g9_fits: d0 = x, d1 = y, d3 = rotation -> Z clear if it fits
g9_fits:
	movem.l	d0-d7/a0-a1,-(sp)
	bsr	g9_cells
	moveq	#3,d7
.l	moveq	#0,d5
	move.b	(a0)+,d5
	add.w	d0,d5			; x
	moveq	#0,d6
	move.b	(a0)+,d6
	add.w	d1,d6			; y
	tst.w	d5
	bmi	.no
	cmp.w	#B9_W,d5
	bge	.no
	cmp.w	#B9_H,d6
	bge	.no
	tst.w	d6
	bmi	.ok
	move.w	d6,d4
	mulu	#B9_W,d4
	add.w	d5,d4
	lea	g9_grid,a1
	tst.b	(a1,d4.w)
	bne	.no
.ok	dbf	d7,.l
	movem.l	(sp)+,d0-d7/a0-a1
	moveq	#1,d4			; (Z clear) - d4 is not kept
	rts
.no	movem.l	(sp)+,d0-d7/a0-a1
	moveq	#0,d4
	rts

; g9_cell: d0 = column, d1 = row, d4 = colour (0 = empty) - in the well
g9_cell:
	movem.l	d0-d1,-(sp)
	tst.w	d1
	bmi	.x
	mulu	#CELL,d0
	add.w	#WELL_X,d0
	mulu	#CELL,d1
	add.w	#WELL_Y,d1
	bsr	g9_square
.x	movem.l	(sp)+,d0-d1
	rts

; g9_square: d0/d1 = pixel position, d4 = colour (0 = empty)
g9_square:
	movem.l	d0-d5/a0,-(sp)
	moveq	#CELL-1,d2
	moveq	#CELL-1,d3
	move.w	d4,d5
	bsr	fill_rect
	tst.w	d5
	beq	.x
	lea	g9_hi,a0		; the light edge
	move.b	(a0,d5.w),d4
	moveq	#1,d3
	bsr	fill_rect
	moveq	#1,d2
	moveq	#CELL-1,d3
	bsr	fill_rect
	lea	g9_lo,a0		; the dark edge
	move.b	(a0,d5.w),d4
	add.w	#CELL-2,d1
	moveq	#CELL-1,d2
	moveq	#1,d3
	bsr	fill_rect
	sub.w	#CELL-2,d1
	add.w	#CELL-2,d0
	moveq	#1,d2
	moveq	#CELL-1,d3
	bsr	fill_rect
.x	movem.l	(sp)+,d0-d5/a0
	rts

; draw / erase the falling piece
g9_draw:
	movem.l	d0-d7/a0,-(sp)
	move.w	g9_type,d4
	lea	g9_cols,a0
	move.b	(a0,d4.w),d7
	ext.w	d7
	bra	g9_piece
g9_erase:
	movem.l	d0-d7/a0,-(sp)
	moveq	#0,d7
g9_piece:
	move.w	g9_rot,d3
	bsr	g9_cells
	moveq	#3,d6
.l	moveq	#0,d0
	move.b	(a0)+,d0
	add.w	g9_x,d0
	moveq	#0,d1
	move.b	(a0)+,d1
	add.w	g9_y,d1
	move.w	d7,d4
	bsr	g9_cell
	dbf	d6,.l
	movem.l	(sp)+,d0-d7/a0
	rts

; g9_spawn -> d0 = 1 when the well is full (game over)
g9_spawn:
	move.w	g9_next,g9_type
	moveq	#7,d1
	bsr	rnd_range
	move.w	d0,g9_next
	move.w	#3,g9_x
	clr.w	g9_y
	clr.w	g9_rot
	clr.w	g9_g
	bsr	g9_show_next
	move.w	g9_x,d0
	move.w	g9_y,d1
	moveq	#0,d3
	bsr	g9_fits
	beq	.full
	bsr	g9_draw
	moveq	#0,d0
	rts
.full	bsr	g9_draw
	moveq	#1,d0
	rts

g9_show_next:
	movem.l	d0-d7/a0,-(sp)
	move.w	#B9_NX-10,d0
	move.w	#B9_NY-4,d1
	moveq	#68,d2
	moveq	#32,d3
	moveq	#3,d4
	bsr	fill_rect
	move.w	g9_type,-(sp)
	move.w	g9_next,g9_type
	moveq	#0,d3
	bsr	g9_cells
	move.w	(sp)+,g9_type
	move.w	g9_next,d4
	lea	g9_cols,a1
	move.b	(a1,d4.w),d7
	ext.w	d7
	moveq	#3,d6
.l	moveq	#0,d0
	move.b	(a0)+,d0
	mulu	#CELL,d0
	add.w	#B9_NX-6,d0
	moveq	#0,d1
	move.b	(a0)+,d1
	mulu	#CELL,d1
	add.w	#B9_NY,d1
	move.w	d7,d4
	bsr	g9_square
	dbf	d6,.l
	movem.l	(sp)+,d0-d7/a0
	rts

; g9_lock: the piece into the grid, full lines away
g9_lock:
	move.w	g9_rot,d3
	bsr	g9_cells
	move.w	g9_type,d4
	lea	g9_cols,a1
	move.b	(a1,d4.w),d7
	moveq	#3,d6
.l	moveq	#0,d0
	move.b	(a0)+,d0
	add.w	g9_x,d0
	moveq	#0,d1
	move.b	(a0)+,d1
	add.w	g9_y,d1
	bmi	.n
	mulu	#B9_W,d1
	add.w	d0,d1
	lea	g9_grid,a1
	move.b	d7,(a1,d1.w)
.n	dbf	d6,.l
	moveq	#SFX_KICK,d0
	bsr	sfx
	; full lines (from the top down, so the shifting is simple)
	moveq	#0,d5			; lines this time
	moveq	#0,d6			; row
.row	move.w	d6,d0
	mulu	#B9_W,d0
	lea	g9_grid,a1
	add.w	d0,a1
	moveq	#B9_W-1,d1
.chk	tst.b	(a1)+
	beq	.notfull
	dbf	d1,.chk
	addq.w	#1,d5
	bsr	g9_clear_row
.notfull
	addq.w	#1,d6
	cmp.w	#B9_H,d6
	blo	.row
	tst.w	d5
	beq	.x
	add.w	d5,g9_lines
	move.w	d5,d0
	subq.w	#1,d0
	add.w	d0,d0
	lea	g9_points,a1
	moveq	#0,d0
	move.w	d5,d1
	subq.w	#1,d1
	add.w	d1,d1
	move.w	(a1,d1.w),d0
	bsr	add_score
	move.w	g9_lines,d0		; faster
	mulu	#3,d0
	move.w	cur_level,d1
	add.w	d1,d1
	lea	g9_bases,a1
	move.w	(a1,d1.w),d1
	sub.w	d0,d1
	cmp.w	#8,d1
	bge	.sp
	moveq	#8,d1
.sp	move.w	d1,g9_speed
	bsr	g9_hud
.x	rts

; g9_clear_row: d6 = row: flash, then everything above moves down a row
g9_clear_row:
	movem.l	d0-d7/a0-a3,-(sp)
	moveq	#SFX_LINE,d0
	bsr	sfx
	move.w	#WELL_X,d0
	move.w	d6,d1
	mulu	#CELL,d1
	add.w	#WELL_Y,d1
	move.w	#B9_W*CELL,d2
	moveq	#CELL-1,d3
	moveq	#1,d4
	bsr	fill_rect
	moveq	#8,d0
	bsr	wait_frames
	; the grid
	move.w	d6,d0
	mulu	#B9_W,d0
	lea	g9_grid,a0
	lea	B9_W(a0,d0.w),a0	; end of the row
	lea	-B9_W(a0),a1		; start of the row
	move.w	d6,d1
	mulu	#B9_W,d1
	subq.w	#1,d1
	bmi	.top
.g	move.b	-(a1),-(a0)
	dbf	d1,.g
.top	lea	g9_grid,a0
	moveq	#B9_W-1,d1
.gt	clr.b	(a0)+
	dbf	d1,.gt
	; the screens: rows WELL_Y .. bottom of the row move down CELL lines
	bsr	wait_blit
	lea	draw_targets,a3
	moveq	#2,d7
.buf	move.l	(a3)+,a2
	move.w	d6,d0
	addq.w	#1,d0
	mulu	#CELL,d0
	add.w	#WELL_Y-1,d0		; the last line of the row
	move.w	d6,d5
	mulu	#CELL,d5		; lines to move
	subq.w	#1,d5
	bmi	.nb
.line	move.w	d0,d1
	mulu	#ROWB,d1
	lea	WELL_X/8(a2,d1.l),a0	; to
	lea	-CELL*ROWB(a0),a1	; from
	moveq	#PLANES-1,d3
.pl	moveq	#B9_W*CELL/8-1,d4
.by	move.b	(a1)+,(a0)+
	dbf	d4,.by
	lea	SCRW-B9_W*CELL/8(a0),a0
	lea	SCRW-B9_W*CELL/8(a1),a1
	dbf	d3,.pl
	subq.w	#1,d0
	dbf	d5,.line
.nb	dbf	d7,.buf
	move.w	#WELL_X,d0		; the top row is empty now
	move.w	#WELL_Y,d1
	move.w	#B9_W*CELL,d2
	moveq	#CELL,d3
	moveq	#0,d4
	bsr	fill_rect
	movem.l	(sp)+,d0-d7/a0-a3
	rts

; g9_rise (boss): everything one row up, a row of junk with one hole at the
; bottom -> d0 = 1 when the top row was not empty (the well overflows)
g9_rise:
	movem.l	d1-d7/a0-a1,-(sp)
	lea	g9_grid,a0
	moveq	#B9_W-1,d1
.t	tst.b	(a0)+
	bne	.over
	dbf	d1,.t
	lea	g9_grid,a0
	lea	B9_W(a0),a1
	move.w	#B9_W*(B9_H-1)-1,d1
.m	move.b	(a1)+,(a0)+
	dbf	d1,.m
	moveq	#B9_W,d1
	bsr	rnd_range
	move.w	d0,d2			; the hole
	moveq	#0,d1
.b	moveq	#17,d3
	cmp.w	d1,d2
	bne	.f
	moveq	#0,d3
.f	move.b	d3,(a0)+
	addq.w	#1,d1
	cmp.w	#B9_W,d1
	blo	.b
	moveq	#SFX_LOSE,d0
	bsr	sfx
	bsr	g9_redraw
	moveq	#0,d0
	movem.l	(sp)+,d1-d7/a0-a1
	rts
.over	moveq	#1,d0
	movem.l	(sp)+,d1-d7/a0-a1
	rts

; g9_redraw: the whole well from the grid
g9_redraw:
	movem.l	d0-d4/a0,-(sp)
	lea	g9_grid,a0
	moveq	#0,d1
.r	moveq	#0,d0
.c	moveq	#0,d4
	move.b	(a0)+,d4
	bsr	g9_cell
	addq.w	#1,d0
	cmp.w	#B9_W,d0
	blo	.c
	addq.w	#1,d1
	cmp.w	#B9_H,d1
	blo	.r
	movem.l	(sp)+,d0-d4/a0
	rts

g9_goals:	dc.w	5,8,10,8	; lines per level (boss: 8 with the junk)
g9_bases:	dc.w	36,30,24,28	; frames per row at the start

g9_hud:
	movem.l	d0-d4/a0-a1,-(sp)
	move.w	#252,d0
	move.w	#124,d1
	moveq	#56,d2
	moveq	#8,d3
	moveq	#3,d4
	bsr	fill_rect
	move.w	#160,d1
	bsr	fill_rect
	lea	linebuf,a1
	moveq	#0,d0
	move.w	g9_lines,d0
	moveq	#2,d1
	bsr	num_str
	bsr	strcpy
	move.b	#'/',(a1)+
	moveq	#0,d0
	move.w	g9_goal,d0
	moveq	#2,d1
	bsr	num_str
	bsr	strcpy
	clr.b	(a1)
	lea	linebuf,a0
	move.w	#256,d0
	move.w	#124,d1
	moveq	#1,d2
	bsr	print
	move.l	score,d0
	moveq	#6,d1
	bsr	num_str_l
	move.w	#256,d0
	move.w	#160,d1
	moveq	#1,d2
	bsr	print
	movem.l	(sp)+,d0-d4/a0-a1
	rts

	section	data,data
; 7 shapes x 4 rotations x 4 cells (x, y): I O T S Z J L
g9_shapes:
	dc.b	0,1,1,1,2,1,3,1, 2,0,2,1,2,2,2,3, 0,2,1,2,2,2,3,2, 1,0,1,1,1,2,1,3
	dc.b	1,0,2,0,1,1,2,1, 1,0,2,0,1,1,2,1, 1,0,2,0,1,1,2,1, 1,0,2,0,1,1,2,1
	dc.b	1,0,0,1,1,1,2,1, 1,0,1,1,2,1,1,2, 0,1,1,1,2,1,1,2, 1,0,0,1,1,1,1,2
	dc.b	1,0,2,0,0,1,1,1, 1,0,1,1,2,1,2,2, 1,1,2,1,0,2,1,2, 0,0,0,1,1,1,1,2
	dc.b	0,0,1,0,1,1,2,1, 2,0,1,1,2,1,1,2, 0,1,1,1,1,2,2,2, 1,0,0,1,1,1,0,2
	dc.b	0,0,0,1,1,1,2,1, 1,0,2,0,1,1,1,2, 0,1,1,1,2,1,2,2, 1,0,1,1,0,2,1,2
	dc.b	2,0,0,1,1,1,2,1, 1,0,1,1,1,2,2,2, 0,1,1,1,2,1,0,2, 0,0,1,0,1,1,1,2
g9_cols:	dc.b	6,11,23,13,9,5,15,0	; Stronkie colours
g9_hi:		dc.b	0,7,0,0,0,6,7,0,0,24,0,29,0,29,0,29,0,18,0,0,0,0,0,1,0,0,0,0,0,0,0,0
g9_lo:		dc.b	0,0,0,0,0,4,4,0,0,8,0,10,0,12,0,10,0,16,0,0,0,0,0,22,0,0,0,0,0,0,0,0
	even
g9_kicks:	dc.w	0,-1,1
g9_points:	dc.w	100,300,500,800

	section	vars,bss
g9_grid		ds.b	B9_W*B9_H
	even
g9_type		ds.w	1
g9_next		ds.w	1
g9_x		ds.w	1
g9_y		ds.w	1
g9_rot		ds.w	1
g9_g		ds.w	1
g9_t		ds.w	1
g9_rep		ds.w	1
g9_speed	ds.w	1
g9_lines	ds.w	1
g9_goal		ds.w	1
g9_bt		ds.w	1
	section	code,code
