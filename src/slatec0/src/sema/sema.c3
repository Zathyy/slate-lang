module slate::sema;

import slate::core;

import std::collections;

import llvm;

struct SemaContext
{
	CompilerContext* context;
	Module* current_module;
	SourceFile* current_file;
	HashMap{NodeID, Type*} node_types;
	HashMap{NodeID, Scope*} node_scopes;
	HashMap{NodeID, Node*} resolved_decls;

	struct transient
	{
		Type* return_type;
		Scope* scope;
	}
}

fn SemaContext* create(CompilerContext* context)
{
	SemaContext* ctx = alloc::new(&context::g_arena, SemaContext);

	ctx.context = context;
	ctx.node_types.init(context.alloc);
	ctx.node_scopes.init(context.alloc);

	return ctx;
}

<*
 First step, resolve all source files declerations into modules
 @param [&in] ctx
 @require ctx.context != null
*>
fn void analyze_source_files(SemaContext* ctx)
{
	ctx.context.files.@each(; key, sf)
	{
		ctx.context.current_source_file = sf.id;
		run_index_pass(ctx, sf);
	};
}

fn void analyze(SemaContext* ctx)
{
	ctx.context.modules.@each(; key, value)
	{
		run_variable_pass(ctx, value);
	};
}
