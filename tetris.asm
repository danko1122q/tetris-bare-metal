; ============================================================================
; BARE METAL TETRIS - 16-bit x86 Assembly
; ============================================================================

[org 0x8000]

; ============================================================================
; MACROS
; ============================================================================

%macro sleep 1
    pusha
    xor cx, cx
    mov dx, %1
    mov ah, 0x86
    int 0x15
    popa
%endmacro

%macro select_brick 0
    mov ah, 2
    int 0x1a
    mov al, byte [seed_value]
    xor ax, dx
    mov bl, 71
    mul bx
    add ax, 13
    mov byte [seed_value], al
    xor dx, dx
    mov bx, 7
    div bx
    mov al, dl
    shl al, 3
%endmacro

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

field_left_col:  equ 13
field_width:     equ 14
inner_width:     equ 12
inner_first_col: equ 14
start_row_col:   equ 0x0412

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
    mov bx, 0x78
    call set_and_write
    cmp dh, 21
    je ib
    inc dx
    mov cx, inner_width
    xor bx, bx
    call set_and_write
ib: pop cx
    loop ia
    call update_score_display
    
    ; Initialize and display next brick preview
    select_brick
    mov byte [current_brick], al
    select_brick
    mov byte [next_brick], al
    call display_next_preview
%endmacro

; ============================================================================
; MEMORY LOCATIONS
; ============================================================================

delay:        equ 0x9000
seed_value:   equ 0x9002
score:        equ 0x9004
temp_char:    equ 0x9006
score_buffer: equ 0x9008
next_brick:   equ 0x900A
current_brick: equ 0x900C

; ============================================================================
; MAIN PROGRAM
; ============================================================================

section .text

do_restart:
    mov ah, 1
    int 0x16
    jz start_tetris
    xor ah, ah
    int 0x16
    jmp do_restart

start_tetris:
    mov ah, 0
    mov al, 3
    int 0x10

    ; -------------------------------------------------
    ; KERNEL STACK INITIALIZATION (IMPORTANT)
    ; -------------------------------------------------
    cli
    xor ax, ax
    mov ss, ax
    mov sp, 0x9C00      ; Safe stack above kernel & data
    sti
    
    ; -------------------------------------------------
    ; DATA SEGMENTS
    ; -------------------------------------------------
    mov ds, ax
    mov es, ax

    mov word [score], 0
    mov byte [next_brick], 0
    mov byte [current_brick], 0
    
    mov ah, 2
    int 0x1a
    mov byte [seed_value], dl
    
    init_screen

; ============================================================================
; MAIN GAME LOOP
; ============================================================================

new_brick:
    mov byte [delay], 100
    
    ; Pindahkan next_brick ke current_brick
    mov al, byte [next_brick]
    mov byte [current_brick], al
    
    ; Generate next brick baru dan update preview
    select_brick
    mov byte [next_brick], al
    call display_next_preview
    
    ; Gunakan current_brick untuk bermain
    mov al, byte [current_brick]
    
    mov dx, start_row_col

lp:
    call check_collision
    jne game_over
    call print_brick

wait_or_keyboard:
    xor cx, cx
    mov cl, byte [delay]
wait_a:
    push cx
    sleep 3000
    
    push ax
    mov ah, 1
    int 0x16
    mov cx, ax
    pop ax
    jz no_key
    
    call clear_brick
    
    cmp ch, 0x01
    jne skip_pause
    jmp pause_game
skip_pause:
    
    cmp ch, 0x13
    jne skip_restart
    jmp do_restart
skip_restart:
    
    cmp ch, 0x4b
    je left_arrow
    
    cmp ch, 0x48
    je up_arrow
    
    cmp ch, 0x4d
    je right_arrow
    
    cmp ch, 0x50
    je fast_down
    
    jmp clear_keys

left_arrow:
    dec dx
    call check_collision
    jne left_restore
    jmp clear_keys
left_restore:
    inc dx
    jmp clear_keys
    
right_arrow:
    inc dx
    call check_collision
    jne right_restore
    jmp clear_keys
right_restore:
    dec dx
    jmp clear_keys
    
fast_down:
    mov byte [delay], 15
    jmp clear_keys
    
up_arrow:
    ; Save current state
    push ax
    push dx
    
    ; Calculate new rotation
    mov bl, al
    and bl, 11111000b
    
    mov cl, al
    and cl, 00000111b
    
    add cl, 2
    
    and cl, 00000111b
    
    or bl, cl
    mov al, bl
    
    ; Try rotation at current position
    call check_collision
    jne try_kick_right1
    jmp rotation_ok
    
