#!/bin/bash
qemu-system-arm -M orangepi-pc -accel tcg,tb-size=128 -kernel build/arm/sunxi-h3/kernel/arm/sunxi-h3/kernel -nographic -S -gdb tcp::1234
