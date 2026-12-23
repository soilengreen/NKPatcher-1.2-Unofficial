;;;
;;; Compile:	nasm -o ernie.xtf ernie.asm
;;;
;;; Original exploit (UDE / UDE2 / UXE / ndure) by rmenhal.
;;; NKPatcher 1.2 - modified by soilengreen and Claude (Anthropic) 2026: clock dates updated,
;;;   tries 3 xbe paths in order (first one found is launched)
;;;

		BITS 32


header:	
		db 'XTF0'
		dd 32
		db 'Xbox Book'
		times 32-9 db 0
.data1len:	jmp short shellcode
		dw 10h
		dd 0
.data2num:	dd 1		; Can be tuned (to fill memory holes) in case of
	                        ; exploit instability
		dd 0


shellcode:
	jmp	near start
	

		align 4, db 0

kexports:	
HalReturnToFirmware		dd 49
; HalWriteSMBusValue		dd 50
LaunchDataPage			dd 164
MmAllocateContiguousMemory	dd 165
MmPersistContiguousMemory	dd 178
XePublicKeyData			dd 355
KeQuerySystemTime		dd 128
NtSetSystemTime			dd 228
RtlTimeFieldsToTime		dd 304
NtOpenFile			dd 202
NtClose				dd 187
				dd 0


mintimefields	dw 2026		; Year
		dw 12		; Month
		dw 15+1		; Day
		dw 0		; Hour
		dw 0		; Minute
		dw 0		; Second
		dw 0		; Milliseconds
		dw 0		; Weekday (ignored)

maxtimefields	dw 2099		; Year
		dw 12		; Month
		dw 31		; Day
		dw 0		; Hour
		dw 0		; Minute
		dw 0		; Second
		dw 0		; Milliseconds
		dw 0		; Weekday (ignored)


;;; xbe paths, tried in this order (folder;file). If none is found
;;; the first one is launched anyway.
xbelist	db '\Device\Harddisk0\Partition2\bios;default.xbe',0			; C:\bios\default.xbe
	db '\Device\Harddisk0\Partition1\UDATA\21585554\000000000000;zxbmenu.xbe',0	; E:\UDATA\21585554\000000000000\zxbmenu.xbe
	db '\Device\Harddisk0\Partition2\xodash\borg;borgos.xbe',0		; C:\xodash\borg\borgos.xbe
	db 0			; end of list



start:
	call	base
base:	pop	ebp

	cld
	mov	esi,80010000h	; Kernel here
	
	mov	eax,[esi+3Ch]
	mov	ebx,[esi+eax+78h]
	add	ebx,esi
	mov	edx,[ebx+1Ch]
	add	edx,esi
	lea	edi,[ebp+kexports-base]
getexports:	
	mov	ecx,[edi]
	jecxz	.done
	sub	ecx,[ebx+10h]
	mov	eax,[edx+4*ecx]
	test	eax,eax
	jz	.empty
	add	eax,esi
.empty:	stosd
	jmp	getexports
.done:


; blinkled:	
; 	mov	edi,[ebp+HalWriteSMBusValue-base]
; 	push	0A0h
; 	push	byte 0
; 	push	byte 8
; 	push	byte 20h
; 	call	edi
; 	push	byte 1
; 	push	byte 0
; 	push	byte 7
; 	push	byte 20h
; 	call	edi


patchpublickey:	
	mov	ebx,[ebp+XePublicKeyData-base]
	test	ebx,ebx
	jnz	.chk

.searchkey:	
	mov	ebx,esi
	inc	esi
.chk:	cmp	dword [ebx],31415352h
	jne	.searchkey
	cmp	dword [ebx+10h],10001h
	jne	.searchkey

.searchkeyend:	
	inc	ebx
	cmp	dword [ebx],0A44B1BBDh
	jne	.searchkeyend

	pushf
	cli
	mov	ecx,cr0
	push	ecx
	and	ecx,0FFFEFFFFh
	mov	cr0,ecx

	xor	dword [ebx],2DD78BD6h

	pop	ecx
	mov	cr0,ecx
	popf


