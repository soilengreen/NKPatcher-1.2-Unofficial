;
;   NKP top
; 
;----------------------------------------
;	new NKP startup by XMAN954
;	NKPatcher 1.2 - modified by soilengreen and Claude (Anthropic) 2026-2027
;----------------------------------------
;%define	DEBUG_ON
%macro	DBG_LED 1
%ifdef	DEBUG_LED
	pushad
	mov	eax,%1
	call	set_led
	popad
%endif
%endmacro
	cld
	DBG_LED	00F0h			; debug: start (red)
%ifdef	CLOCK_MIN
;---------------------------------------
;	clock: if older than CLOCK_MIN, set it to CLOCK_MIN
;---------------------------------------
	call	clock_min
%endif
	DBG_LED	0007h			; debug: clock done (green blink)
;---------------------------------------
;	E:\NKP12\nkpatcher.ini: led, fan, video, flicker, shadowC and the
;	first dashes (normal boot / dual boot). Read before the BIOS check
;	because the dashes are also used with a not original BIOS.
;---------------------------------------
	call	cfg_read
%ifdef KERNEL_DUMP
	call	kernel_dump		; debug: E:\NKP12\kernel_NNNN.bin
%endif
;---------------------------------------
;	is this an original MS BIOS ? (CRC32 of the flash, read like the
;	EvoX backup). If not: no patches, no fan, no video, no led,
;	only the dashes (tray boot still works)
;	1.2 U20: BIOSCHECK = 0 (nkpatcher.ini) or BIOS_CHECK 0 (config.inc)
;	skips the check: the BIOS is taken as original.
;---------------------------------------
	cmp	byte [bios_check_on],0
	je	short bios_skip		; BIOSCHECK = 0
	call	bios_check
	test	eax,eax
	jz	near hack_bios		; not original BIOS
bios_skip:
	DBG_LED	0077h			; debug: original BIOS (orange blink)
	;; (1.2 U16: here there were the last lines of the old flicker.bin
	;; reading, left by mistake in 1.2 U01. They ran always and turned the
	;; flicker filter on for every game, whatever nkpatcher.ini said. Kung
	;; Fu Chaos, which draws by fields, showed a corrupt picture with it.
	;; The flicker filter is set only by FLICKER in nkpatcher.ini.)
;---------------------------------------
%ifdef	DEBUG_ON
	call    write_debug_file	; <<<<<<<<<<<<<<
%endif
;---------------------------------------
;       test tray state stuff
;---------------------------------------
	mov	ebx,[options+4]		; get tray options
	test    ebx,01			; tray mask
	je	near go_nkp		; nope
	DBG_LED	0070h			; debug: tray loop (red blink)
;---------------------------------------
tr_lp0.	mov	eax,0x07FFFF
dly_1	dec	eax
	jnz     short dly_1
;-------	
	lea     eax,[tray_data1]	; get tray state
	push	eax
        push    byte 0
        push    byte 3
        push    byte 20h
 	call	dword [HalReadSMBusValue]
;-------
        cmp     byte [tray_data1], 40h	; 40h = no disk
	je	near go_nkp		; normal boot nkp
        cmp     byte [tray_data1], 60h	; 60h = disk
	je	near go_nkp		; normal boot nkp
        cmp     byte [tray_data1], 10h	; 10h = open
	jne	short tr_lp0.
;----------------------------------------
;	tray is open 
;----------------------------------------
	mov	ebx,[options+4]		; reload tray options
	test	ebx,32			; close tray mask
	je	short do_ad.		; no "close tray", so do open dash
	call	close_tray		; close it
	jmp	short do_ad.		; do open dash now
;----------------------------------------
do_ad.	mov	eax,[options+12]	; open led color
	mov     [igr_led+0],eax		; save igr color
	call    set_led	   		; go set it
;----------------------------------------
;    open dash, always with all NKP options
;----------------------------------------
	lea	eax,[DB4]		; open dash file 
	jmp	set_db
;----------------------------------------
;    lets boot with all NKP options
;----------------------------------------
go_nkp: mov	eax, [options+8]	; nkp led color "closed"
	mov     [igr_led+0],eax		; save igr color
	call    set_led	 
	call	udma_set		; 1.2 U26: UDMA 3-5 (only tray closed)
	call	video_auto		; 1.2 U34: VIDEO = 3 (AUTO)
	lea	eax,[DB1]		; first dashfile in list
