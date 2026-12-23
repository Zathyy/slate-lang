module slate::sema;

import slate::core;

fn bool has_feature(SemaContext* ctx, String feat)
{
	ctx.context.features.@each(; f)
	{
		if (f == feat) return true;
	};

	return false;
}

<*
 @param [&in] expr
 @return "false if evaluated to not active, otherwise true"
*>
fn bool eval_features(SemaContext* ctx, Node* expr)
{
	switch (expr.kind)
	{
		case IDENT_EXPR:
			{
				IdentExpr* ident = expr.as(IdentExpr);
				if (!ident.ident) return false;
				return has_feature(ctx, ident.ident.text);
			}
		case BINARY_EXPR:
			{
				BinaryExpr* bin = expr.as(BinaryExpr);

				switch (bin.op)
				{
					case OP_AND:
					{
						return eval_features(ctx, bin.left) && eval_features(ctx, bin.right);
					}
					case OP_OR:
					{
						return eval_features(ctx, bin.left) || eval_features(ctx, bin.right);
					}
					default:
						diagnostics::error(ctx.context, expr.range, "Binary Operator '%s' is not valid in feature attribute", bin.op.description);
						return false;
				}
			}
		case UNARY_EXPR:
			{
				UnaryExpr* unary = expr.as(UnaryExpr);

				switch (unary.operator)
				{
					case UNARYOP_NOT:
						{
							return !eval_features(ctx, unary.expr);
						}
					default:
						diagnostics::error(ctx.context, expr.range, "Not a valid expr for 'feature' attribute: %s", expr.kind.description);
						return false;
				}
			}
		default:
			diagnostics::error(ctx.context, expr.range, "Not a valid expr for 'feature' attribute: %s", expr.kind.description);
			return false;
	}
}
