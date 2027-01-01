;;;
;;; ccidrv.asm - CCI (compressed ISO) support for the virtual DVD (CdRom1)
;;;
;;; NKPatcher 1.2 - soilengreen and Claude (Anthropic) 2026-2027
;;;
;;; Licensed under GNU General Public License version 2. See the file COPYING
;;; for details.
;;;
;;; Included by cdromimagedrv.asm inside cdrom_image_patch: this code is
;;; copied into kernel memory, so it only uses relative jumps and calls, and
;;; it has no absolute addresses.
;;;
;;; CCI layout (Repackinator / XboxToolkit by Team Resurgent, little endian):
;;;   +00 'CCIM'  +04 header size (32)  +08 uncompressed size (qword)
;;;   +10 index position (qword)        +18 block size (2048)
;;;   +1C version  +1D index alignment (shift)
;;;   index: sectors+1 dwords. Bits 0-30 << shift = position of the sector
;;;   in the file, bit 31 = LZ4 compressed. A sector whose stored size is not
;;;   2048 is compressed too. Compressed sector: 1 byte = number of padding
;;;   bytes at the end, then the LZ4 block, then the padding.
;;;   Big games are split in name.1.cci, name.2.cci... and every part is a
;;;   complete CCI with its own header and index (the loader passes each part
;;;   as a slice).
;;;
;;; The files are read through a second handle opened synchronous and without
;;; cache (like the ISO slices), so every read is aligned to 512 bytes.
;;;
;;; Written for NASM 0.98: every conditional jump has an explicit short/near.
;;;

CCI_BATCH		equ 16			; sectors decoded per file read
CCI_IDX_ENTRIES		equ 1024		; cached index entries
CCI_IDX_AREA		equ 5120		; CCI_IDX_ENTRIES*4 + alignment
CCI_DATA_AREA		equ CCI_BATCH*2048 + 1024
CCI_BUF_SIZE		equ CCI_IDX_AREA + CCI_DATA_AREA


;;; --------------------------------------------------------------------------
;;; cci_aread: synchronous read, aligned to 512 bytes
;;;	[esp+4]  = file handle (synchronous, no cache)
;;;	[esp+8]  = file position (low)
;;;	[esp+12] = file position (high)
;;;	[esp+16] = bytes wanted
;;;	[esp+20] = buffer (512 aligned, room for wanted + 1023 bytes)
;;;	returns eax = address of the wanted bytes inside the buffer, 0 = error
;;; --------------------------------------------------------------------------
cci_aread:
.iosb		equ 0-8
.boff		equ .iosb-8
.local_size	equ -.boff
	push	ebp
	mov	ebp,esp
	sub	esp,byte .local_size

	mov	eax,[ebp+0Ch]
	mov	edx,[ebp+10h]
	mov	ecx,eax
	and	ecx,511			; bytes before the wanted ones
	and	eax,~511
	mov	[ebp + .boff],eax
	mov	[ebp + .boff+4],edx
	mov	[ebp+0Ch],ecx		; keep it (position not needed anymore)
	mov	eax,[ebp+14h]
	add	eax,ecx
	add	eax,511
	and	eax,~511		; aligned length

	lea	edx,[ebp + .boff]
	push	edx			; ByteOffset
	push	eax			; Length
	push	dword [ebp+18h]		; Buffer
	lea	edx,[ebp + .iosb]
	push	edx			; IoStatusBlock
	push	byte 0			; ApcContext
	push	byte 0			; ApcRoutine
	push	byte 0			; Event
	push	dword [ebp+8]		; FileHandle
	VCALL	NtReadFile_1
	test	eax,eax
	jl	short .fail

	mov	eax,[ebp+0Ch]
	add	eax,[ebp+14h]
	cmp	[ebp + .iosb + IO_STATUS_BLOCK.Information],eax
	jb	short .fail		; file too short

	mov	eax,[ebp+18h]
	add	eax,[ebp+0Ch]
	leave
	ret	20

.fail:	xor	eax,eax
	leave
	ret	20


