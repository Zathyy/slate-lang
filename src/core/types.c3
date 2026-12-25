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
	Lookup* lookup;
	Registry* registry;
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

struct Registry
{
	HashMap{String, TypeInfo*} types;
	HashMap{String, FunctionInfo*} functions;
	HashMap{String, FunctionInfo*} methods;
}

struct SourceFile
{
	Lexer* lexer;
	String path;
	String content;
	Ast ast;
	FileID id;
}

struct ImportedModule
{
	String qname;          // e.g. "std.core.ascii" (owned/interned)
	String aliased_name;   // optional local alias
	<* Might be null if its implicit imports *>
	Module* target;        // resolved Module* from CompilerContext
	Range range;     // copied so diagnostics still work post-SourceFile
}

struct ModuleSection
{
	String name;
	ModuleDecl* node;
	Module* mod;
	List{Node*} nodes;
	List{ImportedModule} imports;
	Scope* scope;
}

struct Module
{
	String name;
	<* Quick lookup *>
	HashMap{NodeID, Node*} node_map;
	List{ModuleSection*} sections;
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
	String qname;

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

enum ScopeKind : char
{
	MODULE,   // globals and module level constants / variables
	FUNCTION, // fn
	BLOCK,
}

struct Scope
{
	Scope* parent;
	Range range;
	ScopeKind kind;
	List{Scope*} children;
	HashMap{String, VariableInfo*} variables;
}

enum BindingKind : char
{
	GLOBAL, // declared at file scope
	RUNTIME, // parameter, local
}

struct VariableInfo
{
	String name;
	String mod;
	Node* node;
	BindingKind binding;
	Scope* scope; // the scope the binding was declared in
}

struct FunctionInfo
{
	//FunctionInfo* next;
	String mod;
	Node* node;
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
