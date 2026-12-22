#pragma once

#include "common/collections/list.h"
#include "common/common.h"
#include "common/enums.h"
#include "common/primitives.h"
#include "common/string.h"

struct Expr;
struct Stmt;

struct Decl
{
    DeclKind kind {};
    Range range {};
};

struct FnDecl : Decl
{
    String name {};
    Expr* ret_type = nullptr;
    Stmt* body = nullptr;
};

struct StructDecl : Decl
{
    String name {};
};

struct Stmt
{
    StmtKind kind {};
    Range range {};
};

struct ReturnStmt : Stmt
{
    Expr* expr = nullptr;
};

struct CompoundStmt : Stmt
{
    List<Stmt*> stmts {};
};

struct ExprStmt : Stmt
{
    Expr* expr = nullptr;
};

struct Expr
{
    ExprKind kind {};
    Range range {};
    // Type* resolved_type;
};

struct BinaryExpr : Expr
{
    Expr* left = nullptr;
    Expr* right = nullptr;
    // OperatorKind op;
};