set_db 	mov	[nkp_dash+0],eax	; save it (will be tested later in nkpatcher.asm)
;;;-------------------------------------
	mov	eax,[options+0]		; SET THE FAN SPEED
	cmp	eax,50
	jg	short no_fan.		; invalid value
	cmp	eax,10	
	jl 	short no_fan.		; invalid value
;-------
	mov	eax,[options+0]	
	push	eax			; it s there
 	push	byte 0
 	push	byte 6	   		; fan_register
 	push	byte 20h		; pic_address
 	call	dword [HalWriteSMBusValue]
;-------
 	push	byte 1			; custom speed
 	push	byte 0
 	push	byte 5 			; fan_mode
 	push	byte 20h		; pic_address
 	call	dword [HalWriteSMBusValue]
	jmp     go_fp.
;-------
no_fan. mov	eax,10			; invalid: 20 % (default), also for igr
	mov	[options+0],eax
;------
go_fp.	mov	ebx,[options+4]		; load tray options
	test	ebx,32			; close tray mask
	je	near new_start		; run NKP <<<<<<<<<<<<
;-------
	mov	eax,0x07FFFF		; ~ 1/100 sec 
dly_c	dec	eax
	jnz     short dly_c
	call	close_tray		; close it, if open
	jmp	near new_start		; now run NKP <<<<<<<<<<<<
;;;--------------------------------------------------------------------------
;;;				 Subs
;;;--------------------------------------------------------------------------
open_file:				; eax must point to file string
	call    get_sz			; go get size of string
;-------
	lea     ebx,[handle_save+12]	; has pointer to > handle_save+0
;-------
	push	byte 40h		; some unknown attribute ????
	lea	ecx,[handle_save]	; len of file string 
	push	ecx			; stack it
	push	byte 0			; some unknown attribute ????
	mov	edi,esp			; Object attributes (point to them)
;-------
	lea	esi,[IO_status]		; IO status (point to space to put them)
	mov	[esi+4],dword -1	; mess up status value, tested later
;--------------------- actual call -----
	push	byte 40h + 20h		; IN ULONG CreateOptions > FILE_SYNCHRONOUS_IO_NONALERT | FILE_NON_DIRECTORY_FILE
	push	byte 02h		; IN ULONG ShareAccess   > FILE_SHARE_READ 
	push	esi			; OUT PIO_STATUS_BLOCK IoStatusBlock
	push	edi			; IN POBJECT_ATTRIBUTES ObjectAttributes
	push	dword 120003h		; IN ACCESS_MASK DesiredAccess (src NKP EEPROM stuff) ????
	push	ebx			; OUT PHANDLE FileHandle
	call	dword [NtOpenFile]
	add	esp,4+4+4		; unwind stack !!!
	ret

;;;--------------------------------------------------------------------------
get_sz:	mov	[handle_save+4],eax 	; save the location of file string	
	xor	ebx,ebx			; start at 0
	mov	ecx,127			; set max len (CFG_DASH_MAX-1)
nx_chr. cmp	byte [eax+ebx],0	; test it  > thanks DUS !!!
	je	nx_out.			; found end
	inc	ebx			; count it
	loopnz	nx_chr.			; maxcount
	nop				; error set later (yet to do)!!!!
nx_out.	mov	[handle_save],ebx	; save len
	ret

;;;--------------------------------------------------------------------------
load_byte:
	call	open_file		; go try to open config file
	cmp     [esi+4],dword 01h	; status was put here by NtOpenfile (8 bytes total)
	jne	short no_byt.		; file not there !
;-------
 	mov	eax,[byte_pnt]		; start addr to put data 
	add	esi, 8			; IO status (point to next space to put them)
	xor	ecx,ecx
	push    ecx			; IN PLARGE_INTEGER ByteOffset
	mov	ecx,[byte_pnt+4]	; size of data 
	push	ecx	    		; IN ULONG Length "file size"
	push	eax			; IN PVOID Buffer "data start" 
	push	esi			; OUT PIO_STATUS_BLOCK IoStatusBlock
	xor	ecx,ecx
	push	ecx			; IN PVOID ApcContext OPTIONAL
	push	ecx			; IN PIO_APC_ROUTINE ApcRoutine OPTIONAL,
	push	ecx			; IN HANDLE Event OPTIONAL
	push	dword [ebx]		; IN HANDLE FileHandle
	call	dword [NtReadFile]	; read the file into overlay
