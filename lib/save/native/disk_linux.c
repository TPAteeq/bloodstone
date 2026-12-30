// Linux says itself when a disk cannot swap. See disk_mac.c.
#include <errno.h>
#include <stddef.h>
#include <stdint.h>

int32_t bloodstone_disk_swaps(int32_t dir) { (void)dir; return 1; }
int32_t bloodstone_disk_name(int32_t from_dir, const uint8_t *from, size_t n, int32_t to_dir, const uint8_t *to, size_t m) {
    (void)from_dir; (void)from; (void)n; (void)to_dir; (void)to; (void)m;
    return ENOTSUP;
}
int32_t bloodstone_disk_extras(int32_t from, int32_t to) { (void)from; (void)to; return 0; }
