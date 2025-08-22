## 一、 ELF布局

### 1、ELF二进制数据

<img src="img\elf二进制.png" alt="elf二进制" style="zoom:67%;" />

### 2、kernel ELF头

<img src="img\ELFheader.jpeg" alt="ELFheader" style="zoom:67%;" />

<img src="img\elf头.PNG" alt="elf头" style="zoom:67%;" />

| 偏移 |   长度   |   引用   |  描   述 |
| :--: | :--: | :--: | :--: |
|   0 | 10h bytes | e_ident   | ‘ELF’ 标识和其他值|
| 10 | word     | e_type     | 文件类型|
| 12 | word     | e_machine   | 运行这个文件的机器的类型|
| 14 | dword   | e_version   | ELF 文件头版本。通常为1|
| 18 | dword   | e_entry   | 入口的虚拟地址|
| 1C | dword   | e_phoff   | 程序头的偏移|
| 20 | dword   | e_shoff   | 节表头的偏移|
| 24 | dword   | e_flags   | 标识|
| 28 | word     | e_ehsize   | ELF 文件头长度|
| 2A | word     | e_phentsize | 程序头重一个入口的长度|
| 2C | word     | e_phnum   | 程序头中入口的个数|
| 2E | word     | e_shentsize | 节表头中一个入口的长度|
| 30 | word     | e_shunum   | 节表头中入口的个数|
| 32 | word     | e_shstrndx | 名称字符串节的入口个数|
#### 
| 偏移 | 长度   |   名称   |             含义               |
| :--: | :--: | :--: | :--: |
| 00   | dword   | p_type   | 段类型                           |
| 04   | dword   | p_offset | 段开始处的物理偏移（译注：在磁盘文件上的偏移）|
| 08   | dword   | p_vaddr | 内存中的虚拟地址　　　　　　　           |
| 0c   | dword   | p_paddr | 物理地址                         |
| 10   | dword   | p_filesz | 从偏移处读取的数据长度                 |
| 14   | dword   | p_memsz | 内存中段的长度                     |
| 18   | dword   | p_flags | 段标志（读、写、可执行标志）             |
| 1c   | dword   | p_align | 对齐粒度                         |
