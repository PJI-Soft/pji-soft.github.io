; ============================================================================
; PathExp.asm — reconstruction from surviving PathExp.com
; ============================================================================
;
; IMPORTANT:
;   This edition fixes the earlier reconstruction: executable bytes are no
;   longer replaced by comments.  The instructions below are the actual
;   surviving 8086 machine instructions, rendered in Intel syntax.
;
;   Labels, routine names and explanatory comments are reconstructed.  The
;   original source formatting/names cannot be recovered with certainty.
;
;   This is the HUMAN-READABLE reconstruction.  The NOP instructions that
;   occur in the surviving binary have intentionally been omitted here: they
;   have no semantic effect and obscure the original control flow.  A separate
;   binary-exact listing preserves them byte-for-byte for archaeology.
;
; Target: 8086 / DOS .COM
; ORG:    0100h
; ============================================================================

        .8086
        .MODEL  tiny
        .CODE
        ORG     100h

; -----------------------------------------------------------------------------
; Memory map / TSR boundary
; -----------------------------------------------------------------------------
; COM runtime addresses include the 0100h PSP displacement.
;
;   0100h .. 126Dh   resident image (4462 bytes)
;   126Eh .. End     installer / parser / status / help (discarded)
;
; The installer starts at 126Eh.  Before terminating resident, the original
; code calculates:
;
;       DX = (126Eh >> 4) + 1 = 0127h paragraphs
;
; which keeps 01270h bytes from the PSP base.  After subtracting the 0100h
; PSP, that is 1170h bytes of COM image.  Thus the resident portion is rounded
; up to the next paragraph and gets two harmless bytes of installer padding
; (126Eh..126Fh) along with it.
;
; In other words: everything from 1270h onward is genuinely thrown away.
;
ResidentStart      LABEL BYTE
ResidentBytes      EQU ResidentEnd-ResidentStart   ; 116Eh = 4462 bytes
KeepParagraphs     EQU (ResidentEnd SHR 4)+1        ; mirrors original TSR size calculation
KeepImageBytes     EQU KeepParagraphs SHL 4         ; 1270h bytes incl. PSP

        jmp     ResidentEnd       ; skip resident body, execute installer

ResidentSignature:
        db      08h, "PathExp", 00h

OldInt09      dd      0
OldInt21      dd      0
OldInt28      dd      0

; -----------------------------------------------------------------------------
; Reconstructed resident code
; Exact instruction stream begins at 0117h.
; -----------------------------------------------------------------------------


; Resident front-end / enable checks
;
; The first tests are deliberately tiny: the ISR decides whether the TSR is
; currently enabled and whether an expansion is already in progress.  That
; prevents recursive TAB handling while characters are being fed back.

0117h:  cmp    BYTE PTR cs:0x8d5,0x0
011Dh:  jne    0x192
0122h:  cmp    BYTE PTR cs:0x8d4,0x0
0128h:  jne    0x197

; ------------------------------------------------------------------

; KeyboardISR (INT 09h)
;
; INT 09h sees the raw keyboard scan code.  TAB is scan code 0Fh.  Rather
; than touching DOS while inside the hardware ISR, the handler records enough
; state for the INT 28h idle hook to do the real work later.

; ------------------------------------------------------------------
012Dh:  push   ax
012Eh:  push   cx
012Fh:  push   dx
0130h:  push   si
0131h:  push   di
0132h:  push   ds
0133h:  push   es
0134h:  mov    ax,cs
0136h:  mov    ds,ax
0138h:  mov    es,ax
013Ah:  cld
013Bh:  in     al,0x60
013Dh:  push   ax
013Eh:  cmp    al,0xf
0140h:  jne    0x175
0145h:  cmp    BYTE PTR ds:0x8d9,0xf
014Ah:  jne    0x14f
014Fh:  cmp    BYTE PTR ds:0x8d2,0x1
0154h:  je     0x187
0159h:  call   0x8b0
015Ch:  mov    ds:0xeea,ax
015Fh:  mov    si,0xee0
0162h:  mov    di,0xadb
0165h:  xor    ch,ch
0167h:  mov    cl,BYTE PTR [si]
0169h:  inc    si
016Ah:  rep movs BYTE PTR es:[di],BYTE PTR ds:[si]
016Ch:  mov    BYTE PTR ds:0x8d2,0x1
0172h:  jmp    0x187
0175h:  mov    BYTE PTR ds:0x8d2,0x0
017Bh:  mov    BYTE PTR ds:0xadb,0x0
0181h:  mov    BYTE PTR ds:0x8d8,0x0
0187h:  pop    ax
0188h:  mov    ds:0x8d9,al
018Bh:  pop    es
018Ch:  pop    ds
018Dh:  pop    di
018Eh:  pop    si
018Fh:  pop    dx
0190h:  pop    cx
0191h:  pop    ax
0192h:  jmp    DWORD PTR cs:0x10b
0197h:  push   ax
0198h:  in     al,0x60
019Ah:  mov    al,0x20
019Ch:  out    0x20,al
019Eh:  pop    ax
019Fh:  iret

; ------------------------------------------------------------------

; PrivateInt21API (INT 21h hook)
;
; AX=4711h / DX=0815h is PathExp's private rendezvous.  DS:SI points at
; the resident signature.  If it matches, the handler returns its CS in AX.
; The deliberately silly 4711h/0815h pair is left intact as part of the
; archaeological reconstruction.

; AX=4711h, DX=0815h, DS:SI -> signature
; ------------------------------------------------------------------
01A0h:  cmp    ax,0x4711
01A3h:  jne    0x1cd
01A8h:  cmp    dx,0x815
01ACh:  jne    0x1cd
01B1h:  push   cx
01B2h:  push   si
01B3h:  push   di
01B4h:  push   es
01B5h:  cld
01B6h:  push   cs
01B7h:  pop    es
01B8h:  mov    di,0x103
01BBh:  xor    ch,ch
01BDh:  mov    cl,BYTE PTR [di]
01BFh:  repz cmps BYTE PTR ds:[si],BYTE PTR es:[di]
01C1h:  pop    es
01C2h:  pop    di
01C3h:  pop    si
01C4h:  pop    cx
01C5h:  jne    0x1cd
01CAh:  push   cs
01CBh:  pop    ax
01CCh:  iret
01CDh:  jmp    DWORD PTR cs:0x10f

; ------------------------------------------------------------------

; IdleISR (INT 28h)
;
; This is where the heavy work happens.  DOS calls are safe here when DOS is
; idle, so the pending TAB request is turned into a filesystem search and a
; sequence of keystrokes.  The original INT 28h is chained at the end.

