module slate::sema;

import slate::core;

import llvm;

fn Type* get_builtin_type(SemaContext* ctx, String name)
{
	return ctx.context.lookup.builtin_types.get(name) ?? null;
}

fn Type* get_pointer_type(SemaContext* ctx, Type* elem)
{
	if (elem == null) return null;

	Lookup* lookup = ctx.context.lookup;

	void* key = (void*)elem;
	if (lookup.pointer_cache.has_key(key))
	{
		return lookup.pointer_cache.get(key)!!;
	}

	Type* ptr = alloc::new(lookup.alloc, Type);
	ptr.kind = TYPE_POINTER;
	ptr.status = RESOLVED;
	ptr.name = "";
	ptr.data.ptr = elem;
	ptr.canonical = ptr;

	bool is_64 = arch::is_64bit(lookup.target.arch);
	ptr.size = is_64 ? 8 : 4;
	ptr.alignment = ptr.size;
	ptr.llvm_type = llvm::pointer_type(elem.llvm_type != null ? elem.llvm_type : llvm::int_8_type(), 0);

	lookup.pointer_cache.set(key, ptr);
	return ptr;
}

fn bool resolve_type_identifier(SemaContext* ctx, TypeInfo* info)
{
	//if (descriptor.unresolved.name.text == )

	//

	return false;
}

fn bool resolve_type(SemaContext* ctx, TypeInfo* info)
{
	if (info == null) return false;

	if (info.status == RESOLVED)
	{
		return true;
	}

	// Cycle guard
	if (info.status == RESOLVING)
	{
		switch (info.type_kind)
		{
			case TYPE_IDENTIFIER:
				diagnostics::error(ctx.context, info.range, "Circular dependency resolving '%s'", info.unresolved.name.text);
			default:
				diagnostics::error(ctx.context, info.range, "Circular dependency resolving type");
		}
	}

	info.status = RESOLVING;

	switch (info.type_kind)
	{
		case TYPE_IDENTIFIER:
			if (!resolve_type_identifier(ctx, info))
			{

			}
		default:
	}

	return true;
}
