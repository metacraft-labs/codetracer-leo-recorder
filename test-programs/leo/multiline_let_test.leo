// A let-binding whose right-hand side continues on the next line.
// The structured parser must join the continuation line into the
// expression (b = a + 4 = 7), not bind `b` to the first line alone.
program multiline_let_test.aleo {
    transition compute() -> u32 {
        let a: u32 = 3u32;
        let b: u32 = a
            + 4u32;
        return b;
    }

    transition main() -> u32 {
        return compute();
    }
}