;-------
	push	dword [ebx]
	call	dword [NtClose]
no_byt. ret 
;;;--------------------------------------------------------------------------
close_tray:
	push	byte 1			; close tray
 	push	byte 0
 	push	byte 0Ch  		; tray_mode
 	push	byte 20h		; pic_address
 	call	dword [HalWriteSMBusValue]
	ret

;;;--------------------------------------------------------------------------
set_led:
	cmp	eax, 000fh		; green value
	je	short set_auto.		; if green set to auto
;-------
	push	eax			; must be dword size
	push	byte 0
 	push	byte 8 			; led_register
 	push	byte 20h		; pic_address
 	call	dword [HalWriteSMBusValue]
 	push	byte 1			; manual mode
 	push	byte 0
 	push	byte 7 			; led_mode
 	push	byte 20h		; pic_address
 	call	dword [HalWriteSMBusValue]
	ret

set_auto.
 	push	byte 0			; auto mode
 	push	byte 0
 	push	byte 7 			; led_mode
 	push	byte 20h		; pic_address
 	call	dword [HalWriteSMBusValue]
	ret

;;;--------------------------------------------------------------------------
;;;	udma_set (1.2 U26): UDMA in nkpatcher.ini (UDMA_MODE in config.inc)
;;;	2 = the mode of the kernel (UDMA 2, 33 MB/s): nothing is done.
;;;	3 / 4 / 5 = UDMA 3 / 4 / 5 (44 / 66 / 100 MB/s) for the hard disk
;;;	(primary master), only if the tray is closed: booting with the tray
;;;	open always keeps UDMA 2 (to fix a bad UDMA from NKPConfig).
;;;	The kernel sets the UDMA mode only in its INIT code (gone after the
;;;	boot) and never again, so it is done here, once, at every cold boot:
;;;	 1. IDENTIFY DEVICE: the modes the disk has (word 88). If it has not
;;;	    the mode asked, the highest one it has (UDMA 2: nothing).
;;;	 2. SET FEATURES 03h (transfer mode) = 40h + mode. If the disk says
;;;	    no, nothing more is changed (UDMA 2 stays).
;;;	 3. SET FEATURES 66h: keep it after a soft reset (the kernel resets
;;;	    the channel after an error and does not set the mode again).
;;;	 4. MCPX IDE (PCI 0:9.0), register 63h (UDMA timing of the primary
;;;	    master, like the nForce driver of Linux): C4h / C5h / C6h.
;;;	All with the interrupts off (cli) and nIEN set, so the kernel sees
;;;	nothing. The DVD (slave) is not touched.
;;;	UDMA 3 or more needs an 80-wire cable: with the original 40-wire
;;;	cable it can damage the data on the disk.
;;;	1.2 U36: AUTO (UDMA_AUTO): after the IDENTIFY, word 93 (hardware
;;;	reset result): if it is valid (bits 15-14 = 01) and bit 13 is 0 (the
;;;	disk sees no 80-wire cable), nothing is done (UDMA 2). Otherwise the
;;;	highest UDMA of the disk, up to 5. (Cable check by Rocky5.)
;;;--------------------------------------------------------------------------
;;;-------------------------------------
;;; 1.2 U34: VIDEO = 3 (AUTO). The 480p forcing stays only if 480p is on in
;;; the dashboard: XC_VIDEO (EEPROM setting 8) has XC_VIDEO_FLAGS_HDTV_480p
;;; (00080000h). If it is off, or the setting can't be read, no forcing
;;; (as VIDEO = 0). Some games ask 480i even with 480p on in the dashboard
;;; (Antz Extreme Racing, SpongeBob, Broken Sword, Catwoman, Hitman 2...).
;;;-------------------------------------
video_auto:
	cmp	byte [vid_auto],0
	je	short .x
	mov	dword [nvs_val],0
	push	dword nvs_len		; ResultLength
	push	byte 4			; ValueLength
	push	dword nvs_val		; Value
	push	dword nvs_type		; Type
	push	byte 8			; XC_VIDEO
	call	dword [ExQueryNonVolatileSetting]
	test	eax,eax
	js	short .off		; not read: no forcing
	test	dword [nvs_val],00080000h
	jnz	short .x		; 480p on: keep forcing
.off:	and	dword [options+20],byte ~1	; no progressive forcing
.x:	ret

