/*
 * Copyright (C) 2019 Niek Linnenbank
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <http://www.gnu.org/licenses/>.
 */
/*
	1, ld -e option
	2, link script ENTRY(SYMBOL)
	3, if define start symbol, use the start symbol
	4, if exist .text section , use first byte address of .text section
	5, default address is zero
*/
ENTRY(_start) 
TARGET("elf32-littlearm")
/*set the BFD format for output file*/
OUTPUT_FORMAT("elf32-littlearm")
 
SECTIONS
{
    /* Starts at LOADER_ADDR. */
    /*"." is a special symbol, which VMA, default is zero*/
    . = 0x40100000;
    __start = .;
    __text_start = .;
    /*KEEP(symbol) will reserve the symbol that ignore using or not */
    .text :
    {
        KEEP(*(.text.boot))
        *(.text)
        *(*.text)
        *(.text*)
    }
    . = ALIGN(4096); /* align to page size */
    __text_end = .;


    __rodata_start = .;
    .rodata :
    {
        *(.rodata)
        *(.rodata.*)
    }
    . = ALIGN(4096); /* align to page size */
    __rodata_end = .;
 
    __data_start = .;
    .data :
    {
        *(.data)
        *(.note.gnu.build-id)

        CTOR_LIST = .; /*global constructor start*/
        KEEP (*(SORT(.ctors.*)))
        KEEP (*(.ctors))
        KEEP (*(.preinit_array))
        KEEP (*(.init_array.*))
        KEEP (*(.init_array))
        LONG(0)
        CTOR_END = .;   /*global constructor end*/

        DTOR_LIST = .;  /*global destructor start*/
        KEEP (*(SORT(.dtors.*)))
        KEEP (*(.dtors))
        KEEP (*(.fini_array.*))
        KEEP (*(.fini_array))
        LONG(0)
        DTOR_END = .;  /*global destructor end*/
        isKernel = .;
        LONG(1);
    }
    . = ALIGN(4096); /* align to page size */
    __data_end = .;
 
    __bss_start = .;
    .bss :
    {
        bss = .;
        *(.bss)
        *(*.bss)
        *(.bss*)
    }
    . = ALIGN(4096); /* align to page size */
    __bss_end = .;

    __end = .;

    .bootimg :
    {
        __bootimg = .;
        KEEP (*(.bootimg))
        LONG(0) /* four bytes */
    }
    .ARM.exidx.text :
    {
        *(.ARM.exidx.text.*)
    }
}
