module slate::sema;

import slate::core;
import slate::core::visitor;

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
    bool section_enabled = false;

    foreach (Node* node : sf.ast.statements)
    {
        if (!node.is_valid()) continue;

        if (node.kind == MODULE_DECL)
        {
            has_module_header = true;
            mod_decl = node.as(ModuleDecl);
            PathAtom* atom = mod_decl.path.as(PathAtom);

            section_enabled = true;

            mod = mod::create(ctx.context, atom.path.text);
            ctx.current_module = mod;
            section = scope::create(&context::g_arena, node.range, mod.scope);

            foreach (String path : DEFAULT_IMPORTS)
            {
                scope::add_import(section, path);
            }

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
            case IMPORT_DECL:
            {
                ImportDecl* decl = node.as(ImportDecl);
                foreach (Node* path : decl.paths)
                {
                    scope::add_import(section, path.as(PathAtom).path.text);
                }
                break;
            }
            case FN_DECL:
            {
	            FnDecl* decl = node.as(FnDecl);

				if (try type = decl.method_type.get())
				{
					String method_name = string::format(&context::g_arena, "%s.%s", ast::raw_type_identifier(type) ?? "", decl.name.text);
					Node* existing = scope::define_method(section, method_name, decl);
					if (existing)
					{
						diagnostics::note(ctx.context, existing.range, "Previous definition of '%s' was here", existing.name);
						diagnostics::error(
							ctx.context,
							decl.range,
							"Method '%s' is being redefined in the same scope",
							decl.name.text
						);
					}
					diagnostics::log_info("DEFINED: %s", method_name);
					break;
				}

	            scope::define_func(section, decl.name.text, decl);
	            diagnostics::log_info("DEFINED: %s", decl.name.text);
	            break;
            }
            case STRUCT_DECL:
            {
            	StructDecl* decl = node.as(StructDecl);
	            scope::define_var(section, decl.name.text, decl);
	            diagnostics::log_info("DEFINED: %s", decl.name.text);
	            break;
            }
            case TYPEDEF_DECL:
            {
            	TypedefDecl* decl = node.as(TypedefDecl);
             	scope::define_var(section, decl.name.text, decl);
	            diagnostics::log_info("DEFINED: %s", decl.name.text);
	            break;
            }
            case ENUM_DECL:
            {
                EnumDecl* decl = node.as(EnumDecl);
                scope::define_type(section, decl.name.text, decl);
                diagnostics::log_info("DEFINED: %s", decl.name.text);
                break;
            }
            case VAR_DECL:
            {
	            VarDecl* decl = node.as(VarDecl);
	            scope::define_var(section, decl.name.text, decl);
	            diagnostics::log_info("DEFINED: %s", decl.name.text);
	            break;
            }
            default:
                break;
        }
    }
}
