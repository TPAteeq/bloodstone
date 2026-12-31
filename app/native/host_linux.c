// What the app needs from Linux beyond Blood's own window. See host_mac.m for what each function returns.
#include <malloc.h>
#include <stdint.h>
#include <stddef.h>
#include <unistd.h>
#include "turn.h"

// Fixed limits stop the heap from keeping ever larger pieces once a picture was opened.
void bloodstone_heap_keep_small(void) {
    mallopt(M_MMAP_THRESHOLD, 131072);
    mallopt(M_TRIM_THRESHOLD, 131072);
}
void bloodstone_heap_give_back(void) { malloc_trim(0); }

int64_t bloodstone_program_path(uint8_t *into, size_t cap) {
    ssize_t n = readlink("/proc/self/exe", (char *)into, cap);
    return n < 0 || (size_t)n >= cap ? -1 : n;
}
// Linux starts with a folder on the command line, and pastes pictures through wl-paste.
int64_t bloodstone_choose_folder(uint8_t *into, size_t cap) { (void)into; (void)cap; return -1; }
int64_t bloodstone_choose_plugin(uint8_t *into, size_t cap) { (void)into; (void)cap; return -1; }
int64_t bloodstone_is_dark(void) { return -1; }
int64_t bloodstone_copied_png(uint8_t *into, size_t cap) { (void)into; (void)cap; return 0; }
int64_t bloodstone_copied_html(uint8_t *into, size_t cap) { (void)into; (void)cap; return 0; }
// Only a Mac reads text in pictures and has Spotlight.
int64_t bloodstone_read_pictures(void) { return 3; }
// Only a Mac has these.
void bloodstone_mac_ask(const uint8_t *json, size_t n) { (void)json; (void)n; }
int64_t bloodstone_mac_take(uint8_t *into, size_t cap) { (void)into; (void)cap; return 0; }
void bloodstone_desk_listen(void) {}
void bloodstone_desk_serve(void) {}
int64_t bloodstone_play_sound(void) { return 3; }
int64_t bloodstone_make_pdf(void) { return 3; }
int64_t bloodstone_print_pdf(const uint8_t *bytes, size_t n) { (void)bytes; (void)n; return 1; }
// Linux has no such setting that this app reads.
int64_t bloodstone_first_weekday(void) { return 0; }
int64_t bloodstone_end_letters(void) { return 0; }
int64_t bloodstone_spotlight_put(const uint8_t *vault, size_t vault_n, const uint8_t *items, size_t n) { (void)vault; (void)vault_n; (void)items; (void)n; return -1; }
int64_t bloodstone_spotlight_drop(const uint8_t *ids, size_t n) { (void)ids; (void)n; return -1; }
int64_t bloodstone_spotlight_clear(const uint8_t *vault, size_t n) { (void)vault; (void)n; return -1; }
int64_t bloodstone_spotlight_lock(const uint8_t *folder, size_t n) { (void)folder; (void)n; return -1; }
int64_t bloodstone_spotlight_unlock(int64_t f) { (void)f; return -1; }
void bloodstone_spotlight_listen(void) {}
void bloodstone_links_listen(void) {}
int64_t bloodstone_links_take(uint8_t *into, size_t cap) { (void)into; (void)cap; return 0; }
int64_t bloodstone_spotlight_clicked(uint8_t *into, size_t cap) { (void)into; (void)cap; return 0; }
// Only a Mac has the key for quick capture.
int64_t bloodstone_capture_listen(const uint8_t *vault, size_t n) { (void)vault; (void)n; return -1; }
int64_t bloodstone_capture_take(uint8_t *into, size_t cap) { (void)into; (void)cap; return 0; }
void bloodstone_capture_failed(void) {}
// Only a Mac brings dictionaries.
int64_t bloodstone_spell_ask(uint64_t id, const uint8_t *text, size_t n) { (void)id; (void)text; (void)n; return -1; }
int64_t bloodstone_spell_take(uint8_t *into, size_t cap) { (void)into; (void)cap; return 0; }
int64_t bloodstone_spell_guess(const uint8_t *text, size_t n, uint64_t from, uint64_t to, uint8_t *into, size_t cap) { (void)text; (void)n; (void)from; (void)to; (void)into; (void)cap; return -1; }
int64_t bloodstone_spell_word(const uint8_t *word, size_t n, int64_t what) { (void)word; (void)n; (void)what; return -1; }
int64_t bloodstone_choose_import(uint8_t *into, size_t cap) { (void)into; (void)cap; return -1; }
