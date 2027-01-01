;;;
;;; gamepatch.asm - small patches applied in memory to some games
;;;
;;; NKPatcher 1.2 - soilengreen and Claude (Anthropic) 2026-2027
;;;
;;; Installed when GAME_PATCHES is defined (U06: with any VIDEO value).
;;; Version U04: games marked GPF_NOFORCE are not forced.
;;; Version U05: an entry can have length 0 (only flags).
;;; Version U06: GPF_NOFORCE also hides the 480p flag of the EEPROM from the
;;; game: ExQueryNonVolatileSetting is redirected to patchnvs, which takes
;;; bit 00080000h (XC_VIDEO_FLAGS_HDTV_480p) out of the value of index 8
;;; (XC_VIDEO) while gp_noforce = 1. The EEPROM is not changed. Kung Fu
;;; Chaos with 480p ticked in the MS dashboard looks bad in 480i (v1.3 and
;;; v1.6); without the tick it looks fine: now it never sees the tick.
;;;
;;; Version U09: GPF_FULLMODE (idea taken from Cerbios 2.4.2). When
;;; AvSetDisplayMode is asked for the mode that is already set, the kernel
;;; takes a short way: it only changes pitch, format and frame buffer and
;;; does not program the video encoder again. Kung Fu Chaos asks twice for
;;; the same mode (the second time with half the pitch, field rendering)
;;; and with the short way the picture is corrupt (NTSC, PAL, 480p or not).
;;; Cerbios 2.4.2 does not take the short way on the third AvSetDisplayMode
;;; call. NKPatcher: the export AvSetDisplayMode goes to patchav, which,
;;; while a GPF_FULLMODE game runs, clears the "current mode" of the kernel
;;; (found in AvSetDisplayMode: C1 E8 03 39 1D = shr eax,3 / cmp [x],ebx;
;;; 8003B4ACh in 5101) so the mode is always set in full.
;;;
;;; Version U10: GPF_FIELD (also taken from Cerbios 2.4.2). A game that
;;; draws by fields asks AvSendTVEncoderOption, option 15, which field is
;;; being shown. The retail kernel reads it from port 80C0h (bit 5) with
;;; any encoder; Cerbios asks the encoder itself: Conexant (SMBus 8Ah)
;;; register 6, bit 0; Xcalibur (E0h) answers 2 (not known); Focus does
;;; not answer. NKPatcher does the same while a GPF_FIELD game runs (the
;;; encoder is found by asking it on the SMBus). Other options, or other
;;; games: the kernel as always.
;;;
;;; Version U11: with GPF_FIELD, after AvSetDisplayMode sets a standard
;;; definition mode on a Conexant console, NV2A registers 680680h and
;;; 680684h get the values of Cerbios 2.4.2 (C6ED0h and 20Dh = 525 lines;
;;; the retail kernel writes 610h and 1). Found running both kernels in an
;;; emulator: for these modes it is the only difference in what they write
;;; to the hardware (273 writes); with 480p / 720p there is none.
;;;
;;; Version U25: REPEATMODE (nkpatcher.ini, REPEAT_MODE in config.inc, 1 by
;;; default). On a v1.6 some games in 480p (16 bit: Serious Sam, Fable, Panzer
;;; Dragoon Orta...) show a scrambled picture when they are started from a
;;; dashboard, and look right after an IGR back to the game. The only
;;; difference is the kernel: from the dashboard AvSetDisplayMode changes
;;; the mode in full; after the IGR the mode is the same and it takes the
;;; short way. With REPEATMODE = 1 patchav calls AvSetDisplayMode twice
;;; with the same values: the second call is the short way, like after the
;;; IGR. (Before: the "480p Game Loaders" of Rocky5, CDX / EvoX / PD1, that
;;; leave the same mode before the game.) Tested on a v1.6 with those three
;;; games, a 720p game and Kung Fu Chaos.
;;;
;;; How: the kernel export NtAllocateVirtualMemory is redirected to
;;; patchgame. Every game calls it when it starts (XAPI heap), before it sets
;;; up the video. patchgame looks at the Title ID of the XBE loaded at
;;; 10000h and, if it is in gp_table and the original bytes are there,
;;; writes the new bytes (with CR0.WP off, the code pages can be read only).
;;; The files on the disk are never changed. Once patched the original bytes
;;; are not there any more, so nothing else is done.
;;;
;;; gp_table entry: dd Title ID, dd address, db length, db flags, 2 db 0,
;;;                 old bytes (length), new bytes (length). End: dd 0.
;;;
;;; flags bit 0 (GPF_NOFORCE): while this game runs NKPatcher does not force
;;; progressive video, the game chooses the mode by itself. patchgame keeps gp_noforce = 1 while the XBE at 10000h is one
;;; of these games and 0 with any other XBE; patchvideoprogr checks it.
;;; flags bit 1 (GPF_FULLMODE): gp_fullmode = 1 while this game runs.
;;; flags bit 2 (GPF_FIELD): gp_field = 1 while this game runs.
;;;
;;; NASM 0.98: every conditional jump has short/near.
;;;

