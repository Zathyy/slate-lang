module slate::sema::registry;

import slate::core;
import slate::query;
import slate::sema;

fn Registry* new(Allocator alloc)
{
	Registry* reg = alloc::new(alloc, Registry);

	reg.functions.init(alloc);
	reg.methods.init(alloc);
	reg.types.init(alloc);

	return reg;
}

fn void register_type(SemaContext* context, Module* mod, Node* node)
{
	Ident* name;
	switch (node.kind)
	{
		case STRUCT_DECL:
				StructDecl* decl = node.as(StructDecl);
				name = decl.name;
		case ENUM_DECL:
				EnumDecl* decl = node.as(EnumDecl);
				name = decl.name;
		case TYPEDEF_DECL:
				TypedefDecl* decl = node.as(TypedefDecl);
				name = decl.name;
		default:
			unreachable("Unknown Node: %s", node.kind.description);
	}

	if (!name)
	{
		diagnostics::log_error("registry::register_type - name is null");
		return;
	}

	String qname = string::format(context.alloc, "%s.%s", mod.name, name.text);

	TypeInfo* type_info = alloc::new(context.alloc, TypeInfo);
	type_info.unresolved.name = name;
	type_info.status = UNRESOLVED;
	type_info.type_kind = TYPE_IDENTIFIER;
	type_info.range = node.range;

	TypeInfo* existing = context.context.registry.types.get(qname) ?? null;
	if (existing) {
		diagnostics::note(context.context, existing.range, "other definition was here");
		diagnostics::error(context.context, node.range, "Function '%s' is being redefined", existing.unresolved.name.text);
		return;
	}

	diagnostics::log_debug("[Registry]: registered type: %s", qname);

	context.context.registry.types.set(qname, type_info);
	type_info.resolved_type = lookup::register_type(context.context.lookup, context.alloc, qname, node);
}

fn void register_function(SemaContext* context, Module* mod, Node* node)
{
	FnDecl* decl = node.as(FnDecl);
	if (!decl.name)
	{
		diagnostics::log_error("registry::register_function - function name is null");
		return;
	}

	String qname = string::format(context.alloc, "%s.%s", mod.name, decl.name.text);

	FunctionInfo* function_info = alloc::new(context.alloc, FunctionInfo);
	function_info.mod = mod.name;
	function_info.node = node;

	FunctionInfo* existing = context.context.registry.functions.get(qname) ?? null;
	if (existing) {
		diagnostics::note(context.context, existing.node.range, "other definition was here");
		diagnostics::error(context.context, node.range, "Function '%s' is being redefined", decl.name.text);
		return;
	}

	diagnostics::log_debug("[Registry]: registered fn: %s", qname);

	context.context.registry.functions.set(qname, function_info);
}

fn void register_method(SemaContext* context, Module* mod, Node* node)
{
	FnDecl* decl = node.as(FnDecl);
	if (!decl.name)
	{
		diagnostics::log_error("registry::register_method - name is null");
		return;
	}

	TypeInfo* method_type = decl.method_type.get()!!;


	if (method_type.status != RESOLVED)
	{
		diagnostics::error(context.context, method_type.range, "Couldn't register method, type is not resolved: %s", method_type.unresolved.name.text);
		return;
	}

	String type_name = query::type_name(method_type);

	String accessor = decl.is_static ? "::" : ".";
	String qname = string::format(context.alloc, "%s%s%s%s", mod.name, type_name, accessor, decl.name.text);

	FunctionInfo* info = alloc::new(context.alloc, FunctionInfo);
	info.mod = mod.name;
	info.node = node;

	FunctionInfo* existing = context.context.registry.methods.get(qname) ?? null;
	if (existing) {
		diagnostics::note(context.context, existing.node.range, "other definition was here");
		diagnostics::error(context.context, node.range, "Method '%s' is being redefined", decl.name.text);
		return;
	}

	diagnostics::log_debug("[Registry]: registered method: %s", qname);

	context.context.registry.methods.set(qname, info);
}

<*
 Find the specified function using qualified name, e.g. foo::bar
*>
fn FunctionInfo* get_function(SemaContext* context, String name)
{
	return context.context.registry.functions.get(name) ?? null;
}

<*
 Find the specified function using qualified name, e.g. foo::bar
*>
fn TypeInfo* get_type(SemaContext* context, String name)
{
	return context.context.registry.types.get(name) ?? null;
}