udma_set:
	movzx	eax,byte [udma_mode]
	cmp	al,2
	jbe	near .ret		; 2: the kernel's UDMA 2
	cmp	al,UDMA_AUTO		; (1.2 U36: AUTO)
	ja	near .ret
	pushad
	mov	ebp,esp
	sub	esp,516			; [ebp-516] IDENTIFY, [ebp-4] tray
	lea	eax,[ebp-4]
	mov	dword [eax],0
	push	eax
	push	byte 0
	push	byte 3			; tray state
	push	byte 20h
	call	dword [HalReadSMBusValue]
	mov	al,[ebp-4]
	cmp	al,40h			; closed, no disc
	je	short .closed
	cmp	al,60h			; closed, disc
	jne	near .out		; open (or moving): UDMA 2
.closed:
	pushfd
	cli
	mov	dx,3F6h
	mov	al,2			; nIEN: no interrupt from the disk
	out	dx,al
	mov	dx,1F6h
	mov	al,0A0h			; master
	out	dx,al
	call	.wait
	jc	near .end
	mov	dx,1F7h
	mov	al,0ECh			; IDENTIFY DEVICE
	out	dx,al
	call	.wait
	jc	near .end
	mov	dx,1F7h
	in	al,dx
	test	al,21h			; ERR / DF
	jnz	near .end
	test	al,8			; DRQ: data ready
	jz	near .end
	lea	edi,[ebp-516]
	mov	ecx,256
	mov	dx,1F0h
	rep	insw
	call	.wait
	test	byte [ebp-516+53*2],4	; word 88 is valid
	jz	near .end
	movzx	ebx,byte [udma_mode]
	cmp	bl,UDMA_AUTO
	jne	short .cable_ok
	;; 1.2 U36, AUTO: cable check (word 93, only when the word is valid),
	;; by Rocky5
	mov	ax,[ebp-516+93*2]
	mov	cx,ax
	and	cx,0C000h
	cmp	cx,4000h
	jne	short .auto		; not valid: can't tell, go up anyway
	test	ax,2000h		; 80-wire cable detected
	jz	near .end		; 40-wire: UDMA 2 stays
.auto:	mov	ebx,5			; the highest the disk has, up to 5
.cable_ok:
	movzx	eax,byte [ebp-516+88*2]	; UDMA modes of the disk (bits 0-6)
.fit:	bt	eax,ebx
	jc	short .mode
	dec	ebx
	cmp	ebx,byte 2
	ja	short .fit
	jmp	near .end		; up to UDMA 2 only: nothing
.mode:	mov	al,3			; set transfer mode
	mov	ah,bl
	add	ah,40h			; UDMA n
	call	.feat
	jc	near .end		; the disk said no: UDMA 2 stays
	mov	al,66h			; keep it after a soft reset
	call	.feat
	mov	dx,0CF8h
	mov	eax,80004860h		; PCI bus 0, device 9, function 0, 60h
	out	dx,eax
	mov	dx,0CFFh		; register 63h: primary master
	mov	al,[udma_timing+ebx-3]
	out	dx,al
.end:	mov	dx,1F7h
	in	al,dx			; clear the interrupt of the disk
	mov	dx,3F6h
	xor	al,al			; interrupts of the disk on again
	out	dx,al
	popfd
.out:	mov	esp,ebp
	popad
.ret:	ret

;;;	SET FEATURES: AL = feature, AH = sector count. CF = 1 if not done
.feat:	mov	dx,1F1h
	out	dx,al
	inc	edx			; 1F2h
	mov	al,ah
	out	dx,al
	mov	dx,1F6h
	mov	al,0A0h
	out	dx,al
	inc	edx			; 1F7h
	mov	al,0EFh			; SET FEATURES
	out	dx,al
	call	.wait
	jc	short .fx
	mov	dx,1F7h
	in	al,dx
	test	al,21h			; ERR / DF
	jz	short .fx		; (CF = 0)
	stc
.fx:	ret

;;;	wait until the disk is not busy. CF = 1 if it takes too long
.wait:	push	ecx
	mov	dx,3F6h			; alternate status
	in	al,dx			; (the status is valid after 400 ns)
	in	al,dx
	in	al,dx
	in	al,dx
	mov	ecx,400000h		; (about 4 s)