try_kick_right1:
    ; Failed - try wall kick right (+1)
    pop dx
    push dx
    inc dx
    call check_collision
    jne try_kick_right2
    jmp rotation_ok
    
try_kick_right2:
    ; Failed - try wall kick right (+2)
    pop dx
    push dx
    inc dx
    inc dx
    call check_collision
    jne try_kick_left1
    jmp rotation_ok
    
try_kick_left1:
    ; Failed - try wall kick left (-1)
    pop dx
    push dx
    dec dx
    call check_collision
    jne try_kick_left2
    jmp rotation_ok
    
try_kick_left2:
    ; Failed - try wall kick left (-2)
    pop dx
    push dx
    dec dx
    dec dx
    call check_collision
    jne rotation_failed
    jmp rotation_ok
    
rotation_failed:
    ; All wall kicks failed - restore original state
    pop dx
    pop ax
    jmp clear_keys
    
rotation_ok:
    ; Rotation successful - discard saved state
    add sp, 4
    ; Keep new rotation in al and potentially adjusted position in dx
    jmp clear_keys
    
clear_keys:
    call print_brick
    push ax
    xor ah, ah
    int 0x16
    pop ax
    
no_key:
    pop cx
    dec cx
    jcxz wait_done
    jmp wait_a
wait_done:

; ============================================================================
; BRICK LANDING
; ============================================================================

    call clear_brick
    inc dh
    call check_collision
    je lp
    
    dec dh
    mov byte [delay], 100
    call print_brick
    
    pusha
clear_landing_buffer:
    mov ah, 1
    int 0x16
    jz landing_buffer_clear
    xor ah, ah
    int 0x16
    jmp clear_landing_buffer
landing_buffer_clear:
    popa
    
    sleep 100
    
    call check_filled
    jmp new_brick

; ============================================================================
; GAME OVER
; ============================================================================

game_over:
    mov cx, 10
    mov dx, 0x0B0F
    mov bx, 0x004F
    mov bp, game_over_msg
    mov ax, 0x1301
    int 0x10
    xor ax, ax
    int 0x16
    jmp start_tetris

; ============================================================================
; PAUSE FUNCTIONALITY
; ============================================================================

pause_game:
    push ax
    push dx
    
    call print_brick
    
clear_kbd_buf:
    mov ah, 1
    int 0x16
    jz pause_display
    xor ah, ah
    int 0x16
    jmp clear_kbd_buf
    
pause_display:
    push bx
    push cx
    push di
    push es
    
    mov ax, 0xB800
    mov es, ax
    
    mov ax, 11
    mov bx, 80
    mul bx
    add ax, 17
    shl ax, 1
    mov di, ax
    
    mov ah, 0x0E
    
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
    
pause_wait:
    xor ah, ah
    int 0x16
    cmp ah, 0x01
    jne pause_wait
    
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
    
    pop es
    pop di
    pop cx
    pop bx
    pop dx
    pop ax
    
clear_after_resume:
    mov ah, 1
    int 0x16
    jz resume_game
    xor ah, ah
    int 0x16
    jmp clear_after_resume
    
resume_game:
    call print_brick
    jmp no_key

; ============================================================================
; SCORE DISPLAY
; ============================================================================

update_score_display:
    pusha
    
    ; Display "SCORE:" label
    mov dx, 0x051D         ; Row 5, Column 29
    mov bx, 0x0007
    mov cx, 6
    mov bp, score_lbl
    mov ax, 0x1301
    int 0x10
    
    ; Initialize buffer with zeros first
    mov di, score_buffer
    mov cx, 5              ; 5 digit
    mov al, '0'
init_buffer:
    mov [di], al
    inc di
    loop init_buffer
    
    ; Convert score to decimal string
    mov ax, [score]
    mov si, score_buffer + 4  ; Posisi ke-4 untuk 5 digit
    mov bx, 10
    mov cx, 5              ; 5 digit
    
convert_loop:
    xor dx, dx
    div bx
    add dl, '0'
    mov [si], dl
    dec si
    dec cx
    jz convert_done
    test ax, ax
    jnz convert_loop
    
convert_done:
    ; Display the score RIGHT AFTER "SCORE:"
    mov dx, 0x0523         ; Row 5, Column 35
    mov bx, 0x000E
    mov cx, 5              ; Display 5 karakter
    mov bp, score_buffer
    mov ax, 0x1301
    int 0x10
    
    popa
    ret

