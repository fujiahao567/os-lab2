
bin/kernel:     file format elf64-littleriscv


Disassembly of section .text:

ffffffffc0200000 <kern_entry>:
    .globl kern_entry
kern_entry:
    # a0: hartid
    # a1: dtb physical address
    # save hartid and dtb address
    la t0, boot_hartid
ffffffffc0200000:	00005297          	auipc	t0,0x5
ffffffffc0200004:	00028293          	mv	t0,t0
    sd a0, 0(t0)
ffffffffc0200008:	00a2b023          	sd	a0,0(t0) # ffffffffc0205000 <boot_hartid>
    la t0, boot_dtb
ffffffffc020000c:	00005297          	auipc	t0,0x5
ffffffffc0200010:	ffc28293          	addi	t0,t0,-4 # ffffffffc0205008 <boot_dtb>
    sd a1, 0(t0)
ffffffffc0200014:	00b2b023          	sd	a1,0(t0)

    # t0 := 三级页表的虚拟地址
    lui     t0, %hi(boot_page_table_sv39)
ffffffffc0200018:	c02042b7          	lui	t0,0xc0204
    # t1 := 0xffffffff40000000 即虚实映射偏移量
    li      t1, 0xffffffffc0000000 - 0x80000000
ffffffffc020001c:	ffd0031b          	addiw	t1,zero,-3
ffffffffc0200020:	037a                	slli	t1,t1,0x1e
    # t0 减去虚实映射偏移量 0xffffffff40000000，变为三级页表的物理地址
    sub     t0, t0, t1
ffffffffc0200022:	406282b3          	sub	t0,t0,t1
    # t0 >>= 12，变为三级页表的物理页号
    srli    t0, t0, 12
ffffffffc0200026:	00c2d293          	srli	t0,t0,0xc

    # t1 := 8 << 60，设置 satp 的 MODE 字段为 Sv39
    li      t1, 8 << 60
ffffffffc020002a:	fff0031b          	addiw	t1,zero,-1
ffffffffc020002e:	137e                	slli	t1,t1,0x3f
    # 将刚才计算出的预设三级页表物理页号附加到 satp 中
    or      t0, t0, t1
ffffffffc0200030:	0062e2b3          	or	t0,t0,t1
    # 将算出的 t0(即新的MODE|页表基址物理页号) 覆盖到 satp 中
    csrw    satp, t0
ffffffffc0200034:	18029073          	csrw	satp,t0
    # 使用 sfence.vma 指令刷新 TLB
    sfence.vma
ffffffffc0200038:	12000073          	sfence.vma
    # 从此，我们给内核搭建出了一个完美的虚拟内存空间！
    #nop # 可能映射的位置有些bug。。插入一个nop
    
    # 我们在虚拟内存空间中：随意将 sp 设置为虚拟地址！
    lui sp, %hi(bootstacktop)
ffffffffc020003c:	c0204137          	lui	sp,0xc0204

    # 我们在虚拟内存空间中：随意跳转到虚拟地址！
    # 跳转到 kern_init
    lui t0, %hi(kern_init)
ffffffffc0200040:	c02002b7          	lui	t0,0xc0200
    addi t0, t0, %lo(kern_init)
ffffffffc0200044:	0d628293          	addi	t0,t0,214 # ffffffffc02000d6 <kern_init>
    jr t0
ffffffffc0200048:	8282                	jr	t0

ffffffffc020004a <print_kerninfo>:
/* *
 * print_kerninfo - print the information about kernel, including the location
 * of kernel entry, the start addresses of data and text segements, the start
 * address of free memory and how many memory that kernel has used.
 * */
