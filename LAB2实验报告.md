# LAB2实验报告

## 练习一：First-Fit 连续物理内存分配算法实现说明

### 算法与总体思路
首次适应（First-Fit，FF）是一种管理连续物理页面的动态分配算法。维护一个“空闲块链表”（free list），链表中每个结点代表一个连续的空闲页块（以该块首页的property字段记录块大小）。分配时从链表头向后扫描，找到第一个大小不小于请求页数n的空闲块，将其前n页分配出去；若块尺寸严格大于n，则把剩余部分更新为一个更小的空闲块并继续保留在链表中。释放时将释放的连续页块按地址顺序插入空闲链表，并尝试与前后相邻的空闲块合并，以减少碎片。

优点：实现简单、常数额外数据结构开销小、分配速度通常较快（遇到第一个适合块即停止）。

缺点：会产生外部碎片；随时间链表可能变得分散导致扫描开销增加。

### 相关数据结构与字段说明（对应实验代码）

*free_area_t free_area*：全局管理结构；包含*list_entry_t free_list*（空闲块链表头）和*nr_free*（空闲页总数）。

每个物理页的*struct Page*（在实验框架中）包含：

- *flags*：标记位（例如*PG_reserved*、*PG_property*等）。

- *property*：只有当页是某个空闲块的首页时有效，记录该空闲块的页数；非首页 propert =0。

- *page_link*：链表结点，用于把首页插入*free_list*。

- *ref*：引用计数，空闲页应为 0。

宏与函数（框架提供）：

- *SetPageProperty(p)*、*ClearPageProperty(p)*、*PageProperty(p)*：设置/清除/查询 *PG_property*标志以及*property*字段。

- *PageReserved(p)*、*SetPageReserved(p)*等：管理*PG_reserved*标志。

- *list_init*、*list_add、list_add_before*、*list_del、list_next*、*list_prev*：链表操作。

- *le2page(le, page_link)*：由链表项得到对应*struct Page\**。  

### 四个函数的职责（对应代码中的实现点）

1. *default_init()*：

初始化*free_list*（链表头）和*nr_free=0*。

作用：准备FF管理器的数据结构（执行一次）。

2. *default_init_memmap(struct Page\*base,size_t,n)*：

把从base开始长度为n的连续页面初始化为一个空闲块：

对块内每一页：清空（或设置）必要字段（flags、ref），注意首页需要设置property=n和*PG_property*标志。

将首页插入*free_list*（按地址顺序插入以保持链表按地址单调上升）。

更新*nr_free += n*。

作用：在内存发现阶段把一段物理页登记为可分配的空闲块。

3. *default_alloc_pages(size_t,n)*：

在*free_list*中从头扫描第一个*p->property>= n*的空闲块p：

若找到：把p的前n页分配出去 —— 即清除分配页首的 *PG_property（ClearPageProperty）*，并设置这些页为已保留（*PG_reserved*），引用计数*ref*仍保持0（或按需要），从链表中移除原首页结点（*list_del*）。

若原块大于n：把剩余块（从p+n开始）设置为新的空闲块，其*property = old_property - n*、将其插回链表（注意插入位置保持链表顺序，一般把剩余块放到原块的位置）。

修改*nr_free -= n*。

若未找到合适块：返回 NULL（分配失败）。

作用：满足页面分配请求；做拆分以保留余下的空闲页块。

4. default_free_pages(struct Page *base, size_t,n)：

释放从base开始、长度为n的连续页：

清理这些页：flags（去除*PG_reserved*）、*ref=0*等。

把首页*base*标记为*PG_property*并*property = n*。

在*free_list*中按地址顺序找到插入位置并插入*base*。

尝试与前驱块合并（如果前驱p的末尾正好邻接*base*，则把*p->property += base->property*，并删除*base*的链表节点及*PG_property*标志）。

尝试与后继块合并（如果*base*的末尾邻接后继q，则把*base->property += q->property*，删除q的链表节点并清除q的*PG_property*）。

更新*nr_free += n*（注意在合并时不重复统计，先加再合并或先合并再调节均可，但实现时需确保最终*nr_free*正确）。

作用：回收页面并维护空闲块的连续性以减少外部碎片。

### 实现步骤
下面按步骤给出实现细则
1. *default_init*（初始化）

调用 list_init(&free_list)。

将 nr_free = 0。

```bash
// LAB2: default_init - 初始化空闲列表和空闲页计数
static void default_init(void) {
    list_init(&free_list);
    nr_free = 0;
}
```
2. *default_init_memmap(base, n)*（将一段页标为一个空闲块并插入链表）

要求：n>0，并且每页在进入该函数前通常已由*pmm_init*设置*PG_reserved*。

具体：

- 对 i = 0到n-1：*p = base + i*，断言*PageReserved(p)*，清*p->flags = 0、set_page_ref(p, 0)*，并对非首页*p->property = 0*。

- 对首页*base*：*base->property = n*;*SetPageProperty(base)*;

插入链表：把*base->page_link*插入到*free_list* 中并保持按物理页地址升序（在链表合适位置*list_add_before*）。

*nr_free += n*。

注意：维护链表的地址顺序有利于释放时快速合并。

3. *default_alloc_pages(n)*（分配 n 页）

要求：n > 0。

具体：

- 若*n > nr_free*：直接*return NULL*。

- 遍历*free_list：le = &free_list;while ((le = list_next(le)) != &free_list) { p = le2page(le, page_link);if (p->property >= n) break;}*

- 若找不到合适p：返回 NULL。

- 找到后：从链表中删除 p 的节点：list_del(&p->page_link).

- 若*p->property == n*：直接把 p 的*PG_property*清除（*ClearPageProperty(p)*) 并把这些页面标为已保留（*SetPageReserved*，或直接设置*flags |= PG_reserved*，视框架约定），更新*nr_free -= n*，返回 p。

- 若*p->property > n*：把剩余部分*r = p + n*设为新的首页：*r->property = p->property - n;SetPageProperty(r);*，并在链表中把*r->page_link*插入到原来 p 的位置（可用*list_add(prev, &r->page_link)*，*prev*是p之前的链表位置以保持链表顺序）。再把p的*PG_property* 清除并标记已保留*nr_free -= n*；返回 p。

注意：*prev*的选择可以确保链表顺序不破坏。不要忘记清除*p->property*对应标记。

