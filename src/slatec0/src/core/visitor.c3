module slate::core::visitor;

import slate::core::ast;

enum ChildVisitResult : int
{
	BREAK,    // Terminate the entire walk
	CONTINUE, // Continue to the next sibling
	RECURSE   // Dive into the children of the current node
}

struct VisitorHooks
{
	CursorVisitor on_enter;
	CursorVisitor on_exit; // Called after children are processed
}

alias CursorVisitor = fn ChildVisitResult(Node* cursor, Node* parent, void* user_data);

<*
 @require hooks.on_enter != null
*>
fn bool visit(Node* child, Node* parent, VisitorHooks hooks, void* data)
{
	ChildVisitResult res = hooks.on_enter(child, parent, data);
	if (res == ChildVisitResult.BREAK) return false; // Stop the whole walk

	if (res == ChildVisitResult.RECURSE)
	{
		// Recursively visit the children of this child
		if (!visit_children(child, hooks, data)) return false;
	}

	if (hooks.on_exit)
	{
		hooks.on_exit(child, parent, data);
	}

	return true; // Continue to next sibling
}

<*
 Visit children
 returns false if a break was requested
 @param parent : "The Cursor to visit children on"
 @param hooks : "callback functions that will be invoked for all children of 'parent'"
 @param data : "user data to be passed around"
*>
fn bool visit_children(Node* parent, VisitorHooks hooks, void* data)
{
	if (!parent.is_valid()) return true;
	Node* node = parent;

	switch
	{
		case node.kind.is_decl():
			if (!visit_decls(node, parent, hooks, data)) return false;
			break;
		case node.kind.is_stmt():
			if (!visit_stmts(node, parent, hooks, data)) return false;
			break;
		case node.kind.is_expr():
			if (!visit_exprs(node, parent, hooks, data)) return false;
			break;
		case node.kind == PATH_ATOM:
			return false;
		default:
			unreachable("Unknown Node type, %s", node.kind.description);
	}

	return true;
}

fn bool visit_decls(Node* node, Node* parent, VisitorHooks hooks, void* data) @private
{
	switch (node.kind)
	{
		case MODULE_DECL:
		{
			ModuleDecl* md = node.as(ModuleDecl);
			if (md.path && !visit(md.path, parent, hooks, data)) return false;
			break;
		}
		case IMPORT_DECL:
		{
			ImportDecl* id = node.as(ImportDecl);
			foreach (path : id.paths)
			{
				if (!visit(path, parent, hooks, data)) return false;
			}
			break;
		}
		case FN_DECL:
		{
			FnDecl* fndecl = node.as(FnDecl);
			foreach (param : fndecl.params)
			{
				if (!visit(param, parent, hooks, data)) return false;
			}
			if (try body = fndecl.body.get())
			{
				if (!visit(body, parent, hooks, data)) return false;
			}
			break;
		}
		case STRUCT_DECL:
		{
			StructDecl* structdecl = node.as(StructDecl);
			foreach (field : structdecl.fields)
			{
				if (!visit(field, parent, hooks, data)) return false;
			}
			if (try next = structdecl.next.get())
			{
				if (!visit(next, parent, hooks, data)) return false;
			}
			if (structdecl.type)
			{
				if (!visit(structdecl.type, parent, hooks, data)) return false;
			}
			break;
		}
		case ENUM_DECL:
		{
			EnumDecl* ed = node.as(EnumDecl);
			foreach (vari : ed.variants)
			{
				if (!visit(vari, parent, hooks, data)) return false;
			}
			foreach (param : ed.assoc_params)
			{
				if (!visit(param, parent, hooks, data)) return false;
			}
			break;
		}
		case VAR_DECL:
		{
			VarDecl* vardecl = node.as(VarDecl);
			if (try init = vardecl.init_expr.get())
			{
				if (!visit(init, parent, hooks, data)) return false;
			}
			if (try next = vardecl.next.get())
			{
				if (!visit(next, parent, hooks, data)) return false;
			}

			break;
		}
		default:
			break;
	}

	return true;
}

fn bool visit_stmts(Node* node, Node* parent, VisitorHooks hooks, void* data) @private
{
	switch (node.kind)
	{
		case COMPOUND_STMT:
		{
			CompoundStmt* comp = node.as(CompoundStmt);
			foreach (stmt : comp.statements)
			{
				if (!visit(stmt, parent, hooks, data)) return false;
			}
			break;
		}
		default:
			break;
	}

	return true;
}

fn bool visit_exprs(Node* node, Node* parent, VisitorHooks hooks, void* data) @private
{
	switch(node.kind)
	{
		case ACCESS_EXPR:
		{
			AccessExpr* access = node.as(AccessExpr);
			if (access.left && !visit(access.left, parent, hooks, data)) return false;
			if (access.right && !visit(access.right, parent, hooks, data)) return false;
			break;
		}

		case BINARY_EXPR:
		{
			BinaryExpr* bin = node.as(BinaryExpr);
			if (bin.left && !visit(bin.left, parent, hooks, data)) return false;
			if (bin.right && !visit(bin.right, parent, hooks, data)) return false;
			break;
		}
		default:
			break;
	}

	return true;
}