.w:	in	al,dx
	test	al,80h			; BSY
	jz	short .ok
	dec	ecx
	jnz	short .w
	pop	ecx
	stc
	ret
.ok:	pop	ecx
	clc
	ret

%ifdef	CLOCK_MIN
;;;--------------------------------------------------------------------------
;;;	clock_min: if the clock is older than CLOCK_MIN_YEAR/MONTH/DAY
;;;	set it to that date (00:00:00)
;;;--------------------------------------------------------------------------
clock_min:
	pushad
	sub	esp,byte 16
	mov	ebx,esp			; current time (8 bytes)
	lea	esi,[esp+8]		; minimum time (8 bytes)
	push	ebx
	call	dword [KeQuerySystemTime]
	push	esi
	push	dword clockmin_fields
	call	dword [RtlTimeFieldsToTime]
	test	al,al
	jz	short .out		; bad date, do nothing
	mov	eax,[ebx]
	mov	edx,[ebx+4]
	sub	eax,[esi]
	sbb	edx,[esi+4]
	jnc	short .out		; clock is ok
	push	byte 0			; old time (not needed)
	push	esi			; new time = CLOCK_MIN
	call	dword [NtSetSystemTime]
.out:	add	esp,byte 16
	popad
	ret
%endif

;;;--------------------------------------------------------------------------
;;;	bios_check: CRC32 of the whole 1 MB flash, read the same way as the
;;;	EvoX BIOS backup (MmMapIoSpace FFC00000h, 1 MB, then rep movsd).
;;;	Copied in 64 KB blocks to a temporary buffer.
;;;	returns eax = 1 original Microsoft BIOS, 0 not original (or error)
;;;--------------------------------------------------------------------------
%define	FLASH_PHYS	0FFC00000h
%define	FLASH_SIZE	100000h
%define	FLASH_CHUNK	10000h

bios_check:
	push	ebx
	push	esi
	push	edi
	push	ebp
	push	dword FLASH_CHUNK
	call	dword [MmAllocateContiguousMemory]
	test	eax,eax
	jz	near .no		; no buffer, treat as not original
	mov	ebp,eax			; EBP = buffer
	push	dword 204h		; PAGE_READWRITE | PAGE_NOCACHE
	push	dword FLASH_SIZE
	push	dword FLASH_PHYS
	call	dword [MmMapIoSpace]
	test	eax,eax
	jz	near .free_no		; can't map the flash
	mov	ebx,eax			; EBX = flash mapping
	mov	esi,eax
	or	edx,byte -1		; crc = FFFFFFFF
	push	dword FLASH_SIZE/FLASH_CHUNK	; blocks left
.chunk:	mov	edi,ebp
	mov	ecx,FLASH_CHUNK/4
	cld
	rep	movsd			; copy 64 KB from the flash
	push	esi
	mov	edi,ebp
	mov	ecx,FLASH_CHUNK
.byte:	mov	al,[edi]
	inc	edi
	xor	dl,al
	mov	ah,8
.bit:	shr	edx,1
	jnc	short .nx
	xor	edx,0EDB88320h
.nx:	dec	ah
	jnz	short .bit
	dec	ecx
	jnz	short .byte
	pop	esi
	dec	dword [esp]
	jnz	short .chunk
	pop	eax			; (blocks counter)
	not	edx
	push	edx			; save crc
	push	dword FLASH_SIZE
	push	ebx
	call	dword [MmUnmapIoSpace]
	push	ebp
	call	dword [MmFreeContiguousMemory]
	pop	edx
;-------	look for it in the list
	mov	esi,ms_bios_crc
.cmp:	lodsd
	test	eax,eax
	jz	short .no		; end of list, not found
	cmp	eax,edx
	jne	short .cmp
	mov	eax,1			; original BIOS
	jmp	short .out
.free_no:
	push	ebp
	call	dword [MmFreeContiguousMemory]
.no:	xor	eax,eax
.out:	pop	ebp
	pop	edi
	pop	esi
	pop	ebx
	ret

;;;--------------------------------------------------------------------------
;;;	NOT original BIOS: no patches, no led, no fan, just boot the
;;;	first dash found (DASHBOARD_PATH, DB_PATH2, DB_PATH3, rescue dashes)
;;;--------------------------------------------------------------------------
hack_bios:
	DBG_LED	0005h			; debug: not original BIOS (green fast)
	mov	ebp,hack_dash_list	; tray closed dash list
	mov	ebx,[options+4]		; get tray options
	test    ebx,01			; tray boot mask
	jz	short .next		; no tray boot