; ============================================================================
; NEXT BLOCK PREVIEW DISPLAY
; ============================================================================

display_next_preview:
    pusha
    
    ; Display "NEXT:" label
    mov dx, 0x071D         ; Row 7, Column 29
    mov bx, 0x0007
    mov cx, 5
    mov bp, next_lbl
    mov ax, 0x1301
    int 0x10
    
    ; Clear preview area (4x4 grid)
    mov dh, 9              ; Starting row for preview
    mov cx, 4              ; 4 rows
clear_preview_loop:
    push cx
    mov dl, 30             ; Starting column
    push dx
    mov ah, 2
    int 0x10
    mov ax, 0x0920
    xor bx, bx
    mov cx, 8              ; 8 characters wide
    int 0x10
    pop dx
    inc dh
    pop cx
    loop clear_preview_loop
    
    ; Draw next brick preview
    mov al, byte [next_brick]
    mov bl, al
    shr bl, 3
    inc bx
    shl bl, 4
    inc bx                 ; BX now contains color
    
    xor si, si
    mov si, bx             ; Save color
    
    xor bx, bx
    mov bl, al
    mov ax, word [bricks + bx]
    
    mov dh, 9              ; Start row for preview
    mov dl, 31             ; Start column for preview (centered)
    
    mov cx, 4              ; 4 rows
preview_row_loop:
    push cx
    mov cl, 4              ; 4 columns
    
preview_col_loop:
    test ah, 10000000b
    jz preview_skip
    
    ; Draw filled cell
    pusha
    mov ah, 2
    int 0x10
    mov ax, 0x0920
    mov bx, si             ; Use saved color
    mov cx, 1
    int 0x10
    popa
    
preview_skip:
    shl ax, 1
    inc dl
    loop preview_col_loop
    
    sub dl, 4
    inc dh
    pop cx
    loop preview_row_loop
    
    popa
    ret

; ============================================================================
; VIDEO FUNCTIONS
; ============================================================================

set_and_write:
    mov ah, 2
    int 0x10
    mov ax, 0x0920
    int 0x10
    ret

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
    mov byte dh, 20         ; Start from bottom row

scan_next_row:
    cmp dh, 4
    jb scan_done
    
    ; Count filled cells in this row
    xor si, si              ; RESET counter to ZERO
    mov dl, inner_first_col
    
count_loop:
    push dx
    mov ah, 2
    int 0x10
    mov ah, 8               ; Read char+attribute at cursor
    int 0x10
    pop dx
    
    ; AH contains attribute byte: [BACKGROUND][FOREGROUND]
    ; We need to check if background != 0 (black)
    push ax
    shr ah, 4               ; Shift right 4 to get background only
    cmp ah, 0x0             ; Is background black (empty)?
    pop ax
    je count_empty          ; Yes, skip this cell
    
    inc si                  ; No, it's filled - count it
    
count_empty:
    inc dl
    cmp dl, inner_first_col + inner_width
    jb count_loop
    
    ; Now SI = number of filled cells (0-12)
    ; Row is ONLY full if ALL 12 cells are filled
    cmp si, 12              ; Must be EXACTLY 12
    jne row_not_full        ; If not 12, skip this row
    
    ; Row IS full! Clear it
    push dx
    mov ax, word [score]
    add ax, 10
    cmp ax, 65535
    jbe score_ok
    mov ax, 65535
score_ok:
    mov word [score], ax
    call update_score_display
    pop dx
    
    ; Animate row clearing (flash effect)
    push dx
    mov cx, 3
flash_loop:
    push cx
    
    ; Flash white
    mov dl, inner_first_col
    push dx
flash_white:
    mov ah, 2
    int 0x10
    mov ax, 0x0920
    mov bx, 0x0F00
    mov cx, 1
    int 0x10
    inc dl
    cmp dl, inner_first_col + inner_width
    jb flash_white
    pop dx
    
    sleep 8000
    
    ; Flash black
    mov dl, inner_first_col
    push dx
flash_black:
    mov ah, 2
    int 0x10
    mov ax, 0x0920
    xor bx, bx
    mov cx, 1
    int 0x10
    inc dl
    cmp dl, inner_first_col + inner_width
    jb flash_black
    pop dx
    
    sleep 8000
    
    pop cx
    loop flash_loop
    pop dx
    
    ; Now shift all rows above this one down
    push dx
    mov bl, dh              ; bl = current row to clear
    
