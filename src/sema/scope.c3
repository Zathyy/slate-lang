module slate::sema::scope;

import slate::core;
import std::collections;

fn Scope* create(Allocator alloc, Range range, Scope* parent = null)
{
	Scope* scope = alloc::new(alloc, Scope);

	scope.parent = parent;
	scope.range = range;
	scope.children.init(alloc);
	scope.variables.init(alloc);

	if (parent)
    {
        parent.children.push(scope);
    }

	return scope;
}

fn void add_variable(Scope* scope, String mod, String name, Node* node, BindingKind binding = RUNTIME)
{
	VariableInfo* variable = alloc::new(&context::g_arena, VariableInfo);

	variable.name = name;
	variable.mod = mod;
	variable.node = node;
	variable.binding = binding;
	variable.scope = scope;

	scope.variables.set(name, variable);
}

<*
 Look up a declaration by walking up the parent scope chain.
*>
fn VariableInfo* get_variable(SemaContext* ctx, Scope* scope, String name)
{
    Scope* current = scope;
    while (current != null)
    {
        if (current.variables.has_key(name))
        {
            return current.variables.get(name)!!;
        }

        current = current.parent;
    }

    return null;
}
