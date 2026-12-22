#pragma once

#include <new>

#include "build_context.h"
#include "common/arena.h"
#include "common/common.h"
#include "common/diagnostics.h"
#include "common/primitives.h"
#include "common/string.h"

inline bool is_lower(const u8 c)
{
    return c >= 'a' && c <= 'z';
}

inline bool is_digit(const u8 c)
{
    return c >= '0' && c <= '9';
}

inline bool is_alpha(const u8 c)
{
    return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z');
}

inline bool is_alnum(const u8 c)
{
    return is_alpha(c) || is_digit(c);
}

inline bool is_space(const u8 c)
{
    return c == ' ' || c == '\t' || (c >= 9 && c <= 13);
}

inline bool is_ident(const u8 c)
{
    return is_alpha(c) || is_digit(c) || c == '_';
}

inline u8 ascii_to_lower(const u8 c)
{
    return (c >= 'A' && c <= 'Z') ? (c + 32) : c;
}

inline bool is_xdigit(const u8 c)
{
    return is_digit(c) || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F');
}

inline bool is_odigit(const u8 c)
{
    return c >= '0' && c <= '7';
}

inline bool is_bdigit(const u8 c)
{
    return c == '0' || c == '1';
}

enum class TokenType : u8
{
    Error,
    Amp,          // &
    BitOr,        // |
    BitXor,       // ^
    BitNot,       // ~
    Bang,         // !
    Plus,         // +
    Minus,        // -
    Asterisk,     // *
    Div,          // /
    Mod,          // %
    Question,     // ?
    QuestQuest,   // ??
    Elvis,        // ?:
    BangBang,     // !!
    PlusPlus,     // ++
    MinusMinus,   // --

    Eq,           // =
    RShiftAssign, // >>=
    LShiftAssign, // <<=
    PlusAssign,   // +=
    MinusAssign,  // -=
    MultiplyAssign, // *=
    DivAssign,    // /=
    ModAssign,    // %=
    BitAndAssign,
    BitXorAssign,
    BitOrAssign,

    Less,
    Greater,
    And,
    Or,
    LessEq,
    GreaterEq,
    EqEq,
    NotEqual,

    // Punctuation
    Eos,
    Colon,
    Scope,
    Comma,
    Dot,
    DotDot,
    Ellipsis,

    // Structure
    LBrace,
    RBrace,
    LBracket,
    RBracket,
    LParen,
    RParen,
    Arrow,   // ->
    Implies, // =>

    // Literals (Identifiers and Strings)
    StringLiteral,
    CharLiteral,
    BytesLiteral,
    IntLiteral,
    FloatLiteral,
    Builtin,
    Ident,
    At,

    VOID,
    BOOL,
    U8,
    F32,
    F64,
    I8,
    I32,
    I64,
    I16,
    U32,
    U64,
    U16,
    Usize,
    Typeid,

    // Keywords
    Assert,
    Case,
    Const,
    Cast,
    Defer,
    Else,
    Enum,
    Extern,
    False,
    For,
    Foreach,
    Fn,
    TLocal,
    If,
    Inline,
    Import,
    Module,
    Null,
    Return,
    Static,
    Struct,
    Switch,
    True,
    Typedef,
    Var,

    Eof
};

struct Token
{
    TokenType type{};
    AString value{};
    Range range{};
};

class Lexer
{
public:
    AString buffer{};
    AVector<Token> tokens;
    Location start_location{};
    Location location{};
    u8 current{};
    u32 index{};
    FileID file_id{};

    void init(Arena& arena, const SourceFile& sf)
    {
        std::construct_at(&tokens, ArenaAllocator<Token>{arena});
        buffer = sf.content;
        current = !buffer.empty() ? buffer[0] : 0;
        index = 0;
        start_location = {};
        location = {};
        file_id = sf.file_id;
    }

    [[nodiscard]]
    u8 peek(const size ahead = 1) const
    {
        if (index + ahead >= buffer.size()) return 0;
        return buffer[index + ahead];
    }

    inline void advance(size len = 1)
    {
        for (size i = 0; i < len; ++i)
        {
            if (index < buffer.size())
            {
                u8 c = buffer[index];
                if (c == '\n')
                {
                    location.line++;
                    location.column = 0;
                }
                else
                {
                    location.column++;
                }
                index += 1;
            }
        }

        current = (index < buffer.size()) ? buffer[index] : 0;
    }

    inline void skip_whitespace()
    {
        while (current != 0 && is_space(current))
        {
            advance();
        }
    }

    inline void skip_line_comment()
    {
        advance(2);
        while (current != 0 && current != '\n' && current != '\r')
        {
            advance();
        }
    }

    inline void skip_block_comment()
    {
        advance(2); // skip '/*'
        int depth = 1;
        while (current != 0 && depth != 0)
        {
            if (current == '/' && peek(1) == '*')
            {
                advance(2);
                depth++;
            }
            else if (current == '*' && peek(1) == '/')
            {
                advance(2);
                depth--;
            }
            else
            {
                advance();
            }
        }
    }

    inline AString get_string(const usize start, const usize end) const
    {
        return buffer.substr()
    }

    inline Token emit_range(const TokenType type, const usize start) const
    {
        return {
            .type = type,
            .value = get_string(start, index - start),
            .range = {.start = start_location, .end = location}
        };
    }

    inline Token emit(const TokenType type, const String value)
    {
        const Location start = location;
        advance(value.len);

        return {
            .type = type,
            .value = value,
            .range = {.start = start, .end = location}
        };
    }

    TokenType lookup_keyword(String text);
    Token lex_ident();
    Token lex_number();
    Token lex_string();
    Token lex_raw_string();
    Token next();

    inline void tokenize()
    {
        while (true)
        {
            Token t = next();
            t.range.file_id = file_id;
            tokens.push_back(t);
            if (t.type == TokenType::Eof) break;
        }
    }
};