void print_kerninfo(void) {
ffffffffc020004a:	1141                	addi	sp,sp,-16 # ffffffffc0203ff0 <bootstack+0x1ff0>
    extern char etext[], edata[], end[];
    cprintf("Special kernel symbols:\n");
ffffffffc020004c:	00001517          	auipc	a0,0x1
ffffffffc0200050:	22c50513          	addi	a0,a0,556 # ffffffffc0201278 <etext>
void print_kerninfo(void) {
ffffffffc0200054:	e406                	sd	ra,8(sp)
    cprintf("Special kernel symbols:\n");
ffffffffc0200056:	0f2000ef          	jal	ffffffffc0200148 <cprintf>
    cprintf("  entry  0x%016lx (virtual)\n", (uintptr_t)kern_init);
ffffffffc020005a:	00000597          	auipc	a1,0x0
ffffffffc020005e:	07c58593          	addi	a1,a1,124 # ffffffffc02000d6 <kern_init>
ffffffffc0200062:	00001517          	auipc	a0,0x1
ffffffffc0200066:	23650513          	addi	a0,a0,566 # ffffffffc0201298 <etext+0x20>
ffffffffc020006a:	0de000ef          	jal	ffffffffc0200148 <cprintf>
    cprintf("  etext  0x%016lx (virtual)\n", etext);
ffffffffc020006e:	00001597          	auipc	a1,0x1
ffffffffc0200072:	20a58593          	addi	a1,a1,522 # ffffffffc0201278 <etext>
ffffffffc0200076:	00001517          	auipc	a0,0x1
ffffffffc020007a:	24250513          	addi	a0,a0,578 # ffffffffc02012b8 <etext+0x40>
ffffffffc020007e:	0ca000ef          	jal	ffffffffc0200148 <cprintf>
    cprintf("  edata  0x%016lx (virtual)\n", edata);
ffffffffc0200082:	00005597          	auipc	a1,0x5
ffffffffc0200086:	f9658593          	addi	a1,a1,-106 # ffffffffc0205018 <ba>
ffffffffc020008a:	00001517          	auipc	a0,0x1
ffffffffc020008e:	24e50513          	addi	a0,a0,590 # ffffffffc02012d8 <etext+0x60>
ffffffffc0200092:	0b6000ef          	jal	ffffffffc0200148 <cprintf>
    cprintf("  end    0x%016lx (virtual)\n", end);
ffffffffc0200096:	00005597          	auipc	a1,0x5
ffffffffc020009a:	0f258593          	addi	a1,a1,242 # ffffffffc0205188 <end>
ffffffffc020009e:	00001517          	auipc	a0,0x1
ffffffffc02000a2:	25a50513          	addi	a0,a0,602 # ffffffffc02012f8 <etext+0x80>
ffffffffc02000a6:	0a2000ef          	jal	ffffffffc0200148 <cprintf>
    cprintf("Kernel executable memory footprint: %dKB\n",
            (end - (char*)kern_init + 1023) / 1024);
ffffffffc02000aa:	00000717          	auipc	a4,0x0
ffffffffc02000ae:	02c70713          	addi	a4,a4,44 # ffffffffc02000d6 <kern_init>
ffffffffc02000b2:	00005797          	auipc	a5,0x5
ffffffffc02000b6:	4d578793          	addi	a5,a5,1237 # ffffffffc0205587 <end+0x3ff>
ffffffffc02000ba:	8f99                	sub	a5,a5,a4
    cprintf("Kernel executable memory footprint: %dKB\n",
ffffffffc02000bc:	43f7d593          	srai	a1,a5,0x3f
}
ffffffffc02000c0:	60a2                	ld	ra,8(sp)
    cprintf("Kernel executable memory footprint: %dKB\n",
ffffffffc02000c2:	3ff5f593          	andi	a1,a1,1023
ffffffffc02000c6:	95be                	add	a1,a1,a5
ffffffffc02000c8:	85a9                	srai	a1,a1,0xa
ffffffffc02000ca:	00001517          	auipc	a0,0x1
ffffffffc02000ce:	24e50513          	addi	a0,a0,590 # ffffffffc0201318 <etext+0xa0>
}
ffffffffc02000d2:	0141                	addi	sp,sp,16
    cprintf("Kernel executable memory footprint: %dKB\n",
ffffffffc02000d4:	a895                	j	ffffffffc0200148 <cprintf>

ffffffffc02000d6 <kern_init>:

int kern_init(void) {
    extern char edata[], end[];
    memset(edata, 0, end - edata);
ffffffffc02000d6:	00005517          	auipc	a0,0x5
ffffffffc02000da:	f4250513          	addi	a0,a0,-190 # ffffffffc0205018 <ba>
ffffffffc02000de:	00005617          	auipc	a2,0x5
ffffffffc02000e2:	0aa60613          	addi	a2,a2,170 # ffffffffc0205188 <end>
int kern_init(void) {
ffffffffc02000e6:	1141                	addi	sp,sp,-16
    memset(edata, 0, end - edata);
ffffffffc02000e8:	8e09                	sub	a2,a2,a0
ffffffffc02000ea:	4581                	li	a1,0
int kern_init(void) {
ffffffffc02000ec:	e406                	sd	ra,8(sp)
    memset(edata, 0, end - edata);
ffffffffc02000ee:	178010ef          	jal	ffffffffc0201266 <memset>
    dtb_init();
ffffffffc02000f2:	136000ef          	jal	ffffffffc0200228 <dtb_init>
    cons_init();  // init the console
ffffffffc02000f6:	128000ef          	jal	ffffffffc020021e <cons_init>
    const char *message = "(THU.CST) os is loading ...\0";
    //cprintf("%s\n\n", message);
    cputs(message);
ffffffffc02000fa:	00002517          	auipc	a0,0x2
ffffffffc02000fe:	8fe50513          	addi	a0,a0,-1794 # ffffffffc02019f8 <etext+0x780>
ffffffffc0200102:	07a000ef          	jal	ffffffffc020017c <cputs>

    print_kerninfo();
ffffffffc0200106:	f45ff0ef          	jal	ffffffffc020004a <print_kerninfo>

    // grade_backtrace();
    pmm_init();  // init physical memory management
ffffffffc020010a:	313000ef          	jal	ffffffffc0200c1c <pmm_init>

    /* do nothing */
    while (1)
ffffffffc020010e:	a001                	j	ffffffffc020010e <kern_init+0x38>

ffffffffc0200110 <cputch>:
/* *
 * cputch - writes a single character @c to stdout, and it will
 * increace the value of counter pointed by @cnt.
 * */
static void
cputch(int c, int *cnt) {
ffffffffc0200110:	1101                	addi	sp,sp,-32
ffffffffc0200112:	ec06                	sd	ra,24(sp)
ffffffffc0200114:	e42e                	sd	a1,8(sp)
    cons_putc(c);
ffffffffc0200116:	10a000ef          	jal	ffffffffc0200220 <cons_putc>
    (*cnt) ++;
ffffffffc020011a:	65a2                	ld	a1,8(sp)
}
ffffffffc020011c:	60e2                	ld	ra,24(sp)
    (*cnt) ++;
ffffffffc020011e:	419c                	lw	a5,0(a1)
ffffffffc0200120:	2785                	addiw	a5,a5,1
ffffffffc0200122:	c19c                	sw	a5,0(a1)
}
ffffffffc0200124:	6105                	addi	sp,sp,32
ffffffffc0200126:	8082                	ret

ffffffffc0200128 <vcprintf>:
 *
 * Call this function if you are already dealing with a va_list.
 * Or you probably want cprintf() instead.
 * */
int
vcprintf(const char *fmt, va_list ap) {
ffffffffc0200128:	1101                	addi	sp,sp,-32
ffffffffc020012a:	862a                	mv	a2,a0
ffffffffc020012c:	86ae                	mv	a3,a1
    int cnt = 0;
    vprintfmt((void*)cputch, &cnt, fmt, ap);
ffffffffc020012e:	00000517          	auipc	a0,0x0
ffffffffc0200132:	fe250513          	addi	a0,a0,-30 # ffffffffc0200110 <cputch>
ffffffffc0200136:	006c                	addi	a1,sp,12
vcprintf(const char *fmt, va_list ap) {
ffffffffc0200138:	ec06                	sd	ra,24(sp)
    int cnt = 0;
ffffffffc020013a:	c602                	sw	zero,12(sp)
    vprintfmt((void*)cputch, &cnt, fmt, ap);
ffffffffc020013c:	51b000ef          	jal	ffffffffc0200e56 <vprintfmt>
    return cnt;
}
ffffffffc0200140:	60e2                	ld	ra,24(sp)
ffffffffc0200142:	4532                	lw	a0,12(sp)
ffffffffc0200144:	6105                	addi	sp,sp,32
ffffffffc0200146:	8082                	ret

ffffffffc0200148 <cprintf>:
 *
 * The return value is the number of characters which would be
 * written to stdout.
 * */
int
cprintf(const char *fmt, ...) {
ffffffffc0200148:	711d                	addi	sp,sp,-96
    va_list ap;
    int cnt;
    va_start(ap, fmt);
ffffffffc020014a:	02810313          	addi	t1,sp,40
cprintf(const char *fmt, ...) {
ffffffffc020014e:	f42e                	sd	a1,40(sp)
ffffffffc0200150:	f832                	sd	a2,48(sp)
ffffffffc0200152:	fc36                	sd	a3,56(sp)
    vprintfmt((void*)cputch, &cnt, fmt, ap);
ffffffffc0200154:	862a                	mv	a2,a0
ffffffffc0200156:	004c                	addi	a1,sp,4
ffffffffc0200158:	00000517          	auipc	a0,0x0
ffffffffc020015c:	fb850513          	addi	a0,a0,-72 # ffffffffc0200110 <cputch>
ffffffffc0200160:	869a                	mv	a3,t1
cprintf(const char *fmt, ...) {
ffffffffc0200162:	ec06                	sd	ra,24(sp)
ffffffffc0200164:	e0ba                	sd	a4,64(sp)
ffffffffc0200166:	e4be                	sd	a5,72(sp)
ffffffffc0200168:	e8c2                	sd	a6,80(sp)
ffffffffc020016a:	ecc6                	sd	a7,88(sp)
    int cnt = 0;
ffffffffc020016c:	c202                	sw	zero,4(sp)
    va_start(ap, fmt);
ffffffffc020016e:	e41a                	sd	t1,8(sp)
    vprintfmt((void*)cputch, &cnt, fmt, ap);
ffffffffc0200170:	4e7000ef          	jal	ffffffffc0200e56 <vprintfmt>
    cnt = vcprintf(fmt, ap);
    va_end(ap);
    return cnt;
}
ffffffffc0200174:	60e2                	ld	ra,24(sp)
ffffffffc0200176:	4512                	lw	a0,4(sp)
ffffffffc0200178:	6125                	addi	sp,sp,96
ffffffffc020017a:	8082                	ret

ffffffffc020017c <cputs>:
/* *
 * cputs- writes the string pointed by @str to stdout and
 * appends a newline character.
 * */
int
cputs(const char *str) {
ffffffffc020017c:	1101                	addi	sp,sp,-32
ffffffffc020017e:	e822                	sd	s0,16(sp)
ffffffffc0200180:	ec06                	sd	ra,24(sp)
ffffffffc0200182:	842a                	mv	s0,a0
    int cnt = 0;
    char c;
    while ((c = *str ++) != '\0') {
ffffffffc0200184:	00054503          	lbu	a0,0(a0)
ffffffffc0200188:	c51d                	beqz	a0,ffffffffc02001b6 <cputs+0x3a>
ffffffffc020018a:	e426                	sd	s1,8(sp)
ffffffffc020018c:	0405                	addi	s0,s0,1
    int cnt = 0;
ffffffffc020018e:	4481                	li	s1,0
    cons_putc(c);
ffffffffc0200190:	090000ef          	jal	ffffffffc0200220 <cons_putc>
    while ((c = *str ++) != '\0') {
ffffffffc0200194:	00044503          	lbu	a0,0(s0)
ffffffffc0200198:	0405                	addi	s0,s0,1
ffffffffc020019a:	87a6                	mv	a5,s1
    (*cnt) ++;
ffffffffc020019c:	2485                	addiw	s1,s1,1
    while ((c = *str ++) != '\0') {
ffffffffc020019e:	f96d                	bnez	a0,ffffffffc0200190 <cputs+0x14>
    cons_putc(c);
ffffffffc02001a0:	4529                	li	a0,10
    (*cnt) ++;
ffffffffc02001a2:	0027841b          	addiw	s0,a5,2
ffffffffc02001a6:	64a2                	ld	s1,8(sp)
    cons_putc(c);
ffffffffc02001a8:	078000ef          	jal	ffffffffc0200220 <cons_putc>
        cputch(c, &cnt);
    }
    cputch('\n', &cnt);
    return cnt;
}
ffffffffc02001ac:	60e2                	ld	ra,24(sp)
ffffffffc02001ae:	8522                	mv	a0,s0
ffffffffc02001b0:	6442                	ld	s0,16(sp)
ffffffffc02001b2:	6105                	addi	sp,sp,32
ffffffffc02001b4:	8082                	ret
    cons_putc(c);
ffffffffc02001b6:	4529                	li	a0,10
ffffffffc02001b8:	068000ef          	jal	ffffffffc0200220 <cons_putc>
    while ((c = *str ++) != '\0') {
ffffffffc02001bc:	4405                	li	s0,1
}
ffffffffc02001be:	60e2                	ld	ra,24(sp)
ffffffffc02001c0:	8522                	mv	a0,s0
ffffffffc02001c2:	6442                	ld	s0,16(sp)
ffffffffc02001c4:	6105                	addi	sp,sp,32
ffffffffc02001c6:	8082                	ret

ffffffffc02001c8 <__panic>:
 * __panic - __panic is called on unresolvable fatal errors. it prints
 * "panic: 'message'", and then enters the kernel monitor.
 * */
void
__panic(const char *file, int line, const char *fmt, ...) {
    if (is_panic) {
ffffffffc02001c8:	00005317          	auipc	t1,0x5
ffffffffc02001cc:	f7832303          	lw	t1,-136(t1) # ffffffffc0205140 <is_panic>
__panic(const char *file, int line, const char *fmt, ...) {
ffffffffc02001d0:	715d                	addi	sp,sp,-80
ffffffffc02001d2:	ec06                	sd	ra,24(sp)
ffffffffc02001d4:	f436                	sd	a3,40(sp)
ffffffffc02001d6:	f83a                	sd	a4,48(sp)
ffffffffc02001d8:	fc3e                	sd	a5,56(sp)
ffffffffc02001da:	e0c2                	sd	a6,64(sp)
ffffffffc02001dc:	e4c6                	sd	a7,72(sp)
    if (is_panic) {
ffffffffc02001de:	00030363          	beqz	t1,ffffffffc02001e4 <__panic+0x1c>
    vcprintf(fmt, ap);
    cprintf("\n");
    va_end(ap);

panic_dead:
    while (1) {
ffffffffc02001e2:	a001                	j	ffffffffc02001e2 <__panic+0x1a>
    is_panic = 1;
ffffffffc02001e4:	4705                	li	a4,1
    va_start(ap, fmt);
ffffffffc02001e6:	103c                	addi	a5,sp,40
ffffffffc02001e8:	e822                	sd	s0,16(sp)
ffffffffc02001ea:	8432                	mv	s0,a2
ffffffffc02001ec:	862e                	mv	a2,a1
ffffffffc02001ee:	85aa                	mv	a1,a0
    cprintf("kernel panic at %s:%d:\n    ", file, line);
ffffffffc02001f0:	00001517          	auipc	a0,0x1
ffffffffc02001f4:	15850513          	addi	a0,a0,344 # ffffffffc0201348 <etext+0xd0>
    is_panic = 1;
ffffffffc02001f8:	00005697          	auipc	a3,0x5
ffffffffc02001fc:	f4e6a423          	sw	a4,-184(a3) # ffffffffc0205140 <is_panic>
    va_start(ap, fmt);
ffffffffc0200200:	e43e                	sd	a5,8(sp)
    cprintf("kernel panic at %s:%d:\n    ", file, line);
ffffffffc0200202:	f47ff0ef          	jal	ffffffffc0200148 <cprintf>
    vcprintf(fmt, ap);
ffffffffc0200206:	65a2                	ld	a1,8(sp)
ffffffffc0200208:	8522                	mv	a0,s0
ffffffffc020020a:	f1fff0ef          	jal	ffffffffc0200128 <vcprintf>
    cprintf("\n");
ffffffffc020020e:	00001517          	auipc	a0,0x1
ffffffffc0200212:	15a50513          	addi	a0,a0,346 # ffffffffc0201368 <etext+0xf0>
ffffffffc0200216:	f33ff0ef          	jal	ffffffffc0200148 <cprintf>
ffffffffc020021a:	6442                	ld	s0,16(sp)
ffffffffc020021c:	b7d9                	j	ffffffffc02001e2 <__panic+0x1a>

ffffffffc020021e <cons_init>:

/* serial_intr - try to feed input characters from serial port */
void serial_intr(void) {}

/* cons_init - initializes the console devices */
void cons_init(void) {}
ffffffffc020021e:	8082                	ret

ffffffffc0200220 <cons_putc>:

/* cons_putc - print a single character @c to console devices */
void cons_putc(int c) { sbi_console_putchar((unsigned char)c); }
ffffffffc0200220:	0ff57513          	zext.b	a0,a0
ffffffffc0200224:	7990006f          	j	ffffffffc02011bc <sbi_console_putchar>

ffffffffc0200228 <dtb_init>:

// 保存解析出的系统物理内存信息
static uint64_t memory_base = 0;
static uint64_t memory_size = 0;

void dtb_init(void) {
ffffffffc0200228:	7179                	addi	sp,sp,-48
    cprintf("DTB Init\n");
ffffffffc020022a:	00001517          	auipc	a0,0x1
ffffffffc020022e:	14650513          	addi	a0,a0,326 # ffffffffc0201370 <etext+0xf8>
void dtb_init(void) {
ffffffffc0200232:	f406                	sd	ra,40(sp)
ffffffffc0200234:	f022                	sd	s0,32(sp)
    cprintf("DTB Init\n");
ffffffffc0200236:	f13ff0ef          	jal	ffffffffc0200148 <cprintf>
    cprintf("HartID: %ld\n", boot_hartid);
ffffffffc020023a:	00005597          	auipc	a1,0x5
ffffffffc020023e:	dc65b583          	ld	a1,-570(a1) # ffffffffc0205000 <boot_hartid>
ffffffffc0200242:	00001517          	auipc	a0,0x1
ffffffffc0200246:	13e50513          	addi	a0,a0,318 # ffffffffc0201380 <etext+0x108>
    cprintf("DTB Address: 0x%lx\n", boot_dtb);
ffffffffc020024a:	00005417          	auipc	s0,0x5
ffffffffc020024e:	dbe40413          	addi	s0,s0,-578 # ffffffffc0205008 <boot_dtb>
    cprintf("HartID: %ld\n", boot_hartid);
ffffffffc0200252:	ef7ff0ef          	jal	ffffffffc0200148 <cprintf>
    cprintf("DTB Address: 0x%lx\n", boot_dtb);
ffffffffc0200256:	600c                	ld	a1,0(s0)
ffffffffc0200258:	00001517          	auipc	a0,0x1
ffffffffc020025c:	13850513          	addi	a0,a0,312 # ffffffffc0201390 <etext+0x118>
ffffffffc0200260:	ee9ff0ef          	jal	ffffffffc0200148 <cprintf>
    
    if (boot_dtb == 0) {
ffffffffc0200264:	6018                	ld	a4,0(s0)
        cprintf("Error: DTB address is null\n");
ffffffffc0200266:	00001517          	auipc	a0,0x1
ffffffffc020026a:	14250513          	addi	a0,a0,322 # ffffffffc02013a8 <etext+0x130>
    if (boot_dtb == 0) {
ffffffffc020026e:	10070163          	beqz	a4,ffffffffc0200370 <dtb_init+0x148>
        return;
    }
    
    // 转换为虚拟地址
    uintptr_t dtb_vaddr = boot_dtb + PHYSICAL_MEMORY_OFFSET;
ffffffffc0200272:	57f5                	li	a5,-3
ffffffffc0200274:	07fa                	slli	a5,a5,0x1e
ffffffffc0200276:	973e                	add	a4,a4,a5
    const struct fdt_header *header = (const struct fdt_header *)dtb_vaddr;
    
    // 验证DTB
    uint32_t magic = fdt32_to_cpu(header->magic);
ffffffffc0200278:	431c                	lw	a5,0(a4)
    if (magic != 0xd00dfeed) {
ffffffffc020027a:	d00e06b7          	lui	a3,0xd00e0
ffffffffc020027e:	eed68693          	addi	a3,a3,-275 # ffffffffd00dfeed <end+0xfedad65>
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200282:	0087d59b          	srliw	a1,a5,0x8
ffffffffc0200286:	0187961b          	slliw	a2,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020028a:	0187d51b          	srliw	a0,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020028e:	0ff5f593          	zext.b	a1,a1
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200292:	0107d79b          	srliw	a5,a5,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200296:	05c2                	slli	a1,a1,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200298:	8e49                	or	a2,a2,a0
ffffffffc020029a:	0ff7f793          	zext.b	a5,a5
ffffffffc020029e:	8dd1                	or	a1,a1,a2
ffffffffc02002a0:	07a2                	slli	a5,a5,0x8
ffffffffc02002a2:	8ddd                	or	a1,a1,a5
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02002a4:	00ff0837          	lui	a6,0xff0
    if (magic != 0xd00dfeed) {
ffffffffc02002a8:	0cd59863          	bne	a1,a3,ffffffffc0200378 <dtb_init+0x150>
        return;
    }
    
    // 提取内存信息
    uint64_t mem_base, mem_size;
    if (extract_memory_info(dtb_vaddr, header, &mem_base, &mem_size) == 0) {
ffffffffc02002ac:	4710                	lw	a2,8(a4)
ffffffffc02002ae:	4754                	lw	a3,12(a4)
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc02002b0:	e84a                	sd	s2,16(sp)
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02002b2:	0086541b          	srliw	s0,a2,0x8
ffffffffc02002b6:	0086d79b          	srliw	a5,a3,0x8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02002ba:	01865e1b          	srliw	t3,a2,0x18
ffffffffc02002be:	0186d89b          	srliw	a7,a3,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02002c2:	0186151b          	slliw	a0,a2,0x18
ffffffffc02002c6:	0186959b          	slliw	a1,a3,0x18
ffffffffc02002ca:	0104141b          	slliw	s0,s0,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02002ce:	0106561b          	srliw	a2,a2,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02002d2:	0107979b          	slliw	a5,a5,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02002d6:	0106d69b          	srliw	a3,a3,0x10
ffffffffc02002da:	01c56533          	or	a0,a0,t3
ffffffffc02002de:	0115e5b3          	or	a1,a1,a7
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02002e2:	01047433          	and	s0,s0,a6
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02002e6:	0ff67613          	zext.b	a2,a2
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02002ea:	0107f7b3          	and	a5,a5,a6
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02002ee:	0ff6f693          	zext.b	a3,a3
ffffffffc02002f2:	8c49                	or	s0,s0,a0
ffffffffc02002f4:	0622                	slli	a2,a2,0x8
ffffffffc02002f6:	8fcd                	or	a5,a5,a1
ffffffffc02002f8:	06a2                	slli	a3,a3,0x8
ffffffffc02002fa:	8c51                	or	s0,s0,a2
ffffffffc02002fc:	8fd5                	or	a5,a5,a3
    const uint32_t *struct_ptr = (const uint32_t *)(dtb_vaddr + struct_offset);
ffffffffc02002fe:	1402                	slli	s0,s0,0x20
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc0200300:	1782                	slli	a5,a5,0x20
    const uint32_t *struct_ptr = (const uint32_t *)(dtb_vaddr + struct_offset);
ffffffffc0200302:	9001                	srli	s0,s0,0x20
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc0200304:	9381                	srli	a5,a5,0x20
ffffffffc0200306:	ec26                	sd	s1,24(sp)
    int in_memory_node = 0;
ffffffffc0200308:	4301                	li	t1,0
        switch (token) {
ffffffffc020030a:	488d                	li	a7,3
    const uint32_t *struct_ptr = (const uint32_t *)(dtb_vaddr + struct_offset);
ffffffffc020030c:	943a                	add	s0,s0,a4
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc020030e:	00e78933          	add	s2,a5,a4
        switch (token) {
ffffffffc0200312:	4e05                	li	t3,1
        uint32_t token = fdt32_to_cpu(*struct_ptr++);
ffffffffc0200314:	4018                	lw	a4,0(s0)
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200316:	0087579b          	srliw	a5,a4,0x8
ffffffffc020031a:	0187169b          	slliw	a3,a4,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020031e:	0187561b          	srliw	a2,a4,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200322:	0107979b          	slliw	a5,a5,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200326:	0107571b          	srliw	a4,a4,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020032a:	0107f7b3          	and	a5,a5,a6
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020032e:	8ed1                	or	a3,a3,a2
ffffffffc0200330:	0ff77713          	zext.b	a4,a4
ffffffffc0200334:	8fd5                	or	a5,a5,a3
ffffffffc0200336:	0722                	slli	a4,a4,0x8
ffffffffc0200338:	8fd9                	or	a5,a5,a4
        switch (token) {
ffffffffc020033a:	05178763          	beq	a5,a7,ffffffffc0200388 <dtb_init+0x160>
        uint32_t token = fdt32_to_cpu(*struct_ptr++);
ffffffffc020033e:	0411                	addi	s0,s0,4
        switch (token) {
ffffffffc0200340:	00f8e963          	bltu	a7,a5,ffffffffc0200352 <dtb_init+0x12a>
ffffffffc0200344:	07c78d63          	beq	a5,t3,ffffffffc02003be <dtb_init+0x196>
ffffffffc0200348:	4709                	li	a4,2
ffffffffc020034a:	00e79763          	bne	a5,a4,ffffffffc0200358 <dtb_init+0x130>
ffffffffc020034e:	4301                	li	t1,0
ffffffffc0200350:	b7d1                	j	ffffffffc0200314 <dtb_init+0xec>
ffffffffc0200352:	4711                	li	a4,4
ffffffffc0200354:	fce780e3          	beq	a5,a4,ffffffffc0200314 <dtb_init+0xec>
        cprintf("  End:  0x%016lx\n", mem_base + mem_size - 1);
        // 保存到全局变量，供 PMM 查询
        memory_base = mem_base;
        memory_size = mem_size;
    } else {
        cprintf("Warning: Could not extract memory info from DTB\n");
ffffffffc0200358:	00001517          	auipc	a0,0x1
ffffffffc020035c:	11850513          	addi	a0,a0,280 # ffffffffc0201470 <etext+0x1f8>
ffffffffc0200360:	de9ff0ef          	jal	ffffffffc0200148 <cprintf>
    }
    cprintf("DTB init completed\n");
ffffffffc0200364:	64e2                	ld	s1,24(sp)
ffffffffc0200366:	6942                	ld	s2,16(sp)
ffffffffc0200368:	00001517          	auipc	a0,0x1
ffffffffc020036c:	14050513          	addi	a0,a0,320 # ffffffffc02014a8 <etext+0x230>
}
ffffffffc0200370:	7402                	ld	s0,32(sp)
ffffffffc0200372:	70a2                	ld	ra,40(sp)
ffffffffc0200374:	6145                	addi	sp,sp,48
    cprintf("DTB init completed\n");
ffffffffc0200376:	bbc9                	j	ffffffffc0200148 <cprintf>
}
ffffffffc0200378:	7402                	ld	s0,32(sp)
ffffffffc020037a:	70a2                	ld	ra,40(sp)
        cprintf("Error: Invalid DTB magic number: 0x%x\n", magic);
ffffffffc020037c:	00001517          	auipc	a0,0x1
ffffffffc0200380:	04c50513          	addi	a0,a0,76 # ffffffffc02013c8 <etext+0x150>
}
ffffffffc0200384:	6145                	addi	sp,sp,48
        cprintf("Error: Invalid DTB magic number: 0x%x\n", magic);
ffffffffc0200386:	b3c9                	j	ffffffffc0200148 <cprintf>
                uint32_t prop_len = fdt32_to_cpu(*struct_ptr++);
ffffffffc0200388:	4058                	lw	a4,4(s0)
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020038a:	0087579b          	srliw	a5,a4,0x8
ffffffffc020038e:	0187169b          	slliw	a3,a4,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200392:	0187561b          	srliw	a2,a4,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200396:	0107979b          	slliw	a5,a5,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020039a:	0107571b          	srliw	a4,a4,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020039e:	0107f7b3          	and	a5,a5,a6
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02003a2:	8ed1                	or	a3,a3,a2
ffffffffc02003a4:	0ff77713          	zext.b	a4,a4
ffffffffc02003a8:	8fd5                	or	a5,a5,a3
ffffffffc02003aa:	0722                	slli	a4,a4,0x8
ffffffffc02003ac:	8fd9                	or	a5,a5,a4
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc02003ae:	04031463          	bnez	t1,ffffffffc02003f6 <dtb_init+0x1ce>
                struct_ptr = (const uint32_t *)(((uintptr_t)struct_ptr + prop_len + 3) & ~3);
ffffffffc02003b2:	1782                	slli	a5,a5,0x20
ffffffffc02003b4:	9381                	srli	a5,a5,0x20
ffffffffc02003b6:	043d                	addi	s0,s0,15
ffffffffc02003b8:	943e                	add	s0,s0,a5
ffffffffc02003ba:	9871                	andi	s0,s0,-4
                break;
ffffffffc02003bc:	bfa1                	j	ffffffffc0200314 <dtb_init+0xec>
                int name_len = strlen(name);
ffffffffc02003be:	8522                	mv	a0,s0
ffffffffc02003c0:	e01a                	sd	t1,0(sp)
ffffffffc02003c2:	615000ef          	jal	ffffffffc02011d6 <strlen>
ffffffffc02003c6:	84aa                	mv	s1,a0
                if (strncmp(name, "memory", 6) == 0) {
ffffffffc02003c8:	4619                	li	a2,6
ffffffffc02003ca:	8522                	mv	a0,s0
ffffffffc02003cc:	00001597          	auipc	a1,0x1
ffffffffc02003d0:	02458593          	addi	a1,a1,36 # ffffffffc02013f0 <etext+0x178>
ffffffffc02003d4:	66b000ef          	jal	ffffffffc020123e <strncmp>
ffffffffc02003d8:	6302                	ld	t1,0(sp)
                struct_ptr = (const uint32_t *)(((uintptr_t)struct_ptr + name_len + 4) & ~3);
ffffffffc02003da:	0411                	addi	s0,s0,4
ffffffffc02003dc:	0004879b          	sext.w	a5,s1
ffffffffc02003e0:	943e                	add	s0,s0,a5
                if (strncmp(name, "memory", 6) == 0) {
ffffffffc02003e2:	00153513          	seqz	a0,a0
                struct_ptr = (const uint32_t *)(((uintptr_t)struct_ptr + name_len + 4) & ~3);
ffffffffc02003e6:	9871                	andi	s0,s0,-4
                if (strncmp(name, "memory", 6) == 0) {
ffffffffc02003e8:	00a36333          	or	t1,t1,a0
                break;
ffffffffc02003ec:	00ff0837          	lui	a6,0xff0
ffffffffc02003f0:	488d                	li	a7,3
ffffffffc02003f2:	4e05                	li	t3,1
ffffffffc02003f4:	b705                	j	ffffffffc0200314 <dtb_init+0xec>
                uint32_t prop_nameoff = fdt32_to_cpu(*struct_ptr++);
ffffffffc02003f6:	4418                	lw	a4,8(s0)
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc02003f8:	00001597          	auipc	a1,0x1
ffffffffc02003fc:	00058593          	mv	a1,a1
ffffffffc0200400:	e43e                	sd	a5,8(sp)
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200402:	0087551b          	srliw	a0,a4,0x8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200406:	0187561b          	srliw	a2,a4,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020040a:	0187169b          	slliw	a3,a4,0x18
ffffffffc020040e:	0105151b          	slliw	a0,a0,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200412:	0107571b          	srliw	a4,a4,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200416:	01057533          	and	a0,a0,a6
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020041a:	8ed1                	or	a3,a3,a2
ffffffffc020041c:	0ff77713          	zext.b	a4,a4
ffffffffc0200420:	0722                	slli	a4,a4,0x8
ffffffffc0200422:	8d55                	or	a0,a0,a3
ffffffffc0200424:	8d59                	or	a0,a0,a4
                const char *prop_name = strings_base + prop_nameoff;
ffffffffc0200426:	1502                	slli	a0,a0,0x20
ffffffffc0200428:	9101                	srli	a0,a0,0x20
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc020042a:	954a                	add	a0,a0,s2
ffffffffc020042c:	e01a                	sd	t1,0(sp)
ffffffffc020042e:	5dd000ef          	jal	ffffffffc020120a <strcmp>
ffffffffc0200432:	67a2                	ld	a5,8(sp)
ffffffffc0200434:	473d                	li	a4,15
ffffffffc0200436:	6302                	ld	t1,0(sp)
ffffffffc0200438:	00ff0837          	lui	a6,0xff0
ffffffffc020043c:	488d                	li	a7,3
ffffffffc020043e:	4e05                	li	t3,1
ffffffffc0200440:	f6f779e3          	bgeu	a4,a5,ffffffffc02003b2 <dtb_init+0x18a>
ffffffffc0200444:	f53d                	bnez	a0,ffffffffc02003b2 <dtb_init+0x18a>
                    *mem_base = fdt64_to_cpu(reg_data[0]);
ffffffffc0200446:	00c43683          	ld	a3,12(s0)
                    *mem_size = fdt64_to_cpu(reg_data[1]);
ffffffffc020044a:	01443703          	ld	a4,20(s0)
        cprintf("Physical Memory from DTB:\n");
ffffffffc020044e:	00001517          	auipc	a0,0x1
ffffffffc0200452:	fb250513          	addi	a0,a0,-78 # ffffffffc0201400 <etext+0x188>
           fdt32_to_cpu(x >> 32);
ffffffffc0200456:	4206d793          	srai	a5,a3,0x20
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020045a:	0087d31b          	srliw	t1,a5,0x8
ffffffffc020045e:	00871f93          	slli	t6,a4,0x8
           fdt32_to_cpu(x >> 32);
ffffffffc0200462:	42075893          	srai	a7,a4,0x20
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200466:	0187df1b          	srliw	t5,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020046a:	0187959b          	slliw	a1,a5,0x18
ffffffffc020046e:	0103131b          	slliw	t1,t1,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200472:	0107d79b          	srliw	a5,a5,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200476:	420fd613          	srai	a2,t6,0x20
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020047a:	0188de9b          	srliw	t4,a7,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020047e:	01037333          	and	t1,t1,a6
ffffffffc0200482:	01889e1b          	slliw	t3,a7,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200486:	01e5e5b3          	or	a1,a1,t5
ffffffffc020048a:	0ff7f793          	zext.b	a5,a5
ffffffffc020048e:	01de6e33          	or	t3,t3,t4
ffffffffc0200492:	0065e5b3          	or	a1,a1,t1
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200496:	01067633          	and	a2,a2,a6
ffffffffc020049a:	0086d31b          	srliw	t1,a3,0x8
ffffffffc020049e:	0087541b          	srliw	s0,a4,0x8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02004a2:	07a2                	slli	a5,a5,0x8
ffffffffc02004a4:	0108d89b          	srliw	a7,a7,0x10
ffffffffc02004a8:	0186df1b          	srliw	t5,a3,0x18
ffffffffc02004ac:	01875e9b          	srliw	t4,a4,0x18
ffffffffc02004b0:	8ddd                	or	a1,a1,a5
ffffffffc02004b2:	01c66633          	or	a2,a2,t3
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02004b6:	0186979b          	slliw	a5,a3,0x18
ffffffffc02004ba:	01871e1b          	slliw	t3,a4,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02004be:	0ff8f893          	zext.b	a7,a7
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02004c2:	0103131b          	slliw	t1,t1,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02004c6:	0106d69b          	srliw	a3,a3,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02004ca:	0104141b          	slliw	s0,s0,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02004ce:	0107571b          	srliw	a4,a4,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02004d2:	01037333          	and	t1,t1,a6
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02004d6:	08a2                	slli	a7,a7,0x8
ffffffffc02004d8:	01e7e7b3          	or	a5,a5,t5
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02004dc:	01047433          	and	s0,s0,a6
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02004e0:	0ff6f693          	zext.b	a3,a3
ffffffffc02004e4:	01de6833          	or	a6,t3,t4
ffffffffc02004e8:	0ff77713          	zext.b	a4,a4
ffffffffc02004ec:	01166633          	or	a2,a2,a7
ffffffffc02004f0:	0067e7b3          	or	a5,a5,t1
ffffffffc02004f4:	06a2                	slli	a3,a3,0x8
ffffffffc02004f6:	01046433          	or	s0,s0,a6
ffffffffc02004fa:	0722                	slli	a4,a4,0x8
ffffffffc02004fc:	8fd5                	or	a5,a5,a3
ffffffffc02004fe:	8c59                	or	s0,s0,a4
           fdt32_to_cpu(x >> 32);
ffffffffc0200500:	1582                	slli	a1,a1,0x20
ffffffffc0200502:	1602                	slli	a2,a2,0x20
    return ((uint64_t)fdt32_to_cpu(x & 0xffffffff) << 32) | 
ffffffffc0200504:	1782                	slli	a5,a5,0x20
           fdt32_to_cpu(x >> 32);
ffffffffc0200506:	9201                	srli	a2,a2,0x20
ffffffffc0200508:	9181                	srli	a1,a1,0x20
    return ((uint64_t)fdt32_to_cpu(x & 0xffffffff) << 32) | 
ffffffffc020050a:	1402                	slli	s0,s0,0x20
ffffffffc020050c:	00b7e4b3          	or	s1,a5,a1
ffffffffc0200510:	8c51                	or	s0,s0,a2
        cprintf("Physical Memory from DTB:\n");
ffffffffc0200512:	c37ff0ef          	jal	ffffffffc0200148 <cprintf>
        cprintf("  Base: 0x%016lx\n", mem_base);
ffffffffc0200516:	85a6                	mv	a1,s1
ffffffffc0200518:	00001517          	auipc	a0,0x1
ffffffffc020051c:	f0850513          	addi	a0,a0,-248 # ffffffffc0201420 <etext+0x1a8>
ffffffffc0200520:	c29ff0ef          	jal	ffffffffc0200148 <cprintf>
        cprintf("  Size: 0x%016lx (%ld MB)\n", mem_size, mem_size / (1024 * 1024));
ffffffffc0200524:	01445613          	srli	a2,s0,0x14
ffffffffc0200528:	85a2                	mv	a1,s0
ffffffffc020052a:	00001517          	auipc	a0,0x1
ffffffffc020052e:	f0e50513          	addi	a0,a0,-242 # ffffffffc0201438 <etext+0x1c0>
ffffffffc0200532:	c17ff0ef          	jal	ffffffffc0200148 <cprintf>
        cprintf("  End:  0x%016lx\n", mem_base + mem_size - 1);
ffffffffc0200536:	009405b3          	add	a1,s0,s1
ffffffffc020053a:	15fd                	addi	a1,a1,-1 # ffffffffc02013f7 <etext+0x17f>
ffffffffc020053c:	00001517          	auipc	a0,0x1
ffffffffc0200540:	f1c50513          	addi	a0,a0,-228 # ffffffffc0201458 <etext+0x1e0>
ffffffffc0200544:	c05ff0ef          	jal	ffffffffc0200148 <cprintf>
        memory_base = mem_base;
ffffffffc0200548:	00005797          	auipc	a5,0x5
ffffffffc020054c:	c097b423          	sd	s1,-1016(a5) # ffffffffc0205150 <memory_base>
        memory_size = mem_size;
ffffffffc0200550:	00005797          	auipc	a5,0x5
ffffffffc0200554:	be87bc23          	sd	s0,-1032(a5) # ffffffffc0205148 <memory_size>
ffffffffc0200558:	b531                	j	ffffffffc0200364 <dtb_init+0x13c>

ffffffffc020055a <get_memory_base>:

uint64_t get_memory_base(void) {
    return memory_base;
}
ffffffffc020055a:	00005517          	auipc	a0,0x5
ffffffffc020055e:	bf653503          	ld	a0,-1034(a0) # ffffffffc0205150 <memory_base>
ffffffffc0200562:	8082                	ret

ffffffffc0200564 <get_memory_size>:

uint64_t get_memory_size(void) {
    return memory_size;
ffffffffc0200564:	00005517          	auipc	a0,0x5
ffffffffc0200568:	be453503          	ld	a0,-1052(a0) # ffffffffc0205148 <memory_size>
ffffffffc020056c:	8082                	ret

ffffffffc020056e <buddy_nr_free_pages>:
}

/* Return number of free pages tracked */
static size_t buddy_nr_free_pages(void) {
    return ba.nr_free;
}
ffffffffc020056e:	00005517          	auipc	a0,0x5
ffffffffc0200572:	bca53503          	ld	a0,-1078(a0) # ffffffffc0205138 <ba+0x120>
ffffffffc0200576:	8082                	ret

ffffffffc0200578 <buddy_dump_state>:
static void buddy_dump_state(void) {
ffffffffc0200578:	715d                	addi	sp,sp,-80
    cprintf("\n[BUDDY STATE DUMP]\n");
ffffffffc020057a:	00001517          	auipc	a0,0x1
ffffffffc020057e:	f4650513          	addi	a0,a0,-186 # ffffffffc02014c0 <etext+0x248>
static void buddy_dump_state(void) {
ffffffffc0200582:	f84a                	sd	s2,48(sp)
ffffffffc0200584:	f44e                	sd	s3,40(sp)
ffffffffc0200586:	f052                	sd	s4,32(sp)
ffffffffc0200588:	ec56                	sd	s5,24(sp)
ffffffffc020058a:	e85a                	sd	s6,16(sp)
ffffffffc020058c:	e486                	sd	ra,72(sp)
ffffffffc020058e:	e0a2                	sd	s0,64(sp)
ffffffffc0200590:	fc26                	sd	s1,56(sp)
ffffffffc0200592:	00005917          	auipc	s2,0x5
ffffffffc0200596:	a8690913          	addi	s2,s2,-1402 # ffffffffc0205018 <ba>
    cprintf("\n[BUDDY STATE DUMP]\n");
ffffffffc020059a:	bafff0ef          	jal	ffffffffc0200148 <cprintf>
    for (int o = 0; o <= MAX_ORDER; o++) {
ffffffffc020059e:	00005a17          	auipc	s4,0x5
ffffffffc02005a2:	b3aa0a13          	addi	s4,s4,-1222 # ffffffffc02050d8 <ba+0xc0>
ffffffffc02005a6:	4981                	li	s3,0
static inline size_t block_size_in_pages(size_t order) { return (1UL << order); }
ffffffffc02005a8:	4b05                	li	s6,1
    for (int o = 0; o <= MAX_ORDER; o++) {
ffffffffc02005aa:	4ab1                	li	s5,12
        cprintf("  Order %2d | size=%4lu pages | free_blocks=%3lu : ",
ffffffffc02005ac:	000a3683          	ld	a3,0(s4)
ffffffffc02005b0:	013b1633          	sll	a2,s6,s3
ffffffffc02005b4:	85ce                	mv	a1,s3
ffffffffc02005b6:	00001517          	auipc	a0,0x1
ffffffffc02005ba:	f2250513          	addi	a0,a0,-222 # ffffffffc02014d8 <etext+0x260>
ffffffffc02005be:	b8bff0ef          	jal	ffffffffc0200148 <cprintf>
 * list_next - get the next entry
 * @listelm:    the list head
 **/
static inline list_entry_t *
list_next(list_entry_t *listelm) {
    return listelm->next;
ffffffffc02005c2:	00893403          	ld	s0,8(s2)
        while (le != head) {
ffffffffc02005c6:	44a5                	li	s1,9
            cprintf("[%p] ", p);
ffffffffc02005c8:	fe840593          	addi	a1,s0,-24
ffffffffc02005cc:	00001517          	auipc	a0,0x1
ffffffffc02005d0:	f4450513          	addi	a0,a0,-188 # ffffffffc0201510 <etext+0x298>
        while (le != head) {
ffffffffc02005d4:	01240d63          	beq	s0,s2,ffffffffc02005ee <buddy_dump_state+0x76>
            if (printed > 8) { cprintf("... "); break; }
ffffffffc02005d8:	34fd                	addiw	s1,s1,-1
            cprintf("[%p] ", p);
ffffffffc02005da:	b6fff0ef          	jal	ffffffffc0200148 <cprintf>
ffffffffc02005de:	6400                	ld	s0,8(s0)
            if (printed > 8) { cprintf("... "); break; }
ffffffffc02005e0:	f4e5                	bnez	s1,ffffffffc02005c8 <buddy_dump_state+0x50>
ffffffffc02005e2:	00001517          	auipc	a0,0x1
ffffffffc02005e6:	f3650513          	addi	a0,a0,-202 # ffffffffc0201518 <etext+0x2a0>
ffffffffc02005ea:	b5fff0ef          	jal	ffffffffc0200148 <cprintf>
        cprintf("\n");
ffffffffc02005ee:	00001517          	auipc	a0,0x1
ffffffffc02005f2:	d7a50513          	addi	a0,a0,-646 # ffffffffc0201368 <etext+0xf0>
    for (int o = 0; o <= MAX_ORDER; o++) {
ffffffffc02005f6:	2985                	addiw	s3,s3,1
        cprintf("\n");
ffffffffc02005f8:	b51ff0ef          	jal	ffffffffc0200148 <cprintf>
    for (int o = 0; o <= MAX_ORDER; o++) {
ffffffffc02005fc:	0a21                	addi	s4,s4,8
ffffffffc02005fe:	0941                	addi	s2,s2,16
ffffffffc0200600:	fb5996e3          	bne	s3,s5,ffffffffc02005ac <buddy_dump_state+0x34>
}
ffffffffc0200604:	6406                	ld	s0,64(sp)
ffffffffc0200606:	60a6                	ld	ra,72(sp)
ffffffffc0200608:	74e2                	ld	s1,56(sp)
ffffffffc020060a:	7942                	ld	s2,48(sp)
ffffffffc020060c:	79a2                	ld	s3,40(sp)
ffffffffc020060e:	7a02                	ld	s4,32(sp)
ffffffffc0200610:	6ae2                	ld	s5,24(sp)
ffffffffc0200612:	6b42                	ld	s6,16(sp)
    cprintf("  Total free pages: %lu\n\n", ba.nr_free);
ffffffffc0200614:	00005597          	auipc	a1,0x5
ffffffffc0200618:	b245b583          	ld	a1,-1244(a1) # ffffffffc0205138 <ba+0x120>
ffffffffc020061c:	00001517          	auipc	a0,0x1
ffffffffc0200620:	f0450513          	addi	a0,a0,-252 # ffffffffc0201520 <etext+0x2a8>
}
ffffffffc0200624:	6161                	addi	sp,sp,80
    cprintf("  Total free pages: %lu\n\n", ba.nr_free);
ffffffffc0200626:	b60d                	j	ffffffffc0200148 <cprintf>

ffffffffc0200628 <buddy_init>:
    for (int i = 0; i <= MAX_ORDER; i++) {
ffffffffc0200628:	00005697          	auipc	a3,0x5
ffffffffc020062c:	ab068693          	addi	a3,a3,-1360 # ffffffffc02050d8 <ba+0xc0>
static void buddy_init(void) {
ffffffffc0200630:	8736                	mv	a4,a3
ffffffffc0200632:	00005797          	auipc	a5,0x5
ffffffffc0200636:	9e678793          	addi	a5,a5,-1562 # ffffffffc0205018 <ba>
    elm->prev = elm->next = elm;
ffffffffc020063a:	e79c                	sd	a5,8(a5)
ffffffffc020063c:	e39c                	sd	a5,0(a5)
        ba.free_count[i] = 0;
ffffffffc020063e:	00073023          	sd	zero,0(a4)
    for (int i = 0; i <= MAX_ORDER; i++) {
ffffffffc0200642:	07c1                	addi	a5,a5,16
ffffffffc0200644:	0721                	addi	a4,a4,8
ffffffffc0200646:	fed79ae3          	bne	a5,a3,ffffffffc020063a <buddy_init+0x12>
    cprintf("[BUDDY] Initialized max_order=%d\n", MAX_ORDER);
ffffffffc020064a:	45ad                	li	a1,11
ffffffffc020064c:	00001517          	auipc	a0,0x1
ffffffffc0200650:	ef450513          	addi	a0,a0,-268 # ffffffffc0201540 <etext+0x2c8>
    ba.nr_free = 0;
ffffffffc0200654:	00005797          	auipc	a5,0x5
ffffffffc0200658:	ae07b223          	sd	zero,-1308(a5) # ffffffffc0205138 <ba+0x120>
    cprintf("[BUDDY] Initialized max_order=%d\n", MAX_ORDER);
ffffffffc020065c:	b4f5                	j	ffffffffc0200148 <cprintf>

ffffffffc020065e <insert_free_block>:
    assert(order <= MAX_ORDER);
ffffffffc020065e:	47ad                	li	a5,11
ffffffffc0200660:	08b7e563          	bltu	a5,a1,ffffffffc02006ea <insert_free_block+0x8c>
    SetPageProperty(base);
ffffffffc0200664:	6518                	ld	a4,8(a0)
ffffffffc0200666:	862a                	mv	a2,a0
    list_entry_t *head = &ba.free_list[order];
ffffffffc0200668:	00005817          	auipc	a6,0x5
ffffffffc020066c:	9b080813          	addi	a6,a6,-1616 # ffffffffc0205018 <ba>
ffffffffc0200670:	00459513          	slli	a0,a1,0x4
ffffffffc0200674:	00a806b3          	add	a3,a6,a0
    return list->next == list;
ffffffffc0200678:	669c                	ld	a5,8(a3)
    SetPageProperty(base);
ffffffffc020067a:	00276713          	ori	a4,a4,2
    base->property = order;
ffffffffc020067e:	ca0c                	sw	a1,16(a2)
    SetPageProperty(base);
ffffffffc0200680:	e618                	sd	a4,8(a2)
    if (list_empty(head)) {
ffffffffc0200682:	00f69663          	bne	a3,a5,ffffffffc020068e <insert_free_block+0x30>
ffffffffc0200686:	a8a1                	j	ffffffffc02006de <insert_free_block+0x80>
    return listelm->next;
ffffffffc0200688:	679c                	ld	a5,8(a5)
        while (le != head) {
ffffffffc020068a:	04f68263          	beq	a3,a5,ffffffffc02006ce <insert_free_block+0x70>
            struct Page *pg = le2page(le, page_link);
ffffffffc020068e:	fe878713          	addi	a4,a5,-24
            if (base < pg) {
ffffffffc0200692:	fee67be3          	bgeu	a2,a4,ffffffffc0200688 <insert_free_block+0x2a>
    __list_add(elm, listelm->prev, listelm);
ffffffffc0200696:	6398                	ld	a4,0(a5)
                list_add_before(le, &base->page_link);
ffffffffc0200698:	01860693          	addi	a3,a2,24
 * This is only for internal list manipulation where we know
 * the prev/next entries already!
 * */
static inline void
__list_add(list_entry_t *elm, list_entry_t *prev, list_entry_t *next) {
    prev->next = next->prev = elm;
ffffffffc020069c:	e394                	sd	a3,0(a5)
ffffffffc020069e:	e714                	sd	a3,8(a4)
    elm->next = next;
ffffffffc02006a0:	f21c                	sd	a5,32(a2)
    ba.free_count[order]++;
ffffffffc02006a2:	00359793          	slli	a5,a1,0x3
ffffffffc02006a6:	0c078793          	addi	a5,a5,192
ffffffffc02006aa:	97c2                	add	a5,a5,a6
    ba.nr_free += block_size_in_pages(order);
ffffffffc02006ac:	12083503          	ld	a0,288(a6)
    ba.free_count[order]++;
ffffffffc02006b0:	6394                	ld	a3,0(a5)
    elm->prev = prev;
ffffffffc02006b2:	ee18                	sd	a4,24(a2)
static inline size_t block_size_in_pages(size_t order) { return (1UL << order); }
ffffffffc02006b4:	4705                	li	a4,1
ffffffffc02006b6:	00b71733          	sll	a4,a4,a1
    ba.nr_free += block_size_in_pages(order);
ffffffffc02006ba:	972a                	add	a4,a4,a0
    ba.free_count[order]++;
ffffffffc02006bc:	0685                	addi	a3,a3,1
    cprintf("[BUDDY] Insert block order=%lu @%p (blocks=%lu, total_free=%lu)\n",
ffffffffc02006be:	00001517          	auipc	a0,0x1
ffffffffc02006c2:	ef250513          	addi	a0,a0,-270 # ffffffffc02015b0 <etext+0x338>
    ba.free_count[order]++;
ffffffffc02006c6:	e394                	sd	a3,0(a5)
    ba.nr_free += block_size_in_pages(order);
ffffffffc02006c8:	12e83023          	sd	a4,288(a6)
    cprintf("[BUDDY] Insert block order=%lu @%p (blocks=%lu, total_free=%lu)\n",
ffffffffc02006cc:	bcb5                	j	ffffffffc0200148 <cprintf>
            list_add(head->prev, &base->page_link);
ffffffffc02006ce:	9542                	add	a0,a0,a6
ffffffffc02006d0:	6118                	ld	a4,0(a0)
ffffffffc02006d2:	01860693          	addi	a3,a2,24
    __list_add(elm, listelm, listelm->next);
ffffffffc02006d6:	671c                	ld	a5,8(a4)
    prev->next = next->prev = elm;
ffffffffc02006d8:	e394                	sd	a3,0(a5)
ffffffffc02006da:	e714                	sd	a3,8(a4)
}
ffffffffc02006dc:	b7d1                	j	ffffffffc02006a0 <insert_free_block+0x42>
        list_add(head, &base->page_link);
ffffffffc02006de:	01860713          	addi	a4,a2,24
    prev->next = next->prev = elm;
ffffffffc02006e2:	e398                	sd	a4,0(a5)
ffffffffc02006e4:	e798                	sd	a4,8(a5)
}
ffffffffc02006e6:	873e                	mv	a4,a5
ffffffffc02006e8:	bf65                	j	ffffffffc02006a0 <insert_free_block+0x42>
static void insert_free_block(struct Page *base, size_t order) {
ffffffffc02006ea:	1141                	addi	sp,sp,-16
    assert(order <= MAX_ORDER);
ffffffffc02006ec:	00001697          	auipc	a3,0x1
ffffffffc02006f0:	e7c68693          	addi	a3,a3,-388 # ffffffffc0201568 <etext+0x2f0>
ffffffffc02006f4:	00001617          	auipc	a2,0x1
ffffffffc02006f8:	e8c60613          	addi	a2,a2,-372 # ffffffffc0201580 <etext+0x308>
ffffffffc02006fc:	04e00593          	li	a1,78
ffffffffc0200700:	00001517          	auipc	a0,0x1
ffffffffc0200704:	e9850513          	addi	a0,a0,-360 # ffffffffc0201598 <etext+0x320>
static void insert_free_block(struct Page *base, size_t order) {
ffffffffc0200708:	e406                	sd	ra,8(sp)
    assert(order <= MAX_ORDER);
ffffffffc020070a:	abfff0ef          	jal	ffffffffc02001c8 <__panic>

ffffffffc020070e <buddy_check>:

/* Simple checks adapted from default_check() style. */
static void buddy_check(void) {
ffffffffc020070e:	1101                	addi	sp,sp,-32
    cprintf("\n=== Buddy System Check Start ===\n");
ffffffffc0200710:	00001517          	auipc	a0,0x1
ffffffffc0200714:	ee850513          	addi	a0,a0,-280 # ffffffffc02015f8 <etext+0x380>
static void buddy_check(void) {
ffffffffc0200718:	ec06                	sd	ra,24(sp)
ffffffffc020071a:	e822                	sd	s0,16(sp)
ffffffffc020071c:	e426                	sd	s1,8(sp)
ffffffffc020071e:	e04a                	sd	s2,0(sp)
    cprintf("\n=== Buddy System Check Start ===\n");
ffffffffc0200720:	a29ff0ef          	jal	ffffffffc0200148 <cprintf>
    /* Verify internal accounting: traverse free lists */
    size_t total = 0;
    for (int o = 0; o <= MAX_ORDER; o++) {
ffffffffc0200724:	00005697          	auipc	a3,0x5
ffffffffc0200728:	8f468693          	addi	a3,a3,-1804 # ffffffffc0205018 <ba>
ffffffffc020072c:	4581                	li	a1,0
    size_t total = 0;
ffffffffc020072e:	4701                	li	a4,0
static inline size_t block_size_in_pages(size_t order) { return (1UL << order); }
ffffffffc0200730:	4805                	li	a6,1
    for (int o = 0; o <= MAX_ORDER; o++) {
ffffffffc0200732:	4531                	li	a0,12
    return listelm->next;
ffffffffc0200734:	669c                	ld	a5,8(a3)
        list_entry_t *head = &ba.free_list[o];
        list_entry_t *le = list_next(head);
        while (le != head) {
ffffffffc0200736:	00d78863          	beq	a5,a3,ffffffffc0200746 <buddy_check+0x38>
static inline size_t block_size_in_pages(size_t order) { return (1UL << order); }
ffffffffc020073a:	00b81633          	sll	a2,a6,a1
ffffffffc020073e:	679c                	ld	a5,8(a5)
            struct Page *pg = le2page(le, page_link);
            total += block_size_in_pages(o);
ffffffffc0200740:	9732                	add	a4,a4,a2
        while (le != head) {
ffffffffc0200742:	fed79ee3          	bne	a5,a3,ffffffffc020073e <buddy_check+0x30>
    for (int o = 0; o <= MAX_ORDER; o++) {
ffffffffc0200746:	2585                	addiw	a1,a1,1
ffffffffc0200748:	06c1                	addi	a3,a3,16
ffffffffc020074a:	fea595e3          	bne	a1,a0,ffffffffc0200734 <buddy_check+0x26>
            le = list_next(le);
        }
    }
    assert(total == buddy_nr_free_pages());
ffffffffc020074e:	00005797          	auipc	a5,0x5
ffffffffc0200752:	9ea7b783          	ld	a5,-1558(a5) # ffffffffc0205138 <ba+0x120>
ffffffffc0200756:	06e79363          	bne	a5,a4,ffffffffc02007bc <buddy_check+0xae>
    buddy_dump_state();
ffffffffc020075a:	e1fff0ef          	jal	ffffffffc0200578 <buddy_dump_state>
    /* additional dynamic tests */
    struct Page *a = alloc_page();
ffffffffc020075e:	4505                	li	a0,1
ffffffffc0200760:	4a4000ef          	jal	ffffffffc0200c04 <alloc_pages>
ffffffffc0200764:	892a                	mv	s2,a0
    struct Page *b = alloc_page();
ffffffffc0200766:	4505                	li	a0,1
ffffffffc0200768:	49c000ef          	jal	ffffffffc0200c04 <alloc_pages>
ffffffffc020076c:	842a                	mv	s0,a0
    struct Page *c = alloc_page();
ffffffffc020076e:	4505                	li	a0,1
ffffffffc0200770:	494000ef          	jal	ffffffffc0200c04 <alloc_pages>
ffffffffc0200774:	84aa                	mv	s1,a0
    assert(a && b && c && a != b && b != c);
ffffffffc0200776:	06090363          	beqz	s2,ffffffffc02007dc <buddy_check+0xce>
ffffffffc020077a:	c02d                	beqz	s0,ffffffffc02007dc <buddy_check+0xce>
ffffffffc020077c:	40890733          	sub	a4,s2,s0
ffffffffc0200780:	00173713          	seqz	a4,a4
ffffffffc0200784:	00153793          	seqz	a5,a0
ffffffffc0200788:	8fd9                	or	a5,a5,a4
ffffffffc020078a:	eba9                	bnez	a5,ffffffffc02007dc <buddy_check+0xce>
ffffffffc020078c:	04a40863          	beq	s0,a0,ffffffffc02007dc <buddy_check+0xce>
    free_page(a);
ffffffffc0200790:	854a                	mv	a0,s2
ffffffffc0200792:	4585                	li	a1,1
ffffffffc0200794:	47c000ef          	jal	ffffffffc0200c10 <free_pages>
    free_page(b);
ffffffffc0200798:	8522                	mv	a0,s0
ffffffffc020079a:	4585                	li	a1,1
ffffffffc020079c:	474000ef          	jal	ffffffffc0200c10 <free_pages>
    free_page(c);
ffffffffc02007a0:	8526                	mv	a0,s1
ffffffffc02007a2:	4585                	li	a1,1
ffffffffc02007a4:	46c000ef          	jal	ffffffffc0200c10 <free_pages>
    cprintf("=== Buddy System Check End ===\n\n");
}
ffffffffc02007a8:	6442                	ld	s0,16(sp)
ffffffffc02007aa:	60e2                	ld	ra,24(sp)
ffffffffc02007ac:	64a2                	ld	s1,8(sp)
ffffffffc02007ae:	6902                	ld	s2,0(sp)
    cprintf("=== Buddy System Check End ===\n\n");
ffffffffc02007b0:	00001517          	auipc	a0,0x1
ffffffffc02007b4:	eb050513          	addi	a0,a0,-336 # ffffffffc0201660 <etext+0x3e8>
}
ffffffffc02007b8:	6105                	addi	sp,sp,32
    cprintf("=== Buddy System Check End ===\n\n");
ffffffffc02007ba:	b279                	j	ffffffffc0200148 <cprintf>
    assert(total == buddy_nr_free_pages());
ffffffffc02007bc:	00001697          	auipc	a3,0x1
ffffffffc02007c0:	e6468693          	addi	a3,a3,-412 # ffffffffc0201620 <etext+0x3a8>
ffffffffc02007c4:	00001617          	auipc	a2,0x1
ffffffffc02007c8:	dbc60613          	addi	a2,a2,-580 # ffffffffc0201580 <etext+0x308>
ffffffffc02007cc:	11100593          	li	a1,273
ffffffffc02007d0:	00001517          	auipc	a0,0x1
ffffffffc02007d4:	dc850513          	addi	a0,a0,-568 # ffffffffc0201598 <etext+0x320>
ffffffffc02007d8:	9f1ff0ef          	jal	ffffffffc02001c8 <__panic>
    assert(a && b && c && a != b && b != c);
ffffffffc02007dc:	00001697          	auipc	a3,0x1
ffffffffc02007e0:	e6468693          	addi	a3,a3,-412 # ffffffffc0201640 <etext+0x3c8>
ffffffffc02007e4:	00001617          	auipc	a2,0x1
ffffffffc02007e8:	d9c60613          	addi	a2,a2,-612 # ffffffffc0201580 <etext+0x308>
ffffffffc02007ec:	11700593          	li	a1,279
ffffffffc02007f0:	00001517          	auipc	a0,0x1
ffffffffc02007f4:	da850513          	addi	a0,a0,-600 # ffffffffc0201598 <etext+0x320>
ffffffffc02007f8:	9d1ff0ef          	jal	ffffffffc02001c8 <__panic>

ffffffffc02007fc <remove_free_block>:
    ba.free_count[order]--;
ffffffffc02007fc:	00359793          	slli	a5,a1,0x3
    __list_del(listelm->prev, listelm->next);
ffffffffc0200800:	01853e03          	ld	t3,24(a0)
ffffffffc0200804:	02053303          	ld	t1,32(a0)
ffffffffc0200808:	00005817          	auipc	a6,0x5
ffffffffc020080c:	81080813          	addi	a6,a6,-2032 # ffffffffc0205018 <ba>
ffffffffc0200810:	0c078793          	addi	a5,a5,192
static void remove_free_block(struct Page *base, size_t order) {
ffffffffc0200814:	862a                	mv	a2,a0
    ba.free_count[order]--;
ffffffffc0200816:	97c2                	add	a5,a5,a6
    ClearPageProperty(base);
ffffffffc0200818:	6508                	ld	a0,8(a0)
    ba.nr_free -= block_size_in_pages(order);
ffffffffc020081a:	12083703          	ld	a4,288(a6)
    ba.free_count[order]--;
ffffffffc020081e:	6394                	ld	a3,0(a5)
static inline size_t block_size_in_pages(size_t order) { return (1UL << order); }
ffffffffc0200820:	4885                	li	a7,1
 * This is only for internal list manipulation where we know
 * the prev/next entries already!
 * */
static inline void
__list_del(list_entry_t *prev, list_entry_t *next) {
    prev->next = next;
ffffffffc0200822:	006e3423          	sd	t1,8(t3)
    next->prev = prev;
ffffffffc0200826:	01c33023          	sd	t3,0(t1)
    ClearPageProperty(base);
ffffffffc020082a:	9975                	andi	a0,a0,-3
static inline size_t block_size_in_pages(size_t order) { return (1UL << order); }
ffffffffc020082c:	00b898b3          	sll	a7,a7,a1
    ClearPageProperty(base);
ffffffffc0200830:	e608                	sd	a0,8(a2)
    ba.nr_free -= block_size_in_pages(order);
ffffffffc0200832:	41170733          	sub	a4,a4,a7
    ba.free_count[order]--;
ffffffffc0200836:	16fd                	addi	a3,a3,-1
    cprintf("[BUDDY] Remove block order=%lu @%p (blocks=%lu, total_free=%lu)\n",
ffffffffc0200838:	00001517          	auipc	a0,0x1
ffffffffc020083c:	e5050513          	addi	a0,a0,-432 # ffffffffc0201688 <etext+0x410>
    ba.nr_free -= block_size_in_pages(order);
ffffffffc0200840:	12e83023          	sd	a4,288(a6)
    ba.free_count[order]--;
ffffffffc0200844:	e394                	sd	a3,0(a5)
    cprintf("[BUDDY] Remove block order=%lu @%p (blocks=%lu, total_free=%lu)\n",
ffffffffc0200846:	b209                	j	ffffffffc0200148 <cprintf>

ffffffffc0200848 <buddy_free_pages>:
static void buddy_free_pages(struct Page *base, size_t n) {
ffffffffc0200848:	7119                	addi	sp,sp,-128
ffffffffc020084a:	fc86                	sd	ra,120(sp)
ffffffffc020084c:	f8a2                	sd	s0,112(sp)
ffffffffc020084e:	f4a6                	sd	s1,104(sp)
ffffffffc0200850:	f0ca                	sd	s2,96(sp)
ffffffffc0200852:	ecce                	sd	s3,88(sp)
ffffffffc0200854:	e8d2                	sd	s4,80(sp)
ffffffffc0200856:	e4d6                	sd	s5,72(sp)
ffffffffc0200858:	e0da                	sd	s6,64(sp)
ffffffffc020085a:	fc5e                	sd	s7,56(sp)
ffffffffc020085c:	f862                	sd	s8,48(sp)
ffffffffc020085e:	f466                	sd	s9,40(sp)
ffffffffc0200860:	f06a                	sd	s10,32(sp)
ffffffffc0200862:	ec6e                	sd	s11,24(sp)
    assert(n > 0);
ffffffffc0200864:	16058263          	beqz	a1,ffffffffc02009c8 <buddy_free_pages+0x180>
    return (size_t)(p - pages);
ffffffffc0200868:	ccccd7b7          	lui	a5,0xccccd
ffffffffc020086c:	ccd78793          	addi	a5,a5,-819 # ffffffffcccccccd <end+0xcac7b45>
ffffffffc0200870:	02079a93          	slli	s5,a5,0x20
ffffffffc0200874:	84ae                	mv	s1,a1
ffffffffc0200876:	89aa                	mv	s3,a0
ffffffffc0200878:	9abe                	add	s5,s5,a5
    while (s < n) { s <<= 1; k++; }
ffffffffc020087a:	4a05                	li	s4,1
    return (size_t)(p - pages);
ffffffffc020087c:	00005b97          	auipc	s7,0x5
ffffffffc0200880:	904b8b93          	addi	s7,s7,-1788 # ffffffffc0205180 <pages>
            if ((idx & (sz - 1)) == 0) break;
ffffffffc0200884:	597d                	li	s2,-1
    while (o < MAX_ORDER) {
ffffffffc0200886:	4cad                	li	s9,11
    size_t k = 0, s = 1;
ffffffffc0200888:	4d81                	li	s11,0
ffffffffc020088a:	4785                	li	a5,1
    while (s < n) { s <<= 1; k++; }
ffffffffc020088c:	13448963          	beq	s1,s4,ffffffffc02009be <buddy_free_pages+0x176>
ffffffffc0200890:	0786                	slli	a5,a5,0x1
ffffffffc0200892:	0d85                	addi	s11,s11,1
ffffffffc0200894:	fe97eee3          	bltu	a5,s1,ffffffffc0200890 <buddy_free_pages+0x48>
        while (max_o > 0) {
ffffffffc0200898:	100d8e63          	beqz	s11,ffffffffc02009b4 <buddy_free_pages+0x16c>
    return (size_t)(p - pages);
ffffffffc020089c:	000bb703          	ld	a4,0(s7)
ffffffffc02008a0:	40e98733          	sub	a4,s3,a4
ffffffffc02008a4:	870d                	srai	a4,a4,0x3
ffffffffc02008a6:	03570733          	mul	a4,a4,s5
ffffffffc02008aa:	a021                	j	ffffffffc02008b2 <buddy_free_pages+0x6a>
            max_o--;
ffffffffc02008ac:	1dfd                	addi	s11,s11,-1
        while (max_o > 0) {
ffffffffc02008ae:	100d8363          	beqz	s11,ffffffffc02009b4 <buddy_free_pages+0x16c>
            if ((idx & (sz - 1)) == 0) break;
ffffffffc02008b2:	01b917b3          	sll	a5,s2,s11
ffffffffc02008b6:	fff7c793          	not	a5,a5
ffffffffc02008ba:	8ff9                	and	a5,a5,a4
ffffffffc02008bc:	fbe5                	bnez	a5,ffffffffc02008ac <buddy_free_pages+0x64>
        p += bs;
ffffffffc02008be:	02800793          	li	a5,40
ffffffffc02008c2:	01b797b3          	sll	a5,a5,s11
static inline size_t block_size_in_pages(size_t order) { return (1UL << order); }
ffffffffc02008c6:	01ba1b33          	sll	s6,s4,s11
        p += bs;
ffffffffc02008ca:	e43e                	sd	a5,8(sp)
        for (size_t i = 0; i < bs; i++) {
ffffffffc02008cc:	002b1693          	slli	a3,s6,0x2
ffffffffc02008d0:	96da                	add	a3,a3,s6
ffffffffc02008d2:	068e                	slli	a3,a3,0x3
ffffffffc02008d4:	96ce                	add	a3,a3,s3
ffffffffc02008d6:	87ce                	mv	a5,s3
            ClearPageReserved(pg);
ffffffffc02008d8:	6798                	ld	a4,8(a5)



static inline int page_ref(struct Page *page) { return page->ref; }

static inline void set_page_ref(struct Page *page, int val) { page->ref = val; }
ffffffffc02008da:	0007a023          	sw	zero,0(a5)
        for (size_t i = 0; i < bs; i++) {
ffffffffc02008de:	02878793          	addi	a5,a5,40
            ClearPageProperty(pg);
ffffffffc02008e2:	9b71                	andi	a4,a4,-4
ffffffffc02008e4:	fee7b023          	sd	a4,-32(a5)
        for (size_t i = 0; i < bs; i++) {
ffffffffc02008e8:	fed798e3          	bne	a5,a3,ffffffffc02008d8 <buddy_free_pages+0x90>
    while (o < MAX_ORDER) {
ffffffffc02008ec:	47a9                	li	a5,10
    struct Page *cur = base;
ffffffffc02008ee:	844e                	mv	s0,s3
    while (o < MAX_ORDER) {
ffffffffc02008f0:	09b7e063          	bltu	a5,s11,ffffffffc0200970 <buddy_free_pages+0x128>
ffffffffc02008f4:	00005c17          	auipc	s8,0x5
ffffffffc02008f8:	884c0c13          	addi	s8,s8,-1916 # ffffffffc0205178 <npage>
    return (size_t)(p - pages);
ffffffffc02008fc:	000bb603          	ld	a2,0(s7)
    if (buddy_idx >= npage) return NULL;
ffffffffc0200900:	000c3683          	ld	a3,0(s8)
static inline size_t block_size_in_pages(size_t order) { return (1UL << order); }
ffffffffc0200904:	01ba1733          	sll	a4,s4,s11
    return (size_t)(p - pages);
ffffffffc0200908:	40c407b3          	sub	a5,s0,a2
ffffffffc020090c:	878d                	srai	a5,a5,0x3
ffffffffc020090e:	035787b3          	mul	a5,a5,s5
ffffffffc0200912:	000d851b          	sext.w	a0,s11
    size_t buddy_idx = idx ^ bs;
ffffffffc0200916:	8fb9                	xor	a5,a5,a4
    if (buddy_idx >= npage) return NULL;
ffffffffc0200918:	04d7fc63          	bgeu	a5,a3,ffffffffc0200970 <buddy_free_pages+0x128>
    return pages + buddy_idx;
ffffffffc020091c:	00279713          	slli	a4,a5,0x2
ffffffffc0200920:	97ba                	add	a5,a5,a4
ffffffffc0200922:	078e                	slli	a5,a5,0x3
ffffffffc0200924:	00f60d33          	add	s10,a2,a5
        if (!buddy) break;
ffffffffc0200928:	040d0463          	beqz	s10,ffffffffc0200970 <buddy_free_pages+0x128>
        if (!PageProperty(buddy) || buddy->property != (int)o) break;
ffffffffc020092c:	008d3783          	ld	a5,8(s10)
ffffffffc0200930:	8b89                	andi	a5,a5,2
ffffffffc0200932:	cf9d                	beqz	a5,ffffffffc0200970 <buddy_free_pages+0x128>
ffffffffc0200934:	010d2783          	lw	a5,16(s10)
ffffffffc0200938:	02a79c63          	bne	a5,a0,ffffffffc0200970 <buddy_free_pages+0x128>
        remove_free_block(buddy, o);
ffffffffc020093c:	85ee                	mv	a1,s11
ffffffffc020093e:	856a                	mv	a0,s10
ffffffffc0200940:	ebdff0ef          	jal	ffffffffc02007fc <remove_free_block>
        cprintf("[BUDDY] Merge: order=%lu + buddy=%p -> ", o, buddy);
ffffffffc0200944:	866a                	mv	a2,s10
ffffffffc0200946:	85ee                	mv	a1,s11
ffffffffc0200948:	00001517          	auipc	a0,0x1
ffffffffc020094c:	d9050513          	addi	a0,a0,-624 # ffffffffc02016d8 <etext+0x460>
ffffffffc0200950:	ff8ff0ef          	jal	ffffffffc0200148 <cprintf>
        if (buddy < cur) cur = buddy;
ffffffffc0200954:	008d7363          	bgeu	s10,s0,ffffffffc020095a <buddy_free_pages+0x112>
ffffffffc0200958:	846a                	mv	s0,s10
        o++;
ffffffffc020095a:	0d85                	addi	s11,s11,1
        cprintf("result_order=%lu base=%p\n", o, cur);
ffffffffc020095c:	85ee                	mv	a1,s11
ffffffffc020095e:	8622                	mv	a2,s0
ffffffffc0200960:	00001517          	auipc	a0,0x1
ffffffffc0200964:	da050513          	addi	a0,a0,-608 # ffffffffc0201700 <etext+0x488>
ffffffffc0200968:	fe0ff0ef          	jal	ffffffffc0200148 <cprintf>
    while (o < MAX_ORDER) {
ffffffffc020096c:	f99d98e3          	bne	s11,s9,ffffffffc02008fc <buddy_free_pages+0xb4>
        insert_free_block(new_base, new_order);
ffffffffc0200970:	85ee                	mv	a1,s11
ffffffffc0200972:	8522                	mv	a0,s0
ffffffffc0200974:	cebff0ef          	jal	ffffffffc020065e <insert_free_block>
        cprintf("[BUDDY] Free: %lu pages (order=%lu) @%p\n", bs, new_order, new_base);
ffffffffc0200978:	86a2                	mv	a3,s0
ffffffffc020097a:	866e                	mv	a2,s11
ffffffffc020097c:	85da                	mv	a1,s6
ffffffffc020097e:	00001517          	auipc	a0,0x1
ffffffffc0200982:	da250513          	addi	a0,a0,-606 # ffffffffc0201720 <etext+0x4a8>
ffffffffc0200986:	fc2ff0ef          	jal	ffffffffc0200148 <cprintf>
        p += bs;
ffffffffc020098a:	67a2                	ld	a5,8(sp)
        remaining -= bs;
ffffffffc020098c:	416484b3          	sub	s1,s1,s6
        p += bs;
ffffffffc0200990:	99be                	add	s3,s3,a5
    while (remaining > 0) {
ffffffffc0200992:	ee049be3          	bnez	s1,ffffffffc0200888 <buddy_free_pages+0x40>
}
ffffffffc0200996:	70e6                	ld	ra,120(sp)
ffffffffc0200998:	7446                	ld	s0,112(sp)
ffffffffc020099a:	74a6                	ld	s1,104(sp)
ffffffffc020099c:	7906                	ld	s2,96(sp)
ffffffffc020099e:	69e6                	ld	s3,88(sp)
ffffffffc02009a0:	6a46                	ld	s4,80(sp)
ffffffffc02009a2:	6aa6                	ld	s5,72(sp)
ffffffffc02009a4:	6b06                	ld	s6,64(sp)
ffffffffc02009a6:	7be2                	ld	s7,56(sp)
ffffffffc02009a8:	7c42                	ld	s8,48(sp)
ffffffffc02009aa:	7ca2                	ld	s9,40(sp)
ffffffffc02009ac:	7d02                	ld	s10,32(sp)
ffffffffc02009ae:	6de2                	ld	s11,24(sp)
ffffffffc02009b0:	6109                	addi	sp,sp,128
ffffffffc02009b2:	8082                	ret
        while (max_o > 0) {
ffffffffc02009b4:	02800793          	li	a5,40
ffffffffc02009b8:	e43e                	sd	a5,8(sp)
ffffffffc02009ba:	4b05                	li	s6,1
ffffffffc02009bc:	bf01                	j	ffffffffc02008cc <buddy_free_pages+0x84>
    while (s < n) { s <<= 1; k++; }
ffffffffc02009be:	02800793          	li	a5,40
ffffffffc02009c2:	8b26                	mv	s6,s1
ffffffffc02009c4:	e43e                	sd	a5,8(sp)
ffffffffc02009c6:	b719                	j	ffffffffc02008cc <buddy_free_pages+0x84>
    assert(n > 0);
ffffffffc02009c8:	00001697          	auipc	a3,0x1
ffffffffc02009cc:	d0868693          	addi	a3,a3,-760 # ffffffffc02016d0 <etext+0x458>
ffffffffc02009d0:	00001617          	auipc	a2,0x1
ffffffffc02009d4:	bb060613          	addi	a2,a2,-1104 # ffffffffc0201580 <etext+0x308>
ffffffffc02009d8:	0e300593          	li	a1,227
ffffffffc02009dc:	00001517          	auipc	a0,0x1
ffffffffc02009e0:	bbc50513          	addi	a0,a0,-1092 # ffffffffc0201598 <etext+0x320>
ffffffffc02009e4:	fe4ff0ef          	jal	ffffffffc02001c8 <__panic>

ffffffffc02009e8 <buddy_init_memmap>:
static void buddy_init_memmap(struct Page *base, size_t n) {
ffffffffc02009e8:	711d                	addi	sp,sp,-96
ffffffffc02009ea:	ec86                	sd	ra,88(sp)
ffffffffc02009ec:	e8a2                	sd	s0,80(sp)
ffffffffc02009ee:	e4a6                	sd	s1,72(sp)
ffffffffc02009f0:	e0ca                	sd	s2,64(sp)
ffffffffc02009f2:	fc4e                	sd	s3,56(sp)
ffffffffc02009f4:	f852                	sd	s4,48(sp)
ffffffffc02009f6:	f456                	sd	s5,40(sp)
ffffffffc02009f8:	f05a                	sd	s6,32(sp)
ffffffffc02009fa:	ec5e                	sd	s7,24(sp)
ffffffffc02009fc:	e862                	sd	s8,16(sp)
ffffffffc02009fe:	e466                	sd	s9,8(sp)
    assert(n > 0);
ffffffffc0200a00:	c5d5                	beqz	a1,ffffffffc0200aac <buddy_init_memmap+0xc4>
ffffffffc0200a02:	00259713          	slli	a4,a1,0x2
ffffffffc0200a06:	972e                	add	a4,a4,a1
ffffffffc0200a08:	070e                	slli	a4,a4,0x3
ffffffffc0200a0a:	89ae                	mv	s3,a1
ffffffffc0200a0c:	8a2a                	mv	s4,a0
ffffffffc0200a0e:	972a                	add	a4,a4,a0
ffffffffc0200a10:	87aa                	mv	a5,a0
        pg->flags = pg->property = 0;
ffffffffc0200a12:	0007a823          	sw	zero,16(a5)
ffffffffc0200a16:	0007b423          	sd	zero,8(a5)
ffffffffc0200a1a:	0007a023          	sw	zero,0(a5)
    for (size_t i = 0; i < n; i++) {
ffffffffc0200a1e:	02878793          	addi	a5,a5,40
ffffffffc0200a22:	fee798e3          	bne	a5,a4,ffffffffc0200a12 <buddy_init_memmap+0x2a>
    return (size_t)(p - pages);
ffffffffc0200a26:	ccccd7b7          	lui	a5,0xccccd
ffffffffc0200a2a:	ccd78793          	addi	a5,a5,-819 # ffffffffcccccccd <end+0xcac7b45>
ffffffffc0200a2e:	02079913          	slli	s2,a5,0x20
ffffffffc0200a32:	993e                	add	s2,s2,a5
    struct Page *p = base;
ffffffffc0200a34:	8bd2                	mv	s7,s4
    size_t remaining = n;
ffffffffc0200a36:	84ce                	mv	s1,s3
ffffffffc0200a38:	00004c97          	auipc	s9,0x4
ffffffffc0200a3c:	748c8c93          	addi	s9,s9,1864 # ffffffffc0205180 <pages>
static inline size_t block_size_in_pages(size_t order) { return (1UL << order); }
ffffffffc0200a40:	4b05                	li	s6,1
ffffffffc0200a42:	02800a93          	li	s5,40
    return (size_t)(p - pages);
ffffffffc0200a46:	000cb703          	ld	a4,0(s9)
        for (size_t o = MAX_ORDER; ; o--) {
ffffffffc0200a4a:	45ad                	li	a1,11
    return (size_t)(p - pages);
ffffffffc0200a4c:	40eb8733          	sub	a4,s7,a4
ffffffffc0200a50:	870d                	srai	a4,a4,0x3
ffffffffc0200a52:	03270733          	mul	a4,a4,s2
static inline size_t block_size_in_pages(size_t order) { return (1UL << order); }
ffffffffc0200a56:	00bb1433          	sll	s0,s6,a1
            if (sz <= remaining) {
ffffffffc0200a5a:	0084e663          	bltu	s1,s0,ffffffffc0200a66 <buddy_init_memmap+0x7e>
                if ((idx & (sz - 1)) == 0) {
ffffffffc0200a5e:	fff40793          	addi	a5,s0,-1
ffffffffc0200a62:	8ff9                	and	a5,a5,a4
ffffffffc0200a64:	c781                	beqz	a5,ffffffffc0200a6c <buddy_init_memmap+0x84>
            if (o == 0) break;
ffffffffc0200a66:	c1a1                	beqz	a1,ffffffffc0200aa6 <buddy_init_memmap+0xbe>
        for (size_t o = MAX_ORDER; ; o--) {
ffffffffc0200a68:	15fd                	addi	a1,a1,-1
ffffffffc0200a6a:	b7f5                	j	ffffffffc0200a56 <buddy_init_memmap+0x6e>
        p += block_size_in_pages(chosen);
ffffffffc0200a6c:	00ba9c33          	sll	s8,s5,a1
        insert_free_block(p, chosen);
ffffffffc0200a70:	855e                	mv	a0,s7
        remaining -= block_size_in_pages(chosen);
ffffffffc0200a72:	8c81                	sub	s1,s1,s0
        insert_free_block(p, chosen);
ffffffffc0200a74:	bebff0ef          	jal	ffffffffc020065e <insert_free_block>
        p += block_size_in_pages(chosen);
ffffffffc0200a78:	9be2                	add	s7,s7,s8
    while (remaining > 0) {
ffffffffc0200a7a:	f4f1                	bnez	s1,ffffffffc0200a46 <buddy_init_memmap+0x5e>
    cprintf("[BUDDY] init_memmap: base=%p pages=%lu\n", base, n);
ffffffffc0200a7c:	864e                	mv	a2,s3
ffffffffc0200a7e:	85d2                	mv	a1,s4
ffffffffc0200a80:	00001517          	auipc	a0,0x1
ffffffffc0200a84:	cd050513          	addi	a0,a0,-816 # ffffffffc0201750 <etext+0x4d8>
ffffffffc0200a88:	ec0ff0ef          	jal	ffffffffc0200148 <cprintf>
}
ffffffffc0200a8c:	6446                	ld	s0,80(sp)
ffffffffc0200a8e:	60e6                	ld	ra,88(sp)
ffffffffc0200a90:	64a6                	ld	s1,72(sp)
ffffffffc0200a92:	6906                	ld	s2,64(sp)
ffffffffc0200a94:	79e2                	ld	s3,56(sp)
ffffffffc0200a96:	7a42                	ld	s4,48(sp)
ffffffffc0200a98:	7aa2                	ld	s5,40(sp)
ffffffffc0200a9a:	7b02                	ld	s6,32(sp)
ffffffffc0200a9c:	6be2                	ld	s7,24(sp)
ffffffffc0200a9e:	6c42                	ld	s8,16(sp)
ffffffffc0200aa0:	6ca2                	ld	s9,8(sp)
ffffffffc0200aa2:	6125                	addi	sp,sp,96
    buddy_dump_state();
ffffffffc0200aa4:	bcd1                	j	ffffffffc0200578 <buddy_dump_state>
ffffffffc0200aa6:	02800c13          	li	s8,40
ffffffffc0200aaa:	b7d9                	j	ffffffffc0200a70 <buddy_init_memmap+0x88>
    assert(n > 0);
ffffffffc0200aac:	00001697          	auipc	a3,0x1
ffffffffc0200ab0:	c2468693          	addi	a3,a3,-988 # ffffffffc02016d0 <etext+0x458>
ffffffffc0200ab4:	00001617          	auipc	a2,0x1
ffffffffc0200ab8:	acc60613          	addi	a2,a2,-1332 # ffffffffc0201580 <etext+0x308>
ffffffffc0200abc:	0bc00593          	li	a1,188
ffffffffc0200ac0:	00001517          	auipc	a0,0x1
ffffffffc0200ac4:	ad850513          	addi	a0,a0,-1320 # ffffffffc0201598 <etext+0x320>
ffffffffc0200ac8:	f00ff0ef          	jal	ffffffffc02001c8 <__panic>

ffffffffc0200acc <buddy_alloc_pages>:
static struct Page *buddy_alloc_pages(size_t n) {
ffffffffc0200acc:	715d                	addi	sp,sp,-80
ffffffffc0200ace:	e486                	sd	ra,72(sp)
ffffffffc0200ad0:	f052                	sd	s4,32(sp)
    if (n == 0 || n > ba.nr_free) return NULL;
ffffffffc0200ad2:	10050563          	beqz	a0,ffffffffc0200bdc <buddy_alloc_pages+0x110>
ffffffffc0200ad6:	00004617          	auipc	a2,0x4
ffffffffc0200ada:	54260613          	addi	a2,a2,1346 # ffffffffc0205018 <ba>
ffffffffc0200ade:	12063783          	ld	a5,288(a2)
ffffffffc0200ae2:	0ea7ed63          	bltu	a5,a0,ffffffffc0200bdc <buddy_alloc_pages+0x110>
ffffffffc0200ae6:	f44e                	sd	s3,40(sp)
    while (s < n) { s <<= 1; k++; }
ffffffffc0200ae8:	4785                	li	a5,1
ffffffffc0200aea:	10f50763          	beq	a0,a5,ffffffffc0200bf8 <buddy_alloc_pages+0x12c>
    size_t k = 0, s = 1;
ffffffffc0200aee:	4981                	li	s3,0
    while (s < n) { s <<= 1; k++; }
ffffffffc0200af0:	0786                	slli	a5,a5,0x1
ffffffffc0200af2:	0985                	addi	s3,s3,1
ffffffffc0200af4:	fea7eee3          	bltu	a5,a0,ffffffffc0200af0 <buddy_alloc_pages+0x24>
    while (o <= MAX_ORDER && list_empty(&ba.free_list[o])) o++;
ffffffffc0200af8:	47ad                	li	a5,11
ffffffffc0200afa:	1137e263          	bltu	a5,s3,ffffffffc0200bfe <buddy_alloc_pages+0x132>
ffffffffc0200afe:	e0a2                	sd	s0,64(sp)
ffffffffc0200b00:	00499793          	slli	a5,s3,0x4
ffffffffc0200b04:	97b2                	add	a5,a5,a2
    size_t o = targ;
ffffffffc0200b06:	844e                	mv	s0,s3
    while (o <= MAX_ORDER && list_empty(&ba.free_list[o])) o++;
ffffffffc0200b08:	46b1                	li	a3,12
ffffffffc0200b0a:	a029                	j	ffffffffc0200b14 <buddy_alloc_pages+0x48>
ffffffffc0200b0c:	0405                	addi	s0,s0,1
ffffffffc0200b0e:	07c1                	addi	a5,a5,16
ffffffffc0200b10:	0cd40c63          	beq	s0,a3,ffffffffc0200be8 <buddy_alloc_pages+0x11c>
ffffffffc0200b14:	6798                	ld	a4,8(a5)
ffffffffc0200b16:	fee78be3          	beq	a5,a4,ffffffffc0200b0c <buddy_alloc_pages+0x40>
    return listelm->next;
ffffffffc0200b1a:	00441793          	slli	a5,s0,0x4
ffffffffc0200b1e:	963e                	add	a2,a2,a5
ffffffffc0200b20:	fc26                	sd	s1,56(sp)
ffffffffc0200b22:	6604                	ld	s1,8(a2)
ffffffffc0200b24:	e45e                	sd	s7,8(sp)
    remove_free_block(blk, o);
ffffffffc0200b26:	85a2                	mv	a1,s0
    struct Page *blk = le2page(le, page_link);
ffffffffc0200b28:	fe848a13          	addi	s4,s1,-24
ffffffffc0200b2c:	8baa                	mv	s7,a0
    remove_free_block(blk, o);
ffffffffc0200b2e:	8552                	mv	a0,s4
ffffffffc0200b30:	e85a                	sd	s6,16(sp)
ffffffffc0200b32:	f84a                	sd	s2,48(sp)
ffffffffc0200b34:	ec56                	sd	s5,24(sp)
    struct Page *right = base + half;
ffffffffc0200b36:	02800b13          	li	s6,40
    remove_free_block(blk, o);
ffffffffc0200b3a:	cc3ff0ef          	jal	ffffffffc02007fc <remove_free_block>
    while (o > targ) {
ffffffffc0200b3e:	0489f763          	bgeu	s3,s0,ffffffffc0200b8c <buddy_alloc_pages+0xc0>
    assert(order > 0 && order <= MAX_ORDER);
ffffffffc0200b42:	8aa2                	mv	s5,s0
ffffffffc0200b44:	147d                	addi	s0,s0,-1
    struct Page *right = base + half;
ffffffffc0200b46:	008b1933          	sll	s2,s6,s0
ffffffffc0200b4a:	9952                	add	s2,s2,s4
    SetPageProperty(right);
ffffffffc0200b4c:	00893783          	ld	a5,8(s2)
    insert_free_block(right, order - 1);
ffffffffc0200b50:	854a                	mv	a0,s2
ffffffffc0200b52:	85a2                	mv	a1,s0
    SetPageProperty(right);
ffffffffc0200b54:	0027e793          	ori	a5,a5,2
ffffffffc0200b58:	00f93423          	sd	a5,8(s2)
    right->property = order - 1;
ffffffffc0200b5c:	00892823          	sw	s0,16(s2)
    insert_free_block(right, order - 1);
ffffffffc0200b60:	affff0ef          	jal	ffffffffc020065e <insert_free_block>
    SetPageProperty(base);
ffffffffc0200b64:	ff04b783          	ld	a5,-16(s1)
    base->property = order - 1;
ffffffffc0200b68:	fe84ac23          	sw	s0,-8(s1)
    cprintf("[BUDDY] Split: order=%lu -> %lu (left=%p right=%p)\n",
ffffffffc0200b6c:	874a                	mv	a4,s2
    SetPageProperty(base);
ffffffffc0200b6e:	0027e793          	ori	a5,a5,2
ffffffffc0200b72:	fef4b823          	sd	a5,-16(s1)
    cprintf("[BUDDY] Split: order=%lu -> %lu (left=%p right=%p)\n",
ffffffffc0200b76:	85d6                	mv	a1,s5
ffffffffc0200b78:	86d2                	mv	a3,s4
ffffffffc0200b7a:	8622                	mv	a2,s0
ffffffffc0200b7c:	00001517          	auipc	a0,0x1
ffffffffc0200b80:	bfc50513          	addi	a0,a0,-1028 # ffffffffc0201778 <etext+0x500>
ffffffffc0200b84:	dc4ff0ef          	jal	ffffffffc0200148 <cprintf>
    while (o > targ) {
ffffffffc0200b88:	fa89ede3          	bltu	s3,s0,ffffffffc0200b42 <buddy_alloc_pages+0x76>
    for (size_t i = 0; i < alloc_sz; i++) {
ffffffffc0200b8c:	02800693          	li	a3,40
ffffffffc0200b90:	013696b3          	sll	a3,a3,s3
ffffffffc0200b94:	87a6                	mv	a5,s1
ffffffffc0200b96:	96a6                	add	a3,a3,s1
        SetPageReserved(pg);
ffffffffc0200b98:	ff07b703          	ld	a4,-16(a5)
ffffffffc0200b9c:	fe07a423          	sw	zero,-24(a5)
    for (size_t i = 0; i < alloc_sz; i++) {
ffffffffc0200ba0:	02878793          	addi	a5,a5,40
        ClearPageProperty(pg);
ffffffffc0200ba4:	9b75                	andi	a4,a4,-3
ffffffffc0200ba6:	00176713          	ori	a4,a4,1
ffffffffc0200baa:	fce7b423          	sd	a4,-56(a5)
    for (size_t i = 0; i < alloc_sz; i++) {
ffffffffc0200bae:	fef695e3          	bne	a3,a5,ffffffffc0200b98 <buddy_alloc_pages+0xcc>
    cprintf("[BUDDY] Alloc: %lu pages (order=%lu) @%p\n", n, targ, blk);
ffffffffc0200bb2:	864e                	mv	a2,s3
ffffffffc0200bb4:	85de                	mv	a1,s7
ffffffffc0200bb6:	86d2                	mv	a3,s4
ffffffffc0200bb8:	00001517          	auipc	a0,0x1
ffffffffc0200bbc:	bf850513          	addi	a0,a0,-1032 # ffffffffc02017b0 <etext+0x538>
ffffffffc0200bc0:	d88ff0ef          	jal	ffffffffc0200148 <cprintf>
    return blk;
ffffffffc0200bc4:	6406                	ld	s0,64(sp)
ffffffffc0200bc6:	74e2                	ld	s1,56(sp)
ffffffffc0200bc8:	7942                	ld	s2,48(sp)
ffffffffc0200bca:	79a2                	ld	s3,40(sp)
ffffffffc0200bcc:	6ae2                	ld	s5,24(sp)
ffffffffc0200bce:	6b42                	ld	s6,16(sp)
ffffffffc0200bd0:	6ba2                	ld	s7,8(sp)
}
ffffffffc0200bd2:	60a6                	ld	ra,72(sp)
ffffffffc0200bd4:	8552                	mv	a0,s4
ffffffffc0200bd6:	7a02                	ld	s4,32(sp)
ffffffffc0200bd8:	6161                	addi	sp,sp,80
ffffffffc0200bda:	8082                	ret
ffffffffc0200bdc:	60a6                	ld	ra,72(sp)
    if (n == 0 || n > ba.nr_free) return NULL;
ffffffffc0200bde:	4a01                	li	s4,0
}
ffffffffc0200be0:	8552                	mv	a0,s4
ffffffffc0200be2:	7a02                	ld	s4,32(sp)
ffffffffc0200be4:	6161                	addi	sp,sp,80
ffffffffc0200be6:	8082                	ret
ffffffffc0200be8:	6406                	ld	s0,64(sp)
ffffffffc0200bea:	60a6                	ld	ra,72(sp)
    if (n == 0 || n > ba.nr_free) return NULL;
ffffffffc0200bec:	4a01                	li	s4,0
ffffffffc0200bee:	79a2                	ld	s3,40(sp)
}
ffffffffc0200bf0:	8552                	mv	a0,s4
ffffffffc0200bf2:	7a02                	ld	s4,32(sp)
ffffffffc0200bf4:	6161                	addi	sp,sp,80
ffffffffc0200bf6:	8082                	ret
ffffffffc0200bf8:	e0a2                	sd	s0,64(sp)
    size_t k = 0, s = 1;
ffffffffc0200bfa:	4981                	li	s3,0
ffffffffc0200bfc:	b711                	j	ffffffffc0200b00 <buddy_alloc_pages+0x34>
ffffffffc0200bfe:	79a2                	ld	s3,40(sp)
    if (n == 0 || n > ba.nr_free) return NULL;
ffffffffc0200c00:	4a01                	li	s4,0
ffffffffc0200c02:	bfc1                	j	ffffffffc0200bd2 <buddy_alloc_pages+0x106>

ffffffffc0200c04 <alloc_pages>:
}

// alloc_pages - call pmm->alloc_pages to allocate a continuous n*PAGESIZE
// memory
struct Page *alloc_pages(size_t n) {
    return pmm_manager->alloc_pages(n);
ffffffffc0200c04:	00004797          	auipc	a5,0x4
ffffffffc0200c08:	5547b783          	ld	a5,1364(a5) # ffffffffc0205158 <pmm_manager>
ffffffffc0200c0c:	6f9c                	ld	a5,24(a5)
ffffffffc0200c0e:	8782                	jr	a5

ffffffffc0200c10 <free_pages>:
}

// free_pages - call pmm->free_pages to free a continuous n*PAGESIZE memory
void free_pages(struct Page *base, size_t n) {
    pmm_manager->free_pages(base, n);
ffffffffc0200c10:	00004797          	auipc	a5,0x4
ffffffffc0200c14:	5487b783          	ld	a5,1352(a5) # ffffffffc0205158 <pmm_manager>
ffffffffc0200c18:	739c                	ld	a5,32(a5)
ffffffffc0200c1a:	8782                	jr	a5

ffffffffc0200c1c <pmm_init>:
    pmm_manager = &buddy_pmm_manager;
ffffffffc0200c1c:	00001797          	auipc	a5,0x1
ffffffffc0200c20:	dfc78793          	addi	a5,a5,-516 # ffffffffc0201a18 <buddy_pmm_manager>
    cprintf("memory management: %s\n", pmm_manager->name);
ffffffffc0200c24:	638c                	ld	a1,0(a5)
        init_memmap(pa2page(mem_begin), (mem_end - mem_begin) / PGSIZE);
    }
}

/* pmm_init - initialize the physical memory management */
void pmm_init(void) {
ffffffffc0200c26:	7139                	addi	sp,sp,-64
ffffffffc0200c28:	fc06                	sd	ra,56(sp)
ffffffffc0200c2a:	f822                	sd	s0,48(sp)
ffffffffc0200c2c:	f426                	sd	s1,40(sp)
ffffffffc0200c2e:	ec4e                	sd	s3,24(sp)
ffffffffc0200c30:	f04a                	sd	s2,32(sp)
    pmm_manager = &buddy_pmm_manager;
ffffffffc0200c32:	00004417          	auipc	s0,0x4
ffffffffc0200c36:	52640413          	addi	s0,s0,1318 # ffffffffc0205158 <pmm_manager>
    cprintf("memory management: %s\n", pmm_manager->name);
ffffffffc0200c3a:	00001517          	auipc	a0,0x1
ffffffffc0200c3e:	bbe50513          	addi	a0,a0,-1090 # ffffffffc02017f8 <etext+0x580>
    pmm_manager = &buddy_pmm_manager;
ffffffffc0200c42:	e01c                	sd	a5,0(s0)
    cprintf("memory management: %s\n", pmm_manager->name);
ffffffffc0200c44:	d04ff0ef          	jal	ffffffffc0200148 <cprintf>
    pmm_manager->init();
ffffffffc0200c48:	601c                	ld	a5,0(s0)
    va_pa_offset = PHYSICAL_MEMORY_OFFSET;
ffffffffc0200c4a:	00004497          	auipc	s1,0x4
ffffffffc0200c4e:	52648493          	addi	s1,s1,1318 # ffffffffc0205170 <va_pa_offset>
    pmm_manager->init();
ffffffffc0200c52:	679c                	ld	a5,8(a5)
ffffffffc0200c54:	9782                	jalr	a5
    va_pa_offset = PHYSICAL_MEMORY_OFFSET;
ffffffffc0200c56:	57f5                	li	a5,-3
ffffffffc0200c58:	07fa                	slli	a5,a5,0x1e
ffffffffc0200c5a:	e09c                	sd	a5,0(s1)
    uint64_t mem_begin = get_memory_base();
ffffffffc0200c5c:	8ffff0ef          	jal	ffffffffc020055a <get_memory_base>
ffffffffc0200c60:	89aa                	mv	s3,a0
    uint64_t mem_size  = get_memory_size();
ffffffffc0200c62:	903ff0ef          	jal	ffffffffc0200564 <get_memory_size>
    if (mem_size == 0) {
ffffffffc0200c66:	14050c63          	beqz	a0,ffffffffc0200dbe <pmm_init+0x1a2>
    uint64_t mem_end   = mem_begin + mem_size;
ffffffffc0200c6a:	00a98933          	add	s2,s3,a0
ffffffffc0200c6e:	e42a                	sd	a0,8(sp)
    cprintf("physcial memory map:\n");
ffffffffc0200c70:	00001517          	auipc	a0,0x1
ffffffffc0200c74:	bd050513          	addi	a0,a0,-1072 # ffffffffc0201840 <etext+0x5c8>
ffffffffc0200c78:	cd0ff0ef          	jal	ffffffffc0200148 <cprintf>
    cprintf("  memory: 0x%016lx, [0x%016lx, 0x%016lx].\n", mem_size, mem_begin,
ffffffffc0200c7c:	65a2                	ld	a1,8(sp)
ffffffffc0200c7e:	864e                	mv	a2,s3
ffffffffc0200c80:	fff90693          	addi	a3,s2,-1
ffffffffc0200c84:	00001517          	auipc	a0,0x1
ffffffffc0200c88:	bd450513          	addi	a0,a0,-1068 # ffffffffc0201858 <etext+0x5e0>
ffffffffc0200c8c:	cbcff0ef          	jal	ffffffffc0200148 <cprintf>
    if (maxpa > KERNTOP) {
ffffffffc0200c90:	c80007b7          	lui	a5,0xc8000
ffffffffc0200c94:	85ca                	mv	a1,s2
ffffffffc0200c96:	0d27e263          	bltu	a5,s2,ffffffffc0200d5a <pmm_init+0x13e>
ffffffffc0200c9a:	77fd                	lui	a5,0xfffff
    pages = (struct Page *)ROUNDUP((void *)end, PGSIZE);
ffffffffc0200c9c:	00005697          	auipc	a3,0x5
ffffffffc0200ca0:	4eb68693          	addi	a3,a3,1259 # ffffffffc0206187 <end+0xfff>
ffffffffc0200ca4:	8efd                	and	a3,a3,a5
    npage = maxpa / PGSIZE;
ffffffffc0200ca6:	81b1                	srli	a1,a1,0xc
    for (size_t i = 0; i < npage - nbase; i++) {
ffffffffc0200ca8:	fff80837          	lui	a6,0xfff80
    npage = maxpa / PGSIZE;
ffffffffc0200cac:	00004797          	auipc	a5,0x4
ffffffffc0200cb0:	4cb7b623          	sd	a1,1228(a5) # ffffffffc0205178 <npage>
    pages = (struct Page *)ROUNDUP((void *)end, PGSIZE);
ffffffffc0200cb4:	00004797          	auipc	a5,0x4
ffffffffc0200cb8:	4cd7b623          	sd	a3,1228(a5) # ffffffffc0205180 <pages>
    for (size_t i = 0; i < npage - nbase; i++) {
ffffffffc0200cbc:	982e                	add	a6,a6,a1
    pages = (struct Page *)ROUNDUP((void *)end, PGSIZE);
ffffffffc0200cbe:	88b6                	mv	a7,a3
    for (size_t i = 0; i < npage - nbase; i++) {
ffffffffc0200cc0:	02080963          	beqz	a6,ffffffffc0200cf2 <pmm_init+0xd6>
ffffffffc0200cc4:	00259613          	slli	a2,a1,0x2
ffffffffc0200cc8:	962e                	add	a2,a2,a1
ffffffffc0200cca:	fec007b7          	lui	a5,0xfec00
ffffffffc0200cce:	97b6                	add	a5,a5,a3
ffffffffc0200cd0:	060e                	slli	a2,a2,0x3
ffffffffc0200cd2:	963e                	add	a2,a2,a5
ffffffffc0200cd4:	87b6                	mv	a5,a3
        SetPageReserved(pages + i);
ffffffffc0200cd6:	6798                	ld	a4,8(a5)
    for (size_t i = 0; i < npage - nbase; i++) {
ffffffffc0200cd8:	02878793          	addi	a5,a5,40 # fffffffffec00028 <end+0x3e9faea0>
        SetPageReserved(pages + i);
ffffffffc0200cdc:	00176713          	ori	a4,a4,1
ffffffffc0200ce0:	fee7b023          	sd	a4,-32(a5)
    for (size_t i = 0; i < npage - nbase; i++) {
ffffffffc0200ce4:	fec799e3          	bne	a5,a2,ffffffffc0200cd6 <pmm_init+0xba>
    uintptr_t freemem = PADDR((uintptr_t)pages + sizeof(struct Page) * (npage - nbase));
ffffffffc0200ce8:	00281793          	slli	a5,a6,0x2
ffffffffc0200cec:	97c2                	add	a5,a5,a6
ffffffffc0200cee:	078e                	slli	a5,a5,0x3
ffffffffc0200cf0:	96be                	add	a3,a3,a5
ffffffffc0200cf2:	c02007b7          	lui	a5,0xc0200
ffffffffc0200cf6:	0af6e863          	bltu	a3,a5,ffffffffc0200da6 <pmm_init+0x18a>
ffffffffc0200cfa:	6098                	ld	a4,0(s1)
    mem_end = ROUNDDOWN(mem_end, PGSIZE);
ffffffffc0200cfc:	77fd                	lui	a5,0xfffff
ffffffffc0200cfe:	00f97933          	and	s2,s2,a5
    uintptr_t freemem = PADDR((uintptr_t)pages + sizeof(struct Page) * (npage - nbase));
ffffffffc0200d02:	8e99                	sub	a3,a3,a4
    if (freemem < mem_end) {
ffffffffc0200d04:	0526ed63          	bltu	a3,s2,ffffffffc0200d5e <pmm_init+0x142>
    cprintf("satp virtual address: 0x%016lx\nsatp physical address: 0x%016lx\n",
            satp_virtual, satp_physical);
}

static void check_alloc_page(void) {
    pmm_manager->check();
ffffffffc0200d08:	601c                	ld	a5,0(s0)
ffffffffc0200d0a:	7b9c                	ld	a5,48(a5)
ffffffffc0200d0c:	9782                	jalr	a5
    cprintf("check_alloc_page() succeeded!\n");
ffffffffc0200d0e:	00001517          	auipc	a0,0x1
ffffffffc0200d12:	bd250513          	addi	a0,a0,-1070 # ffffffffc02018e0 <etext+0x668>
ffffffffc0200d16:	c32ff0ef          	jal	ffffffffc0200148 <cprintf>
    satp_virtual = (pte_t*)boot_page_table_sv39;
ffffffffc0200d1a:	00003597          	auipc	a1,0x3
ffffffffc0200d1e:	2e658593          	addi	a1,a1,742 # ffffffffc0204000 <boot_page_table_sv39>
ffffffffc0200d22:	00004797          	auipc	a5,0x4
ffffffffc0200d26:	44b7b323          	sd	a1,1094(a5) # ffffffffc0205168 <satp_virtual>
    satp_physical = PADDR(satp_virtual);
ffffffffc0200d2a:	c02007b7          	lui	a5,0xc0200
ffffffffc0200d2e:	0af5e463          	bltu	a1,a5,ffffffffc0200dd6 <pmm_init+0x1ba>
ffffffffc0200d32:	609c                	ld	a5,0(s1)
}
ffffffffc0200d34:	7442                	ld	s0,48(sp)
ffffffffc0200d36:	70e2                	ld	ra,56(sp)
ffffffffc0200d38:	74a2                	ld	s1,40(sp)
ffffffffc0200d3a:	7902                	ld	s2,32(sp)
ffffffffc0200d3c:	69e2                	ld	s3,24(sp)
    satp_physical = PADDR(satp_virtual);
ffffffffc0200d3e:	40f586b3          	sub	a3,a1,a5
ffffffffc0200d42:	00004797          	auipc	a5,0x4
ffffffffc0200d46:	40d7bf23          	sd	a3,1054(a5) # ffffffffc0205160 <satp_physical>
    cprintf("satp virtual address: 0x%016lx\nsatp physical address: 0x%016lx\n",
ffffffffc0200d4a:	00001517          	auipc	a0,0x1
ffffffffc0200d4e:	bb650513          	addi	a0,a0,-1098 # ffffffffc0201900 <etext+0x688>
ffffffffc0200d52:	8636                	mv	a2,a3
}
ffffffffc0200d54:	6121                	addi	sp,sp,64
    cprintf("satp virtual address: 0x%016lx\nsatp physical address: 0x%016lx\n",
ffffffffc0200d56:	bf2ff06f          	j	ffffffffc0200148 <cprintf>
    if (maxpa > KERNTOP) {
ffffffffc0200d5a:	85be                	mv	a1,a5
ffffffffc0200d5c:	bf3d                	j	ffffffffc0200c9a <pmm_init+0x7e>
    mem_begin = ROUNDUP(freemem, PGSIZE);
ffffffffc0200d5e:	6705                	lui	a4,0x1
ffffffffc0200d60:	177d                	addi	a4,a4,-1 # fff <kern_entry-0xffffffffc01ff001>
ffffffffc0200d62:	96ba                	add	a3,a3,a4
ffffffffc0200d64:	8efd                	and	a3,a3,a5
static inline int page_ref_dec(struct Page *page) {
    page->ref -= 1;
    return page->ref;
}
static inline struct Page *pa2page(uintptr_t pa) {
    if (PPN(pa) >= npage) {
ffffffffc0200d66:	00c6d793          	srli	a5,a3,0xc
ffffffffc0200d6a:	02b7f263          	bgeu	a5,a1,ffffffffc0200d8e <pmm_init+0x172>
    pmm_manager->init_memmap(base, n);
ffffffffc0200d6e:	6018                	ld	a4,0(s0)
        panic("pa2page called with invalid pa");
    }
    return &pages[PPN(pa) - nbase];
ffffffffc0200d70:	fff80637          	lui	a2,0xfff80
ffffffffc0200d74:	97b2                	add	a5,a5,a2
ffffffffc0200d76:	00279513          	slli	a0,a5,0x2
ffffffffc0200d7a:	953e                	add	a0,a0,a5
ffffffffc0200d7c:	6b1c                	ld	a5,16(a4)
        init_memmap(pa2page(mem_begin), (mem_end - mem_begin) / PGSIZE);
ffffffffc0200d7e:	40d90933          	sub	s2,s2,a3
ffffffffc0200d82:	050e                	slli	a0,a0,0x3
    pmm_manager->init_memmap(base, n);
ffffffffc0200d84:	00c95593          	srli	a1,s2,0xc
ffffffffc0200d88:	9546                	add	a0,a0,a7
ffffffffc0200d8a:	9782                	jalr	a5
}
ffffffffc0200d8c:	bfb5                	j	ffffffffc0200d08 <pmm_init+0xec>
        panic("pa2page called with invalid pa");
ffffffffc0200d8e:	00001617          	auipc	a2,0x1
ffffffffc0200d92:	b2260613          	addi	a2,a2,-1246 # ffffffffc02018b0 <etext+0x638>
ffffffffc0200d96:	06a00593          	li	a1,106
ffffffffc0200d9a:	00001517          	auipc	a0,0x1
ffffffffc0200d9e:	b3650513          	addi	a0,a0,-1226 # ffffffffc02018d0 <etext+0x658>
ffffffffc0200da2:	c26ff0ef          	jal	ffffffffc02001c8 <__panic>
    uintptr_t freemem = PADDR((uintptr_t)pages + sizeof(struct Page) * (npage - nbase));
ffffffffc0200da6:	00001617          	auipc	a2,0x1
ffffffffc0200daa:	ae260613          	addi	a2,a2,-1310 # ffffffffc0201888 <etext+0x610>
ffffffffc0200dae:	06500593          	li	a1,101
ffffffffc0200db2:	00001517          	auipc	a0,0x1
ffffffffc0200db6:	a7e50513          	addi	a0,a0,-1410 # ffffffffc0201830 <etext+0x5b8>
ffffffffc0200dba:	c0eff0ef          	jal	ffffffffc02001c8 <__panic>
        panic("DTB memory info not available");
ffffffffc0200dbe:	00001617          	auipc	a2,0x1
ffffffffc0200dc2:	a5260613          	addi	a2,a2,-1454 # ffffffffc0201810 <etext+0x598>
ffffffffc0200dc6:	04d00593          	li	a1,77
ffffffffc0200dca:	00001517          	auipc	a0,0x1
ffffffffc0200dce:	a6650513          	addi	a0,a0,-1434 # ffffffffc0201830 <etext+0x5b8>
ffffffffc0200dd2:	bf6ff0ef          	jal	ffffffffc02001c8 <__panic>
    satp_physical = PADDR(satp_virtual);
ffffffffc0200dd6:	86ae                	mv	a3,a1
ffffffffc0200dd8:	00001617          	auipc	a2,0x1
ffffffffc0200ddc:	ab060613          	addi	a2,a2,-1360 # ffffffffc0201888 <etext+0x610>
ffffffffc0200de0:	08000593          	li	a1,128
ffffffffc0200de4:	00001517          	auipc	a0,0x1
ffffffffc0200de8:	a4c50513          	addi	a0,a0,-1460 # ffffffffc0201830 <etext+0x5b8>
ffffffffc0200dec:	bdcff0ef          	jal	ffffffffc02001c8 <__panic>

ffffffffc0200df0 <printnum>:
 * @width:      maximum number of digits, if the actual width is less than @width, use @padc instead
 * @padc:       character that padded on the left if the actual width is less than @width
 * */
static void
printnum(void (*putch)(int, void*), void *putdat,
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc0200df0:	7179                	addi	sp,sp,-48
    unsigned long long result = num;
    unsigned mod = do_div(result, base);
ffffffffc0200df2:	02069813          	slli	a6,a3,0x20
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc0200df6:	f022                	sd	s0,32(sp)
ffffffffc0200df8:	ec26                	sd	s1,24(sp)
ffffffffc0200dfa:	e84a                	sd	s2,16(sp)
ffffffffc0200dfc:	e052                	sd	s4,0(sp)
    unsigned mod = do_div(result, base);
ffffffffc0200dfe:	02085813          	srli	a6,a6,0x20
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc0200e02:	f406                	sd	ra,40(sp)
    unsigned mod = do_div(result, base);
ffffffffc0200e04:	03067a33          	remu	s4,a2,a6
    // first recursively print all preceding (more significant) digits
    if (num >= base) {
        printnum(putch, putdat, result, base, width - 1, padc);
    } else {
        // print any needed pad characters before first digit
        while (-- width > 0)
ffffffffc0200e08:	fff7041b          	addiw	s0,a4,-1
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc0200e0c:	84aa                	mv	s1,a0
ffffffffc0200e0e:	892e                	mv	s2,a1
    if (num >= base) {
ffffffffc0200e10:	03067d63          	bgeu	a2,a6,ffffffffc0200e4a <printnum+0x5a>
ffffffffc0200e14:	e44e                	sd	s3,8(sp)
ffffffffc0200e16:	89be                	mv	s3,a5
        while (-- width > 0)
ffffffffc0200e18:	4785                	li	a5,1
ffffffffc0200e1a:	00e7d763          	bge	a5,a4,ffffffffc0200e28 <printnum+0x38>
            putch(padc, putdat);
ffffffffc0200e1e:	85ca                	mv	a1,s2
ffffffffc0200e20:	854e                	mv	a0,s3
        while (-- width > 0)
ffffffffc0200e22:	347d                	addiw	s0,s0,-1
            putch(padc, putdat);
ffffffffc0200e24:	9482                	jalr	s1
        while (-- width > 0)
ffffffffc0200e26:	fc65                	bnez	s0,ffffffffc0200e1e <printnum+0x2e>
ffffffffc0200e28:	69a2                	ld	s3,8(sp)
    }
    // then print this (the least significant) digit
    putch("0123456789abcdef"[mod], putdat);
ffffffffc0200e2a:	00001797          	auipc	a5,0x1
ffffffffc0200e2e:	b1678793          	addi	a5,a5,-1258 # ffffffffc0201940 <etext+0x6c8>
ffffffffc0200e32:	97d2                	add	a5,a5,s4
}
ffffffffc0200e34:	7402                	ld	s0,32(sp)
    putch("0123456789abcdef"[mod], putdat);
ffffffffc0200e36:	0007c503          	lbu	a0,0(a5)
}
ffffffffc0200e3a:	70a2                	ld	ra,40(sp)
ffffffffc0200e3c:	6a02                	ld	s4,0(sp)
    putch("0123456789abcdef"[mod], putdat);
ffffffffc0200e3e:	85ca                	mv	a1,s2
ffffffffc0200e40:	87a6                	mv	a5,s1
}
ffffffffc0200e42:	6942                	ld	s2,16(sp)
ffffffffc0200e44:	64e2                	ld	s1,24(sp)
ffffffffc0200e46:	6145                	addi	sp,sp,48
    putch("0123456789abcdef"[mod], putdat);
ffffffffc0200e48:	8782                	jr	a5
        printnum(putch, putdat, result, base, width - 1, padc);
ffffffffc0200e4a:	03065633          	divu	a2,a2,a6
ffffffffc0200e4e:	8722                	mv	a4,s0
ffffffffc0200e50:	fa1ff0ef          	jal	ffffffffc0200df0 <printnum>
ffffffffc0200e54:	bfd9                	j	ffffffffc0200e2a <printnum+0x3a>

ffffffffc0200e56 <vprintfmt>:
 *
 * Call this function if you are already dealing with a va_list.
 * Or you probably want printfmt() instead.
 * */
void
vprintfmt(void (*putch)(int, void*), void *putdat, const char *fmt, va_list ap) {
ffffffffc0200e56:	7119                	addi	sp,sp,-128
ffffffffc0200e58:	f4a6                	sd	s1,104(sp)
ffffffffc0200e5a:	f0ca                	sd	s2,96(sp)
ffffffffc0200e5c:	ecce                	sd	s3,88(sp)
ffffffffc0200e5e:	e8d2                	sd	s4,80(sp)
ffffffffc0200e60:	e4d6                	sd	s5,72(sp)
ffffffffc0200e62:	e0da                	sd	s6,64(sp)
ffffffffc0200e64:	f862                	sd	s8,48(sp)
ffffffffc0200e66:	fc86                	sd	ra,120(sp)
ffffffffc0200e68:	f8a2                	sd	s0,112(sp)
ffffffffc0200e6a:	fc5e                	sd	s7,56(sp)
ffffffffc0200e6c:	f466                	sd	s9,40(sp)
ffffffffc0200e6e:	f06a                	sd	s10,32(sp)
ffffffffc0200e70:	ec6e                	sd	s11,24(sp)
ffffffffc0200e72:	84aa                	mv	s1,a0
ffffffffc0200e74:	8c32                	mv	s8,a2
ffffffffc0200e76:	8a36                	mv	s4,a3
ffffffffc0200e78:	892e                	mv	s2,a1
    register int ch, err;
    unsigned long long num;
    int base, width, precision, lflag, altflag;

    while (1) {
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc0200e7a:	02500993          	li	s3,37
        char padc = ' ';
        width = precision = -1;
        lflag = altflag = 0;

    reswitch:
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0200e7e:	05500b13          	li	s6,85
ffffffffc0200e82:	00001a97          	auipc	s5,0x1
ffffffffc0200e86:	bcea8a93          	addi	s5,s5,-1074 # ffffffffc0201a50 <buddy_pmm_manager+0x38>
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc0200e8a:	000c4503          	lbu	a0,0(s8)
ffffffffc0200e8e:	001c0413          	addi	s0,s8,1
ffffffffc0200e92:	01350a63          	beq	a0,s3,ffffffffc0200ea6 <vprintfmt+0x50>
            if (ch == '\0') {
ffffffffc0200e96:	cd0d                	beqz	a0,ffffffffc0200ed0 <vprintfmt+0x7a>
            putch(ch, putdat);
ffffffffc0200e98:	85ca                	mv	a1,s2
ffffffffc0200e9a:	9482                	jalr	s1
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc0200e9c:	00044503          	lbu	a0,0(s0)
ffffffffc0200ea0:	0405                	addi	s0,s0,1
ffffffffc0200ea2:	ff351ae3          	bne	a0,s3,ffffffffc0200e96 <vprintfmt+0x40>
        width = precision = -1;
ffffffffc0200ea6:	5cfd                	li	s9,-1
ffffffffc0200ea8:	8d66                	mv	s10,s9
        char padc = ' ';
ffffffffc0200eaa:	02000d93          	li	s11,32
        lflag = altflag = 0;
ffffffffc0200eae:	4b81                	li	s7,0
ffffffffc0200eb0:	4781                	li	a5,0
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0200eb2:	00044683          	lbu	a3,0(s0)
ffffffffc0200eb6:	00140c13          	addi	s8,s0,1
ffffffffc0200eba:	fdd6859b          	addiw	a1,a3,-35
ffffffffc0200ebe:	0ff5f593          	zext.b	a1,a1
ffffffffc0200ec2:	02bb6663          	bltu	s6,a1,ffffffffc0200eee <vprintfmt+0x98>
ffffffffc0200ec6:	058a                	slli	a1,a1,0x2
ffffffffc0200ec8:	95d6                	add	a1,a1,s5
ffffffffc0200eca:	4198                	lw	a4,0(a1)
ffffffffc0200ecc:	9756                	add	a4,a4,s5
ffffffffc0200ece:	8702                	jr	a4
            for (fmt --; fmt[-1] != '%'; fmt --)
                /* do nothing */;
            break;
        }
    }
}
ffffffffc0200ed0:	70e6                	ld	ra,120(sp)
ffffffffc0200ed2:	7446                	ld	s0,112(sp)
ffffffffc0200ed4:	74a6                	ld	s1,104(sp)
ffffffffc0200ed6:	7906                	ld	s2,96(sp)
ffffffffc0200ed8:	69e6                	ld	s3,88(sp)
ffffffffc0200eda:	6a46                	ld	s4,80(sp)
ffffffffc0200edc:	6aa6                	ld	s5,72(sp)
ffffffffc0200ede:	6b06                	ld	s6,64(sp)
ffffffffc0200ee0:	7be2                	ld	s7,56(sp)
ffffffffc0200ee2:	7c42                	ld	s8,48(sp)
ffffffffc0200ee4:	7ca2                	ld	s9,40(sp)
ffffffffc0200ee6:	7d02                	ld	s10,32(sp)
ffffffffc0200ee8:	6de2                	ld	s11,24(sp)
ffffffffc0200eea:	6109                	addi	sp,sp,128
ffffffffc0200eec:	8082                	ret
            putch('%', putdat);
ffffffffc0200eee:	85ca                	mv	a1,s2
ffffffffc0200ef0:	02500513          	li	a0,37
ffffffffc0200ef4:	9482                	jalr	s1
            for (fmt --; fmt[-1] != '%'; fmt --)
ffffffffc0200ef6:	fff44783          	lbu	a5,-1(s0)
ffffffffc0200efa:	02500713          	li	a4,37
ffffffffc0200efe:	8c22                	mv	s8,s0
ffffffffc0200f00:	f8e785e3          	beq	a5,a4,ffffffffc0200e8a <vprintfmt+0x34>
ffffffffc0200f04:	ffec4783          	lbu	a5,-2(s8)
ffffffffc0200f08:	1c7d                	addi	s8,s8,-1
ffffffffc0200f0a:	fee79de3          	bne	a5,a4,ffffffffc0200f04 <vprintfmt+0xae>
ffffffffc0200f0e:	bfb5                	j	ffffffffc0200e8a <vprintfmt+0x34>
                ch = *fmt;
ffffffffc0200f10:	00144603          	lbu	a2,1(s0)
                if (ch < '0' || ch > '9') {
ffffffffc0200f14:	4525                	li	a0,9
                precision = precision * 10 + ch - '0';
ffffffffc0200f16:	fd068c9b          	addiw	s9,a3,-48
                if (ch < '0' || ch > '9') {
ffffffffc0200f1a:	fd06071b          	addiw	a4,a2,-48
ffffffffc0200f1e:	24e56a63          	bltu	a0,a4,ffffffffc0201172 <vprintfmt+0x31c>
                ch = *fmt;
ffffffffc0200f22:	2601                	sext.w	a2,a2
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0200f24:	8462                	mv	s0,s8
                precision = precision * 10 + ch - '0';
ffffffffc0200f26:	002c971b          	slliw	a4,s9,0x2
                ch = *fmt;
ffffffffc0200f2a:	00144683          	lbu	a3,1(s0)
                precision = precision * 10 + ch - '0';
ffffffffc0200f2e:	0197073b          	addw	a4,a4,s9
ffffffffc0200f32:	0017171b          	slliw	a4,a4,0x1
ffffffffc0200f36:	9f31                	addw	a4,a4,a2
                if (ch < '0' || ch > '9') {
ffffffffc0200f38:	fd06859b          	addiw	a1,a3,-48
            for (precision = 0; ; ++ fmt) {
ffffffffc0200f3c:	0405                	addi	s0,s0,1
                precision = precision * 10 + ch - '0';
ffffffffc0200f3e:	fd070c9b          	addiw	s9,a4,-48
                ch = *fmt;
ffffffffc0200f42:	0006861b          	sext.w	a2,a3
                if (ch < '0' || ch > '9') {
ffffffffc0200f46:	feb570e3          	bgeu	a0,a1,ffffffffc0200f26 <vprintfmt+0xd0>
            if (width < 0)
ffffffffc0200f4a:	f60d54e3          	bgez	s10,ffffffffc0200eb2 <vprintfmt+0x5c>
                width = precision, precision = -1;
ffffffffc0200f4e:	8d66                	mv	s10,s9
ffffffffc0200f50:	5cfd                	li	s9,-1
ffffffffc0200f52:	b785                	j	ffffffffc0200eb2 <vprintfmt+0x5c>
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0200f54:	8db6                	mv	s11,a3
ffffffffc0200f56:	8462                	mv	s0,s8
ffffffffc0200f58:	bfa9                	j	ffffffffc0200eb2 <vprintfmt+0x5c>
ffffffffc0200f5a:	8462                	mv	s0,s8
            altflag = 1;
ffffffffc0200f5c:	4b85                	li	s7,1
            goto reswitch;
ffffffffc0200f5e:	bf91                	j	ffffffffc0200eb2 <vprintfmt+0x5c>
    if (lflag >= 2) {
ffffffffc0200f60:	4705                	li	a4,1
            precision = va_arg(ap, int);
ffffffffc0200f62:	008a0593          	addi	a1,s4,8
    if (lflag >= 2) {
ffffffffc0200f66:	00f74463          	blt	a4,a5,ffffffffc0200f6e <vprintfmt+0x118>
    else if (lflag) {
ffffffffc0200f6a:	1a078763          	beqz	a5,ffffffffc0201118 <vprintfmt+0x2c2>
        return va_arg(*ap, unsigned long);
ffffffffc0200f6e:	000a3603          	ld	a2,0(s4)
ffffffffc0200f72:	46c1                	li	a3,16
ffffffffc0200f74:	8a2e                	mv	s4,a1
            printnum(putch, putdat, num, base, width, padc);
ffffffffc0200f76:	000d879b          	sext.w	a5,s11
ffffffffc0200f7a:	876a                	mv	a4,s10
ffffffffc0200f7c:	85ca                	mv	a1,s2
ffffffffc0200f7e:	8526                	mv	a0,s1
ffffffffc0200f80:	e71ff0ef          	jal	ffffffffc0200df0 <printnum>
            break;
ffffffffc0200f84:	b719                	j	ffffffffc0200e8a <vprintfmt+0x34>
            putch(va_arg(ap, int), putdat);
ffffffffc0200f86:	000a2503          	lw	a0,0(s4)
ffffffffc0200f8a:	85ca                	mv	a1,s2
ffffffffc0200f8c:	0a21                	addi	s4,s4,8
ffffffffc0200f8e:	9482                	jalr	s1
            break;
ffffffffc0200f90:	bded                	j	ffffffffc0200e8a <vprintfmt+0x34>
    if (lflag >= 2) {
ffffffffc0200f92:	4705                	li	a4,1
            precision = va_arg(ap, int);
ffffffffc0200f94:	008a0593          	addi	a1,s4,8
    if (lflag >= 2) {
ffffffffc0200f98:	00f74463          	blt	a4,a5,ffffffffc0200fa0 <vprintfmt+0x14a>
    else if (lflag) {
ffffffffc0200f9c:	16078963          	beqz	a5,ffffffffc020110e <vprintfmt+0x2b8>
        return va_arg(*ap, unsigned long);
ffffffffc0200fa0:	000a3603          	ld	a2,0(s4)
ffffffffc0200fa4:	46a9                	li	a3,10
ffffffffc0200fa6:	8a2e                	mv	s4,a1
ffffffffc0200fa8:	b7f9                	j	ffffffffc0200f76 <vprintfmt+0x120>
            putch('0', putdat);
ffffffffc0200faa:	85ca                	mv	a1,s2
ffffffffc0200fac:	03000513          	li	a0,48
ffffffffc0200fb0:	9482                	jalr	s1
            putch('x', putdat);
ffffffffc0200fb2:	85ca                	mv	a1,s2
ffffffffc0200fb4:	07800513          	li	a0,120
ffffffffc0200fb8:	9482                	jalr	s1
            num = (unsigned long long)(uintptr_t)va_arg(ap, void *);
ffffffffc0200fba:	000a3603          	ld	a2,0(s4)
            goto number;
ffffffffc0200fbe:	46c1                	li	a3,16
            num = (unsigned long long)(uintptr_t)va_arg(ap, void *);
ffffffffc0200fc0:	0a21                	addi	s4,s4,8
            goto number;
ffffffffc0200fc2:	bf55                	j	ffffffffc0200f76 <vprintfmt+0x120>
            putch(ch, putdat);
ffffffffc0200fc4:	85ca                	mv	a1,s2
ffffffffc0200fc6:	02500513          	li	a0,37
ffffffffc0200fca:	9482                	jalr	s1
            break;
ffffffffc0200fcc:	bd7d                	j	ffffffffc0200e8a <vprintfmt+0x34>
            precision = va_arg(ap, int);
ffffffffc0200fce:	000a2c83          	lw	s9,0(s4)
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0200fd2:	8462                	mv	s0,s8
            precision = va_arg(ap, int);
ffffffffc0200fd4:	0a21                	addi	s4,s4,8
            goto process_precision;
ffffffffc0200fd6:	bf95                	j	ffffffffc0200f4a <vprintfmt+0xf4>
    if (lflag >= 2) {
ffffffffc0200fd8:	4705                	li	a4,1
            precision = va_arg(ap, int);
ffffffffc0200fda:	008a0593          	addi	a1,s4,8
    if (lflag >= 2) {
ffffffffc0200fde:	00f74463          	blt	a4,a5,ffffffffc0200fe6 <vprintfmt+0x190>
    else if (lflag) {
ffffffffc0200fe2:	12078163          	beqz	a5,ffffffffc0201104 <vprintfmt+0x2ae>
        return va_arg(*ap, unsigned long);
ffffffffc0200fe6:	000a3603          	ld	a2,0(s4)
ffffffffc0200fea:	46a1                	li	a3,8
ffffffffc0200fec:	8a2e                	mv	s4,a1
ffffffffc0200fee:	b761                	j	ffffffffc0200f76 <vprintfmt+0x120>
            if (width < 0)
ffffffffc0200ff0:	876a                	mv	a4,s10
ffffffffc0200ff2:	000d5363          	bgez	s10,ffffffffc0200ff8 <vprintfmt+0x1a2>
ffffffffc0200ff6:	4701                	li	a4,0
ffffffffc0200ff8:	00070d1b          	sext.w	s10,a4
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0200ffc:	8462                	mv	s0,s8
            goto reswitch;
ffffffffc0200ffe:	bd55                	j	ffffffffc0200eb2 <vprintfmt+0x5c>
            if (width > 0 && padc != '-') {
ffffffffc0201000:	000d841b          	sext.w	s0,s11
ffffffffc0201004:	fd340793          	addi	a5,s0,-45
ffffffffc0201008:	00f037b3          	snez	a5,a5
ffffffffc020100c:	01a02733          	sgtz	a4,s10
            if ((p = va_arg(ap, char *)) == NULL) {
ffffffffc0201010:	000a3d83          	ld	s11,0(s4)
            if (width > 0 && padc != '-') {
ffffffffc0201014:	8f7d                	and	a4,a4,a5
            if ((p = va_arg(ap, char *)) == NULL) {
ffffffffc0201016:	008a0793          	addi	a5,s4,8
ffffffffc020101a:	e43e                	sd	a5,8(sp)
ffffffffc020101c:	100d8c63          	beqz	s11,ffffffffc0201134 <vprintfmt+0x2de>
            if (width > 0 && padc != '-') {
ffffffffc0201020:	12071363          	bnez	a4,ffffffffc0201146 <vprintfmt+0x2f0>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0201024:	000dc783          	lbu	a5,0(s11)
ffffffffc0201028:	0007851b          	sext.w	a0,a5
ffffffffc020102c:	c78d                	beqz	a5,ffffffffc0201056 <vprintfmt+0x200>
ffffffffc020102e:	0d85                	addi	s11,s11,1
ffffffffc0201030:	547d                	li	s0,-1
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc0201032:	05e00a13          	li	s4,94
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0201036:	000cc563          	bltz	s9,ffffffffc0201040 <vprintfmt+0x1ea>
ffffffffc020103a:	3cfd                	addiw	s9,s9,-1
ffffffffc020103c:	008c8d63          	beq	s9,s0,ffffffffc0201056 <vprintfmt+0x200>
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc0201040:	020b9663          	bnez	s7,ffffffffc020106c <vprintfmt+0x216>
                    putch(ch, putdat);
ffffffffc0201044:	85ca                	mv	a1,s2
ffffffffc0201046:	9482                	jalr	s1
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0201048:	000dc783          	lbu	a5,0(s11)
ffffffffc020104c:	0d85                	addi	s11,s11,1
ffffffffc020104e:	3d7d                	addiw	s10,s10,-1
ffffffffc0201050:	0007851b          	sext.w	a0,a5
ffffffffc0201054:	f3ed                	bnez	a5,ffffffffc0201036 <vprintfmt+0x1e0>
            for (; width > 0; width --) {
ffffffffc0201056:	01a05963          	blez	s10,ffffffffc0201068 <vprintfmt+0x212>
                putch(' ', putdat);
ffffffffc020105a:	85ca                	mv	a1,s2
ffffffffc020105c:	02000513          	li	a0,32
            for (; width > 0; width --) {
ffffffffc0201060:	3d7d                	addiw	s10,s10,-1
                putch(' ', putdat);
ffffffffc0201062:	9482                	jalr	s1
            for (; width > 0; width --) {
ffffffffc0201064:	fe0d1be3          	bnez	s10,ffffffffc020105a <vprintfmt+0x204>
            if ((p = va_arg(ap, char *)) == NULL) {
ffffffffc0201068:	6a22                	ld	s4,8(sp)
ffffffffc020106a:	b505                	j	ffffffffc0200e8a <vprintfmt+0x34>
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc020106c:	3781                	addiw	a5,a5,-32
ffffffffc020106e:	fcfa7be3          	bgeu	s4,a5,ffffffffc0201044 <vprintfmt+0x1ee>
                    putch('?', putdat);
ffffffffc0201072:	03f00513          	li	a0,63
ffffffffc0201076:	85ca                	mv	a1,s2
ffffffffc0201078:	9482                	jalr	s1
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc020107a:	000dc783          	lbu	a5,0(s11)
ffffffffc020107e:	0d85                	addi	s11,s11,1
ffffffffc0201080:	3d7d                	addiw	s10,s10,-1
ffffffffc0201082:	0007851b          	sext.w	a0,a5
ffffffffc0201086:	dbe1                	beqz	a5,ffffffffc0201056 <vprintfmt+0x200>
ffffffffc0201088:	fa0cd9e3          	bgez	s9,ffffffffc020103a <vprintfmt+0x1e4>
ffffffffc020108c:	b7c5                	j	ffffffffc020106c <vprintfmt+0x216>
            if (err < 0) {
ffffffffc020108e:	000a2783          	lw	a5,0(s4)
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
ffffffffc0201092:	4619                	li	a2,6
            err = va_arg(ap, int);
ffffffffc0201094:	0a21                	addi	s4,s4,8
            if (err < 0) {
ffffffffc0201096:	41f7d71b          	sraiw	a4,a5,0x1f
ffffffffc020109a:	8fb9                	xor	a5,a5,a4
ffffffffc020109c:	40e786bb          	subw	a3,a5,a4
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
ffffffffc02010a0:	02d64563          	blt	a2,a3,ffffffffc02010ca <vprintfmt+0x274>
ffffffffc02010a4:	00001797          	auipc	a5,0x1
ffffffffc02010a8:	b0478793          	addi	a5,a5,-1276 # ffffffffc0201ba8 <error_string>
ffffffffc02010ac:	00369713          	slli	a4,a3,0x3
ffffffffc02010b0:	97ba                	add	a5,a5,a4
ffffffffc02010b2:	639c                	ld	a5,0(a5)
ffffffffc02010b4:	cb99                	beqz	a5,ffffffffc02010ca <vprintfmt+0x274>
                printfmt(putch, putdat, "%s", p);
ffffffffc02010b6:	86be                	mv	a3,a5
ffffffffc02010b8:	00001617          	auipc	a2,0x1
ffffffffc02010bc:	8b860613          	addi	a2,a2,-1864 # ffffffffc0201970 <etext+0x6f8>
ffffffffc02010c0:	85ca                	mv	a1,s2
ffffffffc02010c2:	8526                	mv	a0,s1
ffffffffc02010c4:	0d8000ef          	jal	ffffffffc020119c <printfmt>
ffffffffc02010c8:	b3c9                	j	ffffffffc0200e8a <vprintfmt+0x34>
                printfmt(putch, putdat, "error %d", err);
ffffffffc02010ca:	00001617          	auipc	a2,0x1
ffffffffc02010ce:	89660613          	addi	a2,a2,-1898 # ffffffffc0201960 <etext+0x6e8>
ffffffffc02010d2:	85ca                	mv	a1,s2
ffffffffc02010d4:	8526                	mv	a0,s1
ffffffffc02010d6:	0c6000ef          	jal	ffffffffc020119c <printfmt>
ffffffffc02010da:	bb45                	j	ffffffffc0200e8a <vprintfmt+0x34>
    if (lflag >= 2) {
ffffffffc02010dc:	4705                	li	a4,1
            precision = va_arg(ap, int);
ffffffffc02010de:	008a0b93          	addi	s7,s4,8
    if (lflag >= 2) {
ffffffffc02010e2:	00f74363          	blt	a4,a5,ffffffffc02010e8 <vprintfmt+0x292>
    else if (lflag) {
ffffffffc02010e6:	cf81                	beqz	a5,ffffffffc02010fe <vprintfmt+0x2a8>
        return va_arg(*ap, long);
ffffffffc02010e8:	000a3403          	ld	s0,0(s4)
            if ((long long)num < 0) {
ffffffffc02010ec:	02044b63          	bltz	s0,ffffffffc0201122 <vprintfmt+0x2cc>
            num = getint(&ap, lflag);
ffffffffc02010f0:	8622                	mv	a2,s0
ffffffffc02010f2:	8a5e                	mv	s4,s7
ffffffffc02010f4:	46a9                	li	a3,10
ffffffffc02010f6:	b541                	j	ffffffffc0200f76 <vprintfmt+0x120>
            lflag ++;
ffffffffc02010f8:	2785                	addiw	a5,a5,1
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc02010fa:	8462                	mv	s0,s8
            goto reswitch;
ffffffffc02010fc:	bb5d                	j	ffffffffc0200eb2 <vprintfmt+0x5c>
        return va_arg(*ap, int);
ffffffffc02010fe:	000a2403          	lw	s0,0(s4)
ffffffffc0201102:	b7ed                	j	ffffffffc02010ec <vprintfmt+0x296>
        return va_arg(*ap, unsigned int);
ffffffffc0201104:	000a6603          	lwu	a2,0(s4)
ffffffffc0201108:	46a1                	li	a3,8
ffffffffc020110a:	8a2e                	mv	s4,a1
ffffffffc020110c:	b5ad                	j	ffffffffc0200f76 <vprintfmt+0x120>
ffffffffc020110e:	000a6603          	lwu	a2,0(s4)
ffffffffc0201112:	46a9                	li	a3,10
ffffffffc0201114:	8a2e                	mv	s4,a1
ffffffffc0201116:	b585                	j	ffffffffc0200f76 <vprintfmt+0x120>
ffffffffc0201118:	000a6603          	lwu	a2,0(s4)
ffffffffc020111c:	46c1                	li	a3,16
ffffffffc020111e:	8a2e                	mv	s4,a1
ffffffffc0201120:	bd99                	j	ffffffffc0200f76 <vprintfmt+0x120>
                putch('-', putdat);
ffffffffc0201122:	85ca                	mv	a1,s2
ffffffffc0201124:	02d00513          	li	a0,45
ffffffffc0201128:	9482                	jalr	s1
                num = -(long long)num;
ffffffffc020112a:	40800633          	neg	a2,s0
ffffffffc020112e:	8a5e                	mv	s4,s7
ffffffffc0201130:	46a9                	li	a3,10
ffffffffc0201132:	b591                	j	ffffffffc0200f76 <vprintfmt+0x120>
            if (width > 0 && padc != '-') {
ffffffffc0201134:	e329                	bnez	a4,ffffffffc0201176 <vprintfmt+0x320>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0201136:	02800793          	li	a5,40
ffffffffc020113a:	853e                	mv	a0,a5
ffffffffc020113c:	00001d97          	auipc	s11,0x1
ffffffffc0201140:	81dd8d93          	addi	s11,s11,-2019 # ffffffffc0201959 <etext+0x6e1>
ffffffffc0201144:	b5f5                	j	ffffffffc0201030 <vprintfmt+0x1da>
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc0201146:	85e6                	mv	a1,s9
ffffffffc0201148:	856e                	mv	a0,s11
ffffffffc020114a:	0a4000ef          	jal	ffffffffc02011ee <strnlen>
ffffffffc020114e:	40ad0d3b          	subw	s10,s10,a0
ffffffffc0201152:	01a05863          	blez	s10,ffffffffc0201162 <vprintfmt+0x30c>
                    putch(padc, putdat);
ffffffffc0201156:	85ca                	mv	a1,s2
ffffffffc0201158:	8522                	mv	a0,s0
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc020115a:	3d7d                	addiw	s10,s10,-1
                    putch(padc, putdat);
ffffffffc020115c:	9482                	jalr	s1
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc020115e:	fe0d1ce3          	bnez	s10,ffffffffc0201156 <vprintfmt+0x300>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0201162:	000dc783          	lbu	a5,0(s11)
ffffffffc0201166:	0007851b          	sext.w	a0,a5
ffffffffc020116a:	ec0792e3          	bnez	a5,ffffffffc020102e <vprintfmt+0x1d8>
            if ((p = va_arg(ap, char *)) == NULL) {
ffffffffc020116e:	6a22                	ld	s4,8(sp)
ffffffffc0201170:	bb29                	j	ffffffffc0200e8a <vprintfmt+0x34>
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0201172:	8462                	mv	s0,s8
ffffffffc0201174:	bbd9                	j	ffffffffc0200f4a <vprintfmt+0xf4>
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc0201176:	85e6                	mv	a1,s9
ffffffffc0201178:	00000517          	auipc	a0,0x0
ffffffffc020117c:	7e050513          	addi	a0,a0,2016 # ffffffffc0201958 <etext+0x6e0>
ffffffffc0201180:	06e000ef          	jal	ffffffffc02011ee <strnlen>
ffffffffc0201184:	40ad0d3b          	subw	s10,s10,a0
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0201188:	02800793          	li	a5,40
                p = "(null)";
ffffffffc020118c:	00000d97          	auipc	s11,0x0
ffffffffc0201190:	7ccd8d93          	addi	s11,s11,1996 # ffffffffc0201958 <etext+0x6e0>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0201194:	853e                	mv	a0,a5
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc0201196:	fda040e3          	bgtz	s10,ffffffffc0201156 <vprintfmt+0x300>
ffffffffc020119a:	bd51                	j	ffffffffc020102e <vprintfmt+0x1d8>

ffffffffc020119c <printfmt>:
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
ffffffffc020119c:	715d                	addi	sp,sp,-80
    va_start(ap, fmt);
ffffffffc020119e:	02810313          	addi	t1,sp,40
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
ffffffffc02011a2:	f436                	sd	a3,40(sp)
    vprintfmt(putch, putdat, fmt, ap);
ffffffffc02011a4:	869a                	mv	a3,t1
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
ffffffffc02011a6:	ec06                	sd	ra,24(sp)
ffffffffc02011a8:	f83a                	sd	a4,48(sp)
ffffffffc02011aa:	fc3e                	sd	a5,56(sp)
ffffffffc02011ac:	e0c2                	sd	a6,64(sp)
ffffffffc02011ae:	e4c6                	sd	a7,72(sp)
    va_start(ap, fmt);
ffffffffc02011b0:	e41a                	sd	t1,8(sp)
    vprintfmt(putch, putdat, fmt, ap);
ffffffffc02011b2:	ca5ff0ef          	jal	ffffffffc0200e56 <vprintfmt>
}
ffffffffc02011b6:	60e2                	ld	ra,24(sp)
ffffffffc02011b8:	6161                	addi	sp,sp,80
ffffffffc02011ba:	8082                	ret

ffffffffc02011bc <sbi_console_putchar>:
uint64_t SBI_REMOTE_SFENCE_VMA_ASID = 7;
uint64_t SBI_SHUTDOWN = 8;

uint64_t sbi_call(uint64_t sbi_type, uint64_t arg0, uint64_t arg1, uint64_t arg2) {
    uint64_t ret_val;
    __asm__ volatile (
ffffffffc02011bc:	00004717          	auipc	a4,0x4
ffffffffc02011c0:	e5473703          	ld	a4,-428(a4) # ffffffffc0205010 <SBI_CONSOLE_PUTCHAR>
ffffffffc02011c4:	4781                	li	a5,0
ffffffffc02011c6:	88ba                	mv	a7,a4
ffffffffc02011c8:	852a                	mv	a0,a0
ffffffffc02011ca:	85be                	mv	a1,a5
ffffffffc02011cc:	863e                	mv	a2,a5
ffffffffc02011ce:	00000073          	ecall
ffffffffc02011d2:	87aa                	mv	a5,a0
    return ret_val;
}

void sbi_console_putchar(unsigned char ch) {
    sbi_call(SBI_CONSOLE_PUTCHAR, ch, 0, 0);
}
ffffffffc02011d4:	8082                	ret

ffffffffc02011d6 <strlen>:
 * The strlen() function returns the length of string @s.
 * */
size_t
strlen(const char *s) {
    size_t cnt = 0;
    while (*s ++ != '\0') {
ffffffffc02011d6:	00054783          	lbu	a5,0(a0)
ffffffffc02011da:	cb81                	beqz	a5,ffffffffc02011ea <strlen+0x14>
    size_t cnt = 0;
ffffffffc02011dc:	4781                	li	a5,0
        cnt ++;
ffffffffc02011de:	0785                	addi	a5,a5,1
    while (*s ++ != '\0') {
ffffffffc02011e0:	00f50733          	add	a4,a0,a5
ffffffffc02011e4:	00074703          	lbu	a4,0(a4)
ffffffffc02011e8:	fb7d                	bnez	a4,ffffffffc02011de <strlen+0x8>
    }
    return cnt;
}
ffffffffc02011ea:	853e                	mv	a0,a5
ffffffffc02011ec:	8082                	ret

ffffffffc02011ee <strnlen>:
 * @len if there is no '\0' character among the first @len characters
 * pointed by @s.
 * */
size_t
strnlen(const char *s, size_t len) {
    size_t cnt = 0;
ffffffffc02011ee:	4781                	li	a5,0
    while (cnt < len && *s ++ != '\0') {
ffffffffc02011f0:	e589                	bnez	a1,ffffffffc02011fa <strnlen+0xc>
ffffffffc02011f2:	a811                	j	ffffffffc0201206 <strnlen+0x18>
        cnt ++;
ffffffffc02011f4:	0785                	addi	a5,a5,1
    while (cnt < len && *s ++ != '\0') {
ffffffffc02011f6:	00f58863          	beq	a1,a5,ffffffffc0201206 <strnlen+0x18>
ffffffffc02011fa:	00f50733          	add	a4,a0,a5
ffffffffc02011fe:	00074703          	lbu	a4,0(a4)
ffffffffc0201202:	fb6d                	bnez	a4,ffffffffc02011f4 <strnlen+0x6>
ffffffffc0201204:	85be                	mv	a1,a5
    }
    return cnt;
}
ffffffffc0201206:	852e                	mv	a0,a1
ffffffffc0201208:	8082                	ret

ffffffffc020120a <strcmp>:
int
strcmp(const char *s1, const char *s2) {
#ifdef __HAVE_ARCH_STRCMP
    return __strcmp(s1, s2);
#else
    while (*s1 != '\0' && *s1 == *s2) {
ffffffffc020120a:	00054783          	lbu	a5,0(a0)
ffffffffc020120e:	e791                	bnez	a5,ffffffffc020121a <strcmp+0x10>
ffffffffc0201210:	a01d                	j	ffffffffc0201236 <strcmp+0x2c>
ffffffffc0201212:	00054783          	lbu	a5,0(a0)
ffffffffc0201216:	cb99                	beqz	a5,ffffffffc020122c <strcmp+0x22>
ffffffffc0201218:	0585                	addi	a1,a1,1
ffffffffc020121a:	0005c703          	lbu	a4,0(a1)
        s1 ++, s2 ++;
ffffffffc020121e:	0505                	addi	a0,a0,1
    while (*s1 != '\0' && *s1 == *s2) {
ffffffffc0201220:	fef709e3          	beq	a4,a5,ffffffffc0201212 <strcmp+0x8>
    }
    return (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc0201224:	0007851b          	sext.w	a0,a5
#endif /* __HAVE_ARCH_STRCMP */
}
ffffffffc0201228:	9d19                	subw	a0,a0,a4
ffffffffc020122a:	8082                	ret
    return (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc020122c:	0015c703          	lbu	a4,1(a1)
ffffffffc0201230:	4501                	li	a0,0
}
ffffffffc0201232:	9d19                	subw	a0,a0,a4
ffffffffc0201234:	8082                	ret
    return (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc0201236:	0005c703          	lbu	a4,0(a1)
ffffffffc020123a:	4501                	li	a0,0
ffffffffc020123c:	b7f5                	j	ffffffffc0201228 <strcmp+0x1e>

ffffffffc020123e <strncmp>:
 * the characters differ, until a terminating null-character is reached, or
 * until @n characters match in both strings, whichever happens first.
 * */
int
strncmp(const char *s1, const char *s2, size_t n) {
    while (n > 0 && *s1 != '\0' && *s1 == *s2) {
ffffffffc020123e:	ce01                	beqz	a2,ffffffffc0201256 <strncmp+0x18>
ffffffffc0201240:	00054783          	lbu	a5,0(a0)
        n --, s1 ++, s2 ++;
ffffffffc0201244:	167d                	addi	a2,a2,-1
    while (n > 0 && *s1 != '\0' && *s1 == *s2) {
ffffffffc0201246:	cb91                	beqz	a5,ffffffffc020125a <strncmp+0x1c>
ffffffffc0201248:	0005c703          	lbu	a4,0(a1)
ffffffffc020124c:	00f71763          	bne	a4,a5,ffffffffc020125a <strncmp+0x1c>
        n --, s1 ++, s2 ++;
ffffffffc0201250:	0505                	addi	a0,a0,1
ffffffffc0201252:	0585                	addi	a1,a1,1
    while (n > 0 && *s1 != '\0' && *s1 == *s2) {
ffffffffc0201254:	f675                	bnez	a2,ffffffffc0201240 <strncmp+0x2>
    }
    return (n == 0) ? 0 : (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc0201256:	4501                	li	a0,0
ffffffffc0201258:	8082                	ret
ffffffffc020125a:	00054503          	lbu	a0,0(a0)
ffffffffc020125e:	0005c783          	lbu	a5,0(a1)
ffffffffc0201262:	9d1d                	subw	a0,a0,a5
}
ffffffffc0201264:	8082                	ret

ffffffffc0201266 <memset>:
memset(void *s, char c, size_t n) {
#ifdef __HAVE_ARCH_MEMSET
    return __memset(s, c, n);
#else
    char *p = s;
    while (n -- > 0) {
ffffffffc0201266:	ca01                	beqz	a2,ffffffffc0201276 <memset+0x10>
ffffffffc0201268:	962a                	add	a2,a2,a0
    char *p = s;
ffffffffc020126a:	87aa                	mv	a5,a0
        *p ++ = c;
ffffffffc020126c:	0785                	addi	a5,a5,1
ffffffffc020126e:	feb78fa3          	sb	a1,-1(a5)
    while (n -- > 0) {
ffffffffc0201272:	fef61de3          	bne	a2,a5,ffffffffc020126c <memset+0x6>
    }
    return s;
#endif /* __HAVE_ARCH_MEMSET */
}
ffffffffc0201276:	8082                	ret
