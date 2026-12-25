module slate::sema;

import slate::core;

import std::collections;

import llvm;

enum ScopeType
{
	GLOBAL,
	BODY
}

struct SemaContext
{
	Allocator alloc;
	CompilerContext* context;
	ModuleSection* current_module;
	SourceFile* current_file;
	HashMap{NodeID, Type*} node_types;
	HashMap{NodeID, Scope*} node_scopes;

	struct transient
	{
		Type* return_type;
		Scope* scope;
		ScopeType scope_type;
		Module* mod;
		ModuleSection* section;
	}
}

fn SemaContext* create(CompilerContext* context)
{
	SemaContext* ctx = alloc::new(&context::g_arena, SemaContext);

	ctx.alloc = context.alloc;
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

	ctx.context.modules.@each(; key, value)
	{
		run_import_pass(ctx, value);
	};
}

fn void analyze(SemaContext* ctx)
{
	run_declerations_pass(ctx);

	ctx.context.modules.@each(; key, value)
	{
		run_methods_pass(ctx, value);
	};

	ctx.context.modules.@each(; key, value)
	{
		run_variable_pass(ctx, value);
	};
}
