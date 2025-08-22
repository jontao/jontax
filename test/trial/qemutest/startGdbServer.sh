#!/bin/bash
qemu-system-arm.exe -M orangepi-pc -kernel test.elf -S -gdb tcp::1234 -nographic
