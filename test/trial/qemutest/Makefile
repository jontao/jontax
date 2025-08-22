ARMGNU ?= arm-linux-gnueabi

objs := test.o init.o app.o
test.elf: $(objs)
	$(ARMGNU)-ld  -T./test.ld -g -o $@ $^
#-ffunction-sections

%.o:%.c
	$(ARMGNU)-gcc -g -Wall -O0 -c -o $@ $<
 
%.o:%.S
	$(ARMGNU)-gcc -g -Wall  -O0 -c -o $@ $<
clean:
	rm *.o *.elf    -f