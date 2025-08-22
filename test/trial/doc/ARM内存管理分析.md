<h1 align = "center">MMU测试笔记</h1>

[^create by jonta, 2022]: 

内容：1、验证拷贝app到其他地址运行; 2、qemu 模拟arm 裸机gdb调试; 3、验证MMU，访问虚拟内存


## 一、 ARMv7 MMU裸机拷贝测试

测试拷贝app程序到其它地址运行，类似bootloader拷贝kernel

### 1、boot.s

```assembly
ldr sp, =0x40010000        @指定堆栈地址，为高级语言运行准备
ldr r3, =copy_2th_to_sdram @拷贝app到指定地址
blx r3                     @跳转到拷贝程序

ldr sp, =0x44000000        @重新指定栈地址
ldr pc, =0x43000000        @跳转到备份的app入口
```



### 2、init.c

```c
/**
 * 拷贝函数，__appimg_end,__appimg 为test.ld文件app的自定义段
 */
extern unsigned int __appimg_end,__appimg;
void copy_2th_to_sdram(void)
{
    unsigned int *pdwSrc  = &__appimg;
    unsigned int *pdwDest = (unsigned int *)0x43000000;
    while (pdwSrc < &__appimg_end)
    {
        *pdwDest = *pdwSrc;
        pdwDest ++;
        pdwSrc ++;
    }
}
```

### 3、app.c

```c
/** 放入.appimg段,由test.ld文件指定 */
extern int main(int argc, char** argvs)__attribute__((section(".appimg")));
/** 因为pc指针跳转无法进入调试，设置个全局标志用来调试 */
extern int test;
int test = 1;
int main(int argc, char** argvs) {
    test = 2;
	return test;
}
```

### 4、test.ld

```ASN.1
ENTRY(_start)
TARGET("elf32-littlearm")
/*set the BFD format for output file*/
OUTPUT_FORMAT("elf32-littlearm")

SECTIONS
{
    /* Starts at LOADER_ADDR. */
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
        *(.data*)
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
    /** app section */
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
```

### 5、Makefile

```
ARMGNU ?= arm-linux-gnueabi
objs := boot.o init.o app.o
test.elf: $(objs)
	$(ARMGNU)-ld  -T./test.ld -g -o $@ $^
#-ffunction-sections
%.o:%.c
	$(ARMGNU)-gcc -g -Wall -O0 -c -o $@ $<
%.o:%.S
	$(ARMGNU)-gcc -g -Wall  -O0 -c -o $@ $<
clean:
	rm *.o *.elf    -f
```

## 二、 GDB-QEMU调试全志H3

```shell
#启动qemu orangepi 是全志H3开发版，并开启qemu内置gdb 设置端口号
qemu-system-arm.exe -M orangepi-pc -kernel test.elf -S -gdb tcp::1234 -nographic
#远程调试，安装gdb全架构调试工具gdb-multiarch 执行
gdb-multiarch -ex 'target extended-remote localhost:1234' test.elf
H3有96k的内置ROM，固化程序会拷贝test.elf(kernel)到ld文件指定的地址运行
```

这里只测试app复制到其他地址运行：

```assembly
(gdb)
133         ldr r3, =create_page_table
134         blx r3
135
136         ldr sp, =0x44000000
137         ldr pc, =0x43000000
138
139         @ldr r3, =mmu_init
140         @blx r3
141         @ldr sp, =0xC4000000                 
142         @ldr pc, =0xC0004000               
(gdb) b 137
Breakpoint 1 at 0x4010007c: file test.S, line 137.
(gdb) c
Continuing.

Thread 1 hit Breakpoint 1, _start () at test.S:137
137         ldr pc, =0x43000000
(gdb) p test
$1 = 1
(gdb) n
136         ldr sp, =0x44000000
(gdb) p test
$2 = 2
(gdb)
```



### 二、 ARMv7 MMU裸机虚拟地址测试

### 1、boot.s

改一下boot.s

```assembly
   ldr sp, =0x42000400
   bl disable_watch_dog
   bl copy_2th_to_sdram
   bl create_page_table /** 创建页表 */
   bl _mmu_init         /** 开启MMU */
   ldr sp, =0xC5000000  /** 虚拟地址 */
   ldr pc, =0xC3000000
halt_loop:
    b   halt_loop
_mmu_init:
    mov    r0, #0
    mcr    p15, 0, r0, c7, c5, 0    /** 使无效ICaches */
    mcr    p15, 0, r0, c7, c7, 0    /** 使无效Caches */
    mcr    p15, 0, r0, c7, c14, 0   /** 使无效DCaches */
    mcr    p15, 0, r0, c8, c7, 0    /** 使无效指令、数据TLB */

    mov    r4, #0x40000000          /* r4 = 页表基址 */
    mcr    p15, 0, r4, c2, c0, 0    /* 设置页表基址寄存器 */

    mvn    r0, #0
    mcr    p15, 0, r0, c3, c0, 0    /** 域访问控制寄存器设为0xFFFFFFFF，
                                      * 不进行权限检查
                                      */
    mrc    p15, 0, r0, c1, c0, 0    /* 读出控制寄存器的值 */

    bic    r0, r0, #0x3000          /* ..11 .... .... .... 清除V、I位 */
    bic    r0, r0, #0x0300          /* .... ..11 .... .... 清除R、S位 */
    bic    r0, r0, #0x0087          /* .... .... 1... .111 清除B/C/A/M */
    /** 使能MMU */
    orr    r0, r0, #0x0002          /* .... .... .... ..1. 开启对齐检查 */
    orr    r0, r0, #0x0004          /* .... .... .... .1.. 开启DCaches */
    orr    r0, r0, #0x1000          /* ...1 .... .... .... 开启ICaches */
    orr    r0, r0, #0x0001          /* .... .... .... ...1 使能MMU */

    mcr    p15, 0, r0, c1, c0, 0    /* 将修改的值写入控制寄存器 */
    mov pc, lr
```

