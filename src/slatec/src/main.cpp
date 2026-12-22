#include "build_context.h"
#include "common/common.h"
#include "common/diagnostics.h"

int main(int argc, char *argv[]) {
    globals::init();
    defer { globals::cleanup(); };

    if (globals::build.error_count > 0) {
        std::fprintf(stderr, "Build failed with %u errors.\n", globals::build.error_count);
        return 1;
    }



    return 0;
}