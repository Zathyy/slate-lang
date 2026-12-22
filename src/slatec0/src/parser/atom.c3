module slate::parser;

import slate::core;
import slate::lexer;

import std::collections;

fn Node* parse_path(ParseContext* ctx, bool prefix = false) => @pool()
{
	Range start = ctx.current.range;
	diagnostics::log_debug("parse_path");

	if (!ctx.is(IDENT))
	{
		if (prefix) return null;
		diagnostics::error(ctx.context, ctx.current.range, "Expected a path identifier");
		return ctx.ast.error(start);
	}

	PathAtom* node = ctx.ast.alloc_node(PathAtom, start);
	defer node.range.end = ctx.peek(-1).range.end;
	DString sb; sb.tinit();

	while (ctx.is(IDENT))
	{
		if (prefix)
		{
			if (ctx.peek(1).kind == DOT)
			{
				sb.append(ctx.current.value);
				sb.append(".");
				advance(ctx, 2);
			}
			else
			{
				break;
			}
		}
		else
		{
			sb.append(ctx.current.value);
			advance(ctx);

			if (consume(ctx, DOT))
			{
				sb.append(".");
				if (ctx.current.kind == IDENT)
				{
					continue;
				}
				else
				{
					diagnostics::error(ctx.context, ctx.current.range, "Expected an identifier after '.'");
					node.flags.has_error = true;
					break;
				}
			}
			break;
		}
	}

	node.path = ctx.ident_string(sb.str_view());
	return (Node*)node;
}

<*
 generic_param_list ::= '<' expr ( ',' expr )* '>'
*>
fn NodeArray parse_generics_list(ParseContext* ctx) => @pool()
{
	if (!consume(ctx, LESS)) return {};
	List{Node*} params;
	params.init(tmem, 4);

	while (!ctx.eof())
	{
		if (ctx.is(GREATER)) break;
		// This parses 'foo::Bar' via SCOPE precedence, but STOPS before treating '>' as a greater-than comparison!
		Node* param = parse_expr(ctx, Precedence.RELATIONAL + 1);
		params.push(param);
		if (!consume(ctx, COMMA)) break;
	}

	if (!consume(ctx, GREATER))
	{
		diagnostics::error(ctx.context, ctx.current.range, "Expected closing '>' after generic parameter list");
	}

	return alloc::clone_slice(ctx.allocator, params.array_view());
}

fn Ident* parse_ident(ParseContext* ctx)
{
	if (!ctx.is(IDENT))
	{
		return null;
	}

	Ident* ident = ctx.ident(ctx.current);
	advance(ctx);

	return ident;
}

fn NodeArray parse_param_list(ParseContext* ctx) => @pool()
{
	List{Node*} params; params.init(tmem);

	while (!ctx.eof() && !ctx.is(RPAREN))
	{
		Range param_start = ctx.current.range;

		Node* param = parse_param_decl(ctx);
		params.push(param);

		if (ctx.current.range == param_start)
		{
			diagnostics::error(ctx.context, ctx.current.range, "Invalid parameter declaration");
			skip_until(ctx, { COMMA, RPAREN, EOS });
			break;
		}

		if (consume(ctx, COMMA))
		{
			if (ctx.is(RPAREN))
			{
				diagnostics::error(ctx.context, ctx.current.range, "Trailing comma in parameter list");
				break;
			}
		}
		else if (!ctx.is(RPAREN))
		{
			diagnostics::error(ctx.context, ctx.current.range, "Expected ',' or ')' in parameter list");
			skip_until(ctx, { RPAREN, EOS });
			break;
		}
	}

	return alloc::clone_slice(ctx.allocator, params.array_view());
}

fn TypeDescriptor* make_type_descriptor(ParseContext* ctx)
{
	return alloc::new(ctx.allocator, TypeDescriptor);
}

<*
 Handles primitive and named type identifiers plus postfix pointer, array,
 slice, vector, and generic type forms.
 @param [&inout] ctx
*>
fn TypeDescriptor* parse_type(ParseContext* ctx, Node* path_expr = null)
{
	Range start = ctx.current.range;

	// Prefix modifiers: *Bar, &Bar, []Bar, [*]Bar, [N]Bar
	if (ctx.is(ASTERISK) || ctx.is(AMP) || ctx.is(LBRACKET))
	{
		TokenKind kind = ctx.current.kind;
		Node* len_expr = null;
		bool is_slice = false;

		if (kind == LBRACKET)
		{
			advance(ctx);
			if (consume(ctx, RBRACKET))
			{
				is_slice = true;
			}
			else if (ctx.is(ASTERISK) && ctx.peek(1).kind == RBRACKET)
			{
				advance(ctx, 2);
			}
			else
			{
				len_expr = parse_expr(ctx);
				if (!consume(ctx, RBRACKET)) diagnostics::error(ctx.context, ctx.current.range, "Expected ']'");
			}
		}
		else
		{
			advance(ctx);
		}

		TypeDescriptor* base = parse_type(ctx, path_expr);
		TypeDescriptor* node = make_type_descriptor(ctx);
		node.range = { start.start, base.range.end, start.file_id };

		if (kind == ASTERISK)      { node.type_kind = TYPE_POINTER; node.modify.base = base; }
		else if (kind == AMP)       { node.type_kind = TYPE_REF;     node.modify.base = base; }
		else if (is_slice)          { node.type_kind = TYPE_SLICE;   node.modify.base = base; }
		else                        { node.type_kind = TYPE_ARRAY;   node.array.base = base; node.array.len_expr = len_expr; }
		return node;
	}

	// Base type
	TypeDescriptor* t = make_type_descriptor(ctx);
	t.range = start;
	t.is_const = consume(ctx, CONST);

	if (ctx.current.kind.is_primitive())
	{
		t.type_kind = TYPE_IDENTIFIER;
		t.unresolved.name = ctx.ident(ctx.current);
		advance(ctx);
	}
	else
	{
		Node* path; // = path_expr ? path_expr : parse_path(ctx, true);
		if (!ctx.is(IDENT))
		{
			diagnostics::error(ctx.context, ctx.current.range, "Expected type identifier");
			return t;
		}
		t.type_kind = TYPE_IDENTIFIER;
		t.unresolved.name = ctx.ident(ctx.current);
		t.unresolved.path = path;
		advance(ctx);
	}

	if (ctx.current.kind == LESS)
	{
		TypeDescriptor* gen = make_type_descriptor(ctx);
		gen.type_kind = TYPE_GENERIC;
		gen.generic.base = t;
		gen.generic.params = parse_generics_list(ctx);
		gen.range = { start.start, ctx.peek(-1).range.end, start.file_id };
		return gen;
	}

	return t;
}