;;; --------------------------------------------------------------------------
;;; cci_probe: called by attach_virtual_disc for every slice
;;;	[esp+4]  = IMAGE_SLICE of this slice
;;;	[esp+8]  = OBJECT_STRING with the file name
;;;	[esp+12] = VIRTUAL_CDROM_EXTENSION
;;;	returns eax = 1 CCI (slice CCI fields filled, cci_handle open)
;;;	              0 not CCI (normal ISO slice)
;;;	             <0 broken CCI
;;; --------------------------------------------------------------------------
cci_probe:
.iosb		equ 0-8
.handle		equ .iosb-4
.local_size	equ -.handle
	push	ebp
	mov	ebp,esp
	sub	esp,byte .local_size
	push	ebx
	push	esi
	push	edi

	mov	edi,[ebp+8]
	and	dword [edi + IMAGE_SLICE.cci_handle],byte 0

;-------	buffer (shared by all slices, freed again if no slice is CCI)
	mov	ebx,[ebp+10h]
	cmp	dword [ebx + VIRTUAL_CDROM_EXTENSION.cci_buf],byte 0
	jne	short .havebuf
	push	dword CCI_BUF_SIZE
	VCALL	ExAllocatePool_1
	mov	[ebx + VIRTUAL_CDROM_EXTENSION.cci_buf],eax
	test	eax,eax
	jz	near .notcci_noclose	; no memory: leave it as an ISO
.havebuf:

;-------	second handle: synchronous, no cache
	push	byte 40h		; OBJECT_ATTRIBUTES.Attributes
	push	dword [ebp+0Ch]		; OBJECT_ATTRIBUTES.ObjectName
	push	byte 0			; OBJECT_ATTRIBUTES.RootDirectory
	mov	edx,esp
	push	dword 868h		; NO_BUFFERING|SYNC_NONALERT|NON_DIR|RANDOM
	push	byte 1			; FILE_OPEN
	push	byte 1			; FILE_SHARE_READ
	push	byte 0
	push	byte 0
	lea	eax,[ebp + .iosb]
	push	eax
	push	edx
	push	dword 00100001h		; SYNCHRONIZE | FILE_READ_DATA
	lea	eax,[ebp + .handle]
	push	eax
	VCALL	NtCreateFile_1
	add	esp,byte 12
	CCILOG	open, eax, dword [ebp + .handle]
	test	eax,eax
	jl	near .notcci_noclose

;-------	header
	push	dword [ebx + VIRTUAL_CDROM_EXTENSION.cci_buf]
	push	byte 32
	push	byte 0
	push	byte 0
	push	dword [ebp + .handle]
	call	cci_aread
	CCILOG	hdr, eax, dword 0
	test	eax,eax
	jz	near .notcci
	mov	esi,eax
	CCILOG	magic, dword [esi], dword [esi+18h]
	cmp	dword [esi],4D494343h	; 'CCIM'
	jne	near .notcci

	cmp	dword [esi+04h],byte 32
	jne	near .bad		; header size
	cmp	dword [esi+18h],2048
	jne	near .bad		; block size
	movzx	ecx,byte [esi+1Dh]
	cmp	ecx,byte 16
	jae	near .bad		; index alignment
	mov	eax,[esi+08h]
	mov	edx,[esi+0Ch]
	shrd	eax,edx,11
	shr	edx,11
	jnz	near .bad		; too many sectors
	test	eax,eax
	jz	near .bad		; empty
	CCILOG	cci, eax, ecx
	CCILOG	index, dword [esi+10h], dword [esi+14h]

	mov	[edi + IMAGE_SLICE.cci_shift],ecx
	mov	[edi + IMAGE_SLICE.cci_sectors],eax
	mov	eax,[esi+10h]
	mov	[edi + IMAGE_SLICE.cci_index_off],eax
	mov	eax,[esi+14h]
	mov	[edi + IMAGE_SLICE.cci_index_off+4],eax
	mov	eax,[ebp + .handle]
	mov	[edi + IMAGE_SLICE.cci_handle],eax
	xor	eax,eax
	inc	eax
	jmp	short .exit

.bad:	CCILOG	bad, dword [esi+04h], dword [esi+18h]
	mov	esi,STATUS_INVALID_PARAMETER
	jmp	short .close
.notcci:
	xor	esi,esi
.close:	push	dword [ebp + .handle]
	VCALL	NtClose_1
	mov	eax,esi
	jmp	short .exit

.notcci_noclose:
	xor	eax,eax
.exit:	pop	edi
	pop	esi
	pop	ebx
	leave
	ret	12


