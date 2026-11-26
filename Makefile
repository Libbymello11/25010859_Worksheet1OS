   PROGS = task1 task1_2 task2_1 task2_2 task2_3
   BINS  = $(addprefix src/,$(PROGS))

   all: $(BINS)

   src/%.o: src/%.asm src/asm_io.inc
	   nasm -f elf -I src/ $< -o $@

   src/driver.o: src/driver.c
	   gcc -m32 -c $< -o $@

   $(BINS): %: %.o src/driver.o src/asm_io.o
	   gcc -m32 -no-pie -z noexecstack $^ -o $@

   clean:
	   rm -f src/*.o $(BINS)

   .PHONY: all clean
   .SECONDARY:
   