%define GPF_NOFORCE	1
%define GPF_FULLMODE	2
%define GPF_FIELD	4
%define GP_FIELD_LOGS	8

%ifndef GAME_PATCHES
%undef GAME_DEBUG
%endif
%define GP_LOG_MAX	400

%ifdef GAME_PATCHES
%define GAMEPATCH_SIZE	(patchgame_end-patchgame)
%else
%define GAMEPATCH_SIZE	0
%endif

	CODE_SECTION

%ifdef GAME_PATCHES
installgamepatch:
	pushad
	mov	edi,[expd_space]
	mov	edx,[memdiff]
	mov	ebx,[kexports]

	;; patchvideoprogr reads gp_noforce. U19: it is already copied (the
	;; game patches go after the video patches): write the address in the
	;; copy, if there is one.
	mov	ecx,[vp_copy]
	jecxz	.novp
	lea	eax,[edi+gp_noforce-patchgame]
	mov	[ecx+edx+patchvideoprogr.noforce+2-patchvideoprogr],eax
.novp:

	;; our call to MmIsAddressValid
	mov	eax,[ebx+edx+KERNEL_EXPORTS.MmIsAddressValid]
	add	eax,80010000h
	setcalljmptarget eax, patchgame, patchgame.var_MmIsAddressValid, edi

	;; jump back to the real NtAllocateVirtualMemory
	mov	eax,[ebx+edx+KERNEL_EXPORTS.NtAllocateVirtualMemory]
	add	eax,80010000h
	setcalljmptarget eax, patchgame, patchgame.var_jback, edi

	;; the "current mode" of the kernel, in AvSetDisplayMode
	;; U35: shr eax,3 / cmp [x],reg with any register (5101: ebx,
	;; 39 1D; 5838: ecx, 39 0D). Before only ebx: on 5838 it was not
	;; found and GPF_FULLMODE did nothing.
	mov	esi,[ebx+edx+KERNEL_EXPORTS.AvSetDisplayMode]
	add	esi,80010000h
	add	esi,edx
	mov	ecx,100h
.scan:	cmp	dword [esi],3903E8C1h	; shr eax,3 / cmp [x],reg
	jne	short .nxt
	mov	al,[esi+4]
	and	al,0C7h
	cmp	al,05h			; ModRM: [disp32], any register
	jne	short .nxt
	mov	eax,[esi+5]
	mov	[gp_avcur],eax		; (copied with patchgame below)
	jmp	short .found
.nxt:	inc	esi
	dec	ecx
	jnz	short .scan
