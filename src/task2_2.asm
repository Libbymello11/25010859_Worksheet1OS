%include "asm_io.inc"

segment .data
msg db "Sum of 1 to 100 = ", 0

segment .bss
array resd 100

segment .text
    global asm_main

asm_main:
    enter 0,0
    pusha

    ; fill array with 1..100
    mov ebx, array          ; ebx = pointer to current element
    mov ecx, 1              ; ecx = value to store
fill_loop:
    mov [ebx], ecx
    add ebx, 4              ; each element is 4 bytes
    inc ecx
    cmp ecx, 100
    jle fill_loop

    mov eax, msg
    call print_string

    ; sum the array
    mov ebx, array
    mov ecx, 100            ; elements left
    mov edx, 0              ; running total
sum_loop:
    add edx, [ebx]
    add ebx, 4
    dec ecx
    jnz sum_loop

    mov eax, edx
    call print_int
    call print_nl

    popa
    mov eax, 0
    leave
    ret