; ------------------------------------------------------------------
01D2h:  pusha
01D3h:  push   ds
01D4h:  push   es
01D5h:  push   WORD PTR cs:0x1122
01DAh:  pop    es
01DBh:  cmp    WORD PTR es:0x1124,0x0
01E1h:  je     0x1e6
01E3h:  jmp    0x2c4
01E6h:  push   ax
01E7h:  push   bx
01E8h:  mov    ah,0x62
01EAh:  int    0x21
01ECh:  push   bx
01EDh:  pop    ds
01EEh:  cmp    bx,WORD PTR ds:0x16
01F2h:  pop    bx
01F3h:  pop    ax
01F4h:  je     0x1f9
01F6h:  jmp    0x2c4
01F9h:  mov    ax,cs
01FBh:  mov    ds,ax
01FDh:  mov    es,ax
01FFh:  cld
0200h:  cmp    WORD PTR ds:0x8d6,0x0
0205h:  je     0x211
020Ah:  dec    WORD PTR ds:0x8d6
020Eh:  jmp    0x2c4
0211h:  cmp    BYTE PTR ds:0x8d3,0x0
0216h:  je     0x21b
0218h:  jmp    0x2c4
021Bh:  mov    BYTE PTR ds:0x8d3,0x1
0221h:  cmp    BYTE PTR ds:0xadb,0x0
0226h:  je     0x284
022Bh:  mov    BYTE PTR ds:0x8d4,0x1
0231h:  mov    al,0xa
0233h:  mov    dx,0x3d4
0236h:  out    dx,al
0237h:  inc    dx
0238h:  in     al,dx
0239h:  or     al,0x10
023Bh:  out    dx,al
023Ch:  mov    si,WORD PTR ds:0xedc
0240h:  cmp    BYTE PTR [si+0xadb],0x0
0245h:  je     0x26f
024Ah:  xor    cx,cx
024Ch:  cmp    BYTE PTR [si+0xadb],0xff
0252h:  je     0x25e
0257h:  mov    cl,BYTE PTR [si+0xadb]
025Bh:  jmp    0x263
025Eh:  inc    si
025Fh:  mov    ch,BYTE PTR [si+0xadb]
0263h:  mov    ah,0x5
0265h:  int    0x16
0267h:  inc    si
0268h:  mov    WORD PTR ds:0xedc,si
026Ch:  jmp    0x281
026Fh:  mov    WORD PTR ds:0xedc,0x0
0275h:  mov    BYTE PTR ds:0xadb,0x0
027Bh:  mov    WORD PTR ds:0x8d6,0x3e8
0281h:  jmp    0x2be
0284h:  cmp    BYTE PTR ds:0xef2,0x1
0289h:  jne    0x2a5
028Eh:  mov    BYTE PTR ds:0x8d4,0x0
0294h:  mov    BYTE PTR ds:0xef2,0x0
029Ah:  mov    al,0xa
029Ch:  mov    dx,0x3d4
029Fh:  out    dx,al
02A0h:  inc    dx
02A1h:  in     al,dx
02A2h:  and    al,0xef
02A4h:  out    dx,al
02A5h:  cmp    BYTE PTR ds:0x8d2,0x1
02AAh:  jne    0x2be
02AFh:  mov    BYTE PTR ds:0x8d2,0x0
02B5h:  call   0x2cc
02B8h:  mov    BYTE PTR ds:0xef2,0x1
02BEh:  mov    BYTE PTR ds:0x8d3,0x0
02C4h:  pop    es
02C5h:  pop    ds
02C6h:  popa
02C7h:  jmp    DWORD PTR cs:0x113

; ------------------------------------------------------------------

; ExpandCommandLine / build completion candidate
;
; Reconstruct the visible command line from the VGA text buffer at B800h.
; The cursor position is converted to a byte offset; command text is scanned
; backwards to find the current token, with special handling for quotes and
; path separators.  The resulting token becomes the filesystem search basis.

; ------------------------------------------------------------------
02CCh:  push   es
02CDh:  call   0x8b0
02D0h:  mov    ds:0xee8,ax
02D3h:  push   es
02D4h:  push   0x40
02D6h:  pop    es
02D7h:  mov    si,0x4a
02DAh:  mov    bx,WORD PTR es:[si]
02DDh:  mov    si,0x84
02E0h:  mov    al,BYTE PTR es:[si]
02E3h:  pop    es
02E4h:  inc    al
02E6h:  add    bl,bl
02E8h:  mul    bl
02EAh:  sub    ax,0x10
02EDh:  cmp    WORD PTR ds:0xeea,ax
02F1h:  jb     0x2fa
02F6h:  sub    WORD PTR ds:0xeea,bx
02FAh:  mov    ax,ds:0xeea
02FDh:  sub    ax,WORD PTR ds:0xee8
0301h:  xor    si,si
0303h:  cmp    si,ax
0305h:  jae    0x31a
030Ah:  mov    BYTE PTR [si+0xadb],0xff
0310h:  inc    si
0311h:  mov    BYTE PTR [si+0xadb],0x4d
0317h:  inc    si
0318h:  jmp    0x303
031Ah:  mov    WORD PTR ds:0xede,si
031Eh:  mov    BYTE PTR [si+0xadb],0x0
0324h:  push   0xb800
0327h:  pop    es
0328h:  mov    si,WORD PTR ds:0xeea
032Ch:  cmp    BYTE PTR es:[si],0x21
0330h:  jb     0x335
0332h:  jmp    0x420
0335h:  cmp    BYTE PTR es:[si-0x2],0x21
033Ah:  jae    0x33f
033Ch:  jmp    0x420
033Fh:  mov    BYTE PTR ds:0x1109,0x0
0345h:  mov    BYTE PTR ds:0x1268,0x0
034Bh:  mov    WORD PTR ds:0x126c,0x0
0351h:  sub    si,0x2
0354h:  cmp    BYTE PTR es:[si],0x22
0358h:  jne    0x370
035Dh:  xor    BYTE PTR ds:0x1268,0x1
0362h:  inc    WORD PTR ds:0x126c
0366h:  cmp    WORD PTR ds:0x126c,0x2
036Bh:  jae    0x38f
0370h:  cmp    BYTE PTR ds:0x1268,0x1
0375h:  je     0x383
037Ah:  cmp    BYTE PTR es:[si],0x21
037Eh:  jb     0x38f
0383h:  cmp    si,WORD PTR ds:0xee8
0387h:  jae    0x351
0389h:  mov    BYTE PTR ds:0x1109,0x1
038Fh:  cmp    si,WORD PTR ds:0xee8
0393h:  ja     0x39e
0398h:  mov    BYTE PTR ds:0x1109,0x1
039Eh:  add    si,0x2
03A1h:  xor    di,di
03A3h:  mov    WORD PTR ds:0xeec,0x0
03A9h:  cmp    si,WORD PTR ds:0xeea
03ADh:  jae    0x3d3
03B2h:  mov    ah,BYTE PTR es:[si]
03B5h:  cmp    ah,0x5c
03B8h:  jne    0x3c1
03BDh:  mov    WORD PTR ds:0xeec,di
03C1h:  cmp    ah,0x22
03C4h:  je     0x3ce
03C9h:  mov    BYTE PTR [di+0x8da],ah
03CDh:  inc    di
03CEh:  add    si,0x2
03D1h:  jmp    0x3a9
03D3h:  mov    WORD PTR ds:0xef0,di
03D7h:  cmp    WORD PTR ds:0xeec,0x0
03DCh:  jne    0x3f2
03E1h:  cmp    BYTE PTR ds:0x8da,0x5c
03E6h:  je     0x3f2
03EBh:  mov    WORD PTR ds:0xeee,di
03EFh:  jmp    0x3ff
03F2h:  mov    ax,di
03F4h:  inc    WORD PTR ds:0xeec
03F8h:  sub    ax,WORD PTR ds:0xeec
03FCh:  mov    ds:0xeee,ax
03FFh:  pop    es
0400h:  cmp    BYTE PTR ds:0x8d8,0x1
0405h:  jne    0x40d
040Ah:  call   0x89b
040Dh:  call   0x422
0410h:  cmp    BYTE PTR ds:0x8d8,0x1
0415h:  jne    0x41d
041Ah:  call   0x89b
041Dh:  jmp    0x421
0420h:  pop    es
0421h:  ret