;;; --------------------------------------------------------------------------
;;; cci_close_slice: closes the CCI handle of a slice
;;;	edi = IMAGE_SLICE (preserved, also ebx/esi/edi/ebp)
;;; --------------------------------------------------------------------------
cci_close_slice:
	mov	ecx,[edi + IMAGE_SLICE.cci_handle]
	jecxz	.exit
	and	dword [edi + IMAGE_SLICE.cci_handle],byte 0
	push	ecx
	VCALL	NtClose_1
.exit:	ret


;;; --------------------------------------------------------------------------
;;; cci_start_thread: starts the CCI thread the first time (U23)
;;;	ecx = our device object, edi = its VIRTUAL_CDROM_EXTENSION
;;;	all registers preserved. If the thread can't be made, reads stay
;;;	synchronous as before (cci_thread_ok = 0).
;;; --------------------------------------------------------------------------
cci_start_thread:
	pushad
	cmp	dword [edi + VIRTUAL_CDROM_EXTENSION.cci_thread_ok],byte 0
	jne	short .done
	mov	esi,ecx
	push	eax			; thread handle goes here
	mov	ebx,esp
	call	.pc
.pc:	pop	eax
	add	eax,cci_thread - .pc	; start routine (code is not at a fixed place)
	push	byte 0			; DebuggerThread
	push	esi			; StartContext = our device object
	push	eax			; StartRoutine
	push	byte 0			; ThreadId
	push	ebx			; ThreadHandle
	VCALL	PsCreateSystemThread_1
	CCILOG	thrd, eax, dword [ebx]
	test	eax,eax
	jl	short .fail
	push	dword [ebx]		; the handle is not needed
	VCALL	NtClose_1
	mov	dword [edi + VIRTUAL_CDROM_EXTENSION.cci_thread_ok],1
.fail:	pop	eax
.done:	popad
	ret


;;; --------------------------------------------------------------------------
;;; cci_thread: the CCI thread (U23). Takes the queued read IRPs one by one,
;;; reads and decodes them (cci_read, here at PASSIVE_LEVEL) and completes
;;; them, like the DVD drive does. Never ends.
;;;	[esp+4] = our device object
;;; --------------------------------------------------------------------------
cci_thread:
	mov	esi,[esp+4]
	;; above the game threads (they are 15 at most), like a DVD drive
	mov	eax,[fs:28h]		; current thread (KPCR.PrcbData.CurrentThread)
	push	byte 16			; LOW_REALTIME_PRIORITY
	push	eax
	VCALL	KeSetPriorityThread_1

.wait:	mov	edx,[esi + DEVICE_OBJECT.DeviceExtension]
	lea	eax,[edx + VIRTUAL_CDROM_EXTENSION.cci_work_event]
	xor	ecx,ecx
	push	ecx			; Timeout
	push	ecx			; Alertable
	push	ecx			; WaitMode
	push	ecx			; WaitReason
	push	eax
	VCALL	KeWaitForSingleObject_1

.next:	mov	edx,[esi + DEVICE_OBJECT.DeviceExtension]
	pushfd
	cli
	mov	edi,[edx + VIRTUAL_CDROM_EXTENSION.cci_q_head]
	test	edi,edi
	jz	short .empty
	mov	eax,[edi + IRP.Tail + IRP_TAIL_OVERLAY.DriverContext+4]
	mov	[edx + VIRTUAL_CDROM_EXTENSION.cci_q_head],eax
	test	eax,eax
	jnz	short .got
	mov	[edx + VIRTUAL_CDROM_EXTENSION.cci_q_tail],eax
.got:	popfd

	push	edi
	push	esi
	call	cci_read		; read and decode (status in eax)
	CCILOG	ccird, eax, dword [edi + IRP.IoStatus + IO_STATUS_BLOCK.Information]
	mov	[edi + IRP.IoStatus + IO_STATUS_BLOCK.Status],eax
	mov	dl,0
	mov	ecx,edi
	VCALL	IofCompleteRequest_1
	mov	ecx,esi
	call	cdrom_image_decrease_user_count
	jmp	short .next

.empty:	popfd
	jmp	short .wait


;;; --------------------------------------------------------------------------
;;; cci_free_buf: frees the CCI buffer
;;;	eax = VIRTUAL_CDROM_EXTENSION (ebx/esi/edi/ebp preserved)
;;; --------------------------------------------------------------------------
cci_free_buf:
	and	dword [eax + VIRTUAL_CDROM_EXTENSION.cci_idx_slice],byte 0
	mov	ecx,[eax + VIRTUAL_CDROM_EXTENSION.cci_buf]
	jecxz	.exit
	and	dword [eax + VIRTUAL_CDROM_EXTENSION.cci_buf],byte 0
	push	ecx
	VCALL	ExFreePool_1