.found:
	;; AvSetDisplayMode: the games call patchav first
	mov	eax,[ebx+edx+KERNEL_EXPORTS.AvSetDisplayMode]
	add	eax,80010000h
	setcalljmptarget eax, patchgame, patchav.var_avreal, edi
	mov	eax,[ebx+edx+KERNEL_EXPORTS.AvSetDisplayMode]
	add	eax,80010000h
	setcalljmptarget eax, patchgame, patchav.var_avreal2, edi
	lea	eax,[edi+patchav-patchgame-80010000h]
	mov	[ebx+edx+KERNEL_EXPORTS.AvSetDisplayMode],eax

	;; AvSendTVEncoderOption: the games call patchopt first
	mov	eax,[ebx+edx+KERNEL_EXPORTS.HalReadSMBusValue]
	add	eax,80010000h
	setcalljmptarget eax, patchgame, gpsmbr.var_HalReadSMBusValue, edi
	mov	eax,[ebx+edx+KERNEL_EXPORTS.AvSendTVEncoderOption]
	add	eax,80010000h
	setcalljmptarget eax, patchgame, patchopt.var_optreal, edi
	lea	eax,[edi+patchopt-patchgame-80010000h]
	mov	[ebx+edx+KERNEL_EXPORTS.AvSendTVEncoderOption],eax

	;; jump back to the real ExQueryNonVolatileSetting
	mov	eax,[ebx+edx+KERNEL_EXPORTS.ExQueryNonVolatileSetting]
	add	eax,80010000h
	setcalljmptarget eax, patchgame, patchnvs.var_nvsreal, edi

%ifdef GAME_DEBUG
	;; imports of the log and the LED
	mov	eax,[ebx+edx+KERNEL_EXPORTS.KeGetCurrentIrql]
	add	eax,80010000h
	setcalljmptarget eax, patchgame, gpirql.var_KeGetCurrentIrql, edi
	mov	eax,[ebx+edx+KERNEL_EXPORTS.HalWriteSMBusValue]
	add	eax,80010000h
	setcalljmptarget eax, patchgame, gpsmb.var_HalWriteSMBusValue, edi
	mov	eax,[ebx+edx+KERNEL_EXPORTS.NtCreateFile]
	add	eax,80010000h
	setcalljmptarget eax, patchgame, gplog.var_NtCreateFile, edi
	mov	eax,[ebx+edx+KERNEL_EXPORTS.NtQueryInformationFile]
	add	eax,80010000h
	setcalljmptarget eax, patchgame, gplog.var_NtQueryInformationFile, edi
	mov	eax,[ebx+edx+KERNEL_EXPORTS.NtWriteFile]
	add	eax,80010000h
	setcalljmptarget eax, patchgame, gplog.var_NtWriteFile, edi
	mov	eax,[ebx+edx+KERNEL_EXPORTS.NtClose]
	add	eax,80010000h
	setcalljmptarget eax, patchgame, gplog.var_NtClose, edi
%endif

	;; the games now call patchgame and patchnvs first
	lea	eax,[edi-80010000h]
	mov	[ebx+edx+KERNEL_EXPORTS.NtAllocateVirtualMemory],eax
	lea	eax,[edi+patchnvs-patchgame-80010000h]
	mov	[ebx+edx+KERNEL_EXPORTS.ExQueryNonVolatileSetting],eax

	mov	esi,patchgame
	mov	ecx,GAMEPATCH_SIZE
	add	edi,edx
	rep	movsb
	sub	edi,edx
	mov	[expd_space],edi
	popad
	ret
%endif

	DATA_SECTION

%ifdef GAME_PATCHES
patchgame:
	pushfd
	pushad
	cld
	xor	ebp,ebp			; EBP = flags of this game (GPF_*)
	xor	edx,edx			; EDX = Title ID (0 = none)
	mov	eax,10118h		; XBE header: certificate address
	call	.valid
	jz	near .out
	mov	esi,[10118h]
	lea	eax,[esi+8]		; certificate: Title ID
	call	.valid
	jz	near .out
	mov	edx,[esi+8]		; EDX = Title ID
	call	.pc
.pc:	pop	ebx
	add	ebx,gp_table-.pc	; EBX = gp_table (copied with the code)

