#!/bin/bash
gdb-multiarch -ex 'target extended-remote localhost:1234' build/arm/sunxi-h3/kernel/arm/sunxi-h3/kernel
