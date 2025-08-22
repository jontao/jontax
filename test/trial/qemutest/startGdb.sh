#!/bin/bash
gdb-multiarch -ex 'target extended-remote localhost:1234' test.elf 
