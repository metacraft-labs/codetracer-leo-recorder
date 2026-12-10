// Bare `.aleo` dialect fixture for the conditional opcodes:
// `is.eq` (equality into a boolean register), `ternary` (select
// between two operands on a boolean register) and `assert.eq`
// (the instruction-level assertion, distinct from Leo's
// `assert_eq`).
//
// The recorder seeds each function's private inputs with the
// declaration-order index plus a base of 5, so in both functions
// r0 = 5 and r1 = 6.
//
// `passing` takes the ternary's false arm and asserts on a value
// that holds, so the assertion records no io_event and the
// function returns normally:
//   r2 = is.eq r0 r1        = false
//   r3 = ternary r2 r0 r1   = 6      (false arm: r1)
//   assert.eq r3 r1         holds    (6 == 6)
//   output r3               = 6
//
// `failing` takes the ternary's true arm and then asserts on two
// different inputs.  A failed `assert.eq` halts the function: it
// records one Error io_event, the `add` and `output` lines after it
// are never reached and the frame closes without a return value:
//   r2 = is.eq r0 r0        = true
//   r3 = ternary r2 r0 r1   = 5      (true arm: r0)
//   assert.eq r0 r1         fails    (5 != 6)
//   r4 = add r3 r1          not reached
//   output r4               not reached
program branch_ternary_aleo.aleo;

function passing:
    input r0 as u32.private;
    input r1 as u32.private;
    is.eq r0 r1 into r2;
    ternary r2 r0 r1 into r3;
    assert.eq r3 r1;
    output r3 as u32.private;

function failing:
    input r0 as u32.private;
    input r1 as u32.private;
    is.eq r0 r0 into r2;
    ternary r2 r0 r1 into r3;
    assert.eq r0 r1;
    add r3 r1 into r4;
    output r4 as u32.private;