; ------------------------------------------------------------------

; BuildSearchPattern / perform expansion
;
; Build wildcard patterns and perform the actual completion search.  The
; routine tries the generic wildcard first, then (without LFN support) the
; classic extension form.  When LFN support is enabled the alternate 71xx
; API path is selected.  The winning name is copied into the keyboard-injection
; buffer, preserving quotes and the user-selected trailing space/backslash.

; ------------------------------------------------------------------
0422h:  mov    BYTE PTR [di+0x8da],0x2a
0428h:  inc    di
0429h:  mov    BYTE PTR [di+0x8da],0x0
042Fh:  mov    BYTE PTR ds:0x1107,0x0
0435h:  mov    BYTE PTR ds:0x1108,0x0
043Bh:  mov    BYTE PTR ds:0x1269,0x0
0441h:  cmp    BYTE PTR ds:0x1109,0x1
0446h:  je     0x482
044Bh:  mov    WORD PTR ds:0x1266,0xf7
0451h:  call   0x61b
0454h:  cmp    BYTE PTR ds:0x110e,0x1
0459h:  je     0x475
045Eh:  mov    BYTE PTR [di+0x8da],0x2e
0464h:  inc    di
0465h:  mov    BYTE PTR [di+0x8da],0x2a
046Bh:  inc    di
046Ch:  mov    BYTE PTR [di+0x8da],0x0
0472h:  call   0x61b
0475h:  cmp    BYTE PTR ds:0x1107,0x0
047Ah:  jne    0x4c6
047Fh:  jmp    0x61a
0482h:  mov    WORD PTR ds:0x1266,0x10f7
0488h:  call   0x61b
048Bh:  xor    ch,ch
048Dh:  mov    ax,0x8da
0490h:  add    di,ax
0492h:  mov    cl,0x5
0494h:  mov    si,0x110f
0497h:  rep movs BYTE PTR es:[di],BYTE PTR ds:[si]
0499h:  mov    WORD PTR ds:0x1266,0xf7
049Fh:  call   0x61b
04A2h:  sub    di,0x4
04A5h:  mov    cl,0x3
04A7h:  mov    si,0x1114
04AAh:  rep movs BYTE PTR es:[di],BYTE PTR ds:[si]
04ACh:  call   0x61b
04AFh:  sub    di,0x3
04B2h:  mov    cl,0x3
04B4h:  mov    si,0x1117
04B7h:  rep movs BYTE PTR es:[di],BYTE PTR ds:[si]
04B9h:  call   0x61b
04BCh:  cmp    BYTE PTR ds:0x1107,0x0
04C1h:  jne    0x4c6
04C3h:  jmp    0x61a
04C6h:  cmp    BYTE PTR ds:0x8d8,0x1
04CBh:  jne    0x4d0
04CDh:  jmp    0x61a
04D0h:  xor    di,di
04D2h:  cmp    BYTE PTR [di+0x8da],0x20
04D7h:  jne    0x4e2
04DCh:  mov    BYTE PTR ds:0x1269,0x1
04E2h:  inc    di
04E3h:  cmp    BYTE PTR [di+0x8da],0x0
04E8h:  jne    0x4d2
04EAh:  xor    di,di
04ECh:  cmp    BYTE PTR [di+0xef3],0x20
04F1h:  jne    0x4fc
04F6h:  mov    BYTE PTR ds:0x1269,0x1
04FCh:  inc    di
04FDh:  cmp    BYTE PTR [di+0xef3],0x0
0502h:  jne    0x4ec
0504h:  mov    BYTE PTR ds:0x110b,0x0
050Ah:  mov    BYTE PTR ds:0x126a,0x0
0510h:  mov    BYTE PTR ds:0x126b,0x0
0516h:  mov    cx,WORD PTR ds:0xeee
051Ah:  cmp    WORD PTR ds:0x126c,0x1
051Fh:  jb     0x535
0524h:  cmp    BYTE PTR ds:0x1269,0x1
0529h:  jne    0x535
052Eh:  inc    cx
052Fh:  mov    BYTE PTR ds:0x126b,0x1
0535h:  cmp    WORD PTR ds:0x126c,0x0
053Ah:  ja     0x55f
053Fh:  cmp    BYTE PTR ds:0x1269,0x1
0544h:  jne    0x55f
0549h:  mov    cx,WORD PTR ds:0xef0
054Dh:  mov    BYTE PTR ds:0x110b,0x1
0553h:  mov    BYTE PTR ds:0x126a,0x1
0559h:  mov    BYTE PTR ds:0x126b,0x1
055Fh:  cmp    WORD PTR ds:0x126c,0x1
0564h:  jb     0x581
0569h:  cmp    BYTE PTR ds:0x1269,0x0
056Eh:  jne    0x581
0573h:  mov    cx,WORD PTR ds:0xef0
0577h:  add    cx,WORD PTR ds:0x126c
057Bh:  mov    BYTE PTR ds:0x110b,0x1
0581h:  mov    al,0x8
0583h:  mov    di,0xadb
0586h:  add    di,WORD PTR ds:0xede
058Ah:  rep stos BYTE PTR es:[di],al
058Ch:  sub    di,0xadb
0590h:  cmp    BYTE PTR ds:0x126a,0x1
0595h:  jne    0x5a1
059Ah:  mov    BYTE PTR [di+0xadb],0x22
05A0h:  inc    di
05A1h:  cmp    BYTE PTR ds:0x110b,0x1
05A6h:  jne    0x5c2
05ABh:  xor    si,si
05ADh:  mov    ah,BYTE PTR [si+0x8da]
05B1h:  mov    BYTE PTR [di+0xadb],ah
05B5h:  cmp    si,WORD PTR ds:0xeec
05B9h:  jae    0x5c2
05BEh:  inc    si
05BFh:  inc    di
05C0h:  jmp    0x5ad
05C2h:  xor    si,si
05C4h:  mov    ah,BYTE PTR [si+0xef3]
05C8h:  mov    BYTE PTR [di+0xadb],ah
05CCh:  cmp    ah,0x0
05CFh:  je     0x5d8
05D4h:  inc    si
05D5h:  inc    di
05D6h:  jmp    0x5c4
05D8h:  cmp    BYTE PTR ds:0x126b,0x1
05DDh:  jne    0x5ef
05E2h:  mov    BYTE PTR [di+0xadb],0x22
05E8h:  inc    di
05E9h:  mov    BYTE PTR [di+0xadb],0x0
05EFh:  cmp    BYTE PTR ds:0x110c,0x1
05F4h:  jne    0x61a
05F9h:  cmp    BYTE PTR ds:0x1107,0x1
05FEh:  jne    0x61a
0603h:  cmp    BYTE PTR ds:0x1108,0x0
0608h:  jne    0x61a
060Dh:  mov    BYTE PTR [di+0xadb],0x20
0613h:  inc    di
0614h:  mov    BYTE PTR [di+0xadb],0x0
061Ah:  ret

; ------------------------------------------------------------------

