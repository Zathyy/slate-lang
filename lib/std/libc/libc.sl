[feature(LIBC)]
module std.libc;

extern fn __errno_location() -> *i32;

extern fn printf(fmt: *const u8, ...) -> i32;

extern fn open(path: *const u8, flags: i32, mode: i32) -> i32;
extern fn close(fd: i32) -> i32;
extern fn read(fd: i32, buf: *void, count: i32) -> i32;
extern fn write(fd: i32, buf: *void, count: i32) -> i32;
extern fn lseek(fd: i32, offset: i32, whence: i32) -> i32;

extern fn malloc(size: i32) -> *void;
extern fn realloc(ptr: *void, size: i32) -> *void;
extern fn memcpy(dst: *void, src: *void, len: i32) -> *void;
extern fn memset(dst: *void, value: i32, len: i32) -> *void;
extern fn memcmp(first: *void, second: *void) -> i32;
extern fn free(data: *void);

extern fn abort();
extern fn exit(code: i32);
