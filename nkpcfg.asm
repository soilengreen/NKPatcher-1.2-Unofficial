;;;
;;; nkpcfg.asm - reads E:\NKP12\nkpatcher.ini (NKP12_DIR + CFG_FILE)
;;;
;;; NKPatcher 1.2 - soilengreen and Claude (Anthropic) 2026-2027
;;;
;;; Included by nkp_top.asm. Runs in the XBE, before the BIOS check.
;;; Replaces the old fan.bin, led.bin, video.bin, flicker.bin and shadowc.bin.
;;;
;;; Text file, one "KEY = value" per line. Upper/lower case, spaces and tabs
;;; don't matter. Everything after ';' or '#' is a comment. Unknown keys,
;;; missing keys and bad values keep the config.inc settings.
;;;
;;;   LED           = GREEN        names below, or hex (000F, 0x00F0, 00A5h)
;;;   (1.2 U17: these keys only take numbers)
;;;   FAN           = 64           0 = 20 %, or 20 to 100 (%)
;;;   VIDEO         = 0            0 don't touch, 1 force 480p (component),
;;;                                2 VGA = RGB + 480p, 3 AUTO = force 480p
;;;                                only if 480p is on in the dashboard
;;;                                (read from the EEPROM at boot, 1.2 U34)
;;;   FLICKER       = 0            0 don't touch, 1 to 5 force it
;;;   SHADOWC       = 1            1 on / 0 off
;;;   DASH          = E:\dashboards\unleashx\default.xbe
;;;                                first dash, normal boot (replaces
;;;                                DASHBOARD_PATH)
;;;   DUALBOOT      = 1            1 on / 0 off (replaces TRAY_BOOT)
;;;   HDD           = 1            1 = F rest of the drive, 2 = F up to
;;;                                137 GB + G rest (PARTITION_METHOD 1 / 2)
;;;   LED_DUALBOOT  = ORANGE       led in dual boot (replaces ALTDASH_LED_COLOR)
;;;   DASH_DUALBOOT = E:\dashboards\evox\default.xbe
;;;                                first dash, tray open (replaces OPEN_PATH)
;;;   UDMA          = 2            2 = the kernel's (UDMA 2), 3 / 4 / 5 = that
;;;                                UDMA for the hard disk (needs an 80-wire
;;;                                cable); tray open at boot = 2 (1.2 U26)
;;;                                AUTO = the highest UDMA of the disk if it
;;;                                sees an 80-wire cable, UDMA 2 with a
;;;                                40-wire one (1.2 U36, Rocky5's check)
;;;   REPEATMODE    = 1            1 = every AvSetDisplayMode is done twice
;;;                                (the scrambled picture of some games in
;;;                                480p on a v1.6), 0 = once (1.2 U25)
;;;   IGR_DASH      = 67CD         IGR combos (1.2 U12), one hex digit per
;;;   IGR_GAME      = 467C         button (A 0, B 1, X 2, Y 3, BLACK 4,
;;;   IGR_FULL      = 467D         WHITE 5, LT 6, RT 7, UP 8, DOWN 9, LEFT A,
;;;                                RIGHT B, START C, BACK D, LTHUMB E,
;;;                                RTHUMB F), OFF = not used
;;;
;;; Dash paths: C: E: F: G: X: Y: Z: (same partitions as DRIVE_x in
;;; config.inc) or a full \Device\... path. At most CFG_DASH_MAX-1 characters
;;; once converted.
;;;
;;; NASM 0.98: every forward conditional jump has short/near.
;;;

CFG_BUF_SIZE	equ 8192		; bytes read from nkpatcher.ini (U22: was 2048)
CFG_VAL_SIZE	equ 128			; longest value
CFG_DASH_MAX	equ 128			; size of DB1 / DB4

;;; --------------------------------------------------------------------------
;;; cfg_read: read and apply nkpatcher.ini (all registers preserved)
;;; --------------------------------------------------------------------------
cfg_read:
	pushad
	cld
	lea	eax,[cfg_buf]		; read the file (if it is there)
	mov	[byte_pnt],eax
	mov	[byte_pnt+4],dword CFG_BUF_SIZE-1	; always ends with a 0
	lea	eax,[cfg_path]
	call	load_byte
	mov	esi,cfg_buf
	cmp	word [esi],0BBEFh	; UTF-8 BOM (EF BB BF, Notepad) ?
	jne	short .line
	cmp	byte [esi+2],0BFh
	jne	short .line
	add	esi,byte 3

.line:	call	cfg_skip_ws
	mov	al,[esi]
	test	al,al
	jz	near .done
	cmp	al,13
	je	near .eol
	cmp	al,10
	je	near .eol
	cmp	al,';'
	je	near .skip
	cmp	al,'#'
	je	near .skip

;-------	key
	mov	edi,esi			; key start
.key:	mov	al,[esi]
	call	cfg_is_keych
	jc	short .keyend
	inc	esi
	jmp	short .key
.keyend:
	mov	ecx,esi
	sub	ecx,edi			; key length
	jz	near .skip
	call	cfg_skip_ws
	cmp	byte [esi],'='
	jne	near .skip
	inc	esi
	call	cfg_skip_ws

;-------	value: up to ';' '#' CR LF or end, copied in capitals to cfg_val
	push	edi
	push	ecx
	mov	edi,cfg_val
	xor	ecx,ecx			; length
.val:	mov	al,[esi]
	test	al,al
	jz	short .valend
	cmp	al,13
	je	short .valend
	cmp	al,10
	je	short .valend
	cmp	al,';'
	je	short .valend
	cmp	al,'#'
	je	short .valend
	inc	esi
	cmp	ecx,CFG_VAL_SIZE-1
	jae	short .val		; too long: the rest is lost
	mov	[cfg_raw+ecx],al	; as written (for the dash paths)
	cmp	al,'a'
	jb	short .valup
	cmp	al,'z'
	ja	short .valup
	sub	al,20h
.valup:	mov	[edi+ecx],al
	inc	ecx
	jmp	short .val
.valend:
	;; trailing spaces / tabs out
.trim:	test	ecx,ecx
	jz	short .trimmed
	cmp	byte [edi+ecx-1],' '
	je	short .trim1
	cmp	byte [edi+ecx-1],9
	jne	short .trimmed
.trim1:	dec	ecx
	jmp	short .trim
.trimmed:
	mov	byte [edi+ecx],0
	mov	byte [cfg_raw+ecx],0
	mov	[cfg_vlen],ecx
	pop	ecx
	pop	edi

;-------	which key ?
	push	esi
	mov	ebx,cfg_keys
.kt:	mov	edx,[ebx]		; key name
	test	edx,edx
	jz	short .ktend		; unknown key
	push	ecx
	push	edi
.kc:	mov	al,[edi]
	cmp	al,'a'
	jb	short .kc1
	cmp	al,'z'
	ja	short .kc1
	sub	al,20h
.kc1:	cmp	al,[edx]
	jne	short .knext
	inc	edi
	inc	edx
	dec	ecx
	jnz	short .kc
	cmp	byte [edx],0		; whole name ?
	jne	short .knext
	pop	edi
	pop	ecx
	cmp	dword [cfg_vlen],byte 0
	je	short .ktend		; empty value
	mov	esi,cfg_val
	call	dword [ebx+4]		; handler (esi = value)
	jmp	short .ktend
.knext:	pop	edi
	pop	ecx
	add	ebx,byte 8
	jmp	short .kt
.ktend:	pop	esi

;-------	rest of the line
.skip:	mov	al,[esi]
	test	al,al
	jz	short .done
	inc	esi
	cmp	al,10
	jne	short .skip
	jmp	near .line
.eol:	inc	esi
	jmp	near .line
.done:	popad
	ret

;;; --------------------------------------------------------------------------
;;; helpers
;;; --------------------------------------------------------------------------

;;;	esi -> first char that is not a space or a tab
cfg_skip_ws:
	cmp	byte [esi],' '
	je	short .n
	cmp	byte [esi],9
	jne	short .x
.n:	inc	esi
	jmp	short cfg_skip_ws
.x:	ret

;;;	al = key char (A-Z a-z 0-9 _) ? CF = 0 yes, CF = 1 no
cfg_is_keych:
	cmp	al,'_'
	je	short .yes
	cmp	al,'0'
	jb	short .no
	cmp	al,'9'
	jbe	short .yes
	cmp	al,'A'
	jb	short .no
	cmp	al,'Z'
	jbe	short .yes
	cmp	al,'a'
	jb	short .no
	cmp	al,'z'
	jbe	short .yes
.no:	stc
	ret
.yes:	clc
	ret

;;;	esi = value, edi = word (0 ended) -> ZF = 1 if equal
cfg_same:
	push	esi
	push	edi
.c:	mov	al,[esi]
	cmp	al,[edi]
	jne	short .x
	inc	esi
	inc	edi
	test	al,al
	jnz	short .c
.x:	pop	edi
	pop	esi
	ret

;;;	esi = value -> eax = decimal number, CF = 1 if not a number (0-9999)
cfg_dec:
	push	esi
	push	edx
	xor	eax,eax
	xor	edx,edx			; digits
.d:	movzx	ecx,byte [esi]
	test	ecx,ecx
	jz	short .end
	sub	ecx,'0'
	cmp	ecx,9
	ja	short .bad
	imul	eax,eax,10
	add	eax,ecx
	inc	esi
	inc	edx
	cmp	edx,4
	ja	short .bad
	jmp	short .d
.end:	test	edx,edx
	jz	short .bad
	clc
	jmp	short .x
.bad:	stc
.x:	pop	edx
	pop	esi
	ret

;;;	esi = value -> eax = hex number (1-4 digits, 0X... or ...H),
;;;	CF = 1 if not valid
cfg_hex:
	push	esi
	push	edx
	cmp	word [esi],'0X'
	jne	short .nopfx
	add	esi,byte 2
.nopfx:	xor	eax,eax
	xor	edx,edx			; digits
.h:	movzx	ecx,byte [esi]
	test	ecx,ecx
	jz	short .end
	cmp	ecx,'H'
	jne	short .digit
	cmp	byte [esi+1],0		; 'H' only at the end
	jne	short .bad
	jmp	short .end
.digit:	sub	ecx,'0'
	cmp	ecx,9
	jbe	short .ok
	sub	ecx,'A'-'0'-10
	cmp	ecx,10
	jb	short .bad
	cmp	ecx,15
	ja	short .bad
.ok:	shl	eax,4
	add	eax,ecx
	inc	esi
	inc	edx
	cmp	edx,4
	ja	short .bad
	jmp	short .h
.end:	test	edx,edx
	jz	short .bad
	clc
	jmp	short .x
.bad:	stc
.x:	pop	edx
	pop	esi
	ret

;;; --------------------------------------------------------------------------
;;; handlers: esi = value (capitals, no spaces at the end)
;;; --------------------------------------------------------------------------

cfg_led:
	mov	edx,options+8		; NKP led color
	jmp	short cfg_led_to

cfg_led_dual:
	mov	edx,options+12		; dual boot (open dash) led color

;;;	esi = value, edx = where to put the color
cfg_led_to:
	mov	ebx,cfg_led_names
.n:	mov	edi,[ebx]
	test	edi,edi
	jz	short .hex
	call	cfg_same
	je	short .found
	add	ebx,byte 8
	jmp	short .n
.found:	mov	eax,[ebx+4]
	jmp	short .set
.hex:	call	cfg_hex
	jc	short .x
.set:	mov	[edx],eax
.x:	ret

cfg_fan:				; 0 = 20 %, 20..100 = %
	call	cfg_dec
	jc	short .x
	test	eax,eax
	jz	short .def
	cmp	eax,byte 20
	jb	short .x		; 1..19 not valid
	cmp	eax,byte 100
	ja	short .x
	shr	eax,1			; SMC value = % / 2
	jmp	short .set
.def:	mov	eax,10			; 0 = 20 %
.set:	mov	[options+0],eax
.x:	ret

cfg_video:				; 0 nothing, 1 480p, 2 VGA, 3 auto
	call	cfg_dec
	jc	short .x
	cmp	eax,byte 3
	ja	short .x
	mov	byte [vid_auto],0
	jb	short .notauto
	mov	byte [vid_auto],1	; 3 = auto: 480p, checked at boot
	mov	eax,1
	jmp	short .set
.notauto:
	cmp	eax,byte 2
	jb	short .set		; 0 or 1: as is
	mov	eax,3			; 2 = VGA: RGB + progressive
.set:	and	dword [options+20],byte ~3	; progressive and RGB off
	or	[options+20],eax
.x:	ret

cfg_flicker:				; 0 no patch, 1..5 value
	call	cfg_dec
	jc	short .x
	cmp	eax,byte 5
	ja	short .x
	test	eax,eax
	jnz	short .on
	and	dword [options+20],byte ~4	; 0: no flicker patch
	ret
.on:	or	dword [options+20],byte 4	; force the flicker filter
	mov	[options+24],eax		; with this value
.x:	ret

;;;	esi = value -> CF = 1 if not 0 / 1, else EAX = 0 / 1
cfg_bit:
	call	cfg_dec
	jc	short .x
	cmp	eax,byte 1
	ja	short .bad
	clc
	ret
.bad:	stc
.x:	ret

cfg_shadowc:				; 1 on, 0 off
	call	cfg_bit
	jc	short .x
	xor	al,1
	mov	[shadowc_off],al
.x:	ret

cfg_bioscheck:				; 1 check the BIOS, 0 do not (1.2 U20)
	call	cfg_bit
	jc	short .x
	mov	[bios_check_on],al
.x:	ret

cfg_udma:				; 2..5 (1.2 U26), AUTO (1.2 U36)
	mov	edi,cfg_w_auto
	call	cfg_same
	jne	short .num
	mov	byte [udma_mode],UDMA_AUTO
	ret
.num:	call	cfg_dec
	jc	short .x
	cmp	eax,byte 2
	jb	short .x
	cmp	eax,byte 5
	ja	short .x
	mov	[udma_mode],al
.x:	ret

cfg_repeatmode:				; 1 AvSetDisplayMode twice (1.2 U25)
%ifdef GAME_PATCHES
	call	cfg_bit
	jc	short .x
	mov	[gp_repeat],al
.x:
%endif
	ret

cfg_dualboot:				; 1 on, 0 off
	call	cfg_bit
	jc	short .x
	and	dword [options+4],byte ~1
	or	[options+4],eax		; tray (dual) boot
.x:	ret

cfg_hdd:				; 1 = F, 2 = F (up to 137 GB) + G
%ifdef LBA48
	call	cfg_dec
	jc	short .x
	cmp	eax,byte 1
	jb	short .x
	cmp	eax,byte 2
	ja	short .x
	mov	[xa_lba48_def_partition_method],al	; PARTITION_METHOD 1 / 2
	mov	[lba48_patch.def_partition_method],al
.x:
%endif
	ret

cfg_dash:
	mov	edi,DB1
	jmp	short cfg_path_to

cfg_dash_dual:
	mov	edi,DB4

;;;	(the path is taken as written, not in capitals)

;;;	esi = path (X:\... or \Device\...), edi = dash buffer (CFG_DASH_MAX)
;;;	the buffer only changes if the path is good
cfg_path_to:
	push	edi
	mov	esi,cfg_raw
	mov	edi,cfg_tmp
	cmp	byte [esi],'\'
	je	short .copy		; full path, as it is
	cmp	byte [esi+1],':'
	jne	short .bad
	mov	al,[esi]		; drive letter
	cmp	al,'a'
	jb	short .up
	sub	al,20h			; in capitals
.up:	mov	ebx,cfg_drives
.dr:	mov	edx,[ebx+4]
	test	edx,edx
	jz	short .bad		; unknown drive
	cmp	al,[ebx]
	je	short .drok
	add	ebx,byte 8
	jmp	short .dr
.drok:	add	esi,byte 2		; after "X:"
	cmp	byte [esi],'\'
	je	short .sl
	cmp	byte [esi],'/'
	jne	short .pfx
.sl:	inc	esi			; the prefix already ends with '\'
.pfx:	mov	al,[edx]		; copy the partition prefix
	test	al,al
	jz	short .copy
	stosb
	inc	edx
	jmp	short .pfx
.copy:	mov	al,[esi]		; copy the rest ('/' -> '\')
	cmp	al,'/'
	jne	short .c1
	mov	al,'\'
.c1:	stosb
	inc	esi
	mov	ecx,edi
	sub	ecx,cfg_tmp
	cmp	ecx,CFG_DASH_MAX
	ja	short .bad		; too long
	test	al,al
	jnz	short .copy
	cmp	ecx,byte 2		; something more than the 0 ?
	jb	short .bad
	pop	edi			; good: copy it to the dash buffer
	mov	esi,cfg_tmp
	mov	ecx,CFG_DASH_MAX
	rep	movsb
	ret
.bad:	pop	edi
	ret

;;;	IGR_DASH / IGR_GAME / IGR_FULL: esi = value -> igr_masks
cfg_igr_dash:
	mov	edx,igr_masks+0
	jmp	short cfg_igr_to
cfg_igr_game:
	mov	edx,igr_masks+4
	jmp	short cfg_igr_to
cfg_igr_full:
	mov	edx,igr_masks+8
cfg_igr_to:
	mov	edi,cfg_w_off
	call	cfg_same
	jne	short .bits
	xor	eax,eax			; OFF: combo not used
	jmp	short .set
.bits:	xor	eax,eax
.c:	movzx	ecx,byte [esi]
	test	ecx,ecx
	jz	short .end
	cmp	cl,'0'
	jb	short .x		; bad value: keep the default
	cmp	cl,'9'
	jbe	short .d
	cmp	cl,'A'
	jb	short .x
	cmp	cl,'F'
	ja	short .x
	sub	cl,7
.d:	sub	cl,'0'
	bts	eax,ecx			; bit = button
	inc	esi
	jmp	short .c
.end:	test	eax,eax
	jz	short .x
.set:	mov	[edx],eax
.x:	ret

;;; --------------------------------------------------------------------------
;;; data
;;; --------------------------------------------------------------------------
	align	4
cfg_keys:
	dd	cfg_k_led,	cfg_led
	dd	cfg_k_fan,	cfg_fan
	dd	cfg_k_video,	cfg_video
	dd	cfg_k_flicker,	cfg_flicker
	dd	cfg_k_shadowc,	cfg_shadowc
	dd	cfg_k_dash,	cfg_dash
	dd	cfg_k_dualboot,	cfg_dualboot
	dd	cfg_k_leddual,	cfg_led_dual
	dd	cfg_k_dashdual,	cfg_dash_dual
	dd	cfg_k_hdd,	cfg_hdd
	dd	cfg_k_bioscheck, cfg_bioscheck
	dd	cfg_k_repeatmode, cfg_repeatmode
	dd	cfg_k_udma,	cfg_udma
	dd	cfg_k_igrdash,	cfg_igr_dash
	dd	cfg_k_igrgame,	cfg_igr_game
	dd	cfg_k_igrfull,	cfg_igr_full
	dd	0

cfg_led_names:
	dd	cfg_l_green,		000Fh
	dd	cfg_l_green_blink,	0007h
	dd	cfg_l_green_blip,	0001h
	dd	cfg_l_red,		00F0h
	dd	cfg_l_red_blink,	0070h
	dd	cfg_l_red_blip,		0010h
	dd	cfg_l_orange,		00FFh
	dd	cfg_l_orange_blink,	0077h
	dd	cfg_l_orange_blip,	0011h
	dd	cfg_l_cycle,		00EBh
	dd	cfg_l_cycle_blink,	0063h
	dd	cfg_l_red_green_fast,	00A5h
	dd	cfg_l_off,		0000h
	dd	cfg_l_led_off,		0000h
	dd	0

cfg_drives:
	dd	'C', cfg_p_c
	dd	'E', cfg_p_e
	dd	'F', cfg_p_f
	dd	'G', cfg_p_g
	dd	'X', cfg_p_x
	dd	'Y', cfg_p_y
	dd	'Z', cfg_p_z
	dd	0, 0

cfg_k_led	db 'LED',0
cfg_k_fan	db 'FAN',0
cfg_k_video	db 'VIDEO',0
cfg_k_flicker	db 'FLICKER',0
cfg_k_shadowc	db 'SHADOWC',0
cfg_k_dash	db 'DASH',0
cfg_k_dualboot	db 'DUALBOOT',0
cfg_k_leddual	db 'LED_DUALBOOT',0
cfg_k_dashdual	db 'DASH_DUALBOOT',0
cfg_k_hdd	db 'HDD',0
cfg_k_bioscheck	db 'BIOSCHECK',0
cfg_k_repeatmode db 'REPEATMODE',0
cfg_k_udma	db 'UDMA',0
cfg_k_igrdash	db 'IGR_DASH',0
cfg_k_igrgame	db 'IGR_GAME',0
cfg_k_igrfull	db 'IGR_FULL',0

cfg_l_green		db 'GREEN',0
cfg_l_green_blink	db 'GREEN_BLINK',0
cfg_l_green_blip	db 'GREEN_BLIP',0
cfg_l_red		db 'RED',0
cfg_l_red_blink		db 'RED_BLINK',0
cfg_l_red_blip		db 'RED_BLIP',0
cfg_l_orange		db 'ORANGE',0
cfg_l_orange_blink	db 'ORANGE_BLINK',0
cfg_l_orange_blip	db 'ORANGE_BLIP',0
cfg_l_cycle		db 'CYCLE',0
cfg_l_cycle_blink	db 'CYCLE_BLINK',0
cfg_l_red_green_fast	db 'RED_GREEN_FAST',0
cfg_l_off		db 'OFF',0
cfg_l_led_off		db 'LED_OFF',0

cfg_w_off	db 'OFF',0		; (IGR_* = OFF)
cfg_w_auto	db 'AUTO',0		; (UDMA = AUTO, 1.2 U36)

cfg_p_c		db DRIVE_C,0
cfg_p_e		db DRIVE_E,0
cfg_p_f		db DRIVE_F,0
cfg_p_g		db DRIVE_G,0
cfg_p_x		db DRIVE_X,0
cfg_p_y		db DRIVE_Y,0
cfg_p_z		db DRIVE_Z,0

cfg_path	db NKP12_DIR,CFG_FILE,0,0

	align	4
cfg_vlen	dd 0
shadowc_off	dd 0			; 1 = SHADOWC = OFF
bios_check_on	dd BIOS_CHECK		; 0 = BIOSCHECK = 0 (no BIOS check)
cfg_val		times CFG_VAL_SIZE db 0	; value in capitals
cfg_raw		times CFG_VAL_SIZE db 0	; value as written
cfg_tmp		times CFG_DASH_MAX+4 db 0
cfg_buf		times CFG_BUF_SIZE db 0