;-------	same tray test as the normal boot
.tr_lp:	mov	eax,0x07FFFF
.dly:	dec	eax
	jnz     short .dly
	lea     eax,[tray_data1]	; get tray state
	push	eax
        push    byte 0
        push    byte 3
        push    byte 20h
 	call	dword [HalReadSMBusValue]
        cmp     byte [tray_data1], 40h	; 40h = no disk
	je	short .next		; tray closed
        cmp     byte [tray_data1], 60h	; 60h = disk
	je	short .next		; tray closed
        cmp     byte [tray_data1], 10h	; 10h = open
	jne	short .tr_lp
;-------	tray is open
	mov	ebp,hack_open_list	; open dash list
	mov	ebx,[options+4]		; reload tray options
	test	ebx,32			; close tray mask
	jz	short .next
	call	close_tray		; close it
;-------	try the dashes in the list
.next:	mov	eax,[ebp]
	test	eax,eax
	jz	near .none		; no dash found
	call	open_file		; go try to open it
	add	ebp,byte 4
	cmp     [esi+4],dword 01h	; status
	jne	short .next
	push	dword [ebx]
	call	dword [NtClose]		; close it
;-------	set the launch data page with the dash path
	mov     esi,[LaunchDataPage]
	mov	edi,1000h
        mov     ebx,[esi]
        test    ebx,ebx
        jnz     short .m_ok
        push    edi
        call    dword [MmAllocateContiguousMemory]
	test	eax,eax
	jz	short .none
        mov     ebx,eax
        mov     [esi],eax
.m_ok:  push    byte 1
        push    edi
        push    ebx
        call    dword [MmPersistContiguousMemory]
        cld
        mov     edi,ebx
        xor     eax,eax
        mov     ecx,400h		; zero all of LDP
        rep     stosd
        or      dword [ebx],byte -1
        mov     [ebx+4],eax
        lea     edi,[ebx+8]
        mov     esi,[handle_save+4]	; dash path
	mov     ecx,[handle_save+0]	; size
	inc	ecx			; add the 0
        rep     movsb
.none:	push    byte 2			; quick reboot
        call    dword [HalReturnToFirmware]
.inf:	jmp	short .inf

;;;--------------------------------------------------------------------------
%include "nkpcfg.asm"

;;;--------------------------------------------------------------------------
;;; kernel_dump (KERNEL_DUMP, testing only): writes the kernel in memory
;;; (80010000h, SizeOfImage bytes) to NKP12_DIR + kernel_NNNN.bin, page by
;;; page; a page that is not in memory is written as zeros. FILE_CREATE: if
;;; the file is already there nothing is written. All registers kept.
;;;--------------------------------------------------------------------------
%ifdef KERNEL_DUMP
kernel_dump:
	pushad
	mov	esi,[XboxKrnlVersion]
	movzx	eax,word [esi+4]	; build
	mov	edi,kd_num+3
	mov	ecx,4
	mov	ebx,10
.dec:	xor	edx,edx
	div	ebx
	add	dl,'0'
	mov	[edi],dl
	dec	edi
	dec	ecx
	jnz	short .dec

	mov	ebp,esp
	sub	esp,4096+12		; [ebp-4] handle, [ebp-12] iosb, zeros
	cld
	lea	edi,[ebp-4096-12]
	xor	eax,eax
	mov	ecx,1024
	rep	stosd

	push	dword kd_path		; OBJECT_STRING.Buffer
	push	dword KD_PATH_LEN | ((KD_PATH_LEN+1) << 16)
	mov	eax,esp
	push	byte 40h
	push	eax
	push	byte 0
	mov	edx,esp
	push	byte 60h		; SYNCHRONOUS_IO_NONALERT | NON_DIRECTORY
	push	byte 2			; FILE_CREATE (only if not there)
	push	byte 0			; no sharing
	push	dword 80h		; FILE_ATTRIBUTE_NORMAL
	push	byte 0
	lea	eax,[ebp-12]
	push	eax
	push	edx
	push	dword 40100000h		; GENERIC_WRITE | SYNCHRONIZE
	lea	eax,[ebp-4]
	push	eax
	call	dword [NtCreateFile]
	add	esp,byte 20
	test	eax,eax
	jl	near .out

	mov	eax,[80010000h+3Ch]
	mov	ecx,[80010000h+eax+50h]	; SizeOfImage
	add	ecx,0FFFh
	shr	ecx,12			; pages
	mov	esi,80010000h