4. *default_free_pages(base, n)*（释放并合并）

- 要求：n > 0，且这些页必须是之前被 alloc 的（或已设置保留状态）。

- 具体：

- 对释放区间内每页：断言不是*PageReserved*或其他（依据框架）；把 flags 清理、*set_page_ref(p,0)*。

- 把*base->property = n; SetPageProperty(base);*。

- *nr_free += n*。

- 在*free_list*中找到首个物理地址大于base的页块q（或到链表尾），然后*list_add_before(&q->page_link, &base->page_link)*（或在链表尾插入）。

- 检查与前驱p（*list_prev(&base->page_link)*）是否相邻：如果*p + p->property == base*，则合并：*p->property += base->property*，*ClearPageProperty(base)*，*list_del(&base->page_link)*，把 *base = p*（基址调整）。

- 检查与后继q（*list_next(&base->page_link)*）是否相邻：如果*base + base->property == q*，合并：*base->property += q->property;ClearPageProperty(q); list_del(&q->page_link)*。

- 注意：合并顺序先检查前驱再后继（或先后继再前驱均可，注意base的值在合并后需要更新）；合并后*nr_free*已包含释放页面数，不需要额外加减（实现时要保持一致）。

### 可能的改进空间

1. 按大小分组的空闲链表（*segregated free lists*）：维护多个链表，每个链表保存某个大小范围的空闲块，能缩短搜索时间并降低外部碎片。

2. 最佳适应（*Best-Fit*）或下次适应（*Next-Fit*）策略：*Best-Fit*能减少残余碎片，*Next-Fit*在某些负载下能减少从头遍历的开销，但各有利弊。

3. 合并策略优化：通过使用边界标签（*boundary tags*）或双向链表可以更快地合并。延迟合并（*lazy coalescing*）也可用于提高释放速度；或在释放时只做简单插入并在空闲时间做整合。

4. 使用Buddy分配器：如果简化实现并要求快速合并，buddy系统提供快速二次方块分配和合并，但内碎片会更严重。

5. 缓存常用大小的块（*cache/fast path*）：例如单页分配（*alloc_page*）可以单独维护一个单页空闲链表（*free single list*），以加速常见请求。

6. 并发/多核环境下的加锁优化：当前实现为单链表，若在多核下需要加锁，可使用分区锁（*per-CPU free lists*）或无锁结构来降低竞争。

7. 碎片统计与回收机制：周期性合并、回收小块或大块回写到某些管理器（例如交换或迁移）以减少长期碎片。

### 示例编译与运行指令
进入 kernel / lab 目录：
```bash
cd /path/to/your/kernel_or_lab_dir
```
清理旧编译产物（可选）：

make clean

编译内核 / 实验：
```bash
make
```
或者按实验说明的目标，例如：
```bash
make kernel
make lab2
```

在 QEMU 中运行（如果仓库支持）：
```bash
make qemu
或者
make qemu-nox    # 不打开图形窗口
```

运行自检（如果有）：
```
make check
# 或者直接运行测试脚本：./run_tests.sh
```
### 运行后的结果及分析：
经过运行得到以下结果
```bash
+ cc kern/init/entry.S
+ cc kern/init/init.c
+ cc kern/libs/stdio.c
+ cc kern/debug/panic.c
+ cc kern/driver/console.c
+ cc kern/driver/dtb.c
+ cc kern/mm/best_fit_pmm.c
+ cc kern/mm/default_pmm.c
+ cc kern/mm/pmm.c
+ cc libs/printfmt.c
+ cc libs/readline.c
+ cc libs/sbi.c
+ cc libs/string.c
+ ld bin/kernel
riscv64-unknown-elf-objcopy bin/kernel --strip-all -O binary bin/ucore.img

OpenSBI v0.4 (Jul  2 2019 11:53:53)
   ____                    _____ ____ _____
  / __ \                  / ____|  _ \_   _|
 | |  | |_ __   ___ _ __ | (___ | |_) || |
 | |  | | '_ \ / _ \ '_ \ \___ \|  _ < | |
 | |__| | |_) |  __/ | | |____) | |_) || |_
  \____/| .__/ \___|_| |_|_____/|____/_____|
        | |
        |_|

Platform Name          : QEMU Virt Machine
Platform HART Features : RV64ACDFIMSU
Platform Max HARTs     : 8
Current Hart           : 0
Firmware Base          : 0x80000000
Firmware Size          : 112 KB
Runtime SBI Version    : 0.1

PMP0: 0x0000000080000000-0x000000008001ffff (A)
PMP1: 0x0000000000000000-0xffffffffffffffff (A,R,W,X)
DTB Init
HartID: 0
DTB Address: 0x82200000
Physical Memory from DTB:
  Base: 0x0000000080000000
  Size: 0x0000000008000000 (128 MB)
  End:  0x0000000087ffffff
DTB init completed
(THU.CST) os is loading ...
Special kernel symbols:
  entry  0xffffffffc02000d6 (virtual)
  etext  0xffffffffc0201716 (virtual)
  edata  0xffffffffc0206018 (virtual)
  end    0xffffffffc0206078 (virtual)
Kernel executable memory footprint: 24KB
memory management: default_pmm_manager
physcial memory map:
  memory: 0x0000000008000000, [0x0000000080000000, 0x0000000087ffffff].
check_alloc_page() succeeded!
satp virtual address: 0xffffffffc0205000
satp physical address: 0x0000000080205000
```
接下来对结果进行分析

1.OpenSBI 启动阶段
```
OpenSBI v0.4 (Jul  2 2019 11:53:53)
   ____                    _____ ____ _____
  / __ \                  / ____|  _ \_   _|
 | |  | |_ __   ___ _ __ | (___ | |_) || |
 | |  | | '_ \ / _ \ '_ \ \___ \|  _ < | |
 | |__| | |_) |  __/ | | |____) | |_) || |_
  \____/| .__/ \___|_| |_|_____/|____/_____| 
        | | 
        |_| 

```
OpenSBI（Open Supervisor Binary Interface）是运行在 M 模式（Machine Mode） 下的固件，类似于 BIOS / UEFI，它的作用是为你的内核（S 模式）提供底层服务。

2. 平台信息
```bash
Platform Name          : QEMU Virt Machine
Platform HART Features : RV64ACDFIMSU
Platform Max HARTs     : 8
Current Hart           : 0
```

