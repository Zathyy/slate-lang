module slate::sema;

import slate::core;

const String[*] DEFAULT_IMPORTS = {
	"std.core",
	"std.core.string",
	"std.core.env"
};

fn void run_import_pass(SemaContext* ctx, Module* mod)
{
	foreach (section : mod.sections)
	{
		foreach (node : section.nodes)
		{
			if (!node) continue;

			if (node.kind != IMPORT_DECL) continue;

			ImportDecl* imp = node.as(ImportDecl);
			foreach (path_node : imp.paths)
			{
				PathAtom* path = path_node.as(PathAtom);

				if (!path.path) {
					diagnostics::warn(ctx.context, path.range, "Path identifier was null somehow");
					continue;
				}

				String full_path = path.path.text;
				Module* target = ctx.context.modules.get(full_path) ?? null;

				if (!target) {
					diagnostics::error(ctx.context, path.range, "No module '%s' found", full_path);
					continue;
				}

				// Avoid duplicate imports in the same section
				bool exists = false;
				foreach (existing : section.imports)
				{
					if (existing.qname == full_path && existing.aliased_name == "")
					{
						exists = true;
						break;
					}
				}
				if (exists) continue;

				section.imports.push({
					.qname = full_path,
					.aliased_name = "",
					.target = target,
					.range = path.range,
				});
			}
		}
	}
}