.exit:	ret


;;; --------------------------------------------------------------------------
;;; cci_read: read request on a CCI disc (done here, synchronous)
;;;	[esp+4] = our device object
;;;	[esp+8] = IRP
;;;	returns eax = status, IRP IoStatus.Information set
;;;	(the caller completes the IRP)
;;; --------------------------------------------------------------------------
cci_read:
.start		equ 0-8			; file position of the batch (qword)
.sector		equ .start-4		; next disc sector
.left		equ .sector-4		; sectors left
.dest		equ .left-4		; destination
.batch		equ .dest-4		; sectors left in this batch
.slice		equ .batch-4		; IMAGE_SLICE of the batch
.lsec		equ .slice-4		; sector inside the slice
.entries	equ .lsec-4		; index entry of the next sector
.data		equ .entries-4		; batch data inside the buffer
.status		equ .data-4
.length		equ .status-4
.cr0		equ .length-4		; CR0 saved while writing a sector
.efl		equ .cr0-4		; EFLAGS saved while writing a sector
.local_size	equ -.efl
	push	ebp
	mov	ebp,esp
	sub	esp,byte .local_size
	push	ebx
	push	esi
	push	edi

	mov	ebx,[ebp+8]
	mov	ebx,[ebx + DEVICE_OBJECT.DeviceExtension]
	;; EBX = our device extension
	mov	edi,[ebp+0Ch]
	mov	esi,[edi + IRP.Tail + IRP_TAIL_OVERLAY.CurrentStackLocation]

	and	dword [edi + IRP.IoStatus + IO_STATUS_BLOCK.Information],byte 0
	mov	dword [ebp + .status],STATUS_INVALID_PARAMETER
	inc	dword [ebx + VIRTUAL_CDROM_EXTENSION.cci_dbg_count]

;-------	whole sectors only
	mov	ecx,[esi + IO_STACK_LOCATION.Parameters + IOSL_PARAMETERS_READ.Length]
	mov	[ebp + .length],ecx
	mov	eax,[esi + IO_STACK_LOCATION.Parameters + IOSL_PARAMETERS_READ.ByteOffset]
	mov	edx,[esi + IO_STACK_LOCATION.Parameters + IOSL_PARAMETERS_READ.ByteOffset+4]
	test	eax,7FFh
	jnz	near .out
	test	ecx,7FFh
	jnz	near .out
	cmp	edx,7FFh
	ja	near .out
	shrd	eax,edx,11
	mov	[ebp + .sector],eax
	shr	ecx,11
	mov	[ebp + .left],ecx

;-------	destination (same rules as the ISO reads, no scatter/gather)
	mov	eax,[esi + IO_STACK_LOCATION.Parameters + IOSL_PARAMETERS_READ.offset]
	test	byte [esi + IO_STACK_LOCATION.Flags],80h
	jnz	short .setub
	add	eax,[edi + IRP.UserBuffer]
.setub:	mov	[ebp + .dest],eax
	CCISTEP	sd, eax, dword [edi + IRP.UserBuffer]

;-------	one CCI read at a time (shared buffer)
	lea	eax,[ebx + VIRTUAL_CDROM_EXTENSION.cci_lock]
	xor	ecx,ecx
	push	ecx			; Timeout
	push	ecx			; Alertable
	push	ecx			; WaitMode
	push	ecx			; WaitReason
	push	eax
	CCISTEP	s0, dword [ebp + .sector], dword [ebp + .left]
	VCALL	KeWaitForSingleObject_1
	CCISTEP	s1, eax, dword 0

.batch_loop:
	cmp	dword [ebp + .left],byte 0
	je	near .done

;-------	slice of the next sector
	mov	eax,[ebp + .sector]
	lea	esi,[ebx + VIRTUAL_CDROM_EXTENSION.slices]
	mov	ecx,[ebx + VIRTUAL_CDROM_EXTENSION.num_slices]
.find:	cmp	eax,[esi + IMAGE_SLICE.cci_sectors]
	jb	short .found
	sub	eax,[esi + IMAGE_SLICE.cci_sectors]
	add	esi,byte IMAGE_SLICE_size
	dec	ecx
	jnz	short .find
	jmp	near .unlock		; past the end (STATUS_INVALID_PARAMETER)