.page:	push	ecx
	push	esi
	call	dword [MmIsAddressValid]
	mov	edx,esi
	test	al,al
	jnz	short .write
	lea	edx,[ebp-4096-12]	; not in memory: zeros
.write:	push	byte 0			; ByteOffset: current position
	push	dword 4096
	push	edx
	lea	eax,[ebp-12]
	push	eax
	push	byte 0
	push	byte 0
	push	byte 0
	push	dword [ebp-4]
	call	dword [NtWriteFile]
	pop	ecx
	add	esi,4096
	dec	ecx
	jnz	short .page

	push	dword [ebp-4]
	call	dword [NtClose]
.out:	mov	esp,ebp
	popad
	ret

kd_path:	db	NKP12_DIR,'kernel_'
kd_num:		db	'0000.bin'
KD_PATH_LEN	equ	$-kd_path
		db	0
%endif

;;;--------------------------------------------------------------------------
%ifdef	DEBUG_ON
write_debug_file:
	lea	eax,[infofilestr]
	mov	[infofile+4],eax
	push	eax
	mov	ebx,esp			; File handle
;-------
	lea	esi,[IO_status+16]	; IO status (point to space to put them)
;-------
	push	byte 40h
	lea	eax,[infofile]
	push	eax
	push	byte 0
	mov	edi,esp		; Object attributes
;--------------------- actual call -----
	push	byte 62h		; IN ULONG CreateOptions
	push	byte 03h		; IN ULONG CreateDisposition
	push	byte 03h		; IN ULONG ShareAccess (read/write)
	push	80h			; IN ULONG FileAttributes
	push	byte 0			; IN PLARGE_INTEGER AllocationSize OPTIONAL
	push	esi			; OUT PIO_STATUS_BLOCK IoStatusBlock
	push	edi			; IN POBJECT_ATTRIBUTES ObjectAttributes
	push	dword 40100000h		; IN ACCESS_MASK DesiredAccess
	push	ebx			; OUT PHANDLE FileHandle
	call	dword [NtCreateFile]
;---------------------------------------
 	lea	eax,[IO_status] 	; start addr to get data to write for debug file

	lea	eax,[80000000h]		; start of kernel

	lea	esi,[spare]		; IO status (point to space to put them)
	xor	ecx,ecx
;--------------------- actual call -----
	push    ecx			; IN PLARGE_INTEGER ByteOffset
	push	dword 327680 		; IN ULONG Length "file size" ??????? 16,32 bits
	push	eax			; IN PVOID Buffer "data start" 
	push	esi			; OUT PIO_STATUS_BLOCK IoStatusBlock
	push	ecx			; IN PVOID ApcContext OPTIONAL
	push	ecx			; IN PIO_APC_ROUTINE ApcRoutine OPTIONAL,
	push	ecx			; IN HANDLE Event OPTIONAL
	push	dword [ebx]		; IN HANDLE FileHandle
	call	dword [NtWriteFile]
;---------------------------------------
	push	dword [ebx]
	call	dword [NtClose]
	add	esp,16			; unwind stack !!!
	ret
%endif
	align   16 
	db	' Copyright 2004 rmenhal '
	db      ' http://forums.xbox-scene.com '
	db	' modified by Xman954   '
	db	' NKPatcher 1.2 by soilengreen & Claude 2026-2027 '
	db	' IGR config: Team Cerbios '
;-----------------------------------------
%define	TV0	0
%define	TV5	0
%define	TV7	0
%define	VFR	0
%define	VFP	0
%define	VFF	0
%define FF_VAL  5
;------------------------------
%ifndef	FAN_SPEED
%define FAN_SPEED 10		; 20 % (default)
%endif
;------------------------------
%ifdef 	TRAY_BOOT
%define	TV0	1
%endif
%ifdef	CLOSE_TRAY_ALLWAYS
%define	TV5	32
%endif
%ifdef	BOOT_DASH_ONLY
%define TV7	128
%endif
;------------------------------
%ifdef 	VIDEO_FORCE_PROGRESSIVE
%define	VFP	1
%endif
%ifdef 	VIDEO_FORCE_RGB
%define	VFR	2
%endif
%ifdef 	FLICKER_FILTER
%define	VFF	4
%endif
%ifdef  FLICKER_FILTER_VALUE 
%define FF_VAL FLICKER_FILTER_VALUE
%endif
;------------------------------
%define	VID_SET 	VFR+VFP+VFF
%define TRAY_VAL        TV0+TV5+TV7
;------------------------------
	align   16  