.next:	mov	ecx,[ebx]
	jecxz	.out			; end of the table
	cmp	ecx,edx
	jne	short .skip		; another game
	movzx	eax,byte [ebx+9]
	or	ebp,eax			; flags of this game
	mov	eax,[ebx+4]
	call	.valid
	jz	short .skip
	movzx	ecx,byte [ebx+8]	; length
	jecxz	.skip			; flags only, no bytes to patch
	mov	edi,[ebx+4]
	lea	esi,[ebx+12]		; original bytes
	repe	cmpsb
	jne	short .skip		; not there (patched or another version)
	movzx	ecx,byte [ebx+8]
	mov	edi,[ebx+4]
	lea	esi,[ebx+12+ecx]	; new bytes
	cli
	mov	eax,cr0
	push	eax
	and	eax,0FFFEFFFFh		; CR0.WP = 0
	mov	cr0,eax
	rep	movsb
	pop	eax
	mov	cr0,eax			; (interrupts back with popfd)
.skip:	movzx	ecx,byte [ebx+8]
	lea	ebx,[ebx+12+ecx*2]
	jmp	short .next

.out:	call	.pc2
.pc2:	pop	ebx
%ifdef GAME_DEBUG
	cmp	[ebx+gp_last_title-.pc2],edx
	je	short .nolog
	mov	[ebx+gp_last_title-.pc2],edx
	push	byte 0
	push	ebp
	push	edx
	push	byte gp_msgs.game-gp_msgs
	call	gplog			; another XBE: Title ID, no force
.nolog:
%endif
	mov	eax,ebp			; AL = gp_noforce, AH = gp_fullmode,
	and	eax,GPF_NOFORCE		; byte 2 = gp_field
	test	ebp,GPF_FULLMODE
	jz	short .nofm
	mov	ah,1
.nofm:	test	ebp,GPF_FIELD
	jz	short .nofi
	or	eax,10000h
.nofi:	cmp	[ebx+gp_noforce-.pc2],eax
	je	near .same		; nothing to change (almost always)
%ifdef GAME_DEBUG
	test	eax,eax
	jz	short .noled
	push	dword 00FFh		; LED orange: a game of the table
	call	gpled
.noled:
%endif
	cli
	mov	ecx,cr0
	push	ecx
	and	ecx,0FFFEFFFFh		; CR0.WP = 0
	mov	cr0,ecx
	mov	[ebx+gp_noforce-.pc2],eax	; gp_noforce, gp_fullmode, gp_field
	pop	ecx
	mov	cr0,ecx
.same:	popad
	popfd
	VJMP	jback			; real NtAllocateVirtualMemory

;;;	eax = address -> ZF = 0 if it can be read (ECX, EDX preserved)
.valid:	push	ecx
	push	edx
	push	eax
	VCALL	MmIsAddressValid
	pop	edx
	pop	ecx
	test	al,al
	ret

;;; AvSendTVEncoderOption(RegisterBase, Option, Param, Result), stdcall.
;;; Option 15 (which field is shown) while a GPF_FIELD game runs: answered
;;; like Cerbios 2.4.2, asking the encoder. Anything else: the kernel.
patchopt:
	cmp	dword [esp+8],15
	jne	near .real
	pushad
	call	.pc
.pc:	pop	ebx
	cmp	byte [ebx+gp_field-.pc],0
	je	near .notmine
	mov	edi,[esp+32+16]		; Result
	push	byte 0			; [ebp] = value read
	mov	ebp,esp
	push	ebp
	push	byte 0			; byte
	push	byte 6			; register 6
	push	dword 8Ah		; Conexant
	call	gpsmbr
	test	eax,eax
	jl	short .notcx
	mov	ecx,8Ah
	mov	eax,[ebp]
	and	eax,1			; field
	jmp	short .write
.notcx:	push	ebp
	push	byte 0
	push	byte 0
	push	dword 0E0h		; Xcalibur
	call	gpsmbr
	test	eax,eax
	jl	short .focus
	mov	ecx,0E0h
	mov	eax,2			; not known
.write:	test	edi,edi
	jz	short .done
	mov	[edi],eax
	jmp	short .done
.focus:	xor	ecx,ecx			; no answer (Focus)
	or	eax,byte -1
