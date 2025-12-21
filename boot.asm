; ============================================================================
; BARE METAL TETRIS - 16-bit x86 Bootloader
; ============================================================================
; Author   : danko1122q
; Project  : Tetrisos (Bare Metal Game)
; License  : Custom Open Source License
;
; Description:
;   This boot sector is responsible for initializing the CPU environment
;   in real mode, loading the second-stage Tetris kernel from disk into
;   memory, and transferring execution to it.
;
;   This bootloader DOES NOT contain game logic.
;   Its only job is to load and jump to the main game.
;
; Memory Layout:
;   0000:7C00  -> Boot sector (this file)
;   0000:8000  -> Tetris kernel (tetris.asm)
;
; Boot Mode:
;   BIOS Legacy Mode (Real Mode, 16-bit)
; ============================================================================

[org 0x7C00]                 ; BIOS loads boot sector here (physical 0x7C00)

; ----------------------------------------------------------------------------
; 1. CPU & SEGMENT INITIALIZATION
; ----------------------------------------------------------------------------
; Disable interrupts while setting segment registers and stack.
; This prevents undefined behavior if an interrupt occurs mid-setup.
; ----------------------------------------------------------------------------

cli                          ; Disable hardware interrupts

xor ax, ax                   ; AX = 0
mov ds, ax                   ; Data Segment = 0
mov es, ax                   ; Extra Segment = 0
mov ss, ax                   ; Stack Segment = 0

mov sp, 0x7A00               ; Initialize stack BELOW bootloader
                             ; Stack grows downward, so this avoids overwriting
                             ; boot sector code and data.

sti                          ; Re-enable interrupts

; ----------------------------------------------------------------------------
; 2. SAVE BOOT DRIVE NUMBER
; ----------------------------------------------------------------------------
; BIOS provides the boot drive number in DL:
;   0x00 = Floppy
;   0x80 = First Hard Disk / USB
; We store it so disk reads later are reliable.
; ----------------------------------------------------------------------------

mov [BOOT_DRIVE], dl

; ----------------------------------------------------------------------------
; 3. LOAD TETRIS KERNEL FROM DISK
; ----------------------------------------------------------------------------
; We load the game kernel starting from sector 2 (CHS addressing).
; Sector 1 is this bootloader.
;
; Target memory address:
;   ES:BX = 0000:8000
; ----------------------------------------------------------------------------

mov ah, 0x02                 ; BIOS disk service: Read sectors
mov al, 8                    ; Number of sectors to read (8 * 512 = 4 KB)

mov ch, 0                    ; Cylinder 0
mov dh, 0                    ; Head 0
mov cl, 2                    ; Sector 2 (first sector after boot sector)

mov dl, [BOOT_DRIVE]         ; Restore boot drive number
mov bx, 0x8000               ; Load destination offset
                             ; ES is already 0x0000

int 0x13                     ; BIOS disk interrupt
jc disk_error                ; If Carry Flag set, disk read failed

; ----------------------------------------------------------------------------
; 4. TRANSFER CONTROL TO TETRIS KERNEL
; ----------------------------------------------------------------------------
; Use FAR jump to ensure CS is explicitly set.
; This is required for real hardware reliability.
; ----------------------------------------------------------------------------

jmp 0x0000:0x8000            ; Jump to loaded Tetris kernel

; ----------------------------------------------------------------------------
; DISK ERROR HANDLER
; ----------------------------------------------------------------------------
; If disk loading fails, print 'E' and halt the system.
; ----------------------------------------------------------------------------

disk_error:
    mov ah, 0x0E             ; BIOS teletype output
    mov al, 'E'              ; Print error indicator
    int 0x10
    jmp $                    ; Infinite loop (halt execution)

; ----------------------------------------------------------------------------
; DATA AREA
; ----------------------------------------------------------------------------

BOOT_DRIVE db 0              ; Stores BIOS boot drive number

; ----------------------------------------------------------------------------
; BOOT SECTOR PADDING & SIGNATURE
; ----------------------------------------------------------------------------
; Fill remaining bytes with zero and append boot signature.
; ----------------------------------------------------------------------------

times 510 - ($ - $$) db 0    ; Pad to 510 bytes
dw 0xAA55                    ; Mandatory boot signature
