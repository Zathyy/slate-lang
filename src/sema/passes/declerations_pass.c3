module slate::sema;

import slate::core;

fn void run_declerations_pass(SemaContext* ctx)
{
	ctx.context.modules.@each(; key, Module* value)
	{
		ctx.transient.mod = value;

		foreach (section : value.sections)
		{
			ctx.transient.section = section;

			foreach (node : section.nodes)
			{
				resolve_decl(ctx, node);
			}
		}
	};
}

fn void resolve_decl(SemaContext* ctx, Node* node) @private
{
	switch (node.kind)
	{
		case TYPEDEF_DECL:
		{
			TypedefDecl* td = node.as(TypedefDecl);
			bool ok = resolve_type(ctx, td.base_type);

			String name = td.name ? td.name.text : "";
			if (Type* ty = lookup_current_decl_type(ctx, name))
			{
				if (ok && td.base_type && td.base_type.resolved_type != null)
				{
					Type* target = td.base_type.resolved_type;
					ty.canonical = target.canonical != null ? target.canonical : target;
					ty.llvm_type = target.llvm_type;
					ty.size = target.size;
					ty.alignment = target.alignment;
					ty.status = RESOLVED;
				}
				else
				{
					ty.status = ERROR;
				}
			}
			break;
		}
		case STRUCT_DECL:
		{
			StructDecl* sd = node.as(StructDecl);
			String name = sd.name ? sd.name.text : "";
			diagnostics::log_debug("Resolving struct field types for: %s", name);

			Type* ty = lookup_current_decl_type(ctx, name);
			if (ty && ty.status == RESOLVING)
			{
				diagnostics::error(ctx.context, sd.range, "Circular dependency resolving struct '%s'", name);
				ty.status = ERROR;
				break;
			}

			if (ty) ty.status = RESOLVING;

			bool ok = resolve_field_list(ctx, sd.fields);

			if (ty)
			{
				// TODO: Calculate struct size

				ty.status = ok ? RESOLVED : ERROR;
			}
			break;
		}
		case FN_DECL:
		{
			FnDecl* func = node.as(FnDecl);
			if (try meth_type = func.method_type.get())
			{
				resolve_type(ctx, meth_type);
			}

			foreach (ret : func.ret_types)
			{
				resolve_type(ctx, ret);
			}
		}
		case UNION_DECL:
		{
			UnionDecl* decl = node.as(UnionDecl);

		}
		case VAR_DECL:
		{
			VarDecl* variable = node.as(VarDecl);
			if (try type = variable.type.get())
			{
				if (!resolve_type(ctx, type))
				{
					diagnostics::error(ctx.context, type.range, "Failed to resolve type of variable");
				}
			}
			break;
		}
		case ENUM_DECL:
		default:
			break;
	}
}

fn Type* lookup_current_decl_type(SemaContext* ctx, String name) @private
{
	Module* mod = ctx.transient.mod;
	Lookup* lookup = ctx.context.lookup;
	if (!mod || !lookup || name.len == 0) return null;

	String qname = mod::get_qname(tmem, mod, name);
	return lookup.types.get(qname) ?? null;
}

fn bool resolve_field_list(SemaContext* ctx, NodeArray fields) @private
{
	bool ok = true;

	foreach (Node* field : fields)
	{
		if (!field) continue;

		if (field.kind == VAR_DECL)
		{
			VarDecl* var_decl = field.as(VarDecl);
			if (try field_type = var_decl.type.get())
			{
				if (!resolve_type(ctx, field_type)) ok = false;
			}
			continue;
		}

		resolve_decl(ctx, field);
	}

	return ok;
}
