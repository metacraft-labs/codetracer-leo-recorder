// A statement-level `if` inside a `for` whose closing brace shares a
// line with the loop's closing brace (`} }`).  The structured parser
// hands the loop body to `parse_block` without that last line, so the
// `if` is still open when the body runs out; skipping it must stop at
// the end of the body rather than read past it.
program if_in_for_shared_close_test.aleo {
    transition compute() -> u32 {
        let mut acc: u32 = 0u32;
        for i: u32 in 0u32..2u32 {
            if i == 1u32 {
                acc = acc + 5u32;
            } }
        return acc;
    }

    transition main() -> u32 {
        return compute();
    }
}
