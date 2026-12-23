module std.core.allocators;

fn align_up(value: usize, align: usize) -> usize
{
	return (value + align - 1) & ~(align - 1);
}

struct Arena
{
    first: *Page;
    current: *Page;
    size: usize;
}

[private]
struct Page
{
    memory: *u8;
    next: *Page;
    capacity: usize;
    used: usize;
}

fn Arena::init(page_size: usize) -> Arena {
	return .{
		.self.size = page_size
	};
}