.found:
	mov	[ebp + .slice],esi
	mov	[ebp + .lsec],eax

;-------	batch = min(left, rest of the slice, CCI_BATCH)
	mov	ecx,[esi + IMAGE_SLICE.cci_sectors]
	sub	ecx,eax
	cmp	ecx,[ebp + .left]
	jbe	short .b1
	mov	ecx,[ebp + .left]
.b1:	cmp	ecx,byte CCI_BATCH
	jbe	short .b2
	mov	ecx,CCI_BATCH
.b2:	mov	[ebp + .batch],ecx

;-------	index entries lsec .. lsec+batch must be in the cache
	cmp	esi,[ebx + VIRTUAL_CDROM_EXTENSION.cci_idx_slice]
	jne	short .load
	cmp	eax,[ebx + VIRTUAL_CDROM_EXTENSION.cci_idx_base]
	jb	short .load
	lea	edx,[eax+ecx+1]
	mov	edi,[ebx + VIRTUAL_CDROM_EXTENSION.cci_idx_base]
	add	edi,[ebx + VIRTUAL_CDROM_EXTENSION.cci_idx_count]
	cmp	edx,edi
	jbe	near .idx_ok

.load:	and	dword [ebx + VIRTUAL_CDROM_EXTENSION.cci_idx_slice],byte 0
	mov	[ebx + VIRTUAL_CDROM_EXTENSION.cci_idx_base],eax
	mov	ecx,[esi + IMAGE_SLICE.cci_sectors]
	inc	ecx
	sub	ecx,eax			; entries left in the index
	cmp	ecx,CCI_IDX_ENTRIES
	jbe	short .icnt
	mov	ecx,CCI_IDX_ENTRIES
.icnt:	mov	[ebx + VIRTUAL_CDROM_EXTENSION.cci_idx_count],ecx
	xor	edx,edx
	shld	edx,eax,2
	shl	eax,2
	add	eax,[esi + IMAGE_SLICE.cci_index_off]
	adc	edx,[esi + IMAGE_SLICE.cci_index_off+4]
	shl	ecx,2
	CCISTEP	s2, eax, ecx
	push	dword [ebx + VIRTUAL_CDROM_EXTENSION.cci_buf] ; index area
	push	ecx
	push	edx
	push	eax
	push	dword [esi + IMAGE_SLICE.cci_handle]
	call	cci_aread
	CCISTEP	s3, eax, dword 0
	test	eax,eax
	jz	near .e1		; index read failed
	mov	[ebx + VIRTUAL_CDROM_EXTENSION.cci_idx_ptr],eax
	mov	[ebx + VIRTUAL_CDROM_EXTENSION.cci_idx_slice],esi
	mov	eax,[ebp + .lsec]

.idx_ok:
	sub	eax,[ebx + VIRTUAL_CDROM_EXTENSION.cci_idx_base]
	shl	eax,2
	add	eax,[ebx + VIRTUAL_CDROM_EXTENSION.cci_idx_ptr]
	mov	[ebp + .entries],eax

;-------	file range of the batch
	mov	edi,eax
	mov	eax,[edi]
	call	.epos
	mov	[ebp + .start],eax
	mov	[ebp + .start+4],edx
	mov	ecx,[ebp + .batch]
	mov	eax,[edi + 4*ecx]
	call	.epos
	sub	eax,[ebp + .start]
	sbb	edx,[ebp + .start+4]
	jnz	near .e2		; negative or huge
	test	eax,eax
	jz	near .e2
	cmp	eax,CCI_BATCH*2048
	ja	near .e2

	CCISTEP	s4, dword [ebp + .start], eax
	mov	ecx,[ebx + VIRTUAL_CDROM_EXTENSION.cci_buf]
	add	ecx,CCI_IDX_AREA	; data area
	push	ecx
	push	eax
	push	dword [ebp + .start+4]
	push	dword [ebp + .start]
	push	dword [esi + IMAGE_SLICE.cci_handle]
	call	cci_aread
	CCISTEP	s5, eax, dword 0
	test	eax,eax
	jz	near .e3		; data read failed
	mov	[ebp + .data],eax

