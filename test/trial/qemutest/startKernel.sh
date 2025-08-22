#!/bin/bash
#qemu-system-arm.exe -M orangepi-pc -kernel test.elf -S -gdb tcp::1234 -nographic
qemu-system-arm.exe -M orangepi-pc -accel tcg,tb-size=128 -kernel ../../FreeNOS/build/arm/sunxi-h3/kernel/arm/sunxi-h3/kernel -nographic -S -gdb tcp::1234