; SearchFiles (dispatch 8.3 vs LFN)
;
; Dispatch between the original DOS 8.3 FindFirst/FindNext API and the
; Windows 9x long-filename 71xx API.

; ------------------------------------------------------------------
061Bh:  cmp    BYTE PTR ds:0x110e,0x1
0620h:  je     0x62b
0625h:  call   0x62f
0628h:  jmp    0x62e
062Bh:  call   0x731
062Eh:  ret

; ------------------------------------------------------------------

; Search83 (DOS FindFirst/FindNext)
;
; Save DOS's current DTA, install PathExp's private DTA, enumerate matches
; with AH=4Eh/4Fh, and restore the caller's DTA afterwards.  The match
; information is reduced to the small set of flags the expansion logic needs.

; ------------------------------------------------------------------
062Fh:  push   di
0630h:  push   es
0631h:  mov    ah,0x2f
0633h:  int    0x21
0635h:  mov    WORD PTR ds:0x111e,es
0639h:  mov    WORD PTR ds:0x1120,bx
063Dh:  pop    es
063Eh:  push   ds
063Fh:  mov    ah,0x1a
0641h:  mov    dx,WORD PTR ds:0x111c
0645h:  mov    ds,WORD PTR ds:0x111a
0649h:  int    0x21
064Bh:  pop    ds
064Ch:  mov    ah,0x4e
064Eh:  mov    cx,0x10
0651h:  mov    dx,0x8da
0654h:  int    0x21
0656h:  jae    0x65b
0658h:  jmp    0x721
065Bh:  inc    BYTE PTR ds:0x1107
065Fh:  push   es
0660h:  mov    si,WORD PTR ds:0x111c
0664h:  mov    es,WORD PTR ds:0x111a
0668h:  add    si,0x1e
066Bh:  xor    di,di
066Dh:  cmp    BYTE PTR es:[si],0x0
0671h:  je     0x681
0676h:  mov    ah,BYTE PTR es:[si]
0679h:  mov    BYTE PTR [di+0xef3],ah
067Dh:  inc    si
067Eh:  inc    di
067Fh:  jmp    0x66d
0681h:  pop    es
0682h:  cmp    BYTE PTR ds:0x8d8,0x1
0687h:  jne    0x692
068Ch:  call   0x867
068Fh:  jmp    0x715
0692h:  cmp    BYTE PTR ds:0x1107,0x1
0697h:  je     0x6ac
069Ch:  mov    cx,0xd
069Fh:  mov    si,0xffd
06A2h:  mov    di,0xef3
06A5h:  repz cmps BYTE PTR ds:[si],BYTE PTR es:[di]
06A7h:  sub    di,0xef3
06ABh:  dec    di
06ACh:  push   es
06ADh:  mov    es,WORD PTR ds:0x111a
06B1h:  mov    si,WORD PTR ds:0x111c
06B5h:  add    si,0x15
06B8h:  mov    ah,BYTE PTR es:[si]
06BBh:  pop    es
06BCh:  test   ah,0x10
06BFh:  je     0x6e5
06C4h:  mov    BYTE PTR ds:0x1108,0x1
06CAh:  cmp    BYTE PTR ds:0x1107,0x1
06CFh:  jne    0x6e5
06D4h:  cmp    BYTE PTR ds:0x110d,0x1
06D9h:  jne    0x6e5
06DEh:  mov    BYTE PTR [di+0xef3],0x5c
06E4h:  inc    di
06E5h:  mov    BYTE PTR [di+0xef3],0x0
06EBh:  cmp    BYTE PTR ds:0xef3,0x2e
06F0h:  jne    0x705
06F5h:  cmp    BYTE PTR ds:0xef4,0x0
06FAh:  jne    0x705
06FFh:  mov    BYTE PTR ds:0xef3,0x0
0705h:  xor    di,di
0707h:  mov    ah,BYTE PTR [di+0xef3]
070Bh:  mov    BYTE PTR [di+0xffd],ah
070Fh:  inc    di
0710h:  cmp    ah,0x0
0713h:  jne    0x707
0715h:  mov    ah,0x4f
0717h:  int    0x21
0719h:  jb     0x721
071Eh:  jmp    0x65b
0721h:  push   ds
0722h:  mov    ah,0x1a
0724h:  mov    dx,WORD PTR ds:0x1120
0728h:  mov    ds,WORD PTR ds:0x111e
072Ch:  int    0x21
072Eh:  pop    ds
072Fh:  pop    di
0730h:  ret

; ------------------------------------------------------------------

; SearchLFN (INT 21h / 71xx)
;
; Long-filename search counterpart.  This uses INT 21h AX=71xx functions
; (notably LFN FindFirst/FindNext and FindClose) while retaining the same
; result/selection flags used by the 8.3 path.

; ------------------------------------------------------------------
0731h:  push   di
0732h:  mov    ax,0x714e
0735h:  mov    cx,WORD PTR ds:0x1266
0739h:  xor    si,si
073Bh:  mov    dx,0x8da
073Eh:  mov    di,0x1126
0741h:  int    0x21
0743h:  mov    ds:0x1264,ax
0746h:  jae    0x75c
074Bh:  cmp    ax,0x7100
074Eh:  je     0x753
0750h:  jmp    0x85c
0753h:  mov    BYTE PTR ds:0x110e,0x0
0759h:  jmp    0x85c
075Ch:  inc    BYTE PTR ds:0x1107
0760h:  xor    di,di
0762h:  cmp    BYTE PTR [di+0x1152],0x0
0767h:  je     0x777
076Ch:  mov    ah,BYTE PTR [di+0x1152]
0770h:  mov    BYTE PTR [di+0xef3],ah
0774h:  inc    di
0775h:  jmp    0x762
0777h:  mov    BYTE PTR [di+0xef4],0x0
077Dh:  cmp    BYTE PTR ds:0x8d8,0x1
0782h:  jne    0x78d
0787h:  call   0x867
078Ah:  jmp    0x849
078Dh:  cmp    BYTE PTR ds:0x1107,0x1
0792h:  je     0x7da
0797h:  mov    di,0xffff
079Ah:  inc    di
079Bh:  cmp    BYTE PTR [di+0x1152],0x0
07A0h:  je     0x7ba
07A5h:  cmp    BYTE PTR [di+0x1152],0x41
07AAh:  jb     0x79a
07ACh:  cmp    BYTE PTR [di+0x1152],0x5a
07B1h:  ja     0x79a
07B3h:  add    BYTE PTR [di+0x1152],0x20
07B8h:  jmp    0x79a
07BAh:  mov    cx,0x103
07BDh:  mov    si,0xffd
07C0h:  mov    di,0x1152
07C3h:  repz cmps BYTE PTR ds:[si],BYTE PTR es:[di]
07C5h:  sub    di,0x1152
07C9h:  dec    di
07CAh:  cmp    BYTE PTR [di+0x1152],0x20
07CFh:  jne    0x7da
07D4h:  mov    BYTE PTR ds:0x1269,0x1
07DAh:  test   WORD PTR ds:0x1126,0x10
07E0h:  je     0x806
07E5h:  mov    BYTE PTR ds:0x1108,0x1
07EBh:  cmp    BYTE PTR ds:0x1107,0x1
07F0h:  jne    0x806
07F5h:  cmp    BYTE PTR ds:0x110d,0x1
07FAh:  jne    0x806
07FFh:  mov    BYTE PTR [di+0xef3],0x5c
0805h:  inc    di
0806h:  mov    BYTE PTR [di+0xef3],0x0
080Ch:  cmp    BYTE PTR ds:0xef3,0x2e
0811h:  jne    0x826
0816h:  cmp    BYTE PTR ds:0xef4,0x0
081Bh:  jne    0x826
0820h:  mov    BYTE PTR ds:0xef3,0x0
0826h:  xor    di,di
0828h:  mov    ah,BYTE PTR [di+0xef3]
082Ch:  cmp    ah,0x41
082Fh:  jb     0x83f
0834h:  cmp    ah,0x5a
0837h:  ja     0x83f
083Ch:  add    ah,0x20
083Fh:  mov    BYTE PTR [di+0xffd],ah
0843h:  inc    di
0844h:  cmp    ah,0x0
0847h:  jne    0x828
0849h:  mov    ax,0x714f
084Ch:  mov    bx,WORD PTR ds:0x1264
0850h:  xor    si,si
0852h:  mov    di,0x1126
0855h:  int    0x21
0857h:  jb     0x85c
0859h:  jmp    0x75c
085Ch:  mov    ax,0x71a1
085Fh:  mov    bx,WORD PTR ds:0x1264
0863h:  int    0x21
0865h:  pop    di
0866h:  ret

