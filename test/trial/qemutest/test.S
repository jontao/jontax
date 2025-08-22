
#define IO_BASE 0x01000000
#define IO_SIZE (1024*1024*128)

#define UART_BASE       0x01c28000
#define GIC_DIST_BASE   0x01c81000
#define GIC_CPU_BASE    0x01c82000

#define UART0_IRQ       32
#define ARMTIMER_IRQ    29

#define RAM_ADDR        (0x40000000)
#define RAM_SIZE        (1024 * 1024 * 256)
#define TMPSTACKOFF     (1024 * 1024 * 32)
#define TMPSTACKADDR    (RAM_ADDR + TMPSTACKOFF)

#define SYSTEM_FREQ     24000000


#define USR_MODE    16
#define IRQ_MODE    18
#define FIQ_MODE    17
#define SVC_MODE    19
#define ABT_MODE    23
#define UND_MODE    27
#define SYS_MODE    31
#define HYP_MODE    0x1a /*super surveillance*/
#define MODE_MASK   0x1f /*ARMv4 or Higher*/
#define IRQ_BIT         (1 << 7)
#define FIQ_BIT         (1 << 6)
#define ASYNC_ABORT_BIT (1 << 8)

/** msr ELR_hyp, lr */
#define ELR  .long 0xe12ef30e

/** eret */
#define ERET .long 0xe160006e

#define PAGESHIFT       12

#define DIRSHIFT        20

/** ARM uses 4K pages. */
#define PAGESIZE        4096

#define PAGEDIR_MAX     4096
#define PAGEDIR_SIZE    (PAGEDIR_MAX * sizeof(unsigned int))

#define PAGETAB_MAX     256
#define PAGETAB_SIZE    (PAGETAB_MAX * sizeof(unsigned int))
#define PAGETAB_SPAN    (PAGETAB_MAX*PAGESIZE)

#define PAGEMASK        0xfffff000

#define SECTIONMASK     0xfff00000

#define MEMALIGN        4

#define STACKSIZE   (PAGESIZE * 4)

/* To keep this in the first portion of the binary. */
.section ".text.boot"

/* Make _start global. */
.globl _start, svcStack

/*
 * Entry point for the kernel.
 */
_start:

    /*
     * Check if hypervisor mode is enabled. Some new ARM processors
     * offer hypervisor mode which is very limited in its instruction
     * and execution functionality. The processor must switch to system service mode (SVC)
     * before continuing further with bootstrap.
     */
    mrs r4, cpsr
    and r4, r4, #(MODE_MASK)
    teq r4, #(HYP_MODE)
    bne 1f
    mrs r4, cpsr
    bic r4, r4, #(MODE_MASK)
    orr r4, r4, #(SVC_MODE)
    orr r4, r4, #(IRQ_BIT | FIQ_BIT | ASYNC_ABORT_BIT)
    msr spsr_fsxc, r4
    adr lr, 1f
    ELR
    ERET
1:

#if defined(SMP1) && defined(SMP_WAIT)
    /* Read CoreID */
    mrc p15, 0, r0, c0, c0, 5
    and r0, r0, #3
    cmp r0, #0
    beq 3f

2:  /* cpu 1..N */
    wfi
    b 2b
3:  /* cpu 0 */
#endif /* SMP && SMP_WAIT */

    /* Initialize stack pointers for all ARM modes */
    msr cpsr_c, #(IRQ_MODE | IRQ_BIT | FIQ_BIT) /* IRQ mode */
    ldr sp, =(irqStack + STACKSIZE)

    msr cpsr_c, #(FIQ_MODE | IRQ_BIT | FIQ_BIT) /* FIQ mode */
    ldr sp, =(fiqStack + STACKSIZE)

    msr cpsr_c, #(SVC_MODE | IRQ_BIT | FIQ_BIT) /* SVC mode */
    ldr sp, =(svcStack + STACKSIZE)

    msr cpsr_c, #(ABT_MODE | IRQ_BIT | FIQ_BIT) /* Abort mode */
    ldr sp, =(abtStack + STACKSIZE)

    msr cpsr_c, #(UND_MODE | IRQ_BIT | FIQ_BIT) /* Undefined mode */
    ldr sp, =(undStack + STACKSIZE)

    msr cpsr_c, #(SYS_MODE | IRQ_BIT | FIQ_BIT) /* System mode */
    ldr sp, =(sysStack + STACKSIZE)

    /* continue kernel in SVC mode, temporary stack */
    msr cpsr_c, #(SVC_MODE | IRQ_BIT | FIQ_BIT) /* SVC mode */
    ldr sp, =(TMPSTACKADDR + STACKSIZE)

    /* Call kernel_main */

    bl disable_watch_dog

    bl copy_2th_to_sdram

    bl create_page_table

    bl _mmu_init
    @mov pc, lr
    @ldr r3, =_mmu_init
    @blx r3

    ldr sp, =0xC5000000
    ldr pc, =0xC3000000

    @ldr r3, =mmu_init
    @blx r3
    @ldr sp, =0xC4000000                 @ 重设栈指针，指向SDRAM顶端(使用虚拟地址)
    @ldr pc, =0xC0004000                 @ 跳到SDRAM中继续执行第二部分代码

