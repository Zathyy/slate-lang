module slate::parser;

import slate::core;
import slate::lexer;

import std::collections;

fn Node* parse_decl_or_expr(ParseContext* ctx)
{
    Token t = ctx.current;

    if (t.kind.is_primitive() || ctx.is(VAR) || ctx.is(CONST) || is_type_decl_lookahead(ctx))
    {
        return parse_local_decl(ctx);
    }

    return parse_expr(ctx);
}

<*
 @param [&inout] ctx
 @require ctx.current.kind == MODULE
*>
fn Node* parse_module_decl(ParseContext* ctx)
{
	Range start = ctx.current.range;
	diagnostics::log_debug("parse_module_decl");

	advance(ctx);

	ModuleDecl* node = ctx.ast.alloc_node(ModuleDecl, start);
	defer node.range.end = ctx.peek(-1).range.end;
	node.path = parse_path(ctx);
	node.nodes.init(ctx.allocator);

	if (!node.path)
	{
		diagnostics::error(ctx.context, ctx.current.range, "Expected a valid path");
		node.flags.has_error = true;
		return (Node*)node;
	}

	if (ctx.is(LESS))
	{
		//node.generics = parse_generic_decl(scope);
	}

	expect(ctx, node, EOS);

	PathAtom* path = node.path.as(PathAtom);
	String mod_name = path.path.text;

	return (Node*)node;
}

<*
 @param [&inout] ctx
 @require ctx.current.kind == IMPORT
*>
fn Node* parse_import_decl(ParseContext* ctx)
{
	Range start = ctx.current.range;
	advance(ctx);
	ImportDecl* node = ctx.ast.alloc_node(ImportDecl, start);
	defer node.range.end = ctx.peek(-1).range.end;
	List{Node*} temp_paths;
	temp_paths.init(tmem, 4);

	while (!ctx.eof())
	{
		Node* path_node = parse_path(ctx);
		temp_paths.push(path_node);

		if (path_node.kind == ERROR)
		{
			node.flags.has_error = true;
		}

		if (!consume(ctx, COMMA)) break;
		if (ctx.is(EOS))
		{
			diagnostics::error(ctx.context, ctx.current.range, "Expected another path after ','");
			node.flags.has_error = true;
			break;
		}
	}

	node.paths = alloc::clone_slice(ctx.allocator, temp_paths.array_view());

	expect(ctx, node, EOS);

	return (Node*)node;
}

<*
 @param [&inout] ctx
 @require ctx.current.kind == LBRACKET
*>
fn NodeArray parse_attributes(ParseContext* ctx) => @pool()
{
    diagnostics::log_debug("parse_attributes");

    List{Node*} attrs;
    attrs.tinit();

    // Outer loop: consumes consecutive bracket blocks like [a, b] [c]
    while (ctx.is(LBRACKET))
    {
        Range start = ctx.current.range;
        advance(ctx); // consume '['

        // Inner loop: parses comma-separated attributes inside a single [...]
        while (!ctx.eof() && !ctx.is(RBRACKET))
        {
            AttributeDecl* node = ctx.ast.alloc_node(AttributeDecl, start);
            AttributeKind attr_kind;

            switch (ctx.current.value)
			{
			    case "private":    attr_kind = PRIVATE; break;
			    case "nodiscard":  attr_kind = NODISCARD; break;
			    case "deprecated": attr_kind = DEPRECATED; break;
				case "feature":    attr_kind = FEATURE; break;
			    default:
					attr_kind = CUSTOM;
					break;
			}

            node.attr_kind = attr_kind;

            node.name = ctx.ident(ctx.current);
            advance(ctx);

            diagnostics::log_debug("Attribute: name = %s, kind = %s", node.name.text, node.attr_kind.description);

            if (ctx.is(LPAREN))
            {
                advance(ctx); // consume '('
                if (!ctx.is(RPAREN))
                {
                    node.expr = parse_expr(ctx);
                }
                expect(ctx, node, RPAREN);
            }

            node.range.end = ctx.peek(-1).range.end;
            attrs.push(node);

            // If there's a comma, consume it and parse the next attribute in this block
            if (!consume(ctx, COMMA)) break;
        }

        if (!consume(ctx, RBRACKET))
        {
       		diagnostics::error(ctx.context, ctx.current.range, "Expected ']' to close attributes");
         	break;
        }
    }

    return alloc::clone_slice(ctx.allocator, attrs.array_view());
}