; ------------------------------------------------------------------

; UpdateScreen (write expanded command line to B800h)
;
; Put the completed command text back into the displayed DOS command line.
; The VGA text buffer is character/attribute interleaved, so writes advance
; in two-byte steps.

; ------------------------------------------------------------------
0867h:  pusha
0868h:  mov    ah,0x3
086Ah:  xor    bh,bh
086Ch:  int    0x10
086Eh:  mov    ah,dh
0870h:  mov    bl,0xa0
0872h:  mul    bl
0874h:  mov    si,ax
0876h:  push   0xb800
0879h:  pop    es
087Ah:  mov    ax,0xef3
087Dh:  mov    dx,WORD PTR [di+0xef3]
0881h:  cmp    ax,dx
0883h:  jb     0x896
0888h:  push   si
0889h:  mov    si,ax
088Bh:  mov    bh,BYTE PTR [si]
088Dh:  pop    si
088Eh:  mov    BYTE PTR es:[si],bh
0891h:  add    ax,0x2
0894h:  jmp    0x881
0896h:  call   0x89b
0899h:  popa
089Ah:  ret

; ------------------------------------------------------------------

; ClearScreen / clear current display area
;
; Clear the affected command-line display cells without disturbing the rest of
; the text screen.

; ------------------------------------------------------------------
089Bh:  push   ax
089Ch:  push   dx
089Dh:  mov    ah,0x6
089Fh:  mov    al,0x1
08A1h:  mov    bh,0x7
08A3h:  mov    ch,0x0
08A5h:  mov    cl,0x0
08A7h:  mov    dh,0x32
08A9h:  mov    dl,0x50
08ABh:  int    0x10
08ADh:  pop    dx
08AEh:  pop    ax
08AFh:  ret

; ------------------------------------------------------------------

; GetCursorOffset (BIOS cursor position -> B800h byte offset)
;
; BIOS INT 10h/AH=03h supplies the cursor row/column.  Convert that character
; position to the corresponding B800h byte offset.

; ------------------------------------------------------------------
08B0h:  push   bx
08B1h:  push   cx
08B2h:  mov    ah,0x3
08B4h:  xor    bh,bh
08B6h:  int    0x10
08B8h:  push   es
08B9h:  push   0x40
08BBh:  pop    es
08BCh:  mov    si,0x4a
08BFh:  mov    bx,WORD PTR es:[si]
08C2h:  pop    es
08C3h:  mov    al,dh
08C5h:  add    bl,bl
08C7h:  mul    bl
08C9h:  xor    dh,dh
08CBh:  add    dx,dx
08CDh:  add    ax,dx
08CFh:  pop    cx
08D0h:  pop    bx
08D1h:  ret

; -----------------------------------------------------------------------------
; Resident data / workspace
;
; The binary is a .COM image, so these bytes are physically present in the
; file.  They look like BSS, but DOS will copy the whole image into memory and
; therefore the zeros are real data in the surviving executable.
;
; A particularly nice bit of old-school memory economy is visible here:
; WorkArea is reused for several purposes at different times.  The command
; line snapshot is read during INT 09h, and the same bytes are subsequently
; reused as cursor state, pathname buffers and result flags.  The aliases below
; describe those overlapping interpretations instead of pretending they are
; independent allocations.
; -----------------------------------------------------------------------------

; -----------------------------------------------------------------------------
; 08D2h..08D9h -- small resident state bytes
; -----------------------------------------------------------------------------

ExpansionPending      db      0       ; 08D2 - TAB request waiting for INT 28h
Int28Busy              db      0       ; 08D3 - prevents re-entry
CursorHidden           db      0       ; 08D4 - VGA cursor currently hidden
TSRDisabled            db      0       ; 08D5 - /-d option
IdleDelay              dw      0       ; 08D6 - simple delay/debounce counter
Reserved_08D8         db      0       ; 08D8 - cleared by the keyboard path;
                                      ;       no surviving code sets it to 1
LastScanCode           db      0       ; 08D9 - last raw keyboard scan code

; -----------------------------------------------------------------------------
; 08DAh..0ADAh -- dynamically built DOS search pattern
;
; The normal path parser writes the current path/token here, then appends '*',
; '.*', or the short/long extension patterns used by the search routines.
; 051h?  The exact maximum is 201h bytes including room for the terminator.
; -----------------------------------------------------------------------------

SearchPattern          db      201h dup (0)        ; 08DA..0ADAh

; -----------------------------------------------------------------------------
; 0ADBh..0EDBh -- BIOS keyboard injection queue
;
; Entries are consumed by INT 16h/AH=05h as scan/ASCII pairs.  A terminating
; zero marks the end.  FFh in the scan-code position is used by the command-line
; rewrite sequence as a special marker.
; -----------------------------------------------------------------------------

KeyInjectionQueue      db      401h dup (0)        ; 0ADB..0EDBh

QueueIndex             dw      0                   ; 0EDCh - next byte to feed
QueueBuildLength       dw      0                   ; 0EDEh - bytes currently built

; -----------------------------------------------------------------------------
; 0EE0h..110Eh -- overlaid work area
; -----------------------------------------------------------------------------

WorkArea                label   byte
WorkAreaStorage         db      22Fh dup (0)        ; 0EE0..110Eh

; During INT 09h the first byte is a length and the following bytes contain a
; command-line snapshot copied into KeyInjectionQueue.  The same storage is
; then reused by the expansion logic, saving a substantial amount of TSR RAM.
CommandLineSnapshot     equ     WorkArea            ; 0EE0h, length + text

; Cursor/path bookkeeping used by ExpandCommandLine.
ScreenLineBase          equ     WorkArea+08h        ; 0EE8h
CursorVideoOffset       equ     WorkArea+0Ah        ; 0EEAh
LastPathSeparator       equ     WorkArea+0Ch        ; 0EECh
PathPrefixLength        equ     WorkArea+0Eh        ; 0EEEh
PatternLength            equ     WorkArea+10h        ; 0EF0h
ScreenRestorePending    equ     WorkArea+12h        ; 0EF2h

