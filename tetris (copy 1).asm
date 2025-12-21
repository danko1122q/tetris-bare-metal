; ============================================================================
; BARE METAL TETRIS - 16-bit x86 Assembly
; ============================================================================
; A classic Tetris game written in pure x86 assembly language
; Runs directly on bare metal without an operating system
;
; Original Author: Unknown
; Modified by: Dava (2024)
; 
; License: MIT License
; See LICENSE file for full license text
; 
; This implementation features:
; - Classic Tetris gameplay with 7 tetrimino types
; - Pause/Resume functionality
; - Score tracking
; - Line clearing with gravity
; - Infinite rotation for all pieces
; ============================================================================

[org 0x8000]

; ============================================================================
; MACROS
; ============================================================================

; Sleep macro - delays execution for specified microseconds
; Parameters: %1 = delay in microseconds
%macro sleep 1
    pusha
    xor cx, cx
    mov dx, %1
    mov ah, 0x86
    int 0x15
    popa
%endmacro

; Random brick selector using simple PRNG
; Uses system time as entropy source
; Returns: AL = brick type (0-6, shifted left by 3 bits)
%macro select_brick 0
    mov ah, 2
    int 0x1a                    ; Get system time
    mov al, byte [seed_value]
    xor ax, dx
    mov bl, 71
    mul bx                      ; Multiply by 71
    add ax, 13                  ; Add 13 (LCG parameters)
    mov byte [seed_value], al
    xor dx, dx
    mov bx, 7
    div bx                      ; Modulo 7 (7 tetrimino types)
    mov al, dl
    shl al, 3                   ; Shift to upper 3 bits
%endmacro

; Clear screen and set cursor
%macro clear_screen 0
    xor ax, ax
    int 0x10
    mov ah, 1
    mov cx, 0x2607
    int 0x10
%endmacro

; ============================================================================
; CONSTANTS
; ============================================================================

field_left_col:  equ 13         ; Left boundary of play field
field_width:     equ 14         ; Total width including borders
inner_width:     equ 12         ; Width of playable area
inner_first_col: equ 14         ; First column of playable area
start_row_col:   equ 0x0412     ; Starting position (row 4, col 18)

; ============================================================================
; SCREEN INITIALIZATION MACRO
; ============================================================================

%macro init_screen 0
    clear_screen
    mov dh, 3
    mov cx, 18
ia: push cx
    inc dh
    mov dl, field_left_col
    mov cx, field_width
    mov bx, 0x78                ; Gray background
    call set_and_write
    cmp dh, 21
    je ib
    inc dx
    mov cx, inner_width
    xor bx, bx                  ; Black background for play area
    call set_and_write
ib: pop cx
    loop ia
    call update_score_display
    call display_instructions
%endmacro

; ============================================================================
; MEMORY LOCATIONS
; ============================================================================

delay:      equ 0x9000          ; Fall delay counter
seed_value: equ 0x9002          ; PRNG seed
score:      equ 0x9004          ; Current score
temp_char:  equ 0x9006          ; Temporary character storage

; ============================================================================
; MAIN PROGRAM
; ============================================================================

section .text

; Restart routine - clears keyboard buffer before restart
do_restart:
    mov ah, 1
    int 0x16
    jz start_tetris
    xor ah, ah
    int 0x16
    jmp do_restart

; Main game initialization
start_tetris:
    ; Set 80x25 text mode
    mov ah, 0
    mov al, 3
    int 0x10
    
    ; Initialize data segments
    xor ax, ax
    mov ds, ax
    mov es, ax
    
    ; Reset score
    mov word [score], 0
    
    ; Initialize PRNG seed with system time
    mov ah, 2
    int 0x1a
    mov byte [seed_value], dl
    
    ; Draw game field
    init_screen

; ============================================================================
; MAIN GAME LOOP - NEW BRICK
; ============================================================================

new_brick:
    mov byte [delay], 100       ; Reset fall speed
    select_brick                ; Get random brick
    mov dx, start_row_col       ; Start position

; Brick fall loop
lp:
    call check_collision
    jne game_over               ; If collision at start, game over
    call print_brick

; ============================================================================
; INPUT HANDLING
; ============================================================================

wait_or_keyboard:
    xor cx, cx
    mov cl, byte [delay]
