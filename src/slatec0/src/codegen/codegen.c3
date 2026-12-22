module slate::codegen;

import slate::core;

import llvm;

const sz MAX_RETURN_TYPES = 64;

struct CodegenContext
{
	Module* mod;
	LLVMBuilderRef builder;
	LLVMContextRef context;

	struct function
	{
		LLVMValueRef ref;
		String name;
		Type*[MAX_RETURN_TYPES] ret_types;
		<* Entry block *>
		LLVMBasicBlockRef entry;
	}

	LLVMValueRef alloca_point;
}
