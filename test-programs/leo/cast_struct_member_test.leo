// A narrowing cast applied to a member of a struct literal:
// Pair { lo: 300u32, hi: 1u32 }.lo as u8 == 300 mod 256 == 44.
program cast_struct_member_test.aleo {
    struct Pair {
        lo: u32,
        hi: u32,
    }

    transition compute() -> u8 {
        let narrow: u8 = Pair { lo: 300u32, hi: 1u32 }.lo as u8;
        return narrow;
    }

    transition main() -> u8 {
        return compute();
    }
}
