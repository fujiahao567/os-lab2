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
extern size_t npage;       /* total number of pages */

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
        cprintf("  Order %2d | size=%4lu pages | free_blocks=%3lu : ",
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
    cprintf("  Total free pages: %lu\n\n", ba.nr_free);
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
