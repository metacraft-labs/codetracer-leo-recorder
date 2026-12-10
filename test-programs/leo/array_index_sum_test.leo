// Arithmetic between two array element reads:
// total = xs[0] + xs[2] = 10 + 30 = 40.
program array_index_sum_test.aleo {
    transition compute() -> u32 {
        let xs: [u32; 3] = [10u32, 20u32, 30u32];
        let total: u32 = xs[0u32] + xs[2u32];
        return total;
    }

    transition main() -> u32 {
        return compute();
    }
}
