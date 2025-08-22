/**@file       init.c
*  @brief      Project source code
*  @author     Liujiangtao
*  @date       2022 Jun 4
*  @version    V1.0
*  @copyright  Copyright (c) 2022 The Legendcf Company Ltd.
*/
#include <stddef.h>
#define RAM_ADDR 0x40000000

/* WATCHDOG寄存器 */
//#define WTCON           (*(volatile unsigned long *)0x53000000)
#define WTCON           (*(volatile unsigned long *)0x01C20CB8)

/*
 * 关闭WATCHDOG，否则CPU会不断重启
 */
void disable_watch_dog(void)
{
    WTCON = 0;  // 关闭WATCHDOG很简单，往这个寄存器写0即可
}


/*
 * 设置页表
 */
void create_page_table(void)
{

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

    /*
     * Steppingstone的起始物理地址为0，第一部分程序的起始运行地址也是0，
     * 为了在开启MMU后仍能运行第一部分的程序，
     * 将0～32M的虚拟地址映射到同样的物理地址
     */

      virtuladdr = RAM_ADDR;
     physicaladdr = RAM_ADDR;
     while (virtuladdr < 0x42100000)
     {
       *(mmu_tlb_base + (virtuladdr >> 20)) = (physicaladdr & 0xFFF00000) | \
    		                                  MMU_SECDESC_WB;
       virtuladdr += 0x100000;
       physicaladdr += 0x100000;
    }
    /*
     * 0x56000000是GPIO寄存器的起始物理地址，
     * GPBCON和GPBDAT这两个寄存器的物理地址0x56000010、0x56000014，
     * 为了在第二部分程序中能以地址0xA0000010、0xA0000014来操作GPBCON、GPBDAT，
     * 把从0xA0000000开始的1M虚拟地址空间映射到从0x56000000开始的1M物理地址空间
     */
//    virtuladdr = 0xA0000000;
//    physicaladdr = 0x56000000;
//    *(mmu_tlb_base + (virtuladdr >> 20)) = (physicaladdr & 0xFFF00000) |
//                                            MMU_SECDESC;

    /*
     * SDRAM的物理地址范围是0x40000000～0xBFFFFFFF，
     * 将虚拟地址0xC0000000～0xC3FFFFFF映射到物理地址0x40000000～0x43FFFFFF上，
     * 总共32M，涉及64个段描述符
     */
    virtuladdr = 0xC3000000;
    physicaladdr = 0x43000000;
    while (virtuladdr < 0xC5000000)
    {
        *(mmu_tlb_base + (virtuladdr >> 20)) = (physicaladdr & 0xFFF00000) | \
        		                               MMU_SECDESC_WB;
        virtuladdr += 0x100000;
        physicaladdr += 0x100000;
    }
}


/*
 * 将第二部分代码复制到SDRAM
 */
extern unsigned int __appimg_end,__appimg;

//void copy_2th_to_sdram(void)__attribute__((section(".appimg")));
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
