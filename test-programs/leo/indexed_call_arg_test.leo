// Call whose first argument is an array index expression.
// add2(xs[1], 5) = 20 + 5 = 25.
program indexed_call_arg_test.aleo {
    function add2(a: u32, b: u32) -> u32 {
        let r: u32 = a + b;
        return r;
    }

    transition main() -> u32 {
        let xs: [u32; 2] = [10u32, 20u32];
        let s: u32 = add2(xs[1u32], 5u32);
        return s;
    }
}
