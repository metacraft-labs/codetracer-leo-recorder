// A comment with non-ASCII text after a call, on the same line: a letter (é)
// and a non-letter (—), so the scanner steps over both kinds of character.
program non_ascii_comment_test.aleo {
    function compute() -> u32 {
        let a: u32 = 40u32;
        let b: u32 = a + 2u32;
        return b;
    }

    transition main() -> u32 {
        return compute(); // résultat — 42
    }
}