wait_a:
    push cx
    sleep 3000                  ; 3ms delay
    
    ; Check for keyboard input
    push ax
    mov ah, 1
    int 0x16
    mov cx, ax
    pop ax
    jz no_key
    
    call clear_brick
    
    ; ESC - Pause
    cmp ch, 0x01
    jne skip_pause
    jmp pause_game
skip_pause:
    
    ; R - Restart
    cmp ch, 0x13
    jne skip_restart
    jmp do_restart
skip_restart:
    
    ; Left Arrow
    cmp ch, 0x4b
    je left_arrow
    
    ; Up Arrow - Rotate
    cmp ch, 0x48
    je up_arrow
    
    ; Right Arrow
    cmp ch, 0x4d
    je right_arrow
    
    ; Down Arrow - Fast drop
    cmp ch, 0x50
    je fast_down
    
    jmp clear_keys

; Movement handlers
left_arrow:
    dec dx
    call check_collision
    je clear_keys
    inc dx
    jmp clear_keys
    
right_arrow:
    inc dx
    call check_collision
    je clear_keys
    dec dx
    jmp clear_keys
    
fast_down:
    mov byte [delay], 10        ; Increase fall speed
    jmp clear_keys
    
; Rotation handler with infinite rotation
up_arrow:
    mov bl, al                  ; Save original AL
    and bl, 11111000b           ; Extract brick type (upper 3 bits)
    
    ; Get current rotation (lower 3 bits)
    mov cl, al
    and cl, 00000111b
    
    ; Increment rotation +2 (each rotation = 2 byte offset)
    add cl, 2
    
    ; Modulo 8 for wrap around (4 rotations x 2 = 8)
    and cl, 00000111b
    
    ; Combine: brick type + new rotation
    or bl, cl
    mov al, bl
    
    ; Test collision with new rotation
    call check_collision
    je clear_keys               ; If collision, cancel rotation
    
clear_keys:
    call print_brick
    push ax
    xor ah, ah
    int 0x16                    ; Clear key from buffer
    pop ax
    
no_key:
    pop cx
    loop wait_a

; ============================================================================
; BRICK LANDING
; ============================================================================

    call clear_brick
    inc dh                      ; Move down one row
    call check_collision
    je lp                       ; Continue falling if no collision
    
    dec dh                      ; Move back up
    call print_brick            ; Lock brick in place
    call check_filled           ; Check for completed lines
    jmp new_brick

; ============================================================================
; GAME OVER
; ============================================================================

game_over:
    mov cx, 10
    mov dx, 0x0B0F              ; Row 11, Col 15
    mov bx, 0x004F              ; Red on white
    mov bp, game_over_msg
    mov ax, 0x1301
    int 0x10
    xor ax, ax
    int 0x16                    ; Wait for key
    jmp start_tetris

; ============================================================================
; PAUSE FUNCTIONALITY
; ============================================================================

pause_game:
    ; Save brick state before pause
    push ax
    push dx
    
    ; Display brick before pausing
    call print_brick
    
    ; Clear keyboard buffer
clear_kbd_buf:
    mov ah, 1
    int 0x16
    jz pause_display
    xor ah, ah
    int 0x16
    jmp clear_kbd_buf
    
pause_display:
    ; Save registers
    push bx
    push cx
    push di
    push es
    
    ; Set ES to video memory segment
    mov ax, 0xB800
    mov es, ax
    
    ; Calculate position: (row * 80 + col) * 2
    ; Row 11, Col 17
    mov ax, 11
    mov bx, 80
    mul bx
    add ax, 17
    shl ax, 1
    mov di, ax
    
    ; Attribute: Yellow on Black (0x0E)
    mov ah, 0x0E
    
    ; Write "PAUSED"
    mov al, 'P'
    stosw
    mov al, 'A'
    stosw
    mov al, 'U'
    stosw
    mov al, 'S'
    stosw
    mov al, 'E'
    stosw
    mov al, 'D'
    stosw
    
    ; Wait for ESC to resume
pause_wait:
    xor ah, ah
    int 0x16
    cmp ah, 0x01                ; ESC scan code
    jne pause_wait
    
    ; Clear "PAUSED" text with spaces
    mov ax, 11
    mov bx, 80
    mul bx
    add ax, 17
    shl ax, 1
    mov di, ax
    
    mov ah, 0x00
    mov al, ' '
    mov cx, 6
clear_pause_loop:
    stosw
    loop clear_pause_loop
    
    ; Restore registers
    pop es
    pop di
    pop cx
    pop bx
    pop dx
    pop ax
    
    ; Clear keyboard buffer after resume
