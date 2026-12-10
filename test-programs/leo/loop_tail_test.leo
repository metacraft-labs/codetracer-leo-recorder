// A statement after a bounded for-loop must run exactly once.
//   acc = 10; for i in 0..2 { acc += i }  -> acc = 11
//   doubled = acc * 2 = 22
program loop_tail_test.aleo {
    transition compute() -> u32 {
        let mut acc: u32 = 10u32;
        for i: u32 in 0u32..2u32 {
            acc = acc + i;
        }
        let doubled: u32 = acc * 2u32;
        return doubled;
    }

    transition main() -> u32 {
        return compute();
    }
}
