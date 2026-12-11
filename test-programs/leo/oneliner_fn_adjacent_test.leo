// A one-line helper function with the entry point on the very next line.
// Both must parse: main's bindings surface, and one()'s body, written on
// its signature line, returns 1u32 (a = 7, b = 1).
program oneliner_fn_adjacent_test.aleo {
    function one() -> u32 { return 1u32; }
    transition main() -> u32 {
        let a: u32 = 7u32;
        let b: u32 = one();
        return a + b;
    }
}