fn Node* parse_global_decl(ParseContext* ctx)
{
	Range start = ctx.current.range;
	diagnostics::log_debug("parse_global_decl");
	VarDecl* node = ctx.ast.alloc_node(VarDecl, start);
	defer node.range.end = ctx.peek(-1).range.end;

	node.var_kind = VarDeclKind.VAR_GLOBAL;

	node.flags.is_extern = consume(ctx, EXTERN);
	node.flags.is_const = consume(ctx, CONST);
	consume(ctx, VAR);

	Token ident = expect(ctx, node, IDENT);
	node.name = ctx.ident(ident);

	if (consume(ctx, COLON))
	{
		node.type = ref::nullable(parse_type(ctx));
	}

	if (consume(ctx, EQ))
	{
		node.init_expr = ref::nullable(parse_expr(ctx));
	}

	expect(ctx, node, EOS);

	return node;
}

fn Node* parse_local_decl(ParseContext* ctx)
{
	Range start = ctx.current.range;
	diagnostics::log_debug("parse_local_decl");
	VarDecl* node = ctx.ast.alloc_node(VarDecl, start);
	defer node.range.end = ctx.peek(-1).range.end;

	node.var_kind = VarDeclKind.VAR_LOCAL;

	consume(ctx, VAR);

	node.name = parse_ident(ctx);

	if (consume(ctx, EQ)) {
		node.init_expr = ref::nullable(parse_expr(ctx));
	}
	else {
		expect(ctx, node, COLON);
		node.type = ref::nullable(parse_type(ctx));
	}


	if (!node.name)
	{
		diagnostics::error(ctx.context, ctx.current.range, "Expected local variable name");
		skip_until(ctx, { EOS }, true);
		return ctx.ast.error(start);
	}

	if (consume(ctx, TokenKind.EQ))
    {
        node.init_expr = ref::nullable(parse_expr(ctx));
    }

	expect(ctx, node, EOS);

	return node;
}

fn Node* parse_fn_decl(ParseContext* ctx)
{
	Range start = ctx.current.range;
	diagnostics::log_debug("parse_fn_decl");
	FnDecl* node = ctx.ast.alloc_node(FnDecl, start);
	defer node.range.end = ctx.peek(-1).range.end;

	if (consume(ctx, EXTERN))
	{
		node.flags.is_extern = true;
	}

	advance(ctx);

	if (ctx.peek(1).kind == DOT)
	{
		node.method_type = ref::nullable(parse_type(ctx));

		expect(ctx, node, DOT);
	}
	else if (ctx.peek(1).kind == SCOPE)
	{
		node.method_type = ref::nullable(parse_type(ctx));
		node.is_static = true;

		expect(ctx, node, SCOPE);
	}

	node.name = parse_ident(ctx);

	if (ctx.is(LESS))
	{
		node.generics = parse_generics_list(ctx);
	}

	expect(ctx, node, LPAREN);

	if (!ctx.is(RPAREN))
	{
		node.params = parse_param_list(ctx);
	}

	expect(ctx, node, RPAREN);

	if (ctx.is(ARROW))
	{
		expect(ctx, node, ARROW);

		bool has_left_paren = consume(ctx, LPAREN);

		List{TypeInfo*} ret_types; ret_types.tinit();
		while (true)
		{
			ret_types.push(parse_type(ctx));

			if (consume(ctx, COMMA)) continue;
			break;
		}

		if (ret_types.len() > 1)
		{
			@expect(ctx, RPAREN)
			{
				diagnostics::error(ctx.context, {
					.file_id = ctx.current.range.file_id,
					.start = ret_types.first()!!.range.start,
					.end = ret_types.last()!!.range.end
				}, "Multiple return types must be wrapped in parenthasis '(...)'");
			};
		}
	}

	if (ctx.is(LBRACE))
	{
		node.body = ref::nullable(parse_stmt(ctx));
	}
	else
	{
		expect(ctx, node, EOS);
	}

	return node;
}

<*
 @require ctx.current.kind == STRUCT
