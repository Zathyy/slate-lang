module slate::sema;

import slate::core;

fn void run_variable_pass(SemaContext* ctx, Module* mod)
{
	mod.node_map.@each(; id, node)
	{
		do SCOPE:
		{
			switch (node.kind)
			{
				case STRUCT_DECL:
					break SCOPE;
				default:
			}

			ctx.transient.scope = ctx.node_scopes.get(id)!!;

			visitor::visit(node, null, { &sema_on_enter, &sema_on_exit }, ctx);
		};
	};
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
			break;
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