clear_after_resume:
    mov ah, 1
    int 0x16
    jz resume_game
    xor ah, ah
    int 0x16
    jmp clear_after_resume
    
resume_game:
    ; Redraw brick before returning to loop
    call print_brick
    jmp no_key

; ============================================================================
; SCORE DISPLAY
; ============================================================================

update_score_display:
    pusha
    
    ; Display "SCORE:" label
    mov dx, 0x051D              ; Row 5, Col 29
    mov bx, 0x0007
    mov cx, 6
    mov bp, score_lbl
    mov ax, 0x1301
    int 0x10
    
    ; Convert score to decimal
    mov ax, [score]
    mov dl, 35
    mov dh, 5
    mov bl, 10
    div bl                      ; Divide by 10
    add ax, 0x3030              ; Convert to ASCII
    
    ; Display tens digit
    push ax
    mov bx, 0x000E              ; Yellow
    mov cx, 1
    mov [temp_char], al
    mov bp, temp_char
    mov ah, 0x13
    int 0x10
    
    ; Display ones digit
    inc dl
    pop ax
    mov [temp_char], ah
    mov bp, temp_char
    mov ah, 0x13
    int 0x10
    
    popa
    ret

; ============================================================================
; INSTRUCTIONS DISPLAY
; ============================================================================

display_instructions:
    pusha
    
    ; "ESC - PAUSE"
    mov dx, 0x0801              ; Row 8, Col 1
    mov bx, 0x0007
    mov cx, 11
    mov bp, esc_msg
    mov ax, 0x1301
    int 0x10
    
    ; "R - RESTART"
    mov dx, 0x0A01              ; Row 10, Col 1
    mov bx, 0x0007
    mov cx, 11
    mov bp, r_msg
    mov ax, 0x1301
    int 0x10
    
    ; "ARROW-MOVE"
    mov dx, 0x0C01              ; Row 12, Col 1
    mov bx, 0x0007
    mov cx, 10
    mov bp, arrows_msg
    mov ax, 0x1301
    int 0x10
    
    ; "UP-ROTATE"
    mov dx, 0x0E01              ; Row 14, Col 1
    mov bx, 0x0007
    mov cx, 9
    mov bp, up_msg
    mov ax, 0x1301
    int 0x10
    
    popa
    ret

; ============================================================================
; VIDEO FUNCTIONS
; ============================================================================

; Set cursor and write character
set_and_write:
    mov ah, 2
    int 0x10
    mov ax, 0x0920              ; Write space
    int 0x10
    ret

; Set cursor and read character
set_and_read:
    mov ah, 2
    int 0x10
    mov ah, 8
    int 0x10
    ret

; ============================================================================
; LINE CLEARING
; ============================================================================

check_filled:
    pusha
    mov dh, 21
    
next_row:
    dec dh
    cmp dh, 4
    jb cf_done
    
    ; Check if row is full
    xor bx, bx
    mov cx, inner_width
    mov dl, inner_first_col
    
cf_loop:
    call set_and_read
    shr ah, 4
    jz cf_is_zero
    inc bx
cf_is_zero:
    inc dx
    loop cf_loop
    
    ; If not full, check next row
    cmp bl, inner_width
    jne next_row
    
    ; Row is full - increment score
    push dx
    mov ax, word [score]
    inc ax
    mov word [score], ax
    call update_score_display
    pop dx
    
    ; Save row that is full
    push dx
    
    ; Drop all rows from filled row to row 5
    mov cl, dh
drop_rows:
    mov dh, cl
    cmp dh, 4
    jbe done_drop
    
    ; Copy row above
    mov dl, inner_first_col
    push cx
    mov cx, inner_width
copy_col:
    push cx
    push dx
    
    ; Read from row above
    dec dh
    call set_and_read
    
    ; Write to current row
    inc dh
    mov bl, ah
    mov cx, 1
    call set_and_write
    
    pop dx
    inc dx
    pop cx
    loop copy_col
    
    pop cx
    dec cl
    jmp drop_rows
    
done_drop:
    ; Clear row 4
    mov dh, 4
    mov dl, inner_first_col
    mov cx, inner_width
    xor bx, bx
clear_r4:
    push cx
    mov cx, 1
    call set_and_write
    inc dx
    pop cx
    loop clear_r4
    
    pop dx
    call check_filled           ; Check again for combos
    
