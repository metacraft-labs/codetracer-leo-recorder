//! Behaviour tests for the Aleo-to-Leo source map
//! (`codetracer_leo_recorder::source_map::generate_source_map`).
//!
//! The source map pairs each instruction of a compiled Aleo function with
//! the Leo `let` binding it came from, in order, so a step on an Aleo
//! instruction can be shown on its Leo line. These tests pin that pairing
//! for programs with several functions and with nested blocks.

use codetracer_leo_recorder::source_map::generate_source_map;

const LEO: &str = "program two.aleo {
    transition first(a: u32, b: u32) -> u32 {
        let s: u32 = a + b;
        if a > b {
            let t: u32 = a - b;
        }
        let p: u32 = s * 2u32;
        return p;
    }

    transition second(x: u32) -> u32 {
        let y: u32 = x * 3u32;
        return y;
    }
}
";

const ALEO: &str = "program two.aleo;

function first:
    input r0 as u32.private;
    input r1 as u32.private;
    add r0 r1 into r2;
    sub r0 r1 into r3;
    mul r2 2u32 into r4;
    output r4 as u32.private;

function second:
    input r0 as u32.private;
    mul r0 3u32 into r1;
    output r1 as u32.private;
";

fn at(line: u32) -> Option<(String, u32)> {
    Some(("two.leo".to_string(), line))
}

/// The map lists every Aleo function of the program.
#[test]
fn source_map_lists_every_aleo_function() {
    let map = generate_source_map(LEO, ALEO);
    let mut names = map.function_names();
    names.sort();
    assert_eq!(names, ["first", "second"]);
    assert_eq!(map.instruction_count("first"), 3);
    assert_eq!(map.instruction_count("second"), 1);
}

/// Bindings inside a nested block (`if ... { let t ... }`) belong to the
/// enclosing function, and the bindings after the block do too.
#[test]
fn source_map_follows_bindings_through_nested_blocks() {
    let map = generate_source_map(LEO, ALEO);
    assert_eq!(map.resolve("first", 0), at(3)); // let s
    assert_eq!(map.resolve("first", 1), at(5)); // let t, inside the if
    assert_eq!(map.resolve("first", 2), at(7)); // let p, after the if
    assert_eq!(map.resolve("first", 3), None);
}

/// A function's body ends at its closing brace: the next function's
/// bindings map to that function, not to the one before it.
#[test]
fn source_map_keeps_functions_apart() {
    let map = generate_source_map(LEO, ALEO);
    assert_eq!(map.resolve("second", 0), at(12)); // let y
}

/// A `let` without a name is not a binding: it is skipped, and the
/// following bindings still map in order.
#[test]
fn source_map_skips_a_binding_without_a_name() {
    let leo = "program odd.aleo {
    transition main() -> u32 {
        let : u32 = 1u32;
        let z: u32 = 2u32 + 3u32;
        return z;
    }
}
";
    let aleo = "program odd.aleo;

function main:
    add 2u32 3u32 into r0;
    output r0 as u32.private;
";
    let map = generate_source_map(leo, aleo);
    assert_eq!(map.resolve("main", 0), Some(("odd.leo".to_string(), 4)));
}

/// A function written on one line ends on that line: the function declared
/// on the very next line is still read, and its bindings map to it.
#[test]
fn source_map_reads_the_function_after_a_one_line_function() {
    let leo = "program adj.aleo {
    function one() -> u32 { return 1u32; }
    transition main(x: u32) -> u32 {
        let y: u32 = x * 3u32;
        return y;
    }
}
";
    let aleo = "program adj.aleo;

closure one:
    output 1u32 as u32;

function main:
    input r0 as u32.private;
    mul r0 3u32 into r1;
    output r1 as u32.private;
";
    let map = generate_source_map(leo, aleo);
    assert_eq!(map.resolve("main", 0), Some(("adj.leo".to_string(), 4))); // let y
}
