module std.core.env;

enum TargetOS : u8
{
    WIN32,
}

enum TargetArch : u8
{
    X86_64,
}

const WIN32 = TARGET_OS == TargetOS.WIN32;

//const TARGET_OS = $$TARGET_OS;
//const TARGET_ARCH = $$TARGET_ARCH;

//const bool TESTING = $$TESTING;
