// What reading_mac.m and pages_mac.m share: both run only in the shut-in process that `--read-pictures` starts.
#pragma once
#import <Foundation/Foundation.h>

// Four bytes, the low one first.
static inline void bloodstone_number(uint8_t *at, size_t n) { for (int i = 0; i < 4; i++) at[i] = n >> (8 * i) & 255; }
static inline uint32_t bloodstone_number_at(const uint8_t *at) { return at[0] | at[1] << 8 | at[2] << 16 | (uint32_t)at[3] << 24; }

// Whether a kind of question is about an open PDF.
bool bloodstone_is_about_pages(uint8_t kind);
// The answer to it. `sign` is the answer's first byte.
NSData *bloodstone_answer_pages(uint8_t kind, NSData *asked, uint8_t *sign);
