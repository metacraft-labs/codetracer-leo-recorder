// A one-line helper function followed by the entry point.
program oneliner_fn_test.aleo {
    function one() -> u32 { return 1u32; }

    transition main() -> u32 {
        let a: u32 = 7u32;
        return a;
    }
}
