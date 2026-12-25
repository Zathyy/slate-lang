module slate::sema::lookup;

import slate::core;

import llvm;

fn Lookup* new(CompilerContext* context, Allocator alloc)
{
	Lookup* lookup = alloc::new(alloc, Lookup);

	lookup.types.init(alloc);
	lookup.alloc = alloc;
	lookup.target = context.target;
	lookup.context = context.llvm_context;

	init_builtin_types(lookup);

	return lookup;
}

fn Type* register_type(Lookup* lookup, Allocator alloc, String name, Node* node)
{
	Type* type = alloc::new(alloc, Type);

	type.name = name;
	type.data.decl = node;
	type.status = UNRESOLVED;

	lookup.types.set(name, type);

	return type;
}

fn void register_builtin(Lookup* lookup, String name,
	TypeKind kind, BitSizes bits, char bytes, LLVMTypeRef llvm_ref)
{
	Type* type = alloc::new(lookup.alloc, Type);
	type.name = name;
	type.kind = kind;
	type.status = RESOLVED;

	type.data.builtin.bitsize = bits.ordinal;
	type.data.builtin.bytesize = bytes;

	lookup.builtin_types.set(name, type);
}

fn void init_builtin_types(Lookup* lookup)
{
	char psize = arch::ptr_size(lookup.target.arch);
	BitSizes pbits = arch::is_64bit(lookup.target.arch) ? BITS64 : BITS32;

	LLVMTypeRef ptr_type = arch::is_64bit(lookup.target.arch) ? llvm::int_64_type() : llvm::int_32_type();

	register_builtin(lookup, "void", TYPE_VOID, BIT1, 1, llvm::void_type());
	register_builtin(lookup, "bool", TYPE_BOOL, BITS8, 1, llvm::int_8_type());

	register_builtin(lookup, "i8", TYPE_I8, BITS8, 1, llvm::int_8_type());
	register_builtin(lookup, "u8", TYPE_U8, BITS8, 1, llvm::int_8_type());

	register_builtin(lookup, "i16", TYPE_I16, BITS16, 2, llvm::int_16_type());
	register_builtin(lookup, "u16", TYPE_U16, BITS16, 2, llvm::int_16_type());

	register_builtin(lookup, "i32", TYPE_I32, BITS32, 4, llvm::int_32_type());
	register_builtin(lookup, "u32", TYPE_U32, BITS32, 4, llvm::int_32_type());

	register_builtin(lookup, "i64", TYPE_I64, BITS64, 8, llvm::int_64_type());
	register_builtin(lookup, "u64", TYPE_U64, BITS64, 8, llvm::int_64_type());

	register_builtin(lookup, "f32", TYPE_F32, BITS32, 4, llvm::float_type());
	register_builtin(lookup, "f64", TYPE_F64, BITS64, 4, llvm::double_type());

	register_builtin(lookup, "usize", TYPE_USIZE, pbits, psize, ptr_type);

	register_builtin(lookup, "iptr", TYPE_IPTR, pbits, psize, ptr_type);
	register_builtin(lookup, "uptr", TYPE_UPTR, pbits, psize, ptr_type);

	LLVMTypeRef any_type = llvm::struct_create_named(lookup.context, "any");
	llvm::struct_set_body(any_type, (LLVMTypeRef[]){
		llvm::pointer_type(llvm::int_8_type(), 0),
		llvm::pointer_type(llvm::int_8_type(), 0)
	}, 2, llvm::FALSE);

	BitSizes any_bits = arch::is_64bit(lookup.target.arch) ? BITS128 : BITS64;
	register_builtin(lookup, "any", TYPE_ANY, any_bits, psize * 2, any_type);
}