*Platform Name*: 说明你是在 QEMU 模拟器上运行的 “virt” 平台。

*HART (Hardware Thread)*: 相当于 CPU 核心。这里最多支持 8 个硬件线程。

*Current Hart*: 0 表示当前运行的是第 0 个核。

*Features: RV64* + 扩展集：

A：原子指令

C：压缩指令

D/F：浮点指令

I/M：整数与乘除法扩展

S/U：Supervisor 与 User 模式支持

3. 固件与内存映射
```bash
Firmware Base          : 0x80000000
Firmware Size          : 112 KB
Runtime SBI Version    : 0.1
```

OpenSBI固件被加载到物理地址0x80000000。

固件占用大小为 112 KB。

SBI（Supervisor Binary Interface）运行版本为 0.1。

4. PMP（Physical Memory Protection）配置
```bash
PMP0: 0x0000000080000000-0x000000008001ffff (A)
PMP1: 0x0000000000000000-0xffffffffffffffff (A,R,W,X)
```

PMP 用于定义 M 模式下的物理内存访问权限：

PMP0：保护固件区域 [0x80000000, 0x8001FFFF]。

PMP1：允许访问整个物理地址空间（读写执行权限都有）。

5. DTB（Device Tree Blob）解析
```bash
DTB Init
HartID: 0
DTB Address: 0x82200000
Physical Memory from DTB:
  Size: 0x0000000008000000 (128 MB)
  End:  0x0000000087ffffff
DTB init completed
```

DTB 是设备树，它描述了硬件结构（内存大小、设备地址等）。

地址：0x82200000。

系统可用物理内存范围为

0x80000000 - 0x87FFFFFF （共128MB）

6. 内核加载阶段
```bash
(THU.CST) os is loading ...
```

表示 OpenSBI 已将控制权交给你实现的操作系统（THU.CST OS）。

7. 内核符号表信息
```bash
Special kernel symbols:
  entry  0xffffffffc02000d6 (virtual)
  etext  0xffffffffc0201716 (virtual)
  edata  0xffffffffc0206018 (virtual)
  end    0xffffffffc0206078 (virtual)
```

这些符号是链接脚本（linker script）定义的：

|符号|含义|
|:-:|:-:|
|entry|内核入口地址（kern_entry）|
|etext|代码段结束|
|edata|数据段结束|
|end|BSS段结束，即内核镜像的总长度|

这些虚拟地址都位于高地址空间（0xFFFFFFFFC0...），说明分页机制已启用。

8. 内核内存初始化
```bash
Kernel executable memory footprint: 24KB
memory management: default_pmm_manager
physcial memory map:
  memory: 0x0000000008000000, [0x0000000080000000, 0x0000000087ffffff].
```

内核镜像大小约为 24KB；

使用默认的 物理内存管理器 (pmm_manager)；

可管理的物理内存为 128MB，与 DTB 一致。

9. 分页机制验证
```bash
check_alloc_page() succeeded!
satp virtual address: 0xffffffffc0205000
satp physical address: 0x0000000080205000
```

内核分页初始化成功；

*SATP*（Supervisor Address Translation & Protection）寄存器保存页表根地址；

此处显示的虚拟地址和物理地址的映射验证了页表的正确性；

*check_alloc_page()* 成功代表内核的页分配器已经可以工作。

10. 总结说明

这份输出表明：

OpenSBI 成功加载并初始化硬件平台；

设备树正确识别内存；

内核入口、分页、内存分配均成功；

## 练习二：实现 Best-Fit 连续物理内存分配算法
### 代码修改
练习二需要填写代码的地方只有一处和first-fit不同，其余地方照搬即可，有关best-fit算法部分代码如下：
```bash
/*LAB2 EXERCISE 2:2313265*/
// 下面的代码是first-fit的部分代码，请修改下面的代码改为best-fit
// 遍历空闲链表，查找满足需求的空闲页框
// 如果找到满足需求的页面，记录该页面以及当前找到的最小连续空闲页框数量
while((le=list_next(le))!= &free list){
    struct Page *p=le2page(le,page_link);
    if(p->property >=n && p->property< min size){
        page = p;
        min size = p->property;
        }
}
```
设计实现过程如下：
在分配内存块时，按照顺序查找，遇到第一块比所需内存块大的空闲内存块时，先将该块分配给page，之后继续查询，如果查询到大小比分配的内存块小的空闲内存块，将page更新为当前的内存块。释放内存块时，按照顺序将其插入链表中，并合并与之相邻且连续的空闲内存块。

在代码中，使用框架给出的*min_size*来记录最小块数的值，在循环过程中，如果有比当前的块大小要小的，就随时更新*min_size*，直到循环结束，就已经将最小块数的p值存储在了page变量中。

使用*make grade*指令进行测试，测试结果如下：
```bash
huangzihao@Romance:/mnt/c/Users/黄子豪/Desktop/操作系统实验报告/labcode/lab2$ make grade
>>>>>>>>>> here_make>>>>>>>>>>>
gmake[1]: Entering directory'/mnt/c/Users/黄子豪/Desktop/操作系统实验报告/labcode/lab2' + cc kern/init/entry.S + cc kern/init/init.c + cc kern/libs/stdio.c + cc kern/debug/panic.c + cc kern/driver/console.c + cc kern/driver/dtb.c + cc kern/mm/best_fit_pmm.c + cc kern/mm/default_pmm.c + cc kern/mm/pmm.c + cc libs/printfmt.c + cc libs/readline.c + cc libs/sbi.c + cc libs/string.c + ld bin/kernel riscv64-unknown-elf-objcopy bin/kernel --strip-all -O binary bin/ucore.img gmake[1]: Leaving directory '/mnt/c/Users/黄子豪/Desktop/操作系统实验报告/labcode/lab2'
>>>>>>>>>> here_make>>>>>>>>>>>
<<<<<<<<<<<<<<< here_run_qemu <<<<<<<<<<<<<<<<<<
try to run qemu
qemu pid=939
<<<<<<<<<<<<<<< here_run_check <<<<<<<<<<<<<<<<<<
  -check physical_memory_map_information:    OK
  -check_best_fit:                           OK
Total Score: 25/25
```
可以看到测试成功，说明编写的程序是正确的
### 改进空间分析
- 现有问题：
1. 查找效率低：每次分配都需要遍历整个链表，O(n)时间复杂度
2. 碎片问题：容易产生外部碎片，小碎片难以被利用
3. 合并效率：合并操作需要多次链表遍历
- 改进方案：
1. 数据结构优化  
```bash
// 使用多个链表按大小分类
#define MAX_ORDER 10
list_entry_t free_lists[MAX_ORDER];  // 按2的幂次分类
```
2. 搜索算法优化
```bash
// 使用平衡二叉树或跳表加速查找
struct size_node {
    size_t size;
    list_entry_t page_list;  // 相同大小的页面链表
    RB_ENTRY(size_node) link;
};
```
3. 缓存机制
```bash
// 缓存常用大小的空闲块
struct cache_bin {
    size_t size;
    list_entry_t cache_list;
    int count;
} cache_bins[CACHE_BIN_NUM];
```
- 具体改进实现：
改进的分配算法
```bash
static struct Page *
improved_best_fit_alloc_pages(size_t n) {
    // 1. 首先在缓存中查找
    struct Page *page = search_cache(n);
    if (page) return page;
    
    // 2. 在合适的大小类别中查找
    int order = get_order(n);
    for (int i = order; i < MAX_ORDER; i++) {
        if (!list_empty(&free_lists[i])) {
            page = list_first_entry(&free_lists[i], struct Page, page_link);
            // 分割并缓存剩余部分
            if (page->property > n) {
                struct Page *remain = split_and_cache(page, n, i);
            }
            return page;
        }
    }
    return NULL;
}
```