.done:
%ifdef GAME_DEBUG
	cmp	dword [ebx+gp_field_logs-.pc],GP_FIELD_LOGS
	jae	short .nolog
	inc	dword [ebx+gp_field_logs-.pc]
	push	byte 0
	push	eax
	push	ecx
	push	dword gp_msgs.field-gp_msgs
	call	gplog			; encoder, answer
.nolog:
%endif
	pop	eax			; [ebp]
	popad
	ret	16
.notmine:
	popad
.real:	VJMP	optreal

;;; gpsmbr: HalReadSMBusValue (stdcall, 4 args)
gpsmbr:
	VJMP	HalReadSMBusValue

;;; ExQueryNonVolatileSetting(ValueIndex, Type, Value, ValueLength,
;;; ResultLength), stdcall. The real one first, then with gp_noforce = 1
;;; the 480p flag is taken out of XC_VIDEO (8).
patchnvs:
	push	ebp
	mov	ebp,esp
	push	dword [ebp+24]
	push	dword [ebp+20]
	push	dword [ebp+16]
	push	dword [ebp+12]
	push	dword [ebp+8]
	VCALL	nvsreal
	test	eax,eax
	jl	short .ret		; error
	cmp	dword [ebp+8],8		; XC_VIDEO
	jne	short .ret
	cmp	dword [ebp+20],4
	jb	short .ret
	push	ebx
	push	esi
	mov	esi,[ebp+16]
	mov	ebx,[esi]		; EBX = value read
	call	.pc
.pc:	pop	ecx
	movzx	edx,byte [ecx+gp_noforce-.pc]
	test	edx,edx
	jz	short .log
	and	dword [esi],0FFF7FFFFh	; no XC_VIDEO_FLAGS_HDTV_480p
%ifdef GAME_DEBUG
	test	ebx,00080000h
	jz	short .log
	push	dword 00F0h		; LED red: 480p tick hidden (GPF_NOFORCE)
	call	gpled
%endif
.log:
%ifdef GAME_DEBUG
	push	edx
	push	dword [esi]
	push	ebx
	push	byte gp_msgs.nvs-gp_msgs
	call	gplog
%endif
	pop	esi
	pop	ebx
.ret:	pop	ebp
	ret	20

;;; AvSetDisplayMode(RegisterBase, Step, Mode, Format, Pitch, FrameBuffer)
;;; called by a game. With gp_fullmode = 1 the "current mode" of the kernel
;;; is cleared, so the mode is set in full. Then the real one (with the
;;; forced progressive of NKPatcher, if installed). GAME_DEBUG: log.
patchav:
	push	ebp
	mov	ebp,esp
	push	eax
	push	ecx
	call	.pc0
.pc0:	pop	ecx
	cmp	byte [ecx+gp_fullmode-.pc0],0
	je	short .go
	mov	eax,[ecx+gp_avcur-.pc0]
	test	eax,eax
	jz	short .go		; not found in this kernel
%ifdef GAME_DEBUG
	push	byte 0
	push	dword [eax]
	push	eax
	push	dword gp_msgs.full-gp_msgs
	call	gplog			; address, mode it had
	push	dword 00F0h		; LED red: mode set in full
	call	gpled
%endif
	and	dword [eax],byte 0	; no "same mode" short way
.go:	pop	ecx
	pop	eax
%ifdef GAME_DEBUG
	push	dword [ebp+20]		; Format
	push	dword [ebp+16]		; Mode
	push	dword [ebp+12]		; Step
	push	byte gp_msgs.av-gp_msgs
	call	gplog
	call	.pc
.pc:	pop	eax
	movzx	eax,byte [eax+gp_noforce-.pc]
	push	eax
	push	dword [ebp+28]		; FrameBuffer
	push	dword [ebp+24]		; Pitch
	push	byte gp_msgs.av2-gp_msgs
	call	gplog
%endif
	push	dword [ebp+28]		; the real AvSetDisplayMode
	push	dword [ebp+24]
	push	dword [ebp+20]
	push	dword [ebp+16]
	push	dword [ebp+12]
	push	dword [ebp+8]
	VCALL	avreal
	;; U25: REPEATMODE = 1, the same call again: "same mode", the short way
	;; of the kernel (the scrambled picture of some 480p games on a v1.6).
	call	.pc3
