// The `else` of a statement-level `if` may start on a line after the
// `}` that closes the branch before it, past blank and comment lines.
//   acc = 0
//   if acc == 0 { acc += 5 } / else { acc += 100 }                -> 5
//   if acc == 0 { acc += 1 } / else { acc += 1000 }               -> 1005
//   if acc == 0 { acc += 10000 } / else if acc == 1005 { acc += 1 }
//     / else { acc += 20000 }                                     -> 1006
// A statement after an `if` that only starts with the letters `else`
// (`elsewhere = ...`) is not an `else`: it runs on its own.
program if_else_next_line_test.aleo {
    transition compute() -> u32 {
        let mut acc: u32 = 0u32;
        let mut elsewhere: u32 = 0u32;
        if acc == 0u32 {
            acc = acc + 5u32;
        }
        else {
            acc = acc + 100u32;
        }
        if acc == 0u32 { acc = acc + 1u32; }
        // Here acc is 5.

        else { acc = acc + 1000u32; }
        if acc == 0u32 {
            acc = acc + 10000u32;
        } // acc is 1005
        else if acc == 1005u32 {
            acc = acc + 1u32;
        }
        else {
            acc = acc + 20000u32;
        }
        if acc == 0u32 { acc = acc + 30000u32; }
        elsewhere = elsewhere + 1u32;
        return acc + elsewhere;
    }

    transition main() -> u32 {
        return compute();
    }
}
