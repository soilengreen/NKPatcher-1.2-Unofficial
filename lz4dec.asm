;;; --------------------------------------------------------------------------
;;; lz4dec.asm - LZ4 block decompressor for the CCI virtual DVD support
;;; (LZ4 format by Yann Collet)
;;; NKPatcher 1.2 - modified by soilengreen and Claude (Anthropic) 2026-2027
;;;
;;; Position independent (only relative jumps, no absolute data), so it can
;;; be copied into kernel memory with the rest of the driver.
;;; Written for NASM 0.98 (explicit short/near on every conditional jump).
;;;
;;; IN:  ESI = compressed data
;;;      ECX = compressed size (bytes)
;;;      EDI = output buffer
;;;      EDX = output buffer size (bytes)
;;; OUT: EAX = bytes written, or -1 on corrupt data / overflow
;;;      EBX, ECX, EDX, ESI, EDI, EBP preserved
;;; --------------------------------------------------------------------------

lz4_decompress:
	push	ebx
	push	ecx
	push	edx
	push	esi
	push	edi
	push	ebp
	sub	esp,byte 12
	;; [esp+0] = src end, [esp+4] = dst start, [esp+8] = dst end
	lea	eax,[esi+ecx]
	mov	[esp+0],eax
	mov	[esp+4],edi
	lea	eax,[edi+edx]
	mov	[esp+8],eax

.seq:	cmp	esi,[esp+0]
	jae	near .done		; no more input
	movzx	ebx,byte [esi]		; token
	inc	esi
;-------	literal length
	mov	ecx,ebx
	shr	ecx,4
	cmp	ecx,byte 15
	jne	short .lit_ok
.lit_more:
	cmp	esi,[esp+0]
	jae	near .error
	movzx	eax,byte [esi]
	inc	esi
	add	ecx,eax
	cmp	eax,0FFh
	je	short .lit_more
.lit_ok:
;-------	copy literals
	jecxz	.no_lit
	lea	eax,[esi+ecx]
	cmp	eax,[esp+0]
	ja	near .error		; past end of input
	lea	eax,[edi+ecx]
	cmp	eax,[esp+8]
	ja	near .error		; past end of output
	cld
	rep	movsb
.no_lit:
	cmp	esi,[esp+0]
	jae	near .done		; last sequence has only literals
;-------	match offset
	lea	eax,[esi+2]
	cmp	eax,[esp+0]
	ja	near .error
	movzx	ebp,word [esi]
	add	esi,byte 2
	test	ebp,ebp
	jz	near .error		; offset 0 is invalid
	mov	eax,edi
	sub	eax,[esp+4]
	cmp	ebp,eax
	ja	near .error		; before start of output
;-------	match length
	mov	ecx,ebx
	and	ecx,byte 15
	cmp	ecx,byte 15
	jne	short .mat_ok
.mat_more:
	cmp	esi,[esp+0]
	jae	near .error
	movzx	eax,byte [esi]
	inc	esi
	add	ecx,eax
	cmp	eax,0FFh
	je	short .mat_more
.mat_ok:
	add	ecx,byte 4
	lea	eax,[edi+ecx]
	cmp	eax,[esp+8]
	ja	near .error
;-------	copy match (byte by byte, overlap allowed)
	push	esi
	mov	esi,edi
	sub	esi,ebp
.mcopy:	mov	al,[esi]
	mov	[edi],al
	inc	esi
	inc	edi
	dec	ecx
	jnz	short .mcopy
	pop	esi
	jmp	near .seq

.done:	mov	eax,edi
	sub	eax,[esp+4]		; bytes written
	jmp	short .out
.error:	or	eax,byte -1
.out:	add	esp,byte 12
	pop	ebp
	pop	edi
	pop	esi
	pop	edx
	pop	ecx
	pop	ebx
	ret
