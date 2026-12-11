// The bare `hash` method of a hash family surfaces through the same
// deterministic stub as `hash_to_field` (sum of args, typed field).
program hash_bare_method_test.aleo {
    transition compute() -> field {
        let h: field = BHP256::hash(5u32);
        return h;
    }

    transition main() -> field {
        return compute();
    }
}
