// Statement-level `if` blocks, as distinct from the `if` expression on
// a `let` right-hand side: each runs the branch its condition selects,
// and only that branch.
//   acc = 0
//   if acc == 0 { acc += 5 }                                  -> acc = 5
//   if acc == 0 { acc += 100 } else if acc == 5 { acc *= 2 }  -> acc = 10
//   if acc == 5 { acc += 100 } else { acc += 1 }              -> acc = 11
program if_statement_test.aleo {
    transition compute() -> u32 {
        let mut acc: u32 = 0u32;
        if acc == 0u32 { acc = acc + 5u32; }
        if acc == 0u32 {
            acc = acc + 100u32;
        } else if acc == 5u32 {
            acc = acc * 2u32;
        } else {
            acc = acc + 1000u32;
        }
        if acc == 5u32 {
            acc = acc + 100u32;
        } else {
            acc = acc + 1u32;
        }
        return acc;
    }

    transition main() -> u32 {
        return compute();
    }
}
