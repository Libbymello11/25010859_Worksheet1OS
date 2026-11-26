%include "asm_io.inc"

segment .data
start_prompt db "Enter start of range (1-100): ", 0
end_prompt   db "Enter end of range (1-100): ", 0
err_msg      db "Error: need 1 <= start <= end <= 100.", 0
sum_msg      db "Sum of range = ", 0

segment .bss
array       resd 100
range_start resd 1
range_end   resd 1

segment .text
    global asm_main

asm_main:
    enter 0,0
    pusha

    ; fill array with 1..100
    mov ebx, array
    mov ecx, 1
fill_loop:
    mov [ebx], ecx
    add ebx, 4
    inc ecx
    cmp ecx, 100
    jle fill_loop

    ; read start and end
    mov eax, start_prompt
    call print_string
    call read_int
    mov [range_start], eax

    mov eax, end_prompt
    call print_string
    call read_int
    mov [range_end], eax

    ; validate: 1 <= start <= end <= 100
    mov eax, [range_start]
    mov ebx, [range_end]
    cmp eax, 1
    jl invalid
    cmp ebx, 100
    jg invalid
    cmp eax, ebx
    jg invalid

    mov eax, sum_msg
    call print_string

    ; count = end - start + 1
    mov eax, [range_start]
    mov ecx, [range_end]
    sub ecx, eax
    inc ecx

    ; pointer = array + (start - 1) * 4
    mov ebx, eax
    dec ebx
    shl ebx, 2
    add ebx, array

    mov edx, 0
sum_loop:
    add edx, [ebx]
    add ebx, 4
    dec ecx
    jnz sum_loop

    mov eax, edx
    call print_int
    call print_nl
    jmp finished

invalid:
    mov eax, err_msg
    call print_string
    call print_nl

finished:
    popa
    mov eax, 0
    leave
    ret