### 总结

Best-Fit实现简单有效但效率不高，主要改进方向：

- 时间复杂度：从O(n)优化到O(log n)或更好
- 空间利用率：减少外部碎片
- 缓存友好：预分配和缓存常用大小的块
- 合并策略：更智能的碎片整理机制


## 扩展练习Challenge1：buddy system（伙伴系统）分配算法（需要编程）  
### 目标  

实现一个基于伙伴系统（Buddy System）的物理页分配器（PMM），用于替换或作为*default_pmm_manager*的可选实现。该分配器将以页（4KB）为基本单位，支持以 2 的幂次（以页为单位）的块分配和释放。
### 基本思想  

- 将整个可分配物理内存分解成不同阶（order）的空闲链表。阶0表示1页，阶k表示 2^k 页。
- 对于请求n页：选择最小的阶k，使 2^k >= n；在k阶及以上查找可用块，若存在更高阶的块则逐级拆分（split）到所需阶并返回最小块。
- 释放时尝试与其“buddy”合并（coalesce）：如果在相同阶存在邻居空闲块，合并成更高阶并重复直到不能合并或达到最高阶。
### 数据结构  

- *MAX_ORDER*：支持的最大阶数（由系统总页面数决定或设置为 10/11/12 等）。
- *free_area_t*：包含每个阶的双向链表头（*list_head*）以及统计信息（每阶空闲块计数，*nr_free*总页数）。
- 每个*struct Page*的额外字段：使用已有的*Page->property*作为当前块的阶数（仅当该页是块的起始页时有效），并使用*PG_property*标志来标记一个页是否是一个空闲块的头（与现有接口兼容）。
### 接口函数  

实现*pmm_manager*所需接口：
- init() - *init_memmap(struct Page *base,size_t,n)* — 将一个连续的n页块加入空闲结构，构成若干阶的可表示块（按buddy对齐原则拆成合适阶数）。
- *alloc_pages(size_t,n)* —以页为单位分配，返回块起始页；采用向上取幂的阶分配。
- *free_pages(struct Page *base, size_t,n)* — 释放并尝试合并。
- *nr_free_pages()*— 返回空闲页总数。
- *check()*— 验证正确性的一组测试。
### 对齐与分割原则  

当把一个n页区间加入buddy管理器时，需要按照buddy的阶对齐把它拆成若干个2的幂块，以保证后续buddy合并/查找正确性。常用做法：从最高阶向下尝试，如果当前块大小和起始页号对齐可放入更高阶则放，否则降阶。
  
### 复杂度
- 分配：在最坏情况下需要在*MAX_ORDER*链表中查找，复杂度*O(MAX_ORDER)*（常数），拆分最多*MAX_ORDER*次。
- 释放：尝试合并最多 MAX_ORDER 次。
  
### 测试
- 参考*default_check()*的样式，构造多组分配/释放操作，验证：不重叠、被正确分配并回收、合并行为正确、*nr_free_pages*统计正确。  

