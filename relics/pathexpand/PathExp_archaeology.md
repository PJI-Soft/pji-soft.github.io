# PathExp v0.05b — Archaeological Notes

## What survived

`PathExp.com` is 6773 bytes and contains the resident code, installation/removal code, data buffers and all user-facing strings. The original source is not present.

The binary is a DOS `.COM` image (`ORG 100h`) and begins with a jump from `0100h` to `126Eh`, leaving the resident implementation and state near the front of the image and the installer/parser near the end.

## Reconstructed architecture

### Resident side

- `INT 09h` — keyboard hardware interrupt. Watches the keyboard controller at port `60h`, specifically the TAB scan code (`0Fh`).
- `INT 21h` — private resident-query API. The magic pair is `AX=4711h`, `DX=0815h`; `DS:SI` is compared against the embedded `PathExp` signature and the resident segment is returned in `AX`.
- `INT 28h` — DOS idle hook. This is where the TSR does the comparatively expensive work and injects synthetic keystrokes.

### Expansion pipeline

1. TAB is detected in the keyboard ISR.
2. The current screen cursor is obtained through BIOS `INT 10h/AH=03h`.
3. The text-mode screen is read directly from `B800h`.
4. The command line is scanned backwards, in character/attribute pairs.
5. Quotes are tracked and path separators are identified.
6. A search pattern is constructed.
7. DOS 8.3 search (`INT 21h/AH=4Eh/4Fh`) is performed.
8. If enabled, DOS LFN search (`INT 21h/AX=714Eh/714Fh`, close `71A1h`) is also used.
9. The resulting expansion is placed into an injection buffer.
10. `INT 28h` feeds the expansion into the BIOS keyboard buffer using `INT 16h/AH=05h`.

This explains the program's dependency on DOSKEY: the TSR is effectively feeding characters back into the normal command-line input machinery rather than maintaining a private command interpreter.

## State variables inferred from usage

| Binary address | Reconstructed name | Likely meaning |
|---|---|---|
| `08D2` | `ExpandPending` | TAB requested an expansion |
| `08D3` | `IdleBusy` | reentrancy guard for INT 28h |
| `08D4` | `CursorHidden` | cursor currently hidden |
| `08D5` | `TSRDisabled` | master enable/disable state |
| `08D6` | `IdleDelay` | countdown before another action |
| `08D8` | `LFNEnabled` / related mode state | LFN-related option/state |
| `08D9` | `LastScanCode` | previous keyboard scan code |
| `0ADB` | `InjectBuffer` | pending synthetic keystrokes |
| `0EDC` | `InjectPointer` | current position in injection buffer |
| `0EE8` | cursor/screen base | saved cursor-derived offset |
| `0EEA` | command cursor offset | B800h address of current cursor |
| `0EEC` | path separator count/position state | derived while scanning token |
| `0EEE` | token/path boundary | derived length/offset |
| `0EF0` | token length | copied command token length |
| `0EF2` | cursor restore state | pending cursor handling |
| `0EF3` | current search path | normalized path string |
| `0FFDh` | 8.3 result name | temporary search result |
| `1107..110E` | parser/search flags | state flags for matching and formatting |
| `110F` | option/data bytes | small fixed strings/format data |
| `1266..126C` | search/path counters | temporary expansion state |
| `1268` | `Quoted` | quote parsing state |
| `1269` | `Match...` flag | search result state |
| `126A` | quote/path formatting state | output construction flag |
| `126B` | another formatting flag | output construction flag |
| `126C` | quote count | number of quotes encountered |

These names are deliberately approximate. A disassembly can show *what* a byte is used for, but usually not the author's original conceptual name.

## Particularly nice bits of the original

### 1. Unload safety

The installer obtains and saves the original vectors for INT 09h, 21h and 28h. The removal path does not blindly restore them: the binary checks that the vectors still point to its own handlers. That avoids ripping another TSR out of the interrupt chain if another program was installed after PathExp.

### 2. DOS reentrancy awareness

The INT 28h handler calls `INT 21h/AH=62h` and compares the current PSP against stored state before proceeding. There is also an explicit busy flag and a delay counter. This is exactly the sort of defensive machinery required for a DOS TSR that wants to perform filesystem operations.

### 3. Direct screen inspection

The command line is reconstructed by reading `B800h`, using two bytes per character (character + attribute). This avoids having to depend on an undocumented DOSKEY internal command-line buffer.

### 4. BIOS keyboard-buffer injection

The expansion is not printed directly. It is inserted with `INT 16h/AH=05h`. That is a particularly elegant way to let the existing DOS/DOSKEY input machinery consume the result.

### 5. 8.3 + LFN support

The code contains both classic DOS `4Eh/4Fh` searching and the DOS 7+ long-filename calls. It also checks the LFN API at installation time and disables that path if it is unavailable.

## One amusing historical artefact

The embedded error text says:

> Error: either int 08h, 21h or 28h has been hooked by another TSR!

The actual resident handler installed by the binary is clearly **INT 09h**, not INT 08h. The message therefore appears to contain a simple typo left in the source.

## About the NOPs

There are hundreds of single `NOP`s and groups of three `NOP`s. Their distribution is highly suggestive of iterative development and patching. They often occur immediately after conditional branches and before blocks that look like later additions. They are not required by the CPU and do not form a meaningful algorithmic pattern.

The reconstructed source therefore does not pretend to know whether those NOPs were deliberately placed as patch space, generated by a macro/assembler convention, or left over from an earlier version.

## Confidence levels

**High confidence:** interrupt vectors, DOS/BIOS calls, magic API values, screen memory use, TAB handling, DTA handling, 8.3/LFN search calls, user-visible options, resident signature, major control-flow boundaries.

**Medium confidence:** semantic names of state bytes, exact division between helper procedures, some parser terminology, exact reason for a few state flags.

**Low confidence:** original procedure names, exact source formatting, original macros/equates, comments, and a handful of small helper boundaries.

## The fun part

The surviving binary is unusually friendly to reconstruction because the programmer left a lot of structure in it: separate interrupt handlers, separate search paths, explicit state bytes, recognizable DOS API calls, and a substantial amount of diagnostic text. It is therefore possible to reconstruct not just a disassembly but a plausible source-level design.
