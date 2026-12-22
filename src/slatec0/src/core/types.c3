module slate::core;

import slate::lexer;
import std::collections;

import llvm;

struct CompilerContext
{
	Allocator alloc;
	HashMap{FileID::inner, SourceFile*} files;
	HashMap{String, Module*} modules;
	HashSet{String} features;
	FileID current_source_file;
	Target target;
	uint error_count;
	LLVMContextRef llvm_context;
}

struct Lookup
{
	LLVMContextRef context;
	HashMap{String, Type*} builtin_types;
	HashMap{String, Type*} types;
	HashMap{void*, Type*} pointer_cache;
	HashMap{void*, Type*} ref_cache;
	HashMap{TypeArray, Type*} array_cache;
	HashMap{void*, Type*} slice_cache;
	Allocator alloc;
	Target target;
}

struct SourceFile
{
	Lexer* lexer;
	String path;
	String content;
	Ast ast;
	FileID id;
}

struct Module
{
	String name;
	HashMap{NodeID, Node*} node_map;
	List{Node*} nodes;
	List{ModuleDecl*} module_decls;
	Scope* scope;
	LLVMModuleRef llvm_ref;
}

struct ParseContext
{
	CompilerContext* context;
	Allocator allocator;
	SourceFile* sf;
	Ast* ast;
	Lexer* lexer;
	Token current;
	int pos;
	int error_count;
}

struct TypeArray
{
	Type* base;
	ulong len;
}

fn bool TypeArray.eq(&self, TypeArray other) @operator(==)
{
	return self.base == other.base && self.len == other.len;
}

fn uint TypeArray.hash(&self)
{
	return ((void*)self.base).hash() ^ self.len.hash();
}

struct Type
{
	TypeKind kind;
	ResolveStatus status;
	bool is_optional;
	uint size;
	uint alignment;
	uint type_id;
	String name;

	Type* canonical;

	LLVMTypeRef llvm_type;

	union data
	{
		Node* decl;

		bitstruct builtin : uint
		{
			char bitsize        : 0..7;
			char bytesize       : 8..15;
			char abi_alignment  : 16..23;
			char pref_alignment : 24..31;
		}

        Type* ptr;
        Type* slice;
        TypeArray array;
	}
}

struct Scope
{
	Scope* parent;
	Range range;
	List{Scope*} children;
	List{String} imports;

	HashMap{String, Node*} vars;
	HashMap{String, Node*} funcs;
	HashMap{String, Node*} types;
	HashMap{String, Node*} methods;
}

struct Target
{
	OsType os;
	ArchType arch;
	TargetLayout layout;
}

struct AlignData
{
	uint align;
	uint pref_align;
}

struct TargetLayout
{
    AlignData[BitSizes::len] integers;
    AlignData[BitSizes::len] floats;
}