.pc3:	pop	ecx
	cmp	byte [ecx+gp_repeat-.pc3],0
	je	short .norep
%ifdef GAME_DEBUG
	push	byte 0
	push	dword [ebp+20]		; Format
	push	dword [ebp+16]		; Mode
	push	dword gp_msgs.rep-gp_msgs
	call	gplog
%endif
	push	dword [ebp+28]
	push	dword [ebp+24]
	push	dword [ebp+20]
	push	dword [ebp+16]
	push	dword [ebp+12]
	push	dword [ebp+8]
	VCALL	avreal2
.norep:	push	eax			; (its result)
	push	ebx
	push	ecx
	push	edx
	call	.pc1
.pc1:	pop	ebx
	cmp	byte [ebx+gp_field-.pc1],0
	je	short .ret		; not a GPF_FIELD game
	mov	eax,[ebp+16]		; mode asked for
	mov	ecx,[ebx+gp_avcur-.pc1]
	test	ecx,ecx
	jz	short .mode
	mov	eax,[ecx]		; mode really set (forced 480p too)
.mode:	test	eax,eax
	js	short .ret		; HDTV mode: nothing
	push	byte 0			; [esp] = value read
	mov	ecx,esp
	push	ecx
	push	byte 0
	push	byte 6
	push	dword 8Ah		; Conexant?
	call	gpsmbr
	pop	ecx
	test	eax,eax
	jl	short .ret		; not a Conexant
	mov	ecx,[ebp+8]		; RegisterBase
	test	ecx,ecx
	jnz	short .base
	mov	ecx,0FD000000h
.base:	mov	dword [ecx+680680h],0C6ED0h	; values of Cerbios 2.4.2
	mov	dword [ecx+680684h],20Dh	; (retail: 610h, 1)
%ifdef GAME_DEBUG
	push	byte 0
	push	dword 20Dh
	push	dword 0C6ED0h
	push	dword gp_msgs.ramdac-gp_msgs
	call	gplog
%endif
.ret:	pop	edx
	pop	ecx
	pop	ebx
	pop	eax
	pop	ebp
	ret	24

%ifdef GAME_DEBUG

;;; gpirql: AL = current IRQL
gpirql:
	VCALL	KeGetCurrentIrql
	ret

;;; gpsmb: HalWriteSMBusValue (stdcall, 4 args)
gpsmb:
	VJMP	HalWriteSMBusValue

;;; gpled(color): sets the LED (only at IRQL < 2). All registers kept.
gpled:
	pushfd
	pushad
	call	gpirql
	cmp	al,2
	jae	short .x
	push	dword [esp+40]		; color
	push	byte 0
	push	byte 8			; LED sequence
	push	byte 20h		; PIC
	call	gpsmb
	push	byte 1
	push	byte 0
	push	byte 7			; LED mode: custom
	push	byte 20h
	call	gpsmb
.x:	popad
	popfd
	ret	4

;;; gplog(message, v1, v2, v3): adds "[irql] message v1 v2 v3" to the log
;;; file (only at IRQL < 2, at most GP_LOG_MAX lines). All registers kept.
GPL_INFO_SIZE	equ 56			; FILE_NETWORK_OPEN_INFORMATION
GPL_INFO_EOF	equ 40			; .EndOfFile
gplog:
.irql		equ 0-4
.len		equ .irql-4
.iosb		equ .len-8
.handle		equ .iosb-4
.boff		equ .handle-8
.info		equ .boff-GPL_INFO_SIZE
.line		equ .info-128
.local_size	equ -.line
	pushfd
	pushad
	mov	ebp,esp
	sub	esp,.local_size
	call	.pc