*>
fn Node* parse_struct_decl(ParseContext* ctx)
{
	Range start = ctx.current.range;
	diagnostics::log_debug("parse_struct_decl");
	StructDecl* node = ctx.ast.alloc_node(StructDecl, start);
	defer node.range.end = ctx.peek(-1).range.end;

	advance(ctx);

	if (!ctx.is(IDENT))
	{
		diagnostics::error(ctx.context, ctx.current.range, "Expected a name for struct");
		node.flags.has_error = true;
	}

	node.name = ctx.ident(ctx.current);
	consume(ctx, IDENT);

	// has generic? <T>
	if (ctx.is(LESS))
	{
		node.generics = parse_generics_list(ctx);
	}

	expect(ctx, node, LBRACE);

	List{Node*} fields;
	fields.tinit();

	while (!ctx.is(RBRACE) && !ctx.is(EOF))
	{
		VarDecl* field = ctx.ast.alloc_node(VarDecl, start);
		defer field.range.end = ctx.peek(-1).range.end;

		field.var_kind = VarDeclKind.VAR_FIELD;

		if (!ctx.is(IDENT))
		{
			diagnostics::error(ctx.context, ctx.current.range, "Expected field name");
			field.flags.has_error = true;
		}

		field.name = ctx.ident(ctx.current);
		advance(ctx);

		expect(ctx, node, COLON);

		field.type = ref::nullable(parse_type(ctx));

		expect(ctx, field, EOS);

		fields.push(field);
	}

	expect(ctx, node, RBRACE);

	node.fields = alloc::clone_slice(ctx.allocator, fields.array_view());

	return node;
}

<*
 @require ctx.current.kind == ENUM
*>
fn Node* parse_enum_decl(ParseContext* ctx) => @pool()
{
	Range start = ctx.current.range;
	diagnostics::log_debug("parse_enum_decl");
	EnumDecl* node = ctx.ast.alloc_node(EnumDecl, start);
	defer node.range.end = ctx.peek(-1).range.end;

	advance(ctx);

	if (!ctx.is(IDENT))
	{
		diagnostics::error(ctx.context, ctx.current.range, "Expected a name for struct");
		node.flags.has_error = true;
	}

	node.name = parse_ident(ctx);

	if (consume(ctx, COLON))
	{
		node.backing_type = ref::nullable(parse_type(ctx));
	}

	if (!consume(ctx, LBRACE))
	{
		diagnostics::error(ctx.context, ctx.current.range, "Expected '{'");
		node.flags.has_error = true;
		return (Node*)node;
	}

	List{Node*} variants;
	variants.init(tmem, 4);
	while ENUM_VARIANT: (!ctx.is(RBRACE) && !ctx.eof())
	{
		if (!ctx.is(IDENT))
		{
			diagnostics::error(ctx.context, ctx.current.range, "Expected enum variant");
			skip_until(ctx, { COMMA, RBRACE });
			consume(ctx, COMMA); // Try to jump to next
			continue;
		}

		VarDecl* variant = ctx.ast.alloc_node(VarDecl, ctx.current.range);
		variant.var_kind = VAR_GLOBAL;
		variant.flags.is_const = true;
		variant.name = ctx.ident(ctx.current);
		advance(ctx);

		// Optional ordinal: "=" expr
		if (consume(ctx, EQ))
		{
			variant.init_expr = ref::nullable(parse_expr(ctx));
		}

		variants.push(variant);

		if (!consume(ctx, COMMA)) break;
	}

	if (!consume(ctx, RBRACE))
	{
		diagnostics::error(ctx.context, ctx.current.range, "Expected '}'");
		node.flags.has_error = true;
	}

	node.variants = alloc::clone_slice(ctx.allocator, variants.array_view());

	return node;
}

fn Node* parse_typedef_decl(ParseContext* ctx)
{
	Range start = ctx.current.range;
	diagnostics::log_debug("parse_typedef_decl");
	TypedefDecl* node = ctx.ast.alloc_node(TypedefDecl, start);
	defer node.range.end = ctx.peek(-1).range.end;

	advance(ctx);

	node.name = parse_ident(ctx);

	expect(ctx, node, EQ);

	node.base_type = parse_type(ctx);

	expect(ctx, node, EOS);

	return node;
}

// TODO: Improve
fn Node* parse_param_decl(ParseContext* ctx)
{
	Range start = ctx.current.range;
	diagnostics::log_debug("parse_param_decl");

	VarDecl* node = ctx.ast.alloc_node(VarDecl, start);
	defer node.range.end = ctx.peek(-1).range.end;

	node.var_kind = VAR_PARAM;

	if (consume(ctx, ELLIPSIS))
	{
		node.var_flags.is_variadic = true;
		return node;
	}

	bool is_ref = false;
    if (ctx.current.kind == AMP && ctx.peek(1).kind == IDENT && ctx.peek(1).value == "self")
    {
        consume(ctx, AMP);
        is_ref = true;
    }

    if (ctx.current.kind == IDENT && ctx.current.value == "self")
    {
        node.name = parse_ident(ctx);
        node.var_flags.is_self = true;
        node.var_flags.is_self_by_ref = is_ref;
        return node;
    }

	node.name = parse_ident(ctx);
	expect(ctx, node, COLON);
	node.type = ref::nullable(parse_type(ctx));

	return node;
}
