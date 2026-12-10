// Library program imported by `program_imports_underscore_test.leo`.
// Its transition name contains an underscore.
program util_lib.aleo {
    transition add_one(x: u32) -> u32 {
        let bumped: u32 = x + 1u32;
        return bumped;
    }
}
