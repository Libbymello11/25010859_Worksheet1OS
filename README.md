# Worksheet 1: An echo of Assembler

UFCFWK-15-2 Operating systems. All programs are 32-bit x86 assembler (NASM) called from a small C driver, built and run on csctcloud.

## Contents

- [Repository layout](#repository-layout)
- [Building and running](#building-and-running)
- [How the programs fit together](#how-the-programs-fit-together)
- [Task 1: Adding numbers](#task-1-adding-numbers)
- [Task 2: Loops and conditionals](#task-2-loops-and-conditionals)
- [Task 3: Makefile](#task-3-makefile)
- [Problems and fixes](#problems-and-fixes)

## Repository layout

```
Worksheet1OS/
├── Makefile             # builds every program (Task 3)
├── README.md
├── screenshots/         # screenshots used in this README
└── src/
    ├── asm_io.asm       # provided I/O routines (print_int, read_int, ...)
    ├── asm_io.inc       # declarations of the asm_io routines
    ├── driver.c         # C main() that calls asm_main
    ├── task1.asm        # adds two numbers from memory
    ├── task1_2.asm      # reads two numbers and adds them
    ├── task2_1.asm      # welcome message, repeated N times
    ├── task2_2.asm      # sums an array of 1..100
    └── task2_3.asm      # sums a range of the array chosen by the user
```

## Building and running

```bash
make            # build all the programs
./src/task1     # run one of them
make clean      # delete everything the build created
```

## How the programs fit together

Every program has the same three parts:

1. **`driver.c`** provides `main()`, which calls the assembler function `asm_main`. Starting in C means the C runtime sets up the program (stack, `printf` and so on) before our code runs.

   ```c
   int __attribute__((cdecl)) asm_main( void );

   int main() {
       int ret_status;
       ret_status = asm_main();
       return ret_status;
   }
   ```

   `cdecl` is the calling convention: arguments go on the stack, and the return value comes back in `eax`. Whatever `asm_main` leaves in `eax` becomes the program's exit status, which is why every program ends with `mov eax, 0`.

2. **`taskX.asm`** contains `asm_main`. It has to be declared `global asm_main`, otherwise the name stays private to the file and the linker can't connect it to the call in `driver.c`.

3. **`asm_io.asm`** provides input and output routines. They take their input in, and give their result back in, `eax`:

   | Routine | What it does |
   |---|---|
   | `print_int` | prints the number in `eax` |
   | `print_string` | prints the string whose **address** is in `eax` (must end with a 0 byte) |
   | `print_nl` | prints a newline |
   | `read_int` | reads a number and returns it in `eax` |
   | `read_char` | reads one character and returns it in `eax` |

The programs use three segments:

| Segment | Holds | Example |
|---|---|---|
| `.data` | initialised data, stored in the program file | `a dd 5` |
| `.bss` | uninitialised space, reserved when the program starts | `array resd 100` |
| `.text` | the code | `asm_main:` |

`asm_main` starts with `pusha` and ends with `popa`. These save and restore all the general-purpose registers. The cdecl convention says a function must leave `ebx`, `esi`, `edi` and `ebp` as it found them, and C's `main` relies on that.

---

## Task 1: Adding numbers

### task1.asm: adding two integers in memory

This is the program from slide 18. Two integers are stored in the `.data` segment, added together and printed.

```nasm
segment .data
a   dd 5                ; dd = "define double word": a 4-byte integer
b   dd 7

segment .text
    global asm_main
asm_main:
    enter 0,0
    pusha

    mov eax, [a]        ; eax = the value stored at a (5)
    add eax, [b]        ; eax = eax + the value stored at b (7)
    call print_int      ; prints eax: 12
    call print_nl
```

- **Square brackets mean "the value at this address".** `a` on its own is the address where the 5 is stored, and `[a]` is the 5 itself.
- **`print_int` prints `eax`,** so the result is left in `eax` before the call.
- **`enter 0,0` and `leave`** set up and remove the function's stack frame. They save `ebp` and point it at the current stack position.

![task1 output: prints 12](screenshots/task1_output.png)

The output is `12`. The screenshot also shows a linker warning on the first build, which is explained in [Problems and fixes](#problems-and-fixes).

### task1_2.asm: reading and adding two numbers

This is the program from slide 22. It asks for two numbers, adds them and prints the sum as a sentence.

```nasm
segment .data
msg1    db  "Enter a number: ", 0    ; db = bytes; the 0 ends the string

segment .bss
integer1 resd 1                      ; reserve space for one 4-byte integer

...
    mov     eax, msg1          ; eax = the ADDRESS of the string
    call    print_string
    call    read_int           ; the number typed comes back in eax
    mov     [integer1], eax    ; store it in memory
    ...
    mov     eax, [integer1]    ; eax = the VALUE stored at integer1
    call    print_int
```

The important difference is between these two lines:

- `mov eax, msg1` puts the **address** of the string in `eax`, because `print_string` needs to know where the string starts.
- `mov eax, [integer1]` puts the **value** stored there in `eax`, because `print_int` needs the number itself.

The numbers live in `.bss` rather than `.data`, because they have no starting value. They're filled in by `read_int` while the program runs.

![task1_2 output: the sum of 3 and 4 is 7](screenshots/task3_output.png)

---

## Task 2: Loops and conditionals

Assembler has no `if` or `while`. Both are built from two instructions:

- **`cmp a, b`** works out `a - b` and sets the CPU flags (zero, sign, overflow...) without storing the answer.
- **A conditional jump** then jumps or not depending on those flags. For example, `jle` means "jump if less than or equal" and `jg` means "jump if greater".

I used the **signed** jumps (`jl`, `jle`, `jg`, `jge`) throughout, so negative numbers are compared correctly. The unsigned versions (`jb`, `ja`) would treat −1 as a huge positive number.

### task2_1.asm: welcome messages

This program asks for the user's name and a number. It checks the number is more than 50 and less than 100, then prints a welcome message that many times. Otherwise it prints an error.

**Reading the name.** `asm_io` has no routine for reading a whole string, so the name is read one character at a time into a 100-byte buffer until the user presses Enter:

```nasm
    mov ebx, name          ; ebx points at the next free byte in the buffer
read_name:
    call read_char         ; the character comes back in al
    cmp al, 10             ; 10 = newline: the end of the name
    je name_done
    mov [ebx], al          ; store the character
    inc ebx                ; move to the next byte
    jmp read_name
name_done:
    mov byte [ebx], 0      ; add the 0 so print_string knows where it ends
```

**Checking the range.** In C this would be `if (count <= 50 || count >= 100)`. In assembler each half becomes a compare and a jump to the error message:

```nasm
    cmp eax, 50
    jle invalid_input      ; 50 or less: too small
    cmp eax, 100
    jge invalid_input      ; 100 or more: too large
```

**The loop.** The counter is kept in `esi`, which counts down to 0. This is like `while (count > 0)` in C. `esi` is used because the `asm_io` routines don't change it.

```nasm
    mov esi, [count]
welcome_loop:
    mov eax, welcome_msg
    call print_string
    mov eax, name
    call print_string
    call print_nl
    dec esi                ; one fewer to go
    cmp esi, 0
    jg welcome_loop        ; repeat while esi > 0
```

| Input | Result |
|---|---|
| 3 (too small) | ![task2_1: 3 gives an error](screenshots/task2.1_output1.png) |
| 67 (valid) | ![task2_1: 67 prints the welcome](screenshots/task2.1_output2.png) |
| 105 (too large) | ![task2_1: 105 gives an error](screenshots/task2.1_output3.png) |

### task2_2.asm: summing an array

This program defines a 100-element array, fills it with the numbers 1 to 100, adds them up and prints the total.

```nasm
segment .bss
array resd 100            ; 100 integers x 4 bytes = 400 bytes
```

**Filling the array.** `ebx` is a pointer to the current element, and `ecx` is the value to store:

```nasm
    mov ebx, array        ; point at element 0
    mov ecx, 1            ; first value
fill_loop:
    mov [ebx], ecx        ; store the value in the current element
    add ebx, 4            ; move to the next element
    inc ecx               ; next value
    cmp ecx, 100
    jle fill_loop         ; repeat until 100 has been stored
```

The pointer moves by **4** each time, not 1, because each element is a 4-byte double word (`resd`). Adding 1 would point into the middle of the same number.

**Summing the array.** Here `ecx` counts the elements left, and `edx` keeps the running total:

```nasm
    mov ebx, array
    mov ecx, 100          ; elements left
    mov edx, 0            ; total
sum_loop:
    add edx, [ebx]        ; add the current element
    add ebx, 4
    dec ecx
    jnz sum_loop          ; repeat until ecx reaches 0
```

There's no `cmp` here because `dec` sets the zero flag itself when `ecx` reaches 0, so `jnz` (jump if not zero) can use it directly.

The result is 5050, which matches the formula n(n+1)/2 = 100 × 101 / 2.

![task2_2 output: sum of 1 to 100 = 5050](screenshots/task2.2_output.png)

### task2_3.asm: summing a range

This extends task2_2. The user enters the start and end of a range, the program checks the range is valid, and it prints the sum of just that part of the array.

**Validation.** The rule is **1 ≤ start ≤ end ≤ 100**, which takes three checks:

```nasm
    cmp eax, 1            ; eax = start
    jl invalid            ; start < 1
    cmp ebx, 100          ; ebx = end
    jg invalid            ; end > 100
    cmp eax, ebx
    jg invalid            ; start > end
```

These three checks also cover end < 1 and start > 100. For example, if start ≥ 1 and start ≤ end, then end must be ≥ 1 as well.

**Finding where to start.** Element 0 holds the number 1, so the number `start` is at index `start - 1`. Each element is 4 bytes, so its address is `array + (start - 1) * 4`:

```nasm
    mov ebx, eax          ; ebx = start
    dec ebx               ; start - 1
    shl ebx, 2            ; x 4 (shifting left by 2 bits multiplies by 4)
    add ebx, array        ; + the address of the array
```

**How many to add.** `ecx = end - start + 1`. For example, 10 to 20 is 11 numbers, not 10. The same `dec ecx` / `jnz` loop from task2_2 then adds them.

The validation matters for more than giving a polite error. If `ecx` started at 0, `dec` would make it −1 (0xFFFFFFFF), `jnz` would keep looping about 4 billion times, and the pointer would run far past the end of the array.

| Input | Result |
|---|---|
| 1 to 100 | ![task2_3: 1 to 100 = 5050](screenshots/task2.3_output1.png) |
| 10 to 20 | ![task2_3: 10 to 20 = 165](screenshots/task2.3_output2.png) |
| 50 to 10 (invalid) | ![task2_3: start greater than end gives an error](screenshots/task2.3_output3.png) |

10 to 20 gives 165, which is correct: 11 numbers averaging 15.

---

## Task 3: Makefile

Until now each program was built with three or four commands typed by hand. The Makefile builds all of them with `make`, and it only rebuilds what has changed.

A rule has three parts:

```make
target: prerequisites
	recipe
```

- **Target:** the file to make (or an action name such as `clean`).
- **Prerequisites:** the files it's made from.
- **Recipe:** the commands that make it. These lines must start with a **tab**.

make compares file times. If any prerequisite is newer than the target, the recipe runs again. Otherwise the target is up to date and is skipped.

### My Makefile

```make
PROGS = task1 task1_2 task2_1 task2_2 task2_3
BINS  = $(addprefix src/,$(PROGS))        # src/task1 src/task1_2 ...

all: $(BINS)
```

- **Variables** keep the list of programs in one place. `addprefix` adds `src/` to each name.
- **`all`** comes first, so it's the default when `make` is run with no target. It depends on every program, so it builds them all.

**One pattern rule for every `.asm` file:**

```make
src/%.o: src/%.asm src/asm_io.inc
	nasm -f elf -I src/ $< -o $@
```

`%` matches any name, so this single rule covers `task1.o`, `task2_3.o` and `asm_io.o`. `$<` is the first prerequisite (the `.asm` file), and `$@` is the target. `-I src/` tells NASM where to find `asm_io.inc` for the `%include`. Each object also depends on `asm_io.inc`, so changing that file rebuilds everything that includes it.

**Linking each program:**

```make
$(BINS): %: %.o src/driver.o src/asm_io.o
	gcc -m32 -no-pie -z noexecstack $^ -o $@
```

This is a **static pattern rule**: for each program `X` in `$(BINS)`, `X` is built from `X.o` plus the shared `driver.o` and `asm_io.o`. `$^` means all the prerequisites. `-m32` builds a 32-bit program on the 64-bit server.

**Cleaning up:**

```make
clean:
	rm -f src/*.o $(BINS)

.PHONY: all clean
.SECONDARY:
```

- **`clean`** deletes everything the build created.
- **`.PHONY`** tells make that `all` and `clean` are actions, not files. Otherwise, a file named `clean` would stop `make clean` from running.
- **`.SECONDARY:`** stops make deleting the `.o` files. make normally treats them as temporary "intermediate" files and removes them after linking, which would force a full rebuild every time.

### Results

`make clean` followed by `make` rebuilds the programs. Running `make` again straight afterwards does nothing, because every target is newer than its prerequisites:

![make building the programs](screenshots/task3_make.png)

![a second make: nothing to be done for 'all'](screenshots/task3_make2.png)

---

## Problems and fixes

- **Linker warning: "missing .note.GNU-stack section implies executable stack".**
  - **Cause:** NASM's object files don't say whether the stack should be executable, so the linker assumed it should, which is unsafe and deprecated.
  - **Fix:** `-z noexecstack` tells the linker the stack is not executable. The first screenshot in Task 1 shows the warning, and then the same command with the flag building cleanly.
- **`-no-pie`.**
  - **Cause:** gcc normally builds Position Independent Executables, which can be loaded at any address. The assembler code uses fixed addresses such as `mov eax, msg1`, so it isn't position-independent.
  - **Fix:** `-no-pie` builds an ordinary executable at a fixed address so those addresses work.
- **`undefined reference to asm_main`.**
  - **Cause:** this error appeared when a `.asm` file was empty. With no `asm_main` defined, the linker couldn't connect the call in `driver.c` to anything.
  - **Fix:** writing the program into the file fixed it.