; Result of the current FindFirst/FindNext operation.
FoundNameBuffer         equ     WorkArea+13h        ; 0EF3h

; Lower-case/normalised comparison copy used when deciding whether a returned
; name matches the current candidate.  Only the first 103h bytes are explicitly
; compared by the surviving code; the surrounding work area provides some
; additional headroom.
CompareNameBuffer       equ     WorkArea+11Dh       ; 0FFDh

; Search/result flags.  These overlap the tail of CompareNameBuffer and are
; therefore only meaningful after the comparison phase has finished.
MatchCount              equ     WorkArea+227h       ; 1107h
MatchIsDirectory        equ     WorkArea+228h       ; 1108h
HasCommandToken         equ     WorkArea+229h       ; 1109h
Reserved_110A           equ     WorkArea+22Ah       ; 110Ah
PrefixRequired          equ     WorkArea+22Bh       ; 110Bh
AppendFinalSpace        equ     WorkArea+22Ch       ; 110Ch
AppendFinalBackslash    equ     WorkArea+22Dh       ; 110Dh
UseLongFilenames        equ     WorkArea+22Eh       ; 110Eh

; -----------------------------------------------------------------------------
; 110Fh..1119h -- tiny executable-extension table
;
; This is intentionally not stored as three independent strings.  The code
; copies '.BAT', 'COM' and 'EXE' in pieces when constructing alternate search
; patterns.  There is no need for a second terminating zero after 'EXE'.
; -----------------------------------------------------------------------------

ExecutableSuffixes      db      '.bat', 00h, 'comexe'       ; 110F..1119h

; -----------------------------------------------------------------------------
; DOS / InDOS / DTA bookkeeping
; -----------------------------------------------------------------------------

OriginalDtaSegment      dw      0                   ; 111Ah
OriginalDtaOffset       dw      0                   ; 111Ch
SavedDtaSegment         dw      0                   ; 111Eh
SavedDtaOffset          dw      0                   ; 1120h
InDosSegment            dw      0                   ; 1122h - DOS InDOS flag ptr
InDosOffset             dw      0                   ; 1124h

; -----------------------------------------------------------------------------
; 1126h..1263h -- Windows 9x LFN FindFirst/FindNext result structure
;
; Size is exactly 13Eh bytes, matching the DOS 7/Windows 9x LFN find-data
; structure.  In the code the long filename itself is read from offset +2Ch,
; i.e. absolute address 1152h.
; -----------------------------------------------------------------------------

LfnFindData             db      13Eh dup (0)         ; 1126..1263h

LfnSearchHandle         dw      0                   ; 1264h
LfnSearchAttributes     dw      0                   ; 1266h
QuoteState              db      0                   ; 1268h
AppendSpaceFound        db      0                   ; 1269h
QuoteCopyRequired       db      0                   ; 126Ah
TrailingQuoteRequired   db      0                   ; 126Bh
QuoteCount              dw      0                   ; 126Ch

; =============================================================================
; END OF RESIDENT IMAGE
; =============================================================================
;
; This label is not just descriptive: the installer below really begins at
; ResidentEnd, and the TSR termination code above keeps memory only through
; the paragraph-rounded boundary.  The parser, status code and all installer
; strings below this point therefore do NOT remain resident.
;
ResidentEnd LABEL BYTE          ; automatically follows the last resident byte
InstallerStart EQU ResidentEnd   ; installer begins here

; =============================================================================
; NON-RESIDENT INSTALLER / UNINSTALLER / COMMAND-LINE PARSER
; =============================================================================

        cld