cf_done:
    popa
    ret

; ============================================================================
; BRICK RENDERING
; ============================================================================

; Clear brick from screen
clear_brick:
    xor bx, bx
    jmp print_brick_no_color

; Print brick with color
print_brick:
    mov bl, al
    shr bl, 3                   ; Extract brick type
    inc bx
    shl bl, 4                   ; Calculate color
print_brick_no_color:
    inc bx
    mov di, bx
    jmp check_collision_main

; ============================================================================
; COLLISION DETECTION
; ============================================================================

check_collision:
    mov di, 0

check_collision_main:
    pusha
    xor bx, bx
    mov bl, al
    mov ax, word [bricks + bx]  ; Load brick pattern
    xor bx, bx
    mov cx, 4                   ; 4 rows
    
cc:
    push cx
    mov cl, 4                   ; 4 columns
zz:
    test ah, 10000000b          ; Test MSB
    jz is_zero
    push ax
    or di, di
    jz ee
    
    ; Draw block
    pusha
    mov bx, di
    xor al, al
    mov cx, 1
    call set_and_write
    popa
    jmp is_zero_a
    
ee:
    ; Check collision
    call set_and_read
    shr ah, 4
    jz is_zero_a
    inc bx                      ; Collision detected
    
is_zero_a:
    pop ax
is_zero:
    shl ax, 1                   ; Next bit
    inc dx                      ; Next column
    loop zz
    
    sub dl, 4
    inc dh                      ; Next row
    pop cx
    loop cc
    
    or bl, bl                   ; Set zero flag based on collision
    popa
    ret

; ============================================================================
; DATA SECTION
; ============================================================================

game_over_msg: db "GAME OVER!"
score_lbl: db "SCORE:"
pause_msg: db "PAUSED"
spaces_msg: db "      "
esc_msg: db "ESC - PAUSE"
r_msg: db "R - RESTART"
arrows_msg: db "ARROW-MOVE"
up_msg: db "UP-ROTATE"

; ============================================================================
; TETRIMINO PATTERNS
; ============================================================================
; 7 Standard Tetris blocks with 4 rotations each
; Format: 4x4 grid in 16 bits, MSB = top-left
; ============================================================================

bricks:
    ; I-Tetrimino (Cyan) - Offset 0-6
    dw 0b0000111100000000      ; Horizontal: ####
    dw 0b0100010001000100      ; Vertical: 4 blocks stacked
    dw 0b0000111100000000      ; Horizontal (repeat)
    dw 0b0100010001000100      ; Vertical (repeat)
    
    ; O-Tetrimino (Yellow) - Offset 8-14
    dw 0b0000011001100000      ; Square: ##
    dw 0b0000011001100000      ;         ##
    dw 0b0000011001100000      ; All rotations same
    dw 0b0000011001100000
    
    ; T-Tetrimino (Purple) - Offset 16-22
    dw 0b0000010011100000      ; T pointing up:    .#.
    dw 0b0000010001100100      ; T pointing right: .#.
    dw 0b0000000011100100      ; T pointing down:  ###
    dw 0b0000010011000100      ; T pointing left:  .#.
    
    ; S-Tetrimino (Green) - Offset 24-30
    dw 0b0000011011000000      ; Horizontal: .##
    dw 0b0000010001100010      ; Vertical:   ##.
    dw 0b0000000011011000      ; Horizontal flipped
    dw 0b0000100011000100      ; Vertical flipped
    
    ; Z-Tetrimino (Red) - Offset 32-38
    dw 0b0000110001100000      ; Horizontal: ##.
    dw 0b0000001001100100      ; Vertical:   .##
    dw 0b0000000011000110      ; Horizontal flipped
    dw 0b0000010011001000      ; Vertical flipped
    
    ; J-Tetrimino (Blue) - Offset 40-46
    dw 0b0000100011100000      ; J horizontal:     #..
    dw 0b0000011001000100      ; J vertical right: ###
    dw 0b0000000011100010      ; J horizontal flip
    dw 0b0000010001001100      ; J vertical left
    
    ; L-Tetrimino (Orange) - Offset 48-54
    dw 0b0000001011100000      ; L horizontal:     ..#
    dw 0b0000010001000110      ; L vertical right: ###
    dw 0b0000000011101000      ; L horizontal flip
    dw 0b0000110001000100      ; L vertical left

; ============================================================================
; END OF PROGRAM
; ============================================================================