halt_loop:
    b   halt_loop
_mmu_init:
    mov    r0, #0
    mcr    p15, 0, r0, c7, c5, 0    /* 使无效ICaches和DCaches */
    mcr    p15, 0, r0, c7, c7, 0    /* 使无效ICaches和DCaches */
    mcr    p15, 0, r0, c7, c14, 0    /* 使无效ICaches和DCaches */

    @mcr    p15, 0, r0, c7, c10, 4   /* drain write buffer on v4 */
    mcr    p15, 0, r0, c8, c7, 0    /* 使无效指令、数据TLB */

    mov    r4, #0x40000000               /* r4 = 页表基址 */
    mcr    p15, 0, r4, c2, c0, 0    /* 设置页表基址寄存器 */

    mvn    r0, #0
    mcr    p15, 0, r0, c3, c0, 0    /* 域访问控制寄存器设为0xFFFFFFFF，
                                         * 不进行权限检查
                                         */
    /*
     * 对于控制寄存器，先读出其值，在这基础上修改感兴趣的位，
     * 然后再写入
     */
    mrc    p15, 0, r0, c1, c0, 0    /* 读出控制寄存器的值 */

    /* 控制寄存器的低16位含义为：.RVI ..RS B... .CAM
     * R : 表示换出Cache中的条目时使用的算法，
     *     0 = Random replacement；1 = Round robin replacement
     * V : 表示异常向量表所在的位置，
     *     0 = Low addresses = 0x00000000；1 = High addresses = 0xFFFF0000
     * I : 0 = 关闭ICaches；1 = 开启ICaches
     * R、S : 用来与页表中的描述符一起确定内存的访问权限
     * B : 0 = CPU为小字节序；1 = CPU为大字节序
     * C : 0 = 关闭DCaches；1 = 开启DCaches
     * A : 0 = 数据访问时不进行地址对齐检查；1 = 数据访问时进行地址对齐检查
     * M : 0 = 关闭MMU；1 = 开启MMU
     */

    /*
     * 先清除不需要的位，往下若需要则重新设置它们
     */
                                        /* .RVI ..RS B... .CAM */
    bic    r0, r0, #0x3000          /* ..11 .... .... .... 清除V、I位 */
    bic    r0, r0, #0x0300          /* .... ..11 .... .... 清除R、S位 */
    bic    r0, r0, #0x0087          /* .... .... 1... .111 清除B/C/A/M */

    /*
     * 设置需要的位
     */
    orr    r0, r0, #0x0002          /* .... .... .... ..1. 开启对齐检查 */
    orr    r0, r0, #0x0004          /* .... .... .... .1.. 开启DCaches */
    orr    r0, r0, #0x1000          /* ...1 .... .... .... 开启ICaches */
    orr    r0, r0, #0x0001          /* .... .... .... ...1 使能MMU */

    mcr    p15, 0, r0, c1, c0, 0    /* 将修改的值写入控制寄存器 */
    nop
    mov pc, lr


.section ".data"
.align 8
.fill STACKSIZE, 1, 0
irqStack:

.fill STACKSIZE, 1, 0
fiqStack:

.fill STACKSIZE, 1, 0
svcStack:

.fill STACKSIZE, 1, 0
abtStack:

.fill STACKSIZE, 1, 0
undStack:

.fill STACKSIZE, 1, 0
sysStack:
