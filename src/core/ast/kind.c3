module slate::core::ast;

import std::collections::list;

enum NodeKind : char
{
	ERROR,
	PATH_ATOM,

	MODULE_DECL,
	IMPORT_DECL,
	STRUCT_DECL,
	UNION_DECL,
	ENUM_DECL,
	VAR_DECL,
	TYPEDEF_DECL,
	FN_DECL,
	ATTRIBUTE_DECL,

	COMPOUND_STMT,
	IF_STMT,
	SWITCH_STMT,
	RETURN_STMT,
	FOR_STMT,
	WHILE_STMT,
	EXPR_STMT,
	NOP_STMT,
	DEFER_STMT,
	ASSERT_STMT,

	CALL_EXPR,
	BINARY_EXPR,
	BUILTIN_EXPR,
	UNARY_EXPR,
	POST_UNARY_EXPR,
	IDENT_EXPR,
	EXPR_LIST,
	LITERAL_EXPR,
	COND_EXPR,
	TERNARY_EXPR,
	CAST_EXPR,
	GROUP_EXPR,
	//GENERIC_EXPR,
	INFERRED_MEMBER_EXPR,
	DESIGNATOR_EXPR,
	DESIGNATED_INITIALIZER_EXPR,
	INITIALIZER_LIST_EXPR,
	ACCESS_EXPR,
	RANGE_EXPR,
	NAMED_ARG_EXPR,
}

fn bool NodeKind.is_decl(self) @inline
{
	return self.ordinal >= NodeKind.MODULE_DECL.ordinal && self.ordinal <= NodeKind.FN_DECL.ordinal;
}

fn bool NodeKind.is_stmt(self) @inline
{
	return self.ordinal >= NodeKind.COMPOUND_STMT.ordinal && self.ordinal <= NodeKind.ASSERT_STMT.ordinal;
}

fn bool NodeKind.is_expr(self) @inline
{
	return self.ordinal >= NodeKind.CALL_EXPR.ordinal && self.ordinal <= NodeKind.RANGE_EXPR.ordinal;
}

fn bool NodeKind.is_atom(self) @inline
{
	return self == NodeKind.PATH_ATOM;
}