.pc:	pop	ebx			; EBX = address of .pc
	call	gpirql
	movzx	eax,al
	mov	[ebp + .irql],eax
	cmp	eax,byte 2
	jae	near .exit		; files can't be used here
	lea	esi,[ebx + (gp_log_lines - .pc)]
	cmp	dword [esi],GP_LOG_MAX
	jae	near .exit
	inc	dword [esi]

	lea	edi,[ebp + .line]
	cld
	mov	al,'['
	stosb
	mov	eax,[ebp + .irql]
	add	al,'0'
	stosb
	mov	ax,'] '
	stosw
	mov	esi,[ebp+40]
	lea	esi,[ebx + esi + (gp_msgs - .pc)]
.copy:	lodsb
	test	al,al
	jz	short .copied
	stosb
	jmp	short .copy
.copied:
	mov	eax,[ebp+44]
	call	.hex
	mov	eax,[ebp+48]
	call	.hex
	mov	eax,[ebp+52]
	call	.hex
	mov	ax,0A0Dh
	stosw
	lea	eax,[ebp + .line]
	sub	edi,eax
	mov	[ebp + .len],edi

	lea	eax,[ebx + (gp_log_path - .pc)]
	push	eax			; OBJECT_STRING.Buffer
	push	dword GP_LOG_PATH_LEN | ((GP_LOG_PATH_LEN+1) << 16)
	mov	esi,esp
	push	byte 40h
	push	esi
	push	byte 0
	mov	edx,esp
	push	byte 60h		; SYNCHRONOUS_IO_NONALERT | NON_DIRECTORY
	push	byte 3			; FILE_OPEN_IF
	push	byte 3			; share read/write
	push	dword 80h		; FILE_ATTRIBUTE_NORMAL
	push	byte 0
	lea	eax,[ebp + .iosb]
	push	eax
	push	edx
	push	dword 00100082h		; SYNCHRONIZE|READ_ATTRIBUTES|WRITE_DATA
	lea	eax,[ebp + .handle]
	push	eax
	VCALL	NtCreateFile
	add	esp,byte 20
	test	eax,eax
	jl	near .exit

	push	byte 34			; FileNetworkOpenInformation
	push	byte GPL_INFO_SIZE
	lea	eax,[ebp + .info]
	push	eax
	lea	eax,[ebp + .iosb]
	push	eax
	push	dword [ebp + .handle]
	VCALL	NtQueryInformationFile
	test	eax,eax
	jl	short .close

	mov	eax,[ebp + .info + GPL_INFO_EOF]
	mov	[ebp + .boff],eax
	mov	eax,[ebp + .info + GPL_INFO_EOF+4]
	mov	[ebp + .boff+4],eax
	lea	eax,[ebp + .boff]
	push	eax			; ByteOffset = end of file
	push	dword [ebp + .len]
	lea	eax,[ebp + .line]
	push	eax
	lea	eax,[ebp + .iosb]
	push	eax
	push	byte 0
	push	byte 0
	push	byte 0
	push	dword [ebp + .handle]
	VCALL	NtWriteFile

.close:	push	dword [ebp + .handle]
	VCALL	NtClose

.exit:	mov	esp,ebp
	popad
	popfd
	ret	16

;;;	eax -> ' ' + 8 hex digits at edi
.hex:	push	ecx
	mov	ecx,eax
	mov	al,' '
	stosb
	mov	edx,8
.h1:	rol	ecx,4
	mov	al,cl
	and	al,0Fh
	add	al,'0'
	cmp	al,'9'
	jbe	short .h2
	add	al,7
.h2:	stosb
	dec	edx
	jnz	short .h1
	pop	ecx
	ret

	align	4
gp_log_lines:	dd 0
gp_last_title:	dd 0
gp_log_path:	db NKP12_DIR,GAME_LOG_FILE
GP_LOG_PATH_LEN	equ $-gp_log_path
		db 0
gp_msgs:
.game	db '---- XBE (Title ID, flags GPF, -)',0
.nvs	db 'XC_VIDEO (leido, devuelto, no forzar)',0
.av	db 'AvSetDisplayMode (Step, Mode, Format)',0
.av2	db '                 (Pitch, FrameBuffer, no forzar)',0
.full	db 'modo completo (direccion modo actual, modo que tenia, -)',0
.field	db 'campo, opcion 15 (chip 8A/E0/0, respuesta, -)',0
.rep	db 'REPEATMODE: otra vez (Mode, Format, -)',0
.ramdac	db 'NV2A 680680/680684 como Cerbios (valor, valor, -)',0
		align 4