126Fh:  mov    ah,0x9
1271h:  mov    dx,0x1630
1274h:  int    0x21
1276h:  call   0x14af
1279h:  cmp    BYTE PTR ds:0x1b74,0x1
127Eh:  jne    0x128f
1283h:  mov    ah,0x9
1285h:  mov    dx,0x1734
1288h:  int    0x21
128Ah:  mov    ax,0x4c00
128Dh:  int    0x21
128Fh:  mov    ah,0x34
1291h:  int    0x21
1293h:  mov    WORD PTR ds:0x1122,es
1297h:  mov    WORD PTR ds:0x1124,bx
129Bh:  mov    ax,0x4711
129Eh:  mov    dx,0x815
12A1h:  mov    si,0x103
12A4h:  int    0x21
12A6h:  mov    es,ax
12A8h:  mov    di,0x103
12ABh:  mov    si,di
12ADh:  mov    cl,BYTE PTR [si]
12AFh:  xor    ch,ch
12B1h:  repz cmps BYTE PTR ds:[si],BYTE PTR es:[di]
12B3h:  jne    0x12be
12B8h:  mov    BYTE PTR ds:0x1b70,0x1
12BEh:  push   es
12BFh:  pop    cx
12C0h:  mov    ax,0x3509
12C3h:  int    0x21
12C5h:  mov    WORD PTR ds:0x10b,bx
12C9h:  mov    WORD PTR ds:0x10d,es
12CDh:  cmp    bx,0x117
12D1h:  jne    0x12e2
12D6h:  cmp    WORD PTR ds:0x10d,cx
12DAh:  jne    0x12e2
12DFh:  jmp    0x12e8
12E2h:  mov    BYTE PTR ds:0x1b71,0x0
12E8h:  mov    ax,0x3521
12EBh:  int    0x21
12EDh:  mov    WORD PTR ds:0x10f,bx
12F1h:  mov    WORD PTR ds:0x111,es
12F5h:  cmp    bx,0x1a0
12F9h:  jne    0x130a
12FEh:  cmp    WORD PTR ds:0x111,cx
1302h:  jne    0x130a
1307h:  jmp    0x1310
130Ah:  mov    BYTE PTR ds:0x1b71,0x0
1310h:  mov    ax,0x3528
1313h:  int    0x21
1315h:  mov    WORD PTR ds:0x113,bx
1319h:  mov    WORD PTR ds:0x115,es
131Dh:  cmp    bx,0x1d2
1321h:  jne    0x1332
1326h:  cmp    WORD PTR ds:0x115,cx
132Ah:  jne    0x1332
132Fh:  jmp    0x1338
1332h:  mov    BYTE PTR ds:0x1b71,0x0
1338h:  cmp    BYTE PTR ds:0x1b70,0x0
133Dh:  je     0x1342
133Fh:  jmp    0x140c
1342h:  cmp    BYTE PTR ds:0x1b73,0x1
1347h:  jne    0x1358
134Ch:  mov    ah,0x9
134Eh:  mov    dx,0x1ad1
1351h:  int    0x21
1353h:  mov    ax,0x4c00
1356h:  int    0x21
1358h:  mov    ah,0x9
135Ah:  mov    dx,0x1a4f
135Dh:  int    0x21
135Fh:  mov    ax,0x4800
1362h:  int    0x2f
1364h:  cmp    al,0x0
1366h:  jne    0x137c
136Bh:  mov    ah,0x9
136Dh:  mov    dx,0x1ac8
1370h:  int    0x21
1372h:  mov    dx,0x1b51
1375h:  int    0x21
1377h:  mov    ax,0x4c00
137Ah:  int    0x21
137Ch:  mov    ah,0x2f
137Eh:  int    0x21
1380h:  mov    WORD PTR ds:0x111a,es
1384h:  mov    WORD PTR ds:0x111c,bx
1388h:  mov    ax,0x2509
138Bh:  mov    dx,0x117
138Eh:  int    0x21
1390h:  mov    ax,0x2521
1393h:  mov    dx,0x1a0
1396h:  int    0x21
1398h:  mov    ax,0x2528
139Bh:  mov    dx,0x1d2
139Eh:  int    0x21
13A0h:  mov    es,WORD PTR cs:0x2c
13A5h:  mov    ah,0x49
13A7h:  int    0x21
13A9h:  mov    ah,0x9
13ABh:  mov    dx,0x1ab7
13AEh:  int    0x21
13B0h:  push   cs
13B1h:  pop    es
13B2h:  mov    ah,0x9
13B4h:  mov    dx,0x1a84
13B7h:  int    0x21
13B9h:  mov    BYTE PTR ds:0x8da,0x2a
13BEh:  mov    BYTE PTR ds:0x8db,0x0
13C3h:  mov    ax,0x714e
13C6h:  mov    cx,0xff
13C9h:  xor    si,si
13CBh:  mov    dx,0x8da
13CEh:  mov    di,0x1126
13D1h:  int    0x21
13D3h:  push   ax
13D4h:  jae    0x13f0
13D9h:  cmp    ax,0x7100
13DCh:  jne    0x13f0
13E1h:  mov    BYTE PTR ds:0x110e,0x0
13E6h:  mov    ah,0x9
13E8h:  mov    dx,0x1ac8
13EBh:  int    0x21
13EDh:  jmp    0x13f7
13F0h:  mov    ah,0x9
13F2h:  mov    dx,0x1abe
13F5h:  int    0x21
13F7h:  mov    ax,0x71a1
13FAh:  pop    bx
13FBh:  int    0x21
13FDh:  call   0x15b6
1400h:  mov    ax,0x3100           ; terminate and stay resident
1403h:  mov    dx,OFFSET ResidentEnd ; address of first non-resident byte
1406h:  shr    dx,0x4
1409h:  inc    dx                  ; same paragraph rounding as original
140Ah:  int    0x21                 ; DOS discards everything beyond it
140Ch:  mov    es,cx
140Eh:  mov    ah,0x9
1410h:  mov    dx,0x19f3
1413h:  int    0x21
1415h:  cmp    BYTE PTR ds:0x1b72,0x1
141Ah:  je     0x142e
141Fh:  mov    ah,0x9
1421h:  mov    dx,0x1a21
1424h:  int    0x21
1426h:  call   0x15b6
1429h:  mov    ax,0x4c00
142Ch:  int    0x21
142Eh:  cmp    BYTE PTR ds:0x1b73,0x0
1433h:  jne    0x144a
1438h:  mov    ah,0x9
143Ah:  mov    dx,0x1a38
143Dh:  int    0x21
143Fh:  call   0x14af
1442h:  call   0x15b6
1445h:  mov    ax,0x4c00
1448h:  int    0x21
144Ah:  mov    ah,0x9
144Ch:  mov    dx,0x1a0a
144Fh:  int    0x21
1451h:  cmp    BYTE PTR ds:0x1b71,0x1
1456h:  jne    0x1498
145Bh:  push   ds
145Ch:  mov    ax,0x2509
145Fh:  mov    ds,WORD PTR es:0x10d
1464h:  mov    dx,WORD PTR es:0x10b
1469h:  int    0x21
146Bh:  mov    ax,0x2521
146Eh:  mov    ds,WORD PTR es:0x111
1473h:  mov    dx,WORD PTR es:0x10f
1478h:  int    0x21
147Ah:  mov    ax,0x2528
147Dh:  mov    ds,WORD PTR es:0x115
1482h:  mov    dx,WORD PTR es:0x113
1487h:  int    0x21
1489h:  pop    ds
148Ah:  mov    ah,0x49
148Ch:  int    0x21
148Eh:  mov    ah,0x9
1490h:  mov    dx,0x1ab7
1493h:  int    0x21
1495h:  jmp    0x14aa
1498h:  mov    BYTE PTR es:0x8d5,0x1
149Eh:  mov    ah,0x9
14A0h:  mov    dx,0x1b39
14A3h:  int    0x21
14A5h:  mov    dx,0x1af5
14A8h:  int    0x21
14AAh:  mov    ax,0x4c00
14ADh:  int    0x21

; ------------------------------------------------------------------

; ParseOptions / command line parser
;
; Handle the command-line switches: enable/disable, LFN mode, trailing
; backslash, trailing space, uninstall and help.  The parser is intentionally
; compact and case-insensitive.

; ------------------------------------------------------------------
14AFh:  mov    si,0x80
14B2h:  xor    ch,ch
14B4h:  mov    cl,BYTE PTR [si]
14B6h:  add    cx,0x80
14BAh:  inc    si
14BBh:  cmp    si,cx
14BDh:  jbe    0x14c2
14BFh:  jmp    0x15b5
14C2h:  cmp    BYTE PTR [si],0x2d
14C5h:  je     0x14d5
14CAh:  cmp    BYTE PTR [si],0x2f
14CDh:  je     0x14d5
14D2h:  inc    si
14D3h:  jmp    0x14bb
14D5h:  inc    si
14D6h:  cmp    BYTE PTR [si],0x21
14D9h:  jb     0x14bb
14DBh:  mov    BYTE PTR ds:0x1b72,0x1
14E1h:  cmp    BYTE PTR [si],0x44
14E4h:  jne    0x14f1
14E9h:  mov    BYTE PTR es:0x8d5,0x1
14EFh:  jmp    0x14d5
14F1h:  cmp    BYTE PTR [si],0x64
14F4h:  jne    0x1501
14F9h:  mov    BYTE PTR es:0x8d5,0x0
14FFh:  jmp    0x14d5
1501h:  cmp    BYTE PTR [si],0x48
1504h:  je     0x151c
1509h:  cmp    BYTE PTR [si],0x68
150Ch:  je     0x151c
1511h:  cmp    BYTE PTR [si],0x3f
1514h:  je     0x151c
1519h:  jmp    0x1524
151Ch:  mov    BYTE PTR ds:0x1b74,0x1
1522h:  jmp    0x14d5
1524h:  cmp    BYTE PTR [si],0x4c
1527h:  jne    0x1534
152Ch:  mov    BYTE PTR es:0x110e,0x1
1532h:  jmp    0x14d5
1534h:  cmp    BYTE PTR [si],0x6c
1537h:  jne    0x1544
153Ch:  mov    BYTE PTR es:0x110e,0x0
1542h:  jmp    0x14d5
1544h:  cmp    BYTE PTR [si],0x50
1547h:  jne    0x1554
154Ch:  mov    BYTE PTR es:0x110d,0x1
1552h:  jmp    0x14d5
1554h:  cmp    BYTE PTR [si],0x70
1557h:  jne    0x1565
155Ch:  mov    BYTE PTR es:0x110d,0x0
1562h:  jmp    0x14d5
1565h:  cmp    BYTE PTR [si],0x53
1568h:  jne    0x1576
156Dh:  mov    BYTE PTR es:0x110c,0x1
1573h:  jmp    0x14d5
1576h:  cmp    BYTE PTR [si],0x73
1579h:  jne    0x1587
157Eh:  mov    BYTE PTR es:0x110c,0x0
1584h:  jmp    0x14d5
1587h:  cmp    BYTE PTR [si],0x55
158Ah:  je     0x159a
158Fh:  cmp    BYTE PTR [si],0x75
1592h:  je     0x159a
1597h:  jmp    0x15a3
159Ah:  mov    BYTE PTR ds:0x1b73,0x1
15A0h:  jmp    0x14d5
15A3h:  mov    ah,BYTE PTR [si]
15A5h:  mov    BYTE PTR ds:0x1724,ah
15A9h:  mov    ah,0x9
15ABh:  mov    dx,0x16ff
15AEh:  int    0x21
15B0h:  mov    ax,0x4c00
15B3h:  int    0x21
15B5h:  ret

