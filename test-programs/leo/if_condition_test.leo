// Statement-level `if` conditions the evaluator cannot decide as Leo
// does: an operator it does not implement (logical, bitwise, shift,
// `**`), a comparison of addresses, or a method it does not compute.
//   compute(5, 0): every condition is false, so acc stays 0.
//   from_zero_address(): the caller is not the zero address, so hits
//     stays 0.
//   negated(5, 0, false): Leo takes the `then` branch of each `if`, so
//     wrong, set only in an `else`, stays 0.
//   decided(5, 0): conditions the evaluator decides; both hold, so taken
//     becomes 1, then 2.
program if_condition_test.aleo {
    function compute(x: u32, y: u32) -> u32 {
        let mut acc: u32 = 0u32;
        if x > 0u32 && y > 0u32 { acc = acc + 1u32; }
        if y == 1u32 || x == 1u32 { acc = acc + 2u32; }
        if (x & 1u32) + 1u32 == 1u32 { acc = acc + 4u32; }
        if (y | 1u32) + 1u32 == 1u32 { acc = acc + 8u32; }
        if (x ^ y) + 1u32 == 1u32 { acc = acc + 16u32; }
        if x << 1u32 == 0u32 { acc = acc + 32u32; }
        if x >> 1u32 == 1u32 { acc = acc + 64u32; }
        if x ** 2u32 == 0u32 { acc = acc + 128u32; }
        if x.add(y) == 0u32 { acc = acc + 256u32; }
        if x != 5u32 ? true : false { acc = acc + 512u32; }
        return acc;
    }

    transition from_zero_address() -> u32 {
        let mut hits: u32 = 0u32;
        if self.caller == aleo1qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq3ljyzc { hits = hits + 1u32; }
        if (self.caller == aleo1qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq3ljyzc) { hits = hits + 2u32; }
        return hits;
    }

    function negated(x: u32, y: u32, done: bool) -> u32 {
        let mut right: u32 = 0u32;
        let mut wrong: u32 = 0u32;
        if !done { right = right + 1u32; } else { wrong = wrong + 1u32; }
        if (!done ? 1u32 : 0u32) == 1u32 { right = right + 1u32; } else { wrong = wrong + 1u32; }
        if x.gt(y) { right = right + 1u32; } else { wrong = wrong + 1u32; }
        return right + wrong;
    }

    function decided(x: u32, y: u32) -> u32 {
        let mut taken: u32 = 0u32;
        if x != y { taken = taken + 1u32; }
        if (x > y) { taken = taken + 1u32; }
        return taken;
    }

    transition main() -> u32 {
        let a: u32 = compute(5u32, 0u32);
        let b: u32 = from_zero_address();
        let c: u32 = negated(5u32, 0u32, false);
        let d: u32 = decided(5u32, 0u32);
        return a + b + c + d;
    }
}
