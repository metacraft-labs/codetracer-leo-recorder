// A method call on an associated constant (`group::GEN.double()`).
// The `::` in the receiver must not make the evaluator treat the
// whole expression as a `Family::method(...)` builtin call.
program group_const_method_test.aleo {
    transition compute() -> u32 {
        let g: group = group::GEN.double();
        let one: u32 = 1u32;
        return one;
    }

    transition main() -> u32 {
        return compute();
    }
}
