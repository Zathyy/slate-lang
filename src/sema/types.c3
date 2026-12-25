module slate::sema;

import slate::core;
import slate::query;

import llvm;

fn Type* get_builtin_type(SemaContext* ctx, String name) @private
{
	return ctx.context.lookup.builtin_types.get(name) ?? null;
}

fn Type* get_pointer_type(SemaContext* ctx, Type* elem) @private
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

fn Type* get_slice_type(SemaContext* ctx, Type* elem) @private
{
	if (elem == null) return null;

	Lookup* lookup = ctx.context.lookup;
	void* key = (void*)elem;

	if (lookup.slice_cache.has_key(key))
	{
		return lookup.slice_cache.get(key)!!;
	}

	char ptr_size = arch::ptr_size(lookup.target.arch);

	Type* slice = alloc::new(lookup.alloc, Type);
	slice.kind = TYPE_SLICE;
	slice.status = RESOLVED;
	slice.name = "";
	slice.data.slice = elem;
	slice.canonical = slice;

	slice.size = ptr_size * 2;
	slice.alignment = ptr_size;

	LLVMTypeRef len_type = ptr_size == 8 ? llvm::int_64_type() : llvm::int_32_type();
	LLVMTypeRef[*] fields = { llvm::pointer_type(llvm::int_8_type(), 0), len_type };
	slice.llvm_type = llvm::struct_type(fields[..], 2, llvm::FALSE);

	lookup.slice_cache.set(key, slice);
	return slice;
}

fn Type* lookup_type_in_module(SemaContext* ctx, Module* mod, String sym_name) @private
{
	Lookup* lookup = ctx.context.lookup;
	if (!lookup || !mod || sym_name.len == 0) return null;

	String qname = mod::get_qname(tmem, mod, sym_name);
	return lookup.types.get(qname) ?? null;
}

fn bool resolve_type_identifier(SemaContext* ctx, TypeInfo* info) @private
{
	if (info == null || info.unresolved.name == null) return false;

	String raw = info.unresolved.name.text;
	if (!raw) return false;

	if (Type* builtin = get_builtin_type(ctx, raw))
	{
		info.resolved_type = builtin;
		return true;
	}

	Registry* reg = ctx.context.registry;

	// TODO: Resolve path if has
	//if (info.unresolved.path)
	//{
	//
	//
	//	ImportedModule imp;
	//	if (find_import_by_prefix(sec, prefix, &imp))
	//	{
	//		if (Type* ty = lookup_type_in_module(ctx, imp.target, sym_name))
	//		{
	//			info.resolved_type = ty;
	//			return true;
	//		}
	//	}

	//	diagnostics::error(ctx.context, info.range, "Unknown qualified type '%s.%s'", info.unresolved.path, raw);
	//	return false;
	//}

	if (Type* local_ty = lookup_type_in_module(ctx, ctx.transient.mod, raw))
	{
		info.resolved_type = local_ty;
		return true;
	}

	foreach (String def_name : DEFAULT_IMPORTS)
	{
		Module* def_mod = ctx.context.modules.get(def_name) ?? null;
		if (!def_mod) continue;

		if (Type* ty = lookup_type_in_module(ctx, def_mod, raw))
		{
			info.resolved_type = ty;
			return true;
		}
	}

	foreach (ImportedModule imp : ctx.transient.section.imports)
	{
		if (Type* ty = lookup_type_in_module(ctx, imp.target, raw))
		{
			info.resolved_type = ty;
			return true;
		}
	}

	return false;
}

<*
 @param [&inout] ctx
 @param [&inout] info
 @require ctx.transient.section != null
*>
fn bool resolve_type(SemaContext* ctx, TypeInfo* info)
{
	if (info == null) return false;

	if (info.status == RESOLVED) return true;
	if (info.status == ERROR)   return false;

	if (info.status == RESOLVING)
	{
		String label = info.type_kind == TYPE_IDENTIFIER && info.unresolved.name != null
			? info.unresolved.name.text
			: "<type>";
		diagnostics::error(ctx.context, info.range, "Circular dependency resolving '%s'", label);
		info.status = ERROR;
		return false;
	}

	info.status = RESOLVING;
	bool ok = false;

	switch (info.type_kind)
	{
		case TYPE_IDENTIFIER:
			ok = resolve_type_identifier(ctx, info);

		case TYPE_POINTER:
			if (resolve_type(ctx, info.modify.base))
			{
				info.resolved_type = get_pointer_type(ctx, info.modify.base.resolved_type);
				ok = info.resolved_type != null;
			}

		case TYPE_REF:
			if (resolve_type(ctx, info.modify.base))
			{
				info.resolved_type = get_pointer_type(ctx, info.modify.base.resolved_type);
				ok = info.resolved_type != null;
			}
		case TYPE_SLICE:
			if (resolve_type(ctx, info.modify.base))
			{
				info.resolved_type = get_slice_type(ctx, info.modify.base.resolved_type);
				ok = info.resolved_type != null;
			}

		case TYPE_ARRAY:
		case TYPE_VECTOR:
			if (resolve_type(ctx, info.array.base))
			{
				// If info.array.len_expr != null, fold/eval constant length first;
				// otherwise handle inferred Type[*] in context where expected type exists.
				ok = info.resolved_type != null;
			}

		case TYPE_GENERIC:
			if (resolve_type(ctx, info.generic.base))
			{
				// Resolve/instantiate generic args (info.generic.params) against base
				ok = info.resolved_type != null;
			}

		case TYPE_FUNCTION:
			ok = resolve_type(ctx, info.func.return_type);
			foreach (Node* param : info.func.params)
			{
				// Resolve each VAR_DECL parameter's TypeInfo (and note: if ok stays false, still check all params for diagnostics)
			}

		default:
			diagnostics::error(ctx.context, info.range, "Unsupported TypeInfo kind: %s", info.type_kind.description);
	}

	info.status = ok ? RESOLVED : ERROR;
	if (info.status != RESOLVED) {
		diagnostics::error(ctx.context, info.range, "Failed to resolve type: '%s'", query::type_name(info));
	}


	return ok;
}
