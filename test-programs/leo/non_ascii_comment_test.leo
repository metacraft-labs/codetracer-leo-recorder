// A comment with non-ASCII text after a call, on the same line.
program non_ascii_comment_test.aleo {
    function compute() -> u32 {
        let a: u32 = 40u32;
        let b: u32 = a + 2u32;
        return b;
    }

    transition main() -> u32 {
        return compute(); // résultat
    }
}
