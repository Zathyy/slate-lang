module slate::sema::scope;

import slate::core;

fn Scope* create(Allocator alloc, Range range, Scope* parent = null)
{
	Scope* scope = alloc::new(alloc, Scope);

	scope.parent = parent;
	scope.range = range;
	scope.children.init(alloc);
	scope.funcs.init(alloc);
	scope.methods.init(alloc);
	scope.types.init(alloc);
	scope.vars.init(alloc);
	scope.imports.init(alloc);

	if (parent)
    {
        parent.children.push(scope);
    }

	return scope;
}

fn Node* define_var(Scope* scope, String name, Node* decl)
{
	Scope* current = scope;
    while (current != null)
    {
        if (current.vars.has_key(name))
        {
            return current.vars.get(name)!!; // Collision in current or outer scope!
        }
        current = current.parent;
    }

    scope.vars.set(name, decl);
    return null;
}

<*
 Look up a declaration by walking up the parent scope chain.
*>
fn Node* lookup_var(SemaContext* ctx, Scope* scope, String name)
{
    Scope* current = scope;
    while (current != null)
    {
        if (current.vars.has_key(name))
        {
            return current.vars.get(name)!!;
        }

		foreach (String import_path : current.imports)
		{
		    Module* imported_mod = ctx.context.modules.get(import_path) ?? null;
		    if (imported_mod != null && imported_mod.scope != null)
		    {
		        if (imported_mod.scope.vars.has_key(name))
		        {
		            return imported_mod.scope.vars.get(name)!!;
		        }
		    }
		}

        current = current.parent;
    }

    return null;
}

fn Node* define_func(Scope* scope, String name, Node* decl)
{
	Scope* current = scope;
    while (current != null)
    {
        if (current.funcs.has_key(name))
        {
            return current.funcs.get(name)!!; // Collision in current or outer scope!
        }
        current = current.parent;
    }

    scope.funcs.set(name, decl);
    return null;
}

<*
 Look up a declaration by walking up the parent scope chain.
*>
fn Node* lookup_func(SemaContext* ctx, Scope* scope, String name)
{
    Scope* current = scope;
    while (current != null)
    {
        if (current.funcs.has_key(name))
        {
            return current.funcs.get(name)!!;
        }

		foreach (String import_path : current.imports)
		{
		    Module* imported_mod = ctx.context.modules.get(import_path) ?? null;
		    if (imported_mod != null && imported_mod.scope != null)
		    {
		        if (imported_mod.scope.funcs.has_key(name))
		        {
		            return imported_mod.scope.vars.get(name)!!;
		        }
		    }
		}

        current = current.parent;
    }

    return null;
}

<*
 Look up a declaration by walking up the parent scope chain.
*>
fn Node* lookup_method(SemaContext* ctx, Scope* scope, String name)
{
    Scope* current = scope;
    while (current != null)
    {
        if (current.vars.has_key(name))
        {
            return current.vars.get(name)!!;
        }

		foreach (String import_path : current.imports)
		{
		    Module* imported_mod = ctx.context.modules.get(import_path) ?? null;
		    if (imported_mod != null && imported_mod.scope != null)
		    {
		        if (imported_mod.scope.vars.has_key(name))
		        {
		            return imported_mod.scope.vars.get(name)!!;
		        }
		    }
		}

        current = current.parent;
    }

    return null;
}

fn Node* define_method(Scope* scope, String name, Node* decl)
{
	Scope* current = scope;
    while (current != null)
    {
        if (current.methods.has_key(name))
        {
            return current.methods.get(name)!!; // Collision in current or outer scope!
        }
        current = current.parent;
    }

    scope.methods.set(name, decl);
    return null;
}

<*
 Look up a declaration by walking up the parent scope chain.
*>
fn Node* lookup_type(SemaContext* ctx, Scope* scope, String name)
{
    Scope* current = scope;
    while (current != null)
    {
        if (current.types.has_key(name))
        {
            return current.types.get(name)!!;
        }

		foreach (String import_path : current.imports)
		{
		    Module* imported_mod = ctx.context.modules.get(import_path) ?? null;
		    if (imported_mod != null && imported_mod.scope != null)
		    {
		        if (imported_mod.scope.types.has_key(name))
		        {
		            return imported_mod.scope.types.get(name)!!;
		        }
		    }
		}

        current = current.parent;
    }

    return null;
}

fn Node* define_type(Scope* scope, String name, Node* decl)
{
	Scope* current = scope;
    while (current != null)
    {
        if (current.types.has_key(name))
        {
            return current.types.get(name)!!; // Collision in current or outer scope!
        }
        current = current.parent;
    }

    scope.types.set(name, decl);
    return null;
}



fn void add_import(Scope* scope, String name)
{
	scope.imports.push(name);
}

fn String Scope.get_import(Scope* scope, String name) => @pool()
{
    Scope* current = scope;
    while (current != null)
    {
        foreach (String imp : current.imports)
        {
            if (imp == name) return imp;

            if (imp.ends_with(string::tformat(".%s", name)))
            {
            	return imp;
            }
        }
        current = current.parent;
    }

    return "";
}

fn Scope* find_innermost_scope(Scope* current, Range target_range)
{
    foreach (Scope* child : current.children)
    {
        if (child.range.contains_range(target_range))
        {
            return find_innermost_scope(child, target_range);
        }
    }
    return current;
}
