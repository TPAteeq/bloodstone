// What a disk can do on a Mac, and what Blood has no call for. The descriptors stay the caller's.
#include <copyfile.h>
#include <errno.h>
#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <sys/attr.h>
#include <sys/stat.h>
#include <unistd.h>

// Whether the disk with this folder can swap two files. FAT ignores the wish and replaces one, so trying it tells nothing.
int32_t bloodstone_disk_swaps(int32_t dir) {
    struct attrlist ask = {.bitmapcount = ATTR_BIT_MAP_COUNT, .volattr = ATTR_VOL_INFO | ATTR_VOL_CAPABILITIES};
    struct { uint32_t size; vol_capabilities_attr_t can; } __attribute__((packed, aligned(4))) got;
    memset(&got, 0, sizeof got);
    if (fgetattrlist(dir, &ask, &got, sizeof got, 0) != 0) return 0;
    return (got.can.valid[VOL_CAPABILITIES_INTERFACES] & got.can.capabilities[VOL_CAPABILITIES_INTERFACES] & VOL_CAP_INT_RENAME_SWAP) != 0;
}

static int name_of(const uint8_t *from, size_t n, char *into, size_t cap) {
    if (n == 0 || n >= cap) return 0;
    memcpy(into, from, n);
    into[n] = 0;
    return 1;
}

// Gives a file a new name, and fails when there is one. 0, or the number of the error.
int32_t bloodstone_disk_name(int32_t from_dir, const uint8_t *from, size_t n, int32_t to_dir, const uint8_t *to, size_t m) {
    char old[1024], new[1024];
    if (!name_of(from, n, old, sizeof old) || !name_of(to, m, new, sizeof new)) return EINVAL;
    return renameatx_np(from_dir, old, to_dir, new, RENAME_EXCL) == 0 ? 0 : errno;
}

// Finder's tags and the like, and the day the file was made. What cannot be kept is left out.
int32_t bloodstone_disk_extras(int32_t from, int32_t to) {
    int32_t done = fcopyfile(from, to, NULL, COPYFILE_XATTR);
    struct stat st;
    if (fstat(from, &st) != 0) return -1;
    struct attrlist set = {.bitmapcount = ATTR_BIT_MAP_COUNT, .commonattr = ATTR_CMN_CRTIME};
    struct timespec born = st.st_birthtimespec;
    if (fsetattrlist(to, &set, &born, sizeof born, 0) != 0) return -1;
    return done;
}
