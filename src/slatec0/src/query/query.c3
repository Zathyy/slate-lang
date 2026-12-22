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

macro Ident ident(Node* node)
{
	$if $defined(node.name):
		return node.name;
	$endif

	return {};
}
