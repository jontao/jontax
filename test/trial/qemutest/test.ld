ENTRY(_start)
TARGET("elf32-littlearm")
/*set the BFD format for output file*/
OUTPUT_FORMAT("elf32-littlearm")


/*SECTIONS 
{ 
  firtst    0x00000000 : { test2.o init.o}
  second    0xC0004000 : AT(2048) { app.o }
      .ARM.exidx.text :
    {
        *(.ARM.exidx.text.*)
    }
}*/





SECTIONS
{
    /* Starts at LOADER_ADDR. */
    /*"." is a special symbol, which VMA, default is zero*/
    . = 0x40000000;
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

    .appimg :
    {
        __appimg = .;
        KEEP (*(.appimg))
        LONG(0) /* four bytes */
        __appimg_end = .;
    }

    .ARM.exidx.text :
    {
        *(.ARM.exidx.text.*)
    }
}