clockcheck:
	xor	eax,eax
	push	eax
	push	eax
	mov	ebx,esp		; space for current time

	push	eax
	push	eax
	mov	esi,esp		; space for minimum time

	push	eax
	push	eax
	mov	edi,esp		; space for maximum time

	push	ebx
	call	dword [ebp+KeQuerySystemTime-base]

	push	esi
	lea	eax,[ebp+mintimefields-base]
	push	eax
	call	dword [ebp+RtlTimeFieldsToTime-base]
	test	eax,eax
	jz	.bailout

	mov	eax,[ebx]
	mov	edx,[ebx+4]
	sub	eax,[esi]
	sbb	edx,[esi+4]
	jc	.setclock

	push	edi
	lea	eax,[ebp+maxtimefields-base]
	push	eax
	call	dword [ebp+RtlTimeFieldsToTime-base]
	test	eax,eax
	jz	.bailout
	
	mov	eax,[ebx]
	mov	edx,[ebx+4]
	sub	eax,[edi]
	sbb	edx,[edi+4]
	jc	.clockok

.setclock:
	push	byte 0
	push	esi
	call	dword [ebp+NtSetSystemTime-base]

.clockok:	
.bailout:	
	add	esp,byte 8+8+8
	
	
findxbe:
	lea	esi,[ebp+xbelist-base]
.next:	cmp	byte [esi],0
	je	near .none		; end of list, none found
	sub	esp,100h		; path buffer
	mov	edi,esp
	push	esi
	xor	ecx,ecx
.copy:	lodsb				; copy path, ';' -> '\'
	cmp	al,';'
	jne	short .store
	mov	al,'\'
.store:	stosb
	inc	ecx
	test	al,al
	jnz	short .copy
	dec	ecx			; length without the 0
	pop	esi
	mov	edx,esp
	mov	eax,ecx
	shl	eax,16
	or	eax,ecx
	push	edx			; OBJECT_STRING.Buffer
	push	eax			; OBJECT_STRING.Length / MaximumLength
	mov	eax,esp
	push	byte 40h		; OBJECT_ATTRIBUTES.Attributes (case insensitive)
	push	eax			; OBJECT_ATTRIBUTES.ObjectName
	push	byte 0			; OBJECT_ATTRIBUTES.RootDirectory
	mov	edx,esp
	push	byte 0			; IO_STATUS_BLOCK
	push	byte 0
	mov	eax,esp
	push	byte 0			; file handle
	mov	ebx,esp
	push	byte 60h		; FILE_SYNCHRONOUS_IO_NONALERT | FILE_NON_DIRECTORY_FILE
	push	byte 7			; share read/write/delete
	push	eax			; IoStatusBlock
	push	edx			; ObjectAttributes
	push	dword 100080h		; SYNCHRONIZE | FILE_READ_ATTRIBUTES
	push	ebx			; FileHandle
	call	dword [ebp+NtOpenFile-base]
	pop	ecx			; file handle
	add	esp,8+12+8+100h		; iosb, attributes, string, buffer
	test	eax,eax
	jl	short .notfound
	push	ecx
	call	dword [ebp+NtClose-base]
	jmp	short .found
.notfound:
	lodsb				; skip this path
	test	al,al
	jnz	short .notfound
	jmp	short .next
.none:	lea	esi,[ebp+xbelist-base]	; launch the first one anyway
.found:	push	esi			; path to launch


launchxbe:	
	mov	esi,[ebp+LaunchDataPage-base]
	mov	edi,1000h
	mov	ebx,[esi]
	test	ebx,ebx
	jnz	.memok

	push	edi
	call	dword [ebp+MmAllocateContiguousMemory-base]
	mov	ebx,eax
	mov	[esi],eax
.memok:	

	push	byte 1
	push	edi
	push	ebx
	call	dword [ebp+MmPersistContiguousMemory-base]

	mov	edi,ebx
	xor	eax,eax
	mov	ecx,400h
	rep	stosd

	or	dword [ebx],byte -1
	mov	[ebx+4],eax

	lea	edi,[ebx+8]
	pop	esi			; path found by findxbe
.cpy:	lodsb
	stosb
	test	al,al
	jnz	short .cpy

	push	byte 2
	call	dword [ebp+HalReturnToFirmware-base]
.inf:	jmp	short .inf