gp_field_logs:	dd 0
%endif

	align	4
gp_avcur:
	dd	0			; "current mode" of the kernel (0 = none)
gp_noforce:
	db	0			; 1 = do not force progressive video
gp_fullmode:
	db	0			; 1 = always set the video mode in full
gp_field:
	db	0			; 1 = option 15 answered like Cerbios
	db	0			; (gp_noforce..here is one dword)
gp_repeat:
	db	REPEAT_MODE		; U25: 1 = AvSetDisplayMode twice (REPEATMODE)
	db	0, 0, 0

	align	4
gp_table:
	;; Kung Fu Chaos (NTSC, 4D530031): it asks AvSetDisplayMode twice for
	;; the same mode (the second time with half the pitch, field
	;; rendering); with the "same mode" short way of the kernel the picture
	;; is corrupt. U09: GPF_FULLMODE (like Cerbios 2.4.2), forced to 480p
	;; like the other games. (U05-U08: GPF_NOFORCE, 480i.)
	;; U10: also GPF_FIELD (which field is shown, like Cerbios 2.4.2).
	;; U13: entry removed. U16: the real cause of the corrupt picture was
	;; the flicker filter left always on (nkp_top.asm). U17: GPF_NOFORCE
	;; again: in any forced 480p (NKPatcher, M8+...) the field rendering
	;; shows ghosting, so it is not forced and stays in 480i (it also does
	;; not see the 480p tick of the MS dashboard).
	;; U27-U30 tests: with the picture forced to 480p the fights showed
	;; ghosting (half pitch) or half a screen (whole pitch). U31: FIXED.
	;; When a fight starts the game calls its "field mode" function
	;; (0C6E30h): D3D Reset with a 640x240 back buffer and the FIELD present
	;; flag (its D3D then halves the pitch for AvSetDisplayMode). Its two
	;; calls (15DF0Fh, 15DF69h) now call the "frame mode" function (0C6C30h,
	;; 640x480, no FIELD), the one the game uses for the menus: it draws
	;; whole frames all the time. Forced: 480p all the time. Not forced:
	;; 480i, well too. GPF_NOFORCE taken out.
	;; Old: mov esi,[38DA6Ch] / call 0C6E30h
	;; New: push dword [38DA6Ch] / call 0C6C30h (its argument is on the stack)
	dd	4D530031h, 15DF0Fh
	db	11, 0, 0, 0
	db	8Bh,35h,6Ch,0DAh,38h,0, 0E8h,16h,8Fh,0F6h,0FFh
	db	0FFh,35h,6Ch,0DAh,38h,0, 0E8h,16h,8Dh,0F6h,0FFh
	dd	4D530031h, 15DF69h
	db	11, 0, 0, 0
	db	8Bh,35h,6Ch,0DAh,38h,0, 0E8h,0BCh,8Eh,0F6h,0FFh
	db	0FFh,35h,6Ch,0DAh,38h,0, 0E8h,0BCh,8Ch,0F6h,0FFh
	;; U33: 0C652Dh, the video setup made when the game starts: the
	;; INTERLACED flag (20h) taken out (the byte of the old default.xbe
	;; patch, also Sifaw99's first site; U03-U04, removed in U05 because
	;; without the fix above it only worked with Cerbios). Now the game
	;; chooses 480p by itself when 480p is enabled in the dashboard.
	;; Tested: forced -> 480p; not forced + 480p tick -> 480p; not forced,
	;; no 480p tick -> 480i. Always fine.
	dd	4D530031h, 0C652Dh
	db	8, 0, 0, 0
	db	0C7h,44h,24h,18h,20h,0,0,0
	db	0C7h,44h,24h,18h,0,0,0,0
	dd	0			; end of the table
patchgame_end:
%endif
