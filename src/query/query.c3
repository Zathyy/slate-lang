module slate::query;

import slate::core;


fn NodeArray attributes(Node* node)
{
	if (!node) return {};
	switch (node.kind)
	{
		case MODULE_DECL:
			return node.as(ModuleDecl).attributes;
		case STRUCT_DECL:
			return node.as(StructDecl).attributes;
		case FN_DECL:
			return node.as(FnDecl).attributes;
		default:
			return {};
	}
}

<*
 @param [&out] attr
*>
fn bool has_attribute(Node* node, AttributeKind kind, Node** attr)
{
	foreach (a : attributes(node))
	{
		if (a.as(AttributeDecl).attr_kind != kind) continue;
		if (attr) *attr = a;
		return true;
	}

	return false;
}

<*
 @require $Typeof(node) != Node
*>
macro Ident ident(node)
{
	$if $defined(node.name):
		return *node.name;
	$endif

	return {};
}

<*
 Gets the type base name without qualifiers
 @param [&in] info
*>
fn String type_name(TypeInfo* info)
{
	TypeInfo* current = info;

	while (current)
	{
		switch (current.type_kind)
		{
			case TYPE_IDENTIFIER:
			{
				if (!current.unresolved.name) return "";
				return current.unresolved.name.text;
			}
			case TYPE_POINTER:
			case TYPE_SLICE:
				current = current.modify.base;
				break;
			case TYPE_ARRAY:
			case TYPE_VECTOR:
				current = current.array.base;
				break;
			case TYPE_GENERIC:
				current = current.generic.base;
				break;
			default:
		}
	}

	return "";
}
