// A `return` inside a statement-level `if` ends the function, so
// nothing after the `if` runs.
//   pick(0) returns 1 from the `if` and never binds y.
//   bump(0) leaves through a bare `return;` and never binds z.
program if_return_test.aleo {
    function pick(x: u32) -> u32 {
        if x == 0u32 {
            return 1u32;
        }
        let y: u32 = x + 10u32;
        return y;
    }

    function bump(x: u32) {
        if x == 0u32 { return; }
        let z: u32 = x + 20u32;
    }

    transition main() -> u32 {
        bump(0u32);
        return pick(0u32);
    }
}
