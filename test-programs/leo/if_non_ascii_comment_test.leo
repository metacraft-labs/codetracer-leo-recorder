// A comment with non-ASCII text after a statement in an `if` body.
program if_non_ascii_comment_test.aleo {
    transition compute() -> u32 {
        let mut acc: u32 = 0u32;
        if acc == 0u32 {
            acc = acc + 5u32; // café
        }
        return acc;
    }

    transition main() -> u32 {
        return compute();
    }
}
