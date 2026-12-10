// Bare `.aleo` dialect fixture for `div`.  r0 is seeded to 5
// (input base 5), so r1 = 5 / 2 = 2 (integer division).
program div_aleo.aleo;

function divide:
    input r0 as u32.private;
    div r0 2u32 into r1;
    output r1 as u32.private;
