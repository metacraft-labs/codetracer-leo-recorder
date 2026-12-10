// A struct body may carry a block comment containing a colon; it must
// not be mistaken for a field.
program struct_comment_test.aleo {
    struct Range {
        /* invariant: lo <= hi */
        lo: u32,
        hi: u32,
    }

    transition main() -> u32 {
        let w: u32 = 8u32;
        return w;
    }
}
