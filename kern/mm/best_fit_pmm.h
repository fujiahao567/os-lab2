#ifndef __KERN_MM_BUDDY_PMM_H__
#define __KERN_MM_BUDDY_PMM_H__

#include <pmm.h>

/* Buddy-system physical memory manager (header).
 *
 * Files produced:
 *  - buddy_pmm.h
 *  - buddy_pmm.c
 *
 * This header simply exposes the pmm_manager object implemented in buddy_pmm.c
 * and can be dropped into kern/mm/ alongside other PMM implementations.
 */

extern const struct pmm_manager buddy_pmm_manager;

#endif /* ! __KERN_MM_BUDDY_PMM_H__ */
