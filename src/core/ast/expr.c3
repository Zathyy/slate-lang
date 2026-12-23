module slate::core::ast;

import slate::lexer;

import std::collections;

struct BinaryExpr
{
	inline Node node;
	Node* left;
	Node* right;
	OperatorKind op;
}

struct IdentExpr
{
	inline Node node;
	Ident* ident;
	Node* path_expr;
}

struct InferredMemberExpr
{
	inline Node node;
	Ident* name;
}

struct CallExpr
{
	inline Node node;
	bool is_outer_call;
	Node* callee;
	NodeArray args;
}

struct ExprList
{
	inline Node node;
	NodeArray exprs;
}

enum LiteralKind
{
    INT,      // "42", "0x1F", "0b1010"
    FLOAT,    // "3.14", "1e-10"
    STRING,   // "\"hello\n\""
    CHAR,     // "'a'", "'\n'"
    BOOL,     // "true", "false"
    NULL,     // "null"
}

struct LiteralExpr
{
	inline Node node;
	LiteralKind lit_kind;
	String value;
	bool is_negative;

	union resolved
	{
		ulong integer;
		double _float;
		bool boolean;
	}
}

struct UnaryExpr
{
	inline Node node;
	UnaryOpKind operator;
	Node* expr;
	Node* decl;
}

struct PostUnaryExpr
{
	inline UnaryExpr unary;
}

struct CondExpr
{
	inline Node node;
	NodeArray exprs;
}

struct BuiltinExpr
{
	inline Node node;
	Ident* value;
}

<*

*>
struct TernaryExpr
{
	inline Node node;
	Node* cond;
	Node* then_expr;
	Node* else_expr;
	bool is_grouped;
	bool is_const;
}

struct NamedArgExpr
{
	inline Node node;
	Ident* name;
	Node* value;
}

struct CastExpr
{
	inline Node node;
	Node* operand;
	Nullable{TypeInfo} inner;
}

struct GroupExpr
{
	inline Node node;
	Node* inner;
}

struct InitializerListExpr
{
	inline Node node;
	NodeArray exprs;
	bool is_inferred;
}

<*
 - `path`:  Left-hand side part of the path (null if it's the start)
 - `field`: Valid if kind == PERIOD (.field)
 - `start`: Valid if kind == INDEX or RANGE ([start])
 - `end`:   Valid if kind is RANGE ([start .. end])
*>
struct DesignatorExpr
{
	inline Node node;
	DesignatorKind designator_kind;
	Node* path;

	union data
	{
		Node* field;
		Node* range;
	}
}

<*
 - `path`: DESIGNATOR_EXPR node chain (.foo.bar)
 - `value`: assigned expression node (= 42)
*>
struct DesignatedInitializerExpr
{
	inline Node node;
	Node* path;
	Node* value;
}

struct AccessExpr
{
	inline Node node;
	AccessKind access_kind;
	Node* left;
	Node* right;
}

<*
 - `start_from_end`: True if start had '^' (BIT_XOR)
 - `end_from_end`: True if end had '^' (BIT_XOR)
*>
struct RangeExpr
{
	inline Node node;
	RangeKind range_kind;
	bool start_from_end;
	bool end_from_end;
	Node* start;
	Node* end;
}