;------------------------------
IO_status:	dd 0,0,0,0
		dd 0,0,0,0
handle_save:	dd 0,0,0,handle_save
spare:		dd 0FFFFFFFFh,0FFFFFFFFh,0,0	; markers
nkp_dash	dd 0,0,0,0 			; pointer to dash , len of dash str
byte_pnt        dd 0,1
igr_led		dd 0,0
igr_masks	dd IGR_MASK_DASH, IGR_MASK_GAME, IGR_MASK_FULL	; nkpatcher.ini
udma_mode	db UDMA_MODE			; 1.2 U26: nkpatcher.ini UDMA
%ifdef VIDEO_AUTO
vid_auto	db 1				; 1.2 U34: VIDEO = 3 (AUTO)
%else
vid_auto	db 0
%endif
	align 4
nvs_type	dd 0
nvs_val		dd 0
nvs_len		dd 0
udma_timing	db 0C4h, 0C5h, 0C6h		; MCPX UDMA 3, 4, 5
		db 0, 0, 0, 0
;------------------------------
options:		; ****** options (fixed at compile time)
	dd	FAN_SPEED, TRAY_VAL, NKP_LED_COLOR, ALTDASH_LED_COLOR
	dd	0, VID_SET, FF_VAL, 0
	dd	0,0,0,0
	times   64-$+options db 0
;------------------------------
DB1:	db	DASHBOARD_PATH		; (nkpatcher.ini DASH can replace it)
	times   CFG_DASH_MAX-$+DB1 db 0
;------------------------------
DB2:	db	DB_PATH2
	times   80-$+DB2 db 0
;------------------------------
DB3:	db	DB_PATH3
	times   80-$+DB3 db 0
;------------------------------
DB4:	db	OPEN_PATH		; (nkpatcher.ini DASH_DUALBOOT can replace it)
	times   CFG_DASH_MAX-$+DB4 db 0
;------------------------------
DB5:	db	OPEN_PATH2
	times   80-$+DB5 db 0
;------------------------------
DB6:	db	OPEN_PATH3
	times   80-$+DB6 db 0
;------------------------------
	align   4
;------------------------------
;-------------------------------------------------------------------------------------------
rescuedash1:	db	RESCUE_DASH1,0,0
rescuedash2:	db	RESCUE_DASH2,0,0
rescuedash3:	db	RESCUE_DASH3,0,0
;-----------
;	original Microsoft BIOS: CRC32 of the 1 MB flash (see bios_check)
;	(256 KB BIOS are mirrored 4 times in the 1 MB)
;-----------
	align	4
ms_bios_crc:	dd	032A9ECB6h	; 3944
		dd	00D6FC88Fh	; 4034
		dd	049D8055Ah	; 4132
		dd	0CCB97A84h	; 4627
		dd	03F30863Ah	; 4817
		dd	08534A581h	; 5101
		dd	0D30C37BDh	; 5530
		dd	006B8F520h	; 5713
		dd	0B486FCBDh	; 5838
		dd	0		; end of list
hack_dash_list:	dd	DB1, DB2, DB3, rescuedash1, rescuedash2, rescuedash3, 0
hack_open_list:	dd	DB4, DB5, DB6, DB1, DB2, DB3, rescuedash1, rescuedash2, rescuedash3, 0
;-----------
%ifdef	CLOCK_MIN
clockmin_fields:	dw CLOCK_MIN_YEAR	; Year
		dw CLOCK_MIN_MONTH	; Month
		dw CLOCK_MIN_DAY	; Day
		dw 0		; Hour
		dw 0		; Minute
		dw 0		; Second
		dw 0		; Milliseconds
		dw 0		; Weekday (ignored)
%endif
;--------------------------------------------------------------------------------------------
infofilestr:	db DRIVE_E,'debug.bin',0   	; E:\debug.bin
infofile 	dd $-infofilestr-1,0,0,0 ; < space for handle 
;-----------
;;; --------------------------------------------------------------------------
tray_data1	dd 0		; put tray data here 
;-------------------------------------------
