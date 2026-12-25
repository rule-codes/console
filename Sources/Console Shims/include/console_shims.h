#ifndef CONSOLE_SHIMS_H
#define CONSOLE_SHIMS_H

#include <stdio.h>

static inline int console_flush_output(void) { return fflush(stdout); }

static inline size_t console_write_error(const void *bytes, size_t count) { return fwrite(bytes, 1, count, stderr); }

#endif
