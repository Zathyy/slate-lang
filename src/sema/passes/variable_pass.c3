module slate::sema;

import slate::core;
import slate::query;

fn void run_variable_pass(SemaContext* ctx, Module* mod)
{
	ctx.transient.mod = mod;

	foreach (section : mod.sections)
	{
		ctx.transient.section = section;

		foreach (node : section.nodes)
		{
			switch (node.kind)
			{
				case FN_DECL:
					break;
				default:
					continue;
			}

			ctx.transient.scope = ctx.transient.section.scope;

			visitor::visit(node, null, { &sema_on_enter, &sema_on_exit }, ctx);
		}
	}
}

fn void push_scope(SemaContext* ctx, Node* node)
{
	diagnostics::log_debug("[VariablePass]: Pushed new scope for %s at %s", node.kind.description, node.range);

	Scope* new_scope = scope::create(&context::g_arena, node.range, ctx.transient.scope);

	ctx.transient.scope.children.push(new_scope);
	ctx.transient.scope = new_scope;
}

fn void pop_scope(SemaContext* ctx)
{
	if (ctx.transient.scope.parent)
	{
		ctx.transient.scope = ctx.transient.scope.parent;
	}
}

fn ChildVisitResult sema_on_enter(Node* node, Node* parent, void* user_data) @local
{
	SemaContext* ctx = user_data;

	switch (node.kind)
	{
		case FN_DECL:
			push_scope(ctx, node);
			break;
		case IF_STMT:
		case SWITCH_STMT:
		case FOR_STMT:
		case WHILE_STMT:
		case COMPOUND_STMT:
			push_scope(ctx, node);
			break;
		default:
	}

	if VAR_DECL: (node.kind == VAR_DECL)
	{

		VarDecl* decl = node.as(VarDecl);
		if (decl.var_kind != VAR_LOCAL) {
			break VAR_DECL;
		}

		String name = query::ident(decl).text;
		diagnostics::log_debug("Resolving local variable: %s", name);

		if (VariableInfo* info = scope::get_variable(ctx, ctx.transient.scope, name))
		{
			diagnostics::note(ctx.context, info.node.range, "Previous definition of '%s' was here", name);
						diagnostics::error(
							ctx.context,
							decl.range,
							"Variable '%s' is being redefined in the same scope",
							decl.name.text
						);
		}

		if (try type = decl.type.get())
		{
			resolve_type(ctx, type);
		}
		else
		{
			// TODO: Infer type
		}

		scope::add_variable(ctx.transient.scope, decl.name.text, ctx.transient.mod.name, node);
	}

	return RECURSE;
}

fn ChildVisitResult sema_on_exit(Node* node, Node* parent, void* user_data) @local
{
	SemaContext* ctx = user_data;

	switch (node.kind)
	{
		case IF_STMT:
		case SWITCH_STMT:
		case FN_DECL:
		case FOR_STMT:
		case WHILE_STMT:
		case COMPOUND_STMT:
			pop_scope(ctx);
		default:
			break;
	}

	return CONTINUE;
}