;-------	decode the sectors of the batch
.sec_loop:
	mov	ecx,[ebp + .entries]
	mov	eax,[ecx]
	call	.epos
	sub	eax,[ebp + .start]
	push	eax			; offset of this sector in the data
	mov	ecx,[ebp + .entries]
	mov	eax,[ecx+4]
	call	.epos
	sub	eax,[ebp + .start]
	pop	edx
	sub	eax,edx			; stored size of this sector
	jbe	near .e4
	mov	ecx,eax
	add	edx,[ebp + .data]
	mov	edi,[ebp + .dest]

	;; The destination can be a file system cache page, which is read only
	;; for the CPU (the disk fills it by DMA). The sector is written with the
	;; CPU write protection (CR0.WP) off and interrupts off (.wp_off/.wp_on).

	mov	eax,[ebp + .entries]
	test	byte [eax+3],80h
	jnz	short .comp
	cmp	ecx,2048
	je	short .raw

.comp:	movzx	eax,byte [edx]		; padding at the end
	inc	eax
	sub	ecx,eax
	jbe	near .e5
	lea	esi,[edx+1]
	mov	edx,2048
	call	.wp_off
	call	lz4_decompress
	call	.wp_on
	cmp	eax,2048
	jne	near .e6		; LZ4 error
	jmp	short .next

.raw:	mov	esi,edx			; stored as is
	mov	ecx,2048/4
	call	.wp_off
	cld
	rep	movsd
	call	.wp_on

.next:
	add	dword [ebp + .dest],2048
	add	dword [ebp + .entries],byte 4
	inc	dword [ebp + .sector]
	dec	dword [ebp + .left]
	dec	dword [ebp + .batch]
	jnz	near .sec_loop
	CCISTEP	s6, dword [ebp + .sector], dword 0
	jmp	near .batch_loop

.done:	mov	edi,[ebp+0Ch]
	mov	eax,[ebp + .length]
	mov	[edi + IRP.IoStatus + IO_STATUS_BLOCK.Information],eax
	and	dword [ebp + .status],byte 0
	jmp	short .unlock

;;;	error codes (only used by the CCI_DEBUG_LOG log)
.e1:	mov	cl,1
	jmp	short .ioerr
.e2:	mov	cl,2
	jmp	short .ioerr
.e3:	mov	cl,3
	jmp	short .ioerr
.e4:	mov	cl,4
	jmp	short .ioerr
.e5:	mov	cl,5
	jmp	short .ioerr
.e6:	mov	cl,6
.ioerr:	and	dword [ebx + VIRTUAL_CDROM_EXTENSION.cci_idx_slice],byte 0
	mov	dword [ebp + .status],STATUS_IO_DEVICE_ERROR
%ifdef CCI_DEBUG_LOG
	movzx	ecx,cl
	CCILOG	ccierr, ecx, dword [ebp + .sector]
%endif

.unlock:
	lea	eax,[ebx + VIRTUAL_CDROM_EXTENSION.cci_lock]
	push	byte 0
	push	byte 0
	push	eax
	VCALL	KeSetEvent_1

.out:	mov	eax,[ebp + .status]
	pop	edi
	pop	esi
	pop	ebx
	leave
	ret	8

;;;	write protection off / on (all registers preserved, flags by .wp_on)
.wp_off:
	push	eax
	pushfd
	pop	eax
	mov	[ebp + .efl],eax
	cli
	mov	eax,cr0
	mov	[ebp + .cr0],eax
	and	eax,0FFFEFFFFh		; CR0.WP = 0
	mov	cr0,eax
	pop	eax
	ret

.wp_on:	push	eax
	mov	eax,[ebp + .cr0]
	mov	cr0,eax
	push	dword [ebp + .efl]
	popfd				; interrupts as they were
	pop	eax
	ret

;;;	eax = index entry -> edx:eax = file position (uses the batch slice)
.epos:	mov	ecx,[ebp + .slice]
	mov	ecx,[ecx + IMAGE_SLICE.cci_shift]
	and	eax,7FFFFFFFh
	xor	edx,edx
	shld	edx,eax,cl
	shl	eax,cl
	ret


%include "lz4dec.asm"


%ifdef CCI_DEBUG_LOG
;;; --------------------------------------------------------------------------
;;; cci_log: adds a line to the log file (CCI_DEBUG_LOG builds only)
;;;	[esp+4]  = message (offset from cci_msgs)
;;;	[esp+8]  = value 1, [esp+12] = value 2 (written in hex)
;;;	all registers and flags preserved. Nothing is written at IRQL >= 2.
;;; --------------------------------------------------------------------------
CCI_LOG_MAX		equ 400

