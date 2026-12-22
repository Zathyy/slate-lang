#include "build_context.h"

namespace globals {
    BuildContext build = {};

    void init() {
        arena::init(&build.permanent_arena, 64 * 1024);

        list::init(build.source_files, &build.permanent_arena);

        build.error_count = 0;
        build.warning_count = 0;
    }

    void cleanup() {
        arena::free(&build.permanent_arena);
        build = {};
    }
}