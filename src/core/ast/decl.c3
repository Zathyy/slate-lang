module slate::core::ast;

import slate::lexer;

import std::collections;

<*
 - `generics`: generic_decl | null
*>
struct ModuleDecl
{
	inline Node node;
	Node* path;
	NodeArray attributes;
	List{NodeID} nodes;
}

struct ImportDecl
{
	inline Node node;
	NodeArray paths;
	NodeArray attributes;
	Nullable{Ident} aliased_as;
}

struct AttributeDecl
{
	inline Node node;
	Ident* name;
	Node* expr;
	AttributeKind attr_kind;
}

<*
 Fields:
- name: The interned typedef type name.
- base_type: The underlying TYPE_EXPR this distinct type is based on.
- generics: Optional generic declaration parameters, e.g. Type in `typedef Option<Type> = Type*`.
- interfaces: Optional interface type list after the typedef name.
- attributes: Attributes written on the typedef declaration or base type.
- is_inline: True when the declaration uses '= inline type'.
*>
struct TypedefDecl
{
	inline Node node;
	Ident* name;
	TypeInfo* base_type;
	Node* generics;
	NodeArray attributes;
	bool is_inline;
}

struct FnDecl
{
	inline Node node;
	Ident* name;
	TypeInfo*[] ret_types;
	Nullable{TypeInfo} method_type;
	Nullable{Node} body;
	NodeArray generics;
	NodeArray params;
	NodeArray attributes;
	bool is_variadic;

	<* when its `Type::func()` *>
	bool is_static;
}

<*
 VarDecl: represents (Global, Local, Field) variables
- type: type_expr if has type
- init_expr: if has initializer
- next: Var_decl if chained (e.g. int a, b, c; )
*>
struct VarDecl
{
	inline Node node;
	Ident* name;
	VarDeclKind var_kind;
	VarDeclFlags var_flags;
	Nullable{TypeInfo} type;
	Nullable{Node} init_expr;
	Nullable{Node} next;
	NodeArray attributes;
}

struct EnumDecl
{
	inline Node node;
	Ident* name;
	bool is_inline_backing;
	Nullable{TypeInfo} backing_type; // optional: ":" type
	NodeArray assoc_params; // optional enum_param_list inside ":"
	NodeArray variants;
	NodeArray attributes;
}

struct StructDecl
{
	inline Node node;
	Ident* name;
	NodeArray fields;
	Node* type;
	<* null | *StructDecl | *UnionDecl *>
	Nullable{Node} next;
	NodeArray attributes;
	NodeArray generics;
}

struct UnionDecl
{
	inline Node node;
	NodeArray fields;
	<* null | *StructDecl | *UnionDecl *>
	Nullable{Node} next;
}