cci_log:
.irql		equ 0-4
.len		equ .irql-4
.iosb		equ .len-8
.handle		equ .iosb-4
.boff		equ .handle-8
.info		equ .boff-FILE_NETWORK_OPEN_INFORMATION_size
.line		equ .info-128
.local_size	equ -.line
	pushfd
	pushad
	mov	ebp,esp
	sub	esp,.local_size
	call	.pc
.pc:	pop	ebx			; ebx = address of .pc

	VCALL	KeGetCurrentIrql_1
	movzx	eax,al
	mov	[ebp + .irql],eax
	cmp	eax,byte 2
	jae	near .exit		; files can't be used here

	lea	esi,[ebx + (cci_log_lines - cci_log.pc)]
	cmp	dword [esi],CCI_LOG_MAX
	jae	near .exit
	inc	dword [esi]

;-------	line: [irql] message value1 value2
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
	lea	esi,[ebx + esi + (cci_msgs - cci_log.pc)]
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
	mov	ax,0A0Dh
	stosw
	lea	eax,[ebp + .line]
	sub	edi,eax
	mov	[ebp + .len],edi

;-------	open (create if missing) and write at the end
	lea	eax,[ebx + (cci_log_path - cci_log.pc)]
	push	eax				; OBJECT_STRING.Buffer
	push	dword CCI_LOG_PATH_LEN | ((CCI_LOG_PATH_LEN+1) << 16)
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
	VCALL	NtCreateFile_1
	add	esp,byte 20
	test	eax,eax
	jl	near .exit

	push	byte FileNetworkOpenInformation
	push	byte FILE_NETWORK_OPEN_INFORMATION_size
	lea	eax,[ebp + .info]
	push	eax
	lea	eax,[ebp + .iosb]
	push	eax
	push	dword [ebp + .handle]
	VCALL	NtQueryInformationFile_1
	test	eax,eax
	jl	short .close

	mov	eax,[ebp + .info + FILE_NETWORK_OPEN_INFORMATION.EndOfFile]
	mov	[ebp + .boff],eax
	mov	eax,[ebp + .info + FILE_NETWORK_OPEN_INFORMATION.EndOfFile+4]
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
	VCALL	NtWriteFile_1

.close:	push	dword [ebp + .handle]
	VCALL	NtClose_1

.exit:	mov	esp,ebp
	popad
	popfd
	ret	12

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


align 4
cci_log_lines:	dd 0			; lines written (kept over quick reboots)

cci_log_path:	db NKP12_DIR,CCI_LOG_FILE
CCI_LOG_PATH_LEN	equ $-cci_log_path
		db 0

cci_msgs:
.boot	db '---- arranque: DVD virtual creado (devobj, -) ----',0
.attach	db 'montaje terminado (status, flags 1=montado 2=CCI)',0
.attach2 db '   trozos, tamano bajo',0
.detach	db 'desmontaje',0
.open	db 'cci: abrir 2o handle (status, handle)',0
.hdr	db 'cci: leer cabecera (direccion, 0 = error)',0
.magic	db 'cci: firma (4D494343 = CCIM, tamano bloque)',0
.cci	db 'cci: CCI correcto (sectores, alineacion)',0
.index	db 'cci: posicion indice (bajo, alto)',0
.bad	db 'cci: cabecera CCI no valida (tam cabecera, tam bloque)',0
.ioctl	db 'ioctl (codigo, status)',0
.read	db 'lectura (posicion bajo, longitud)',0
.rdfl	db '   (IRP.Flags, MajorFunction/Minor/Flags/Control)',0
.ccird	db '   lectura CCI (status, bytes)',0
.ccierr	db '   ERROR CCI (codigo 1-6, sector)',0
.s0	db '   paso 0: esperar bloqueo (sector, sectores)',0
.s1	db '   paso 1: bloqueo cogido (status espera)',0
.s2	db '   paso 2: leer indice (posicion bajo, bytes)',0
.s3	db '   paso 3: indice leido (direccion, 0 = error)',0
.s4	db '   paso 4: leer datos (posicion bajo, bytes)',0
.s5	db '   paso 5: datos leidos (direccion, 0 = error)',0
.s6	db '   paso 6: lote descomprimido (sector siguiente)',0
.sd	db '   destino calculado (direccion, IRP.UserBuffer)',0
.thrd	db 'cci: hilo CCI creado (status, handle)',0
%endif
