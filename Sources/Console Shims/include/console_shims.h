#ifndef CONSOLE_SHIMS_H
#define CONSOLE_SHIMS_H

#include <stdio.h>

static inline int console_flush_output(void) { return fflush(stdout); }

#endif
