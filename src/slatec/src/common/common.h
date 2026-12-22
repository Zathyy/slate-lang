#pragma once

#include "common/primitives.h"
#include <utility>

template <typename F>
struct ScopeExit {
    F fn;
    // ReSharper disable once CppNonExplicitConvertingConstructor
    ScopeExit(F&& f) : fn(std::move(f)) {}
    ~ScopeExit() { fn(); }

    ScopeExit(const ScopeExit&) = delete;
    ScopeExit& operator=(const ScopeExit&) = delete;
    ScopeExit(ScopeExit&&) = delete;
    ScopeExit& operator=(ScopeExit&&) = delete;
};

#define DEFER_CONCAT_IMPL(x, y) x##y
#define DEFER_CONCAT(x, y) DEFER_CONCAT_IMPL(x, y)

#define defer ScopeExit DEFER_CONCAT(_defer_guard_, __LINE__) = [&]()

typedef u16 FileID;

struct Location
{
    i32 line;
    i32 column;
};

struct Range
{
    Location start;
    Location end;
    FileID file_id;
};
