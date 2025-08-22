#!/bin/bash
qemu-system-arm.exe -M orangepi-pc -accel tcg,tb-size=128 -kernel build/arm/sunxi-h3/kernel/arm/sunxi-h3/kernel -nographic