shift_down:
    cmp bl, 4
    jbe shift_done
    
    ; Copy row (bl-1) to row (bl)
    mov dh, bl
    dec dh                  ; Source row (the row above)
    mov dl, inner_first_col
    
copy_row_loop:
    push dx
    push bx
    
    ; Read from source row
    mov ah, 2
    int 0x10
    mov ah, 8
    int 0x10
    
    ; AH = attribute/color, AL = character
    mov si, ax              ; Save character+attribute
    
    ; Move to destination row (one below)
    pop bx
    pop dx
    push dx
    push bx
    
    inc dh
    mov ah, 2
    int 0x10
    
    ; Write the character with the EXACT attribute from source
    mov ax, si              ; Restore character+attribute
    mov bl, ah              ; BL = attribute (background+foreground)
    mov bh, 0               ; Page 0
    mov al, 0x20            ; Space character
    mov cx, 1               ; Write 1 char
    mov ah, 9               ; Write char+attribute
    int 0x10
    
    ; Next column
    pop bx
    pop dx
    inc dl
    cmp dl, inner_first_col + inner_width
    jb copy_row_loop
    
    dec bl
    jmp shift_down
    
shift_done:
    ; Clear the top row (row 4)
    mov dh, 4
    mov dl, inner_first_col
clear_top:
    push dx
    mov ah, 2
    int 0x10
    mov ax, 0x0920
    xor bx, bx
    mov cx, 1
    int 0x10
    pop dx
    inc dl
    cmp dl, inner_first_col + inner_width
    jb clear_top
    
    pop dx
    ; IMPORTANT: Check this row again (in case of multiple clears)
    ; Because rows shifted down, we need to check same row number again
    jmp scan_next_row
    
row_not_full:
    ; Row is not full, move to next row above
    dec dh
    jmp scan_next_row
    
scan_done:
    popa
    ret

; ============================================================================
; BRICK RENDERING
; ============================================================================

clear_brick:
    xor bx, bx
    jmp print_brick_no_color

print_brick:
    mov bl, al
    shr bl, 3
    inc bx
    shl bl, 4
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
    mov ax, word [bricks + bx]
    xor bx, bx
    mov cx, 4
    
cc:
    push cx
    mov cl, 4
zz:
    test ah, 10000000b
    jz is_zero
    push ax
    or di, di
    jz ee
    
    pusha
    mov bx, di
    xor al, al
    mov cx, 1
    call set_and_write
    popa
    jmp is_zero_a
    
ee:
    call set_and_read
    shr ah, 4
    jz is_zero_a
    inc bx
    
is_zero_a:
    pop ax
is_zero:
    shl ax, 1
    inc dx
    loop zz
    
    sub dl, 4
    inc dh
    pop cx
    loop cc
    
    or bl, bl
    popa
    ret

; ============================================================================
; DATA SECTION
; ============================================================================

game_over_msg: db "GAME OVER!"
score_lbl: db "SCORE:"
next_lbl: db "NEXT:"

; ============================================================================
; TETRIMINO PATTERNS
; ============================================================================

bricks:
    ; I-Tetrimino (Cyan)
    dw 0b0000111100000000
    dw 0b0100010001000100
    dw 0b0000111100000000
    dw 0b0100010001000100
    
    ; O-Tetrimino (Yellow)
    dw 0b0000011001100000
    dw 0b0000011001100000
    dw 0b0000011001100000
    dw 0b0000011001100000
    
    ; T-Tetrimino (Purple)
    dw 0b0000010011100000
    dw 0b0000010001100100
    dw 0b0000000011100100
    dw 0b0000010011000100
    
    ; S-Tetrimino (Green)
    dw 0b0000011011000000
    dw 0b0000010001100010
    dw 0b0000011011000000
    dw 0b0000010001100010
    
    ; Z-Tetrimino (Red)
    dw 0b0000110001100000
    dw 0b0000001001100100
    dw 0b0000110001100000
    dw 0b0000001001100100
    
    ; J-Tetrimino (Blue)
    dw 0b0000100011100000
    dw 0b0000011001000100
    dw 0b0000000011100010
    dw 0b0000010001001100
    
    ; L-Tetrimino (Orange)
    dw 0b0000001011100000
    dw 0b0000010001000110
    dw 0b0000000011101000
    dw 0b0000110001000100
