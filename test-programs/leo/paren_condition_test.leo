// Ternaries whose condition is (or starts with) a parenthesised
// sub-expression.
//   sign = (a > 5) ? 1 : 2         -> 2
//   pick = (a + b) > 5 ? 10 : 20   -> 10   (7 > 5)
//   total = sign + pick            -> 12
program paren_condition_test.aleo {
    transition compute() -> u32 {
        let a: u32 = 3u32;
        let b: u32 = 4u32;
        let sign: u32 = (a > 5u32) ? 1u32 : 2u32;
        let pick: u32 = (a + b) > 5u32 ? 10u32 : 20u32;
        let total: u32 = sign + pick;
        return total;
    }

    transition main() -> u32 {
        return compute();
    }
}