; ------------------------------------------------------------------

; ShowStatus
;
; Print the current PathExp state and option flags.

; ------------------------------------------------------------------
15B6h:  mov    di,0x1975
15B9h:  cmp    BYTE PTR es:0x8d5,0x1
15BFh:  jne    0x15ca
15C4h:  mov    si,0x1ab1
15C7h:  jmp    0x15cd
15CAh:  mov    si,0x1ab4
15CDh:  call   0x1626
15D0h:  mov    di,0x19c5
15D3h:  cmp    BYTE PTR es:0x110d,0x1
15D9h:  jne    0x15e4
15DEh:  mov    si,0x1aab
15E1h:  jmp    0x15e7
15E4h:  mov    si,0x1aae
15E7h:  call   0x1626
15EAh:  mov    di,0x199d
15EDh:  cmp    BYTE PTR es:0x110e,0x1
15F3h:  jne    0x15fe
15F8h:  mov    si,0x1aab
15FBh:  jmp    0x1601
15FEh:  mov    si,0x1aae
1601h:  call   0x1626
1604h:  mov    di,0x19ed
1607h:  cmp    BYTE PTR es:0x110c,0x1
160Dh:  jne    0x1618
1612h:  mov    si,0x1aab
1615h:  jmp    0x161b
1618h:  mov    si,0x1aae
161Bh:  call   0x1626
161Eh:  mov    ah,0x9
1620h:  mov    dx,0x193c
1623h:  int    0x21
1625h:  ret

; ------------------------------------------------------------------
; Copy3Bytes (small status helper)
; ------------------------------------------------------------------
1626h:  push   es
1627h:  push   cs
1628h:  pop    es
1629h:  mov    cx,0x3
162Ch:  rep movs BYTE PTR es:[di],BYTE PTR ds:[si]
162Eh:  pop    es
162Fh:  ret


; ==================================================================

; Install / resident setup
;
; Parse the command line, detect DOSKEY/LFN support, capture the old interrupt
; vectors and install the resident hooks.  The unload path restores vectors
; only when the corresponding handler is still at the head of the chain.

; ==================================================================
; -----------------------------------------------------------------------------
; Human-readable strings and small static tables
; -----------------------------------------------------------------------------
;
; All DOS INT 21h/AH=09h strings are terminated with '$'.  Several routines
; deliberately point into the middle of larger strings instead of keeping
; separate copies.  Those internal entry points are labelled below as well.
; -----------------------------------------------------------------------------

ProgramBanner:
        db      'Path Expand v0.05b:0021; Copyright (c) by Tobias Melchers <tmelchers@gmx.net>', 0Dh,0Ah
        db      0Dh,0Ah
        db      'This version is a beta release! Please do not distribute!', 0Dh,0Ah
        db      'If you encounter any bugs please report to <tmelchers@gmx.net>', 0Dh,0Ah
        db      0Dh,0Ah, '$'

; Error message followed immediately by the full help text.  The command-line
; parser points at 16FFh when an unknown option is encountered; normal /-h help
; starts at the embedded SyntaxText label below.
UnknownOptionAndHelp:
        db      'Error: unknown command-line option (" ") specified!', 0Dh,0Ah
        db      0Dh,0Ah
SyntaxText:
        db      'Syntax: PATHEXP.COM [<-|/><option>]', 0Dh,0Ah
        db      0Dh,0Ah
        db      '  Options:', 0Dh,0Ah
        db      '    -D,-d           Toggles TSR disabled switch', 0Dh,0Ah
        db      '    -H,-?           Displays this screen', 0Dh,0Ah
        db      '    -L,-l           Toggles long filename support', 0Dh,0Ah
        db      '    -P,-p           Toggles adding of final path separator', 0Dh,0Ah
        db      '    -S,-s           Toggles adding of final space', 0Dh,0Ah
        db      '    -U              Tries to remove the resident copy', 0Dh,0Ah
        db      0Dh,0Ah
        db      'Note: Some options are case sensitive. When altering a switch an uppercase ', 0Dh,0Ah
        db      '      letter will enable the option while a lowercase letter will disable it.', 0Dh,0Ah
        db      0Dh,0Ah, '$'

; -----------------------------------------------------------------------------
; Status display template.  The individual line labels are exactly where the
; original code points DI before copying the three-character status value.
; -----------------------------------------------------------------------------

StatusReport:
        db      0Dh,0Ah, 'TSR status-report:', 0Dh,0Ah
        db      '      TSR disabled               :    ', 0Dh,0Ah
StatusLongFilename:
        db      '      Long filename support      :    ', 0Dh,0Ah
StatusFinalSeparator:
        db      '      Final path separator adding:    ', 0Dh,0Ah
StatusFinalSpace:
        db      '      Final space adding         :    ', 0Dh,0Ah
StatusEnd:
        db      '$'

; -----------------------------------------------------------------------------
; Short progress/status strings
; -----------------------------------------------------------------------------

ActiveCopyDetected:
        db      'Active copy detected; ', '$'
AttemptingRemoval:
        db      'attempting removal ...', '$'
ReportingStatus:
        db      'reporting status ...', 0Dh,0Ah, '$'
UpdatingOptions:
        db      'updating options ...', 0Dh,0Ah, '$'
NoActiveCopy:
        db      'No active copy detected; attempting installation ...', '$'
CheckingLFN:
        db      'Checking for long filename support ...', '$'

; These five entry points intentionally share one compact string.  The status
; reporter copies exactly three characters from whichever alias it needs.
OptionWords:
OnWord:
        db      'on '
OffWord:
        db      'off'
YesWord:
        db      'yes'
NoWord:
        db      'no '
DoneWord:
        db      'done', 0Dh,0Ah, '$'

Enabled:
        db      'enabled', 0Dh,0Ah, '$'
Failed:
        db      'failed', 0Dh,0Ah, '$'

NoResidentCopy:
        db      'Error: no resident copy detected!', 0Dh,0Ah, '$'
HookConflict:
        db      'Error: either int 08h, 21h or 28h has been hooked by another TSR!', 0Dh,0Ah, '$'
FailedDisabling:
        db      'failed, disabling TSR', 0Dh,0Ah, '$'
DosKeyMissing:
        db      'Error: DosKey not installed!', 0Dh,0Ah, '$'

; -----------------------------------------------------------------------------
; 1B70h..1B74h -- installer/parser state
; -----------------------------------------------------------------------------

ResidentPresent         db      0                   ; 1B70h
InterruptChainIntact    db      0                   ; 1B71h
OptionsSpecified        db      0                   ; 1B72h
UninstallRequested      db      0                   ; 1B73h
HelpRequested           db      0                   ; 1B74h

        END     100h
