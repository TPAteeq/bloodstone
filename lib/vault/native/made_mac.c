// When a file was made, which Blood has no call for.
#include <stdint.h>
#include <string.h>
#include <sys/stat.h>

// Milliseconds since 1970, or 0 when the disk does not know it.
int64_t bloodstone_vault_made(const uint8_t *path, size_t n) {
    char name[4096];
    struct stat st;
    if (n == 0 || n >= sizeof name) return 0;
    memcpy(name, path, n);
    name[n] = 0;
    if (stat(name, &st) != 0 || st.st_birthtimespec.tv_sec <= 0) return 0;
    return (int64_t)st.st_birthtimespec.tv_sec * 1000 + st.st_birthtimespec.tv_nsec / 1000000;
}
