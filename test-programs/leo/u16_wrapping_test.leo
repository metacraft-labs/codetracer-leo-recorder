// Wrapping arithmetic at the u16 boundary:
//   65535u16.add_wrapped(1u16)  -> 0
//   40000u16.mul_wrapped(2u16)  -> 80000 mod 65536 = 14464
program u16_wrapping_test.aleo {
    transition compute() -> u16 {
        let near_max: u16 = 65535u16;
        let one: u16 = 1u16;
        let wrapped_sum: u16 = near_max.add_wrapped(one);
        let big: u16 = 40000u16;
        let two: u16 = 2u16;
        let wrapped_prod: u16 = big.mul_wrapped(two);
        return wrapped_sum;
    }

    transition main() -> u16 {
        return compute();
    }
}
