module slate::sema;

import slate::core;

fn void run_methods_pass(SemaContext* ctx, Module* mod)
{
	mod.node_map.@each(; k, Node* node)
	{
		if (node.kind == FN_DECL)
		{
			FnDecl* func = node.as(FnDecl);
			if (try t = func.method_type.get())
			{
				registry::register_method(ctx, mod, node);
			}
		}
	};
}