### 代码
buddy_pmm.h:
``` buddy_pmm.h
#ifndef __KERN_MM_BUDDY_PMM_H__
#define __KERN_MM_BUDDY_PMM_H__

#include <pmm.h>

extern const struct pmm_manager buddy_pmm_manager;

#endif /* ! __KERN_MM_BUDDY_PMM_H__ */
```  
buddy_pmm.c:  
说明：此实现依赖ucore中通用的*struct Page*、*list.h*、页标志操作宏（*SetPageProperty*,*ClearPageProperty*,*PageProperty*,*PageReserved*,*page_ref*,*set_page_ref*等），以及*page2pa*,*pa2page*和*le2page*宏/函数。请把本文件放在与*default_pmm.c*同级位置并在*Makefile*中加入编译项。
```buddy_pmm.c
/*
 * buddy_pmm.c - Buddy System PMM with debug dumps for ucore-like kernels.
 *
 * This version adds runtime debug printing: allocation/free events, split/merge logs,
 * and a buddy_dump_state() function that prints per-order free lists summary.
 *
 * Drop this file into kern/mm/ replacing the previous buddy_pmm.c if desired.
 */

#include <pmm.h>
#include <list.h>
#include <string.h>
#include <assert.h>
#include <stdio.h>
#include "buddy_pmm.h"

#ifndef MAX_ORDER
#define MAX_ORDER 11 /* adjust as needed */
#endif

typedef struct {
    list_entry_t free_list[MAX_ORDER + 1];
    size_t free_count[MAX_ORDER + 1];
    size_t nr_free; /* total free pages tracked */
} buddy_area_t;

static buddy_area_t ba;

/* forward: pages[] is provided by the kernel pmm implementation */
extern struct Page *pages; /* array of page structs */
extern size_t npage;       /* total number of pages */

/* helpers */
static inline size_t order_of_size(size_t n) {
    size_t k = 0, s = 1;
    while (s < n) { s <<= 1; k++; }
    return k;
}
static inline size_t block_size_in_pages(size_t order) { return (1UL << order); }

static inline size_t page_idx(struct Page *p) {
    return (size_t)(p - pages);
}

/* compute buddy start page for given block (by index) */
static inline struct Page *find_buddy(struct Page *base, size_t order) {
    size_t idx = page_idx(base);
    size_t bs = block_size_in_pages(order);
    size_t buddy_idx = idx ^ bs;
    if (buddy_idx >= npage) return NULL;
    return pages + buddy_idx;
}

/* ===== Debug printing / state dump ===== */

static void buddy_dump_state(void) {
    cprintf("\n[BUDDY STATE DUMP]\n");
    for (int o = 0; o <= MAX_ORDER; o++) {
        cprintf("  Order %2d | size=%4lu pages | free_blocks=%3lu : ",
                o, block_size_in_pages(o), ba.free_count[o]);
        list_entry_t *head = &ba.free_list[o];
        list_entry_t *le = list_next(head);
        int printed = 0;
        while (le != head) {
            struct Page *p = le2page(le, page_link);
            cprintf("[%p] ", p);
            le = list_next(le);
            printed++;
            if (printed > 8) { cprintf("... "); break; }
        }
        cprintf("\n");
    }
    cprintf("  Total free pages: %lu\n\n", ba.nr_free);
}

/* ===== insert/remove helpers (operate on block-head pages) ===== */
static void insert_free_block(struct Page *base, size_t order) {
    assert(order <= MAX_ORDER);
    base->property = order;
    SetPageProperty(base);
    list_entry_t *head = &ba.free_list[order];
    /* insert in address order for determinism */
    if (list_empty(head)) {
        list_add(head, &base->page_link);
    } else {
        list_entry_t *le = list_next(head);
        int inserted = 0;
        while (le != head) {
            struct Page *pg = le2page(le, page_link);
            if (base < pg) {
                list_add_before(le, &base->page_link);
                inserted = 1;
                break;
            }
            le = list_next(le);
        }
        if (!inserted) {
            /* append at tail */
            list_add(head->prev, &base->page_link);
        }
    }
    ba.free_count[order]++;
    ba.nr_free += block_size_in_pages(order);
    cprintf("[BUDDY] Insert block order=%lu @%p (blocks=%lu, total_free=%lu)\n",
            order, base, ba.free_count[order], ba.nr_free);
}

static void remove_free_block(struct Page *base, size_t order) {
    assert(order <= MAX_ORDER);
    list_del(&base->page_link);
    ClearPageProperty(base);
    ba.free_count[order]--;
    ba.nr_free -= block_size_in_pages(order);
    cprintf("[BUDDY] Remove block order=%lu @%p (blocks=%lu, total_free=%lu)\n",
            order, base, ba.free_count[order], ba.nr_free);
}

/* split block of order 'order' into two blocks of order-1.
 * left half keeps address 'base'; right half is inserted into free list of order-1.
 */
static void split_block_insert_right(struct Page *base, size_t order) {
    assert(order > 0 && order <= MAX_ORDER);
    size_t half = block_size_in_pages(order - 1);
    struct Page *right = base + half;
    right->property = order - 1;
    SetPageProperty(right);
    insert_free_block(right, order - 1);
    base->property = order - 1;
    SetPageProperty(base);
    cprintf("[BUDDY] Split: order=%lu -> %lu (left=%p right=%p)\n",
            order, order - 1, base, right);
}

/* coalesce: try to merge with buddy blocks repeatedly. Returns resulting base and order */
static struct Page *try_coalesce(struct Page *base, size_t order, size_t *out_order) {
    struct Page *cur = base;
    size_t o = order;
    while (o < MAX_ORDER) {
        struct Page *buddy = find_buddy(cur, o);
        if (!buddy) break;
        if (!PageProperty(buddy) || buddy->property != (int)o) break;
        /* buddy is a free block head of same order -> remove buddy and merge */
        remove_free_block(buddy, o);
        cprintf("[BUDDY] Merge: order=%lu + buddy=%p -> ", o, buddy);
        if (buddy < cur) cur = buddy;
        o++;
        cprintf("result_order=%lu base=%p\n", o, cur);
    }
    *out_order = o;
    return cur;
}

/* Initialize the buddy area structures */
static void buddy_init(void) {
    for (int i = 0; i <= MAX_ORDER; i++) {
        list_init(&ba.free_list[i]);
        ba.free_count[i] = 0;
    }
    ba.nr_free = 0;
    cprintf("[BUDDY] Initialized max_order=%d\n", MAX_ORDER);
}

/* Decompose a contiguous region [base, base + n) into buddy-aligned blocks and insert */
static void add_range_to_buddy(struct Page *base, size_t n) {
    struct Page *p = base;
    size_t remaining = n;
    while (remaining > 0) {
        size_t chosen = 0;
        for (size_t o = MAX_ORDER; ; o--) {
            size_t sz = block_size_in_pages(o);
            if (sz <= remaining) {
                size_t idx = page_idx(p);
                if ((idx & (sz - 1)) == 0) {
                    chosen = o;
                    break;
                }
            }
            if (o == 0) break;
        }
        insert_free_block(p, chosen);
        p += block_size_in_pages(chosen);
        remaining -= block_size_in_pages(chosen);
    }
}

/* Called by kernel to add a range of free pages into PMM */
static void buddy_init_memmap(struct Page *base, size_t n) {
    assert(n > 0);
    for (size_t i = 0; i < n; i++) {
        struct Page *pg = base + i;
        pg->flags = pg->property = 0;
        set_page_ref(pg, 0);
        ClearPageReserved(pg);
    }
    add_range_to_buddy(base, n);
    cprintf("[BUDDY] init_memmap: base=%p pages=%lu\n", base, n);
    buddy_dump_state();
}

/* Allocate a block of at least 'n' pages. */
static struct Page *buddy_alloc_pages(size_t n) {
    if (n == 0 || n > ba.nr_free) return NULL;
    size_t targ = order_of_size(n);
    size_t o = targ;
    while (o <= MAX_ORDER && list_empty(&ba.free_list[o])) o++;
    if (o > MAX_ORDER) return NULL;
    list_entry_t *le = list_next(&ba.free_list[o]);
    struct Page *blk = le2page(le, page_link);
    remove_free_block(blk, o);
    while (o > targ) {
        split_block_insert_right(blk, o);
        o--;
    }
    size_t alloc_sz = block_size_in_pages(targ);
    for (size_t i = 0; i < alloc_sz; i++) {
        struct Page *pg = blk + i;
        SetPageReserved(pg);
        set_page_ref(pg, 0);
        ClearPageProperty(pg);
    }
    cprintf("[BUDDY] Alloc: %lu pages (order=%lu) @%p\n", n, targ, blk);
    return blk;
}

/* Free a contiguous region starting at base of length n pages. */
static void buddy_free_pages(struct Page *base, size_t n) {
    assert(n > 0);
    struct Page *p = base;
    size_t remaining = n;
    while (remaining > 0) {
        size_t max_o = order_of_size(remaining);
        while (max_o > 0) {
            size_t sz = block_size_in_pages(max_o);
            size_t idx = page_idx(p);
            if ((idx & (sz - 1)) == 0) break;
            max_o--;
        }
        size_t bs = block_size_in_pages(max_o);
        for (size_t i = 0; i < bs; i++) {
            struct Page *pg = p + i;
            ClearPageReserved(pg);
            set_page_ref(pg, 0);
            ClearPageProperty(pg);
        }
        size_t new_order = max_o;
        struct Page *new_base = try_coalesce(p, max_o, &new_order);
        insert_free_block(new_base, new_order);
        cprintf("[BUDDY] Free: %lu pages (order=%lu) @%p\n", bs, new_order, new_base);
        p += bs;
        remaining -= bs;
    }
}

/* Return number of free pages tracked */
static size_t buddy_nr_free_pages(void) {
    return ba.nr_free;
}

/* Simple checks adapted from default_check() style. */
static void buddy_check(void) {
    cprintf("\n=== Buddy System Check Start ===\n");
    /* Verify internal accounting: traverse free lists */
    size_t total = 0;
    for (int o = 0; o <= MAX_ORDER; o++) {
        list_entry_t *head = &ba.free_list[o];
        list_entry_t *le = list_next(head);
        while (le != head) {
            struct Page *pg = le2page(le, page_link);
            total += block_size_in_pages(o);
            le = list_next(le);
        }
    }
    assert(total == buddy_nr_free_pages());
    buddy_dump_state();
    /* additional dynamic tests */
    struct Page *a = alloc_page();
    struct Page *b = alloc_page();
    struct Page *c = alloc_page();
    assert(a && b && c && a != b && b != c);
    free_page(a);
    free_page(b);
    free_page(c);
    cprintf("=== Buddy System Check End ===\n\n");
}

/* pmm_manager registration */
const struct pmm_manager buddy_pmm_manager = {
    .name = "buddy_pmm_manager",
    .init = buddy_init,
    .init_memmap = buddy_init_memmap,
    .alloc_pages = buddy_alloc_pages,
    .free_pages = buddy_free_pages,
    .nr_free_pages = buddy_nr_free_pages,
    .check = buddy_check,
};

```  
### 使用说明与测试建议
1. 将*buddy_pmm.c*和*buddy_pmm.h*放入*kernel*的*kern/mm/*目录，并在*Makefile*中加入编译项。
2. 在*pmm.c*或*kern/init*中选择*&buddy_pmm_manager*作为当前物理内存管理器（或在引导时切换）。
3. 编译并启动基本测试：*make qemu*（视你的环境而定）。
4. 建议测试项：
- 小尺寸随机分配/释放（1~16 页）并统计总空闲页是否匹配。
- 较大尺寸分配和释放，验证合并行为（通过在*check()*中加入断言）。
- 虚构边界条件：用整个内存一次性加入并分配全部，再释放并验证回收。  

### 结果及分析  
```bash
make: Warning: File 'obj/kern/mm/pmm.d' has modification time 1.2 s in the future
+ cc kern/init/entry.S
+ cc kern/init/init.c
+ cc kern/libs/stdio.c
+ cc kern/debug/panic.c
+ cc kern/driver/console.c
+ cc kern/driver/dtb.c
+ cc kern/mm/best_fit_pmm.c
+ cc kern/mm/buddy_pmm.c
+ cc kern/mm/buddy_pmm_test.c
+ cc kern/mm/default_pmm.c
+ cc kern/mm/pmm.c
+ cc libs/printfmt.c
+ cc libs/readline.c
+ cc libs/sbi.c
+ cc libs/string.c
+ ld bin/kernel
riscv64-unknown-elf-objcopy bin/kernel --strip-all -O binary bin/ucore.img

OpenSBI v0.4 (Jul  2 2019 11:53:53)
   ____                    _____ ____ _____
  / __ \                  / ____|  _ \_   _|
 | |  | |_ __   ___ _ __ | (___ | |_) || |
 | |  | | '_ \ / _ \ '_ \ \___ \|  _ < | |
 | |__| | |_) |  __/ | | |____) | |_) || |_
  \____/| .__/ \___|_| |_|_____/|____/_____|
        | |
        |_|

Platform Name          : QEMU Virt Machine
Platform HART Features : RV64ACDFIMSU
Platform Max HARTs     : 8
Current Hart           : 0
Firmware Base          : 0x80000000
Firmware Size          : 112 KB
Runtime SBI Version    : 0.1

PMP0: 0x0000000080000000-0x000000008001ffff (A)
PMP1: 0x0000000000000000-0xffffffffffffffff (A,R,W,X)
DTB Init
HartID: 0
DTB Address: 0x82200000
Physical Memory from DTB:
  Base: 0x0000000080000000
  Size: 0x0000000008000000 (128 MB)
  End:  0x0000000087ffffff
DTB init completed
(THU.CST) os is loading ...
Special kernel symbols:
  entry  0xffffffffc02000d6 (virtual)
  etext  0xffffffffc0201278 (virtual)
  edata  0xffffffffc0205018 (virtual)
  end    0xffffffffc0205188 (virtual)
Kernel executable memory footprint: 21KB
memory management: buddy_pmm_manager
[BUDDY] Initialized max_order=11
physcial memory map:
  memory: 0x0000000008000000, [0x0000000080000000, 0x0000000087ffffff].
[BUDDY] Insert block order=1 @0xffffffffc020e2f0 (blocks=1, total_free=2)
[BUDDY] Insert block order=3 @0xffffffffc020e340 (blocks=1, total_free=10)
[BUDDY] Insert block order=4 @0xffffffffc020e480 (blocks=1, total_free=26)
[BUDDY] Insert block order=5 @0xffffffffc020e700 (blocks=1, total_free=58)
[BUDDY] Insert block order=7 @0xffffffffc020ec00 (blocks=1, total_free=186)
[BUDDY] Insert block order=10 @0xffffffffc0210000 (blocks=1, total_free=1210)
[BUDDY] Insert block order=11 @0xffffffffc021a000 (blocks=1, total_free=3258)
[BUDDY] Insert block order=11 @0xffffffffc022e000 (blocks=2, total_free=5306)
[BUDDY] Insert block order=11 @0xffffffffc0242000 (blocks=3, total_free=7354)
[BUDDY] Insert block order=11 @0xffffffffc0256000 (blocks=4, total_free=9402)
[BUDDY] Insert block order=11 @0xffffffffc026a000 (blocks=5, total_free=11450)
[BUDDY] Insert block order=11 @0xffffffffc027e000 (blocks=6, total_free=13498)
[BUDDY] Insert block order=11 @0xffffffffc0292000 (blocks=7, total_free=15546)
[BUDDY] Insert block order=11 @0xffffffffc02a6000 (blocks=8, total_free=17594)
[BUDDY] Insert block order=11 @0xffffffffc02ba000 (blocks=9, total_free=19642)
[BUDDY] Insert block order=11 @0xffffffffc02ce000 (blocks=10, total_free=21690)
[BUDDY] Insert block order=11 @0xffffffffc02e2000 (blocks=11, total_free=23738)
[BUDDY] Insert block order=11 @0xffffffffc02f6000 (blocks=12, total_free=25786)
[BUDDY] Insert block order=11 @0xffffffffc030a000 (blocks=13, total_free=27834)
[BUDDY] Insert block order=11 @0xffffffffc031e000 (blocks=14, total_free=29882)
[BUDDY] Insert block order=11 @0xffffffffc0332000 (blocks=15, total_free=31930)
[BUDDY] init_memmap: base=0xffffffffc020e2f0 pages=31930

[BUDDY STATE DUMP]
  Order  0 | size=   1 pages | free_blocks=  0 :
  Order  1 | size=   2 pages | free_blocks=  1 : [0xffffffffc020e2f0] 
  Order  2 | size=   4 pages | free_blocks=  0 :
  Order  3 | size=   8 pages | free_blocks=  1 : [0xffffffffc020e340]
  Order  4 | size=  16 pages | free_blocks=  1 : [0xffffffffc020e480]
  Order  5 | size=  32 pages | free_blocks=  1 : [0xffffffffc020e700]
  Order  6 | size=  64 pages | free_blocks=  0 :
  Order  7 | size= 128 pages | free_blocks=  1 : [0xffffffffc020ec00]
  Order  8 | size= 256 pages | free_blocks=  0 :
  Order  9 | size= 512 pages | free_blocks=  0 :
  Order 10 | size=1024 pages | free_blocks=  1 : [0xffffffffc0210000]
  Order 11 | size=2048 pages | free_blocks= 15 : [0xffffffffc021a000] [0xffffffffc022e000] [0xffffffffc0242000] [0xffffffffc0256000] [0xffffffffc026a000] [0xffffffffc027e000] [0xffffffffc0292000] [0xffffffffc02a6000] [0xffffffffc02ba000] ... 
  Total free pages: 31930


=== Buddy System Check Start ===

[BUDDY STATE DUMP]
  Order  0 | size=   1 pages | free_blocks=  0 :
  Order  1 | size=   2 pages | free_blocks=  1 : [0xffffffffc020e2f0]
  Order  2 | size=   4 pages | free_blocks=  0 :
  Order  3 | size=   8 pages | free_blocks=  1 : [0xffffffffc020e340]
  Order  4 | size=  16 pages | free_blocks=  1 : [0xffffffffc020e480]
  Order  5 | size=  32 pages | free_blocks=  1 : [0xffffffffc020e700]
  Order  6 | size=  64 pages | free_blocks=  0 :
  Order  7 | size= 128 pages | free_blocks=  1 : [0xffffffffc020ec00]
  Order  8 | size= 256 pages | free_blocks=  0 :
  Order  9 | size= 512 pages | free_blocks=  0 :
  Order 10 | size=1024 pages | free_blocks=  1 : [0xffffffffc0210000] 
  Order 11 | size=2048 pages | free_blocks= 15 : [0xffffffffc021a000] [0xffffffffc022e000] [0xffffffffc0242000] [0xffffffffc0256000] [0xffffffffc026a000] [0xffffffffc027e000] [0xffffffffc0292000] [0xffffffffc02a6000] [0xffffffffc02ba000] ...
  Total free pages: 31930

[BUDDY] Remove block order=1 @0xffffffffc020e2f0 (blocks=0, total_free=31928)
[BUDDY] Insert block order=0 @0xffffffffc020e318 (blocks=1, total_free=31929)
[BUDDY] Split: order=1 -> 0 (left=0xffffffffc020e2f0 right=0xffffffffc020e318)
[BUDDY] Alloc: 1 pages (order=0) @0xffffffffc020e2f0
[BUDDY] Remove block order=0 @0xffffffffc020e318 (blocks=0, total_free=31928)
[BUDDY] Alloc: 1 pages (order=0) @0xffffffffc020e318
[BUDDY] Remove block order=3 @0xffffffffc020e340 (blocks=0, total_free=31920)
[BUDDY] Insert block order=2 @0xffffffffc020e3e0 (blocks=1, total_free=31924)
[BUDDY] Split: order=3 -> 2 (left=0xffffffffc020e340 right=0xffffffffc020e3e0)
[BUDDY] Insert block order=1 @0xffffffffc020e390 (blocks=1, total_free=31926)
[BUDDY] Split: order=2 -> 1 (left=0xffffffffc020e340 right=0xffffffffc020e390)
[BUDDY] Insert block order=0 @0xffffffffc020e368 (blocks=1, total_free=31927)
[BUDDY] Split: order=1 -> 0 (left=0xffffffffc020e340 right=0xffffffffc020e368)
[BUDDY] Alloc: 1 pages (order=0) @0xffffffffc020e340
[BUDDY] Insert block order=0 @0xffffffffc020e2f0 (blocks=2, total_free=31928)
[BUDDY] Free: 1 pages (order=0) @0xffffffffc020e2f0
[BUDDY] Remove block order=0 @0xffffffffc020e2f0 (blocks=1, total_free=31927)
[BUDDY] Merge: order=0 + buddy=0xffffffffc020e2f0 -> result_order=1 base=0xffffffffc020e2f0
[BUDDY] Insert block order=1 @0xffffffffc020e2f0 (blocks=2, total_free=31929)
[BUDDY] Free: 1 pages (order=1) @0xffffffffc020e2f0
[BUDDY] Remove block order=0 @0xffffffffc020e368 (blocks=0, total_free=31928)
[BUDDY] Merge: order=0 + buddy=0xffffffffc020e368 -> result_order=1 base=0xffffffffc020e340
[BUDDY] Remove block order=1 @0xffffffffc020e390 (blocks=1, total_free=31926)
[BUDDY] Merge: order=1 + buddy=0xffffffffc020e390 -> result_order=2 base=0xffffffffc020e340
[BUDDY] Remove block order=2 @0xffffffffc020e3e0 (blocks=0, total_free=31922)
[BUDDY] Merge: order=2 + buddy=0xffffffffc020e3e0 -> result_order=3 base=0xffffffffc020e340
[BUDDY] Insert block order=3 @0xffffffffc020e340 (blocks=1, total_free=31930)
[BUDDY] Free: 1 pages (order=3) @0xffffffffc020e340
=== Buddy System Check End ===

check_alloc_page() succeeded!
satp virtual address: 0xffffffffc0204000
satp physical address: 0x0000000080204000
```
|代码内容|作用|
|:-:|:-:|
|[BUDDY] Insert block|向某阶空闲链表插入新块|
|[BUDDY] Remove block|从空闲链表取出块以分配或合并|
|[BUDDY] Split: order=X -> Y|拆分高阶块为两个低阶块|
|[BUDDY] Merge: order=X + buddy|与伙伴块成功合并为更大阶|
|[BUDDY STATE DUMP]|打印当前所有阶的空闲块统计|

## 扩展练习Challenge3：硬件的可用物理内存范围的获取方法  
### 问题
如果OS无法提前知道当前硬件的可用物理内存范围，请问你有何办法让OS获取可用物理内存范围？

### 核心思想
通过尝试读写或观察系统的反应来推断内存是否可用。 不可用的内存访问通常会引发处理器异常（如缺页异常、机器检查异常）或系统硬重启/挂起。
### 方法
基于固件或引导加载器的间接获取
```a
BIOS (x86 Legacy) - INT 0x15, AX=0xE820
```
### 原理
这是一个标准的BIOS调用。它返回一个描述内存映射的地址范围描述符结构（*Address Range Descriptor Structure,ARDS*）。这个结构不仅告诉你哪些内存是“可用”的，还告诉你哪些是“保留”的（用于 BIOS、设备内存等）、哪些是“ACPI可回收的”等等。

为何有效：BIOS在启动过程中已经探测并初始化了硬件，它拥有最完整的内存信息。

如果“无法提前知道”：如果是因为OS运行在非BIOS环境（如 Coreboot、UEFI 直接启动）或BIOS调用失效，则此方法不可用。

### 实现方法
UEFI - GetMemoryMap

- 原理：UEFI运行时服务提供了一个名为*GetMemoryMap*的函数，其功能与BIOS E820类似，但更现代、更规范。它会返回一个类似的内存映射。
- 为何有效：这是 64 位现代系统的标准做法。

- 如果“无法提前知道”：如果OS跳过了UEFI环境（例如，作为*multiboot*内核被加载），则可能无法调用此服务。

Bootloader (如 GRUB) - Multiboot 信息

- 原理：遵循*Multiboot*规范的引导加载器（如GRUB）会在启动内核时，传递一个信息结构，其中包含从BIOS/UEFI获取的内存映射。
- 为何有效：内核无需自己实现探测代码，直接解析引导加载器提供的数据即可。
- 如果“无法提前知道”：如果引导加载器不提供此信息，或OS是自己编写的、由自定义引导程序加载的，则此方法无效。
  

## 本实验重要知识点对比分析
### 连续内存分配算法
- OS原理知识点：

首次适应(First-Fit)、最佳适应(Best-Fit)、最坏适应(Worst-Fit)算法

外部碎片问题

分配算法的性能比较

- 实验实现：

实现了First-Fit和Best-Fit算法

通过空闲链表管理物理内存块

考虑分配和释放时的合并操作

- 关系与差异：

原理主要讲解算法思想，实验通过具体代码实现算法细节

实验需要处理具体的数据结构（如链表操作），而原理更关注算法效果

### 伙伴系统(Buddy System)
- OS原理知识点：

固定大小的内存分配策略

减少外部碎片的有效方法

2的幂次方分配单位

- 实验实现：

Challenge扩展，实现完整的伙伴系统

处理内存块的拆分与合并

- 关系与差异：

原理简要介绍概念，实验需要完整实现算法逻辑

实验涉及更多工程细节（如位图管理、树结构等）

### SLUB分配器
- OS原理知识点：

在教材中可能没有直接对应（属于高级主题）

与slab分配器相关的对象缓存机制

- 实验实现：

Challenge扩展，实现两层内存分配架构

基于页的分配 + 任意大小分配

- 关系与差异：

这是超出基础教材的扩展内容

体现了实际工业系统中使用的内存管理技术  

## OS原理中重要但在lab2中缺失的知识点
### 虚拟内存与地址转换

- 缺失内容：页表机制,虚拟地址到物理地址的转换,TLB（转换后备缓冲区）,多级页表结构

- 缺失原因：lab2专注于物理内存管理，虚拟内存将在后续实验中涉及

### 页面置换算法

- 缺失内容：FIFO、LRU、Clock等页面置换算法,缺页异常处理,工作集模型

- 缺失原因：需要先建立虚拟内存框架后才能实现

### 内存保护机制

- 缺失内容：读/写/执行权限位,用户态与内核态的内存隔离,地址空间布局随机化(ASLR)

- 缺失原因：当前实验只关注分配，不涉及保护