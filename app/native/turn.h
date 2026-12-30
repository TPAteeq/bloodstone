// A lock on a file that only this app uses, for one running copy at a time. The system takes it away when the program ends.
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <string.h>
#include <sys/file.h>
#include <unistd.h>

// Returns what to unlock, -1 while another copy has it, or -2 when the file cannot be opened.
int64_t bloodstone_turn_lock(const uint8_t *name, size_t n) {
    char path[4096];
    if (n == 0 || n >= sizeof path) return -2;
    memcpy(path, name, n);
    path[n] = 0;
    int f = open(path, O_RDWR | O_CREAT | O_CLOEXEC | O_NOFOLLOW, 0600);
    if (f < 0) return -2;
    if (flock(f, LOCK_EX | LOCK_NB) == 0) return f;
    int why = errno;
    close(f);
    return why == EWOULDBLOCK || why == EINTR ? -1 : -2;
}

int64_t bloodstone_turn_unlock(int64_t f) { return close((int)f); }
