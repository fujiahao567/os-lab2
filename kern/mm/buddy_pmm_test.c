/*
 * buddy_pmm_test.c - optional additional tests for buddy_pmm.
 *
 * You may compile this as part of kernel tests. It provides a few helper
 * stress tests that exercise splitting and coalescing behaviors.
 *
 * NOTE: This test file depends on the kernel environment (alloc_page/free_page
 * wrappers) and should be integrated into the kernel's test suite.
 */

#include <pmm.h>
#include <stdio.h>
#include <assert.h>

void buddy_pmm_stress_test(void) {
    const int N = 1000;
    struct Page *arr[N];
    /* allocate many single pages */
    for (int i = 0; i < N; i++) {
        arr[i] = alloc_page();
        if (!arr[i]) break;
    }
    /* free every other page to create fragmentation */
    for (int i = 0; i < N; i += 2) {
        if (arr[i]) free_page(arr[i]);
    }
    /* allocate some bigger blocks */
    struct Page *big = alloc_pages(16);
    if (big) free_pages(big, 16);
    /* free remaining pages */
    for (int i = 1; i < N; i += 2) {
        if (arr[i]) free_page(arr[i]);
    }
    /* If we reached here without asserts, the basic stress passed. */
}
