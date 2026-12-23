module slate::sema;

import slate::core;
import slate::core::visitor;
import slate::query;

const String[*] DEFAULT_IMPORTS = {
	"std.core",
	"std.core.string",
	"std.core.env"
};

fn void run_index_pass(SemaContext* ctx, SourceFile* sf)
{
	index_source_file(ctx, sf);
}

fn void index_source_file(SemaContext* ctx, SourceFile* sf)
{
	Module* mod;
	ModuleDecl* mod_decl;
	Scope* section;
	bool has_module_header = false;
	bool section_enabled = true;

	foreach (Node* node : sf.ast.statements)
	{
		if (!node.is_valid()) continue;

		if (node.kind == MODULE_DECL)
		{
			has_module_header = true;
			mod_decl = node.as(ModuleDecl);
			PathAtom* atom = mod_decl.path.as(PathAtom);

			AttributeDecl* feat_attr;
			if (query::has_attribute(node, AttributeKind.FEATURE, &feat_attr))
			{
				section_enabled = eval_features(ctx, feat_attr.expr);
				diagnostics::log_info("Evaluated attribute to %s", section_enabled ? "true" : "false");
			}

			if (!section_enabled) continue;

			mod = mod::create(ctx.context, atom.path.text);
			ctx.current_module = mod;
			section = scope::create(&context::g_arena, node.range, mod.scope);

			continue;
		}

		if (!has_module_header)
		{
			diagnostics::error(ctx.context, node.range, "Expected module declaration before statements");
			return;
		}

		if (!section_enabled) continue;

		ctx.node_scopes.set(node.id, section);
		mod::add_node(mod, node);
		mod_decl.nodes.push(node.id);

		switch (node.kind)
		{
			case STRUCT_DECL:
			case TYPEDEF_DECL:
			case ENUM_DECL:
				registry::register_type(ctx, mod, node);
				break;
			case FN_DECL:
				FnDecl* func = node.as(FnDecl);
				if (!@ok(func.method_type.get()))
				{
					registry::register_function(ctx, mod, node);
				}
			case VAR_DECL:
				String name = query::ident(node).text;
				if (!name) continue;

				if (VariableInfo* existing = scope::get_variable(ctx, section, name))
				{
					diagnostics::note(ctx.context, existing.node.range, "Other definition of '%s'", existing.name);
					diagnostics::error(ctx.context, node.range, "Redefinition of variable: %s", name);
					continue;
				}

				scope::add_variable(section, mod.name, name, node, GLOBAL);
				break;
			default:
				break;
		}
	}
}
