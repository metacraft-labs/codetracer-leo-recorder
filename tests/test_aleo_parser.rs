//! Behaviour tests for the public Aleo Instructions parser
//! (`codetracer_leo_recorder::tracer::{parse_aleo_program, parse_aleo_instruction}`),
//! which the record and replay pipelines both use to read compiled and
//! deployed programs.

use codetracer_leo_recorder::tracer::{
    parse_aleo_instruction, parse_aleo_program, AleoInstruction, Operand,
};

/// A `function` header ends the block before it even when no blank line
/// separates the two functions.
#[test]
fn parse_aleo_program_function_header_ends_previous_block() {
    let src = "program t.aleo;\n\nfunction first:\n    add 1u32 2u32 into r0;\n    output r0 as u32.private;\nfunction second:\n    add 3u32 4u32 into r0;\n    output r0 as u32.private;\n";
    let fns = parse_aleo_program(src);
    let names: Vec<&str> = fns.iter().map(|f| f.name.as_str()).collect();
    assert_eq!(names, vec!["first", "second"]);
    assert_eq!(fns[0].instructions.len(), 1);
    assert_eq!(fns[0].outputs, vec![0]);
    assert_eq!(fns[1].instructions.len(), 1);
}

/// `is.eq` parses into an equality comparison with its operands and
/// destination register.
#[test]
fn parse_aleo_instruction_is_eq() {
    match parse_aleo_instruction("is.eq r0 r1 into r2;") {
        Some(AleoInstruction::IsEq { src1, src2, dest }) => {
            assert!(matches!(src1, Operand::Register(0)));
            assert!(matches!(src2, Operand::Register(1)));
            assert_eq!(dest, 2);
        }
        other => panic!("expected IsEq, got {other:?}"),
    }
}
