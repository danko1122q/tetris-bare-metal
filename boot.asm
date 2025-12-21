; ============================================================================
; BARE METAL TETRIS - 16-bit x86 Bootloader
; ============================================================================
; Function: Initializes CPU environment and loads the game kernel from disk.
; Location: Physical Sector 1 of the boot media (LBA 0).
; Target: Loaded by BIOS at memory address 0x7C00.
; ============================================================================

[org 0x7c00]              ; Directive to set the assembly origin to 0x7C00

    ; ------------------------------------------------------------------------
    ; 1. SYSTEM INITIALIZATION
    ; ------------------------------------------------------------------------
    xor ax, ax            ; Clear AX register (set to 0)
    mov ds, ax            ; Set Data Segment (DS) to 0
    mov es, ax            ; Set Extra Segment (ES) to 0
    mov ss, ax            ; Set Stack Segment (SS) to 0
    mov sp, 0x7c00        ; Set Stack Pointer (SP) to 0x7C00 (Stack grows downwards)
    
    mov [BOOT_DRIVE], dl  ; BIOS passes the boot drive index in DL.
                          ; Store it for later use during disk interrupts.

    ; ------------------------------------------------------------------------
    ; 2. DISK LOAD ROUTINE (Loading Kernel)
    ; ------------------------------------------------------------------------
    ; This routine transfers the game code from Sector 2 to RAM address 0x8000
    
    mov ah, 0x02          ; BIOS Function: Read Sectors from Drive
    mov al, 8             ; Number of sectors to read (8 sectors = 4KB)
    mov ch, 0             ; Cylinder index = 0
    mov dh, 0             ; Head/Side index = 0
    mov cl, 2             ; Sector index = 2 (Sector 1 is this bootloader)
    mov dl, [BOOT_DRIVE]  ; Use the drive index stored during initialization
    mov bx, 0x8000        ; Target Buffer: ES:BX = 0x0000:0x8000
    int 0x13              ; Invoke BIOS Disk Service Interrupt
    
    jc disk_error         ; Jump to error handler if Carry Flag is set (read failed)

    ; ------------------------------------------------------------------------
    ; 3. EXECUTION HANDOVER
    ; ------------------------------------------------------------------------
    jmp 0x8000            ; Far jump to the start of the loaded game kernel.
                          ; The CPU now starts executing the Tetris logic.

; ----------------------------------------------------------------------------
; ERROR HANDLER: Triggered if Disk I/O fails
; ----------------------------------------------------------------------------
disk_error:
    mov ah, 0x0e          ; BIOS Function: Teletype Output (Print Character)
    mov al, 'E'           ; Output 'E' to signal a Disk Read Error
    int 0x10              ; Invoke BIOS Video Service Interrupt
    jmp $                 ; Infinite loop (Halt the system)

; ----------------------------------------------------------------------------
; DATA STORAGE & BOOT SIGNATURE
; ----------------------------------------------------------------------------
BOOT_DRIVE: db 0          ; Variable to store the boot device ID

times 510-($-$$) db 0     ; Padding: Fill remaining bytes with zero up to byte 510
dw 0xaa55                 ; Boot Signature: Required by BIOS to recognize the disk as bootable
