
%include "asm_io.inc"

segment .data
    name_prompt db "Enter your name: ", 0
    number_prompt db "How many welcomes? ", 0
    welcome_msg db "Welcome, ", 0
    error_msg db "Error: number must be between 50 and 100.", 0

segment .bss
    name resb 100
    count resd 1

segment .text
    global asm_main

asm_main:
    pusha

    ; Ask for the user's name
    mov eax, name_prompt
    call print_string

        mov ebx, name          ; ebx points at the next free byte in the buffer
read_name:
    call read_char         ; character comes back in eax (al)
    cmp al, 10             ; newline = end of input
    je name_done
    mov [ebx], al
    inc ebx
    jmp read_name
name_done:
    mov byte [ebx], 0      ; null-terminate so print_string knows where to stop

    ; Ask for number of repetitions
    mov eax, number_prompt
    call print_string

    call read_int
    mov [count], eax

    ; Check count > 50
    cmp eax, 50
    jle invalid_input

    ; Check count < 100
    cmp eax, 100
    jge invalid_input

    ; Set up loop counter
    mov esi, [count]

welcome_loop:
    ; Print "Welcome, "
    mov eax, welcome_msg
    call print_string

    ; Print user's name
    mov eax, name
    call print_string

    call print_nl

    ; Decrease counter by 1
    dec esi

    ; Repeat while counter > 0
    cmp esi, 0
    jg welcome_loop

    jmp finished

invalid_input:
    mov eax, error_msg
    call print_string
    call print_nl

finished:
    popa
    mov eax, 0
    ret