### 2、init.c

```c
#define RAM_ADDR 0x40000000

/* WATCHDOG寄存器 */
#define WTCON           (*(volatile unsigned long *)0x01C20CB8)

void disable_watch_dog(void) {
    WTCON = 0;  
}
/*
 * 设置页表
 */
void create_page_table(void) {

/*
 * 用于段描述符的一些宏定义
 */
#define MMU_FULL_ACCESS     (3 << 10)   /* 访问权限 */
#define MMU_DOMAIN          (0 << 5)    /* 属于哪个域 */
#define MMU_SPECIAL         (1 << 4)    /* 必须是1 */
#define MMU_CACHEABLE       (1 << 3)    /* cacheable */
#define MMU_BUFFERABLE      (1 << 2)    /* bufferable */
#define MMU_SECTION         (2)         /* 表示这是段描述符 */
#define MMU_SECDESC         (MMU_FULL_ACCESS | MMU_DOMAIN | MMU_SPECIAL | \
                             MMU_SECTION)
#define MMU_SECDESC_WB      (MMU_FULL_ACCESS | MMU_DOMAIN | MMU_SPECIAL | \
                             MMU_CACHEABLE | MMU_BUFFERABLE | MMU_SECTION)
#define MMU_SECTION_SIZE    0x00100000

    unsigned long virtuladdr, physicaladdr;
    unsigned long *mmu_tlb_base = (unsigned long *)RAM_ADDR;

    /**
      * 为了在开启MMU后仍能运行第一部分的程序，
      * boot.s起始栈设置的是0x42004000,所以映射RAM_ADDR 到 0x42100000 为同样的物理地址
      */
     virtuladdr = RAM_ADDR;
     physicaladdr = RAM_ADDR;
     while (virtuladdr < 0x42100000) {
       *(mmu_tlb_base + (virtuladdr >> 20)) = (physicaladdr & 0xFFF00000) | \
    		                                  MMU_SECDESC_WB;
       virtuladdr += 0x100000;
       physicaladdr += 0x100000;
    }

    /*
     * SDRAM的物理地址范围是0x40000000～0xBFFFFFFF，
     * 将虚拟地址0xC0000000～0xC5000000映射到物理地址0x40000000～0x45000000上，
     * 总共32M，涉及64个段描述符
     */
    virtuladdr = 0xC3000000;
    physicaladdr = 0x43000000;
    while (virtuladdr < 0xC5000000) {
        *(mmu_tlb_base + (virtuladdr >> 20)) = (physicaladdr & 0xFFF00000) | \
        		                               MMU_SECDESC_WB;
        virtuladdr += 0x100000;
        physicaladdr += 0x100000;
    }
}
/**
 * 拷贝函数，__appimg_end,__appimg 为test.ld文件app的自定义段
 */
extern unsigned int __appimg_end,__appimg;
void copy_2th_to_sdram(void) {
    unsigned int *pdwSrc  = &__appimg;
    unsigned int *pdwDest = (unsigned int *)0x43000000;
    while (pdwSrc < &__appimg_end)
    {
        *pdwDest = *pdwSrc;
        pdwDest ++;
        pdwSrc ++;
    }
}
```

### 3、app.c

```c
/** 指定存放段 */
extern int main(int argc, char** argvs)__attribute__((section(".appimg")));
/** 声明外部变量用来检测是否执行 */
extern volatile unsigned long * test;
/** 访问虚拟地址验证是否映射成功 */
volatile unsigned long * test = (volatile unsigned long *)0xC4000000;
int main(int argc, char** argvs) {
    *test = 2;
	return *test;
}
```

### 4、test.ld

不变，修改起始地址为0x40000000

### 5、测试结果

```
(gdb) b 142
Breakpoint 1 at 0x4000007c: file test.S, line 142.
(gdb) c
Continuing.
Thread 1 hit Breakpoint 1, _start () at test.S:142
142         ldr pc, =0xC3000000
(gdb) n
141         ldr sp, =0xC5000000
(gdb) p test
$1 = (volatile long unsigned int *) 0xc4000000
(gdb) p *test
$2 = 2     /** 执行app成功*/
(gdb)
```
