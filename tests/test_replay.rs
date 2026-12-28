//! Behaviour tests for the `replay` pipeline (`codetracer_leo_recorder::replay`).
//!
//! `replay` executes one function of a deployed Aleo program on the
//! built-in AVM interpreter and records the run as a CTFS bundle. These
//! tests replay small Aleo Instructions programs through the public API
//! (`replay_deployed_program`) and through the CLI `replay` subcommand,
//! then decode the bundle with `ct-print --full` and assert on what a
//! CodeTracer user sees: the register values, the lines they are shown
//! on, and the arguments of the replayed call.
//!
//! The decoder is a required prerequisite, exactly as for
//! `tests/test_tracer.rs`: `just test` builds it (`just build-ct-print`).

use std::collections::BTreeMap;
use std::path::{Path, PathBuf};
use std::process::Command;

use codetracer_leo_recorder::replay::{replay_deployed_program, DeployedProgram, ReplayConfig};

fn ct_print() -> PathBuf {
    let p = PathBuf::from(env!("CARGO_MANIFEST_DIR"))
        .join("..")
        .join("codetracer-trace-format-nim")
        .join(format!("ct-print{}", std::env::consts::EXE_SUFFIX));
    assert!(
        p.exists(),
        "these tests require ct-print at {}, and it is not built. Run `just \
         build-ct-print` (or `just test`).",
        p.display()
    );
    p
}

/// Decode the single `.ct` bundle in `out_dir` with `ct-print --full`.
fn dump_full(out_dir: &Path) -> serde_json::Value {
    let ct_files: Vec<_> = std::fs::read_dir(out_dir)
        .expect("read_dir")
        .filter_map(|e| e.ok())
        .map(|e| e.path())
        .filter(|p| p.extension().is_some_and(|ext| ext == "ct"))
        .collect();
    assert_eq!(ct_files.len(), 1, "expected one .ct bundle in {out_dir:?}");
    let output = Command::new(ct_print())
        .args(["--full", "--strip-paths"])
        .arg(&ct_files[0])
        .output()
        .expect("failed to run ct-print --full");
    assert!(
        output.status.success(),
        "ct-print --full failed: {}",
        String::from_utf8_lossy(&output.stderr)
    );
    serde_json::from_slice(&output.stdout).expect("ct-print --full emits JSON")
}

fn config(program_id: &str, function: &str, inputs: &[&str]) -> ReplayConfig {
    ReplayConfig {
        program_id: program_id.to_string(),
        function_name: function.to_string(),
        inputs: inputs.iter().map(|s| s.to_string()).collect(),
        endpoint: "http://127.0.0.1:1".to_string(),
    }
}

/// Replay `function` of `source` with `inputs`; return the decoded trace.
fn replay(source: &str, function: &str, inputs: &[&str]) -> serde_json::Value {
    let program_id = source
        .lines()
        .find_map(|l| l.trim().strip_prefix("program "))
        .expect("program line")
        .trim_end_matches(';')
        .to_string();
    let deployed = DeployedProgram {
        program_id: program_id.clone(),
        source: source.to_string(),
    };
    let tmp = tempfile::tempdir().expect("tempdir");
    replay_deployed_program(
        &deployed,
        &config(&program_id, function, inputs),
        tmp.path(),
    )
    .expect("replay should succeed");
    dump_full(tmp.path())
}

/// Replay and return the error instead of a trace.
fn replay_err(source: &str, function: &str, inputs: &[&str]) -> String {
    let deployed = DeployedProgram {
        program_id: "p.aleo".to_string(),
        source: source.to_string(),
    };
    let tmp = tempfile::tempdir().expect("tempdir");
    let err = replay_deployed_program(&deployed, &config("p.aleo", function, inputs), tmp.path())
        .expect_err("replay should fail");
    format!("{err:#}")
}

/// Every register value shown in the trace, by register name.
fn register_values(doc: &serde_json::Value) -> BTreeMap<String, i64> {
    let mut out = BTreeMap::new();
    for ev in doc["events"].as_array().expect("events") {
        if ev["kind"] != "step" {
            continue;
        }
        for v in ev["vars"].as_array().into_iter().flatten() {
            let name = v["varname"].as_str().expect("varname").to_string();
            let i = v["value"]["i"]
                .as_i64()
                .unwrap_or_else(|| panic!("{name} should be an Int: {v}"));
            out.insert(name, i);
        }
    }
    out
}

/// The line of the last step that shows each register. (The replayed
/// call's arguments are also listed on its first step.)
fn register_lines(doc: &serde_json::Value) -> BTreeMap<String, i64> {
    let mut out = BTreeMap::new();
    for ev in doc["events"].as_array().expect("events") {
        if ev["kind"] != "step" {
            continue;
        }
        for v in ev["vars"].as_array().into_iter().flatten() {
            out.insert(
                v["varname"].as_str().expect("varname").to_string(),
                ev["line"].as_i64().expect("step line"),
            );
        }
    }
    out
}

/// The arguments of the replayed call, as `(name, decoded value)`.
fn call_args(doc: &serde_json::Value, function: &str) -> Vec<(String, serde_json::Value)> {
    let entry = doc["events"]
        .as_array()
        .expect("events")
        .iter()
        .find(|e| e["kind"] == "call_entry" && e["function"] == function)
        .unwrap_or_else(|| panic!("no call_entry for {function}"));
    entry["args"]
        .as_array()
        .expect("args")
        .iter()
        .map(|a| {
            (
                a["varname"].as_str().expect("arg varname").to_string(),
                a["value"].clone(),
            )
        })
        .collect()
}

fn regs(pairs: &[(&str, i64)]) -> BTreeMap<String, i64> {
    pairs.iter().map(|(k, v)| (k.to_string(), *v)).collect()
}

const DIV_REM_PROGRAM: &str = "program divrem.aleo;

function main:
    input r0 as u32.public;
    input r1 as u32.public;
    div r0 r1 into r2;
    rem r0 r1 into r3;
    output r2 as u32.public;
";

/// `div` truncates and `rem` keeps the remainder: 17 / 5 = 3, 17 % 5 = 2.
#[test]
fn replay_div_and_rem_values() {
    let doc = replay(DIV_REM_PROGRAM, "main", &["17u32", "5u32"]);
    assert_eq!(
        register_values(&doc),
        regs(&[("r0", 17), ("r1", 5), ("r2", 3), ("r3", 2)])
    );
}

/// A zero divisor fails the replay with a named error instead of a trace.
#[test]
fn replay_div_by_zero_is_an_error() {
    let err = replay_err(DIV_REM_PROGRAM, "main", &["17u32", "0u32"]);
    assert!(err.contains("division by zero"), "got: {err}");
}

const MISSING_GET_PROGRAM: &str = "program missingget.aleo;

function main:
    input r0 as u32.public;
    add r0 1u32 into r1;
    get balances[r0] into r2;
    set r1 into balances[r0];
    add r2 10u32 into r3;
    output r3 as u32.public;
";

/// `get` of a key that is not in the supplied mapping state fails the
/// replay the same way a division by zero does: an error, no invented 0,
/// and the later `set` / `add` never run.
#[test]
fn replay_missing_mapping_get_is_an_error() {
    let err = replay_err(MISSING_GET_PROGRAM, "main", &["7u32"]);
    assert!(
        err.contains("balances") && err.contains('7'),
        "error must name the mapping and the key; got: {err}"
    );
    assert!(
        err.contains("supplied state"),
        "replay must say the key is not in the supplied state, not that it is absent on chain; got: {err}"
    );
    assert!(
        !err.contains("division by zero"),
        "missing get must not be reported as division by zero; got: {err}"
    );
}

/// `get` of a stored 0 returns 0; `get.or_use`, `contains` and `remove`
/// keep their existing behaviour on a missing key.
#[test]
fn replay_mapping_get_zero_and_missing_key_ops() {
    let program = "program mapops.aleo;

function main:
    input r0 as u32.public;
    set r0 into zeros[r0];
    get zeros[r0] into r1;
    get.or_use balances[r0] r0 into r2;
    contains balances[r0] into r3;
    remove balances[r0];
    contains balances[r0] into r4;
    output r1 as u32.public;
";
    let doc = replay(program, "main", &["0u32"]);
    assert_eq!(
        register_values(&doc),
        regs(&[("r0", 0), ("r1", 0), ("r2", 0), ("r3", 0), ("r4", 0),])
    );
}

/// `rem` by zero is an error too.
#[test]
fn replay_rem_by_zero_is_an_error() {
    let program = "program p.aleo;

function main:
    input r0 as u32.public;
    input r1 as u32.public;
    rem r0 r1 into r2;
    output r2 as u32.public;
";
    let err = replay_err(program, "main", &["17u32", "0u32"]);
    assert!(err.contains("modulo by zero"), "got: {err}");
}

const COMPARE_PROGRAM: &str = "program cmp.aleo;

function main:
    input r0 as u32.public;
    input r1 as u32.public;
    is.eq r1 5u32 into r2;
    is.neq r1 5u32 into r3;
    lt r1 5u32 into r4;
    lte r1 5u32 into r5;
    gt r1 5u32 into r6;
    gte r1 5u32 into r7;
    lt r1 r0 into r8;
    gt r0 r1 into r9;
    output r2 as boolean.public;
";

/// The comparison opcodes yield 1 (true) or 0 (false), including at the
/// boundary where both operands are equal (r1 = 5 against 5u32).
#[test]
fn replay_comparisons_at_the_boundary() {
    let doc = replay(COMPARE_PROGRAM, "main", &["17u32", "5u32"]);
    assert_eq!(
        register_values(&doc),
        regs(&[
            ("r0", 17),
            ("r1", 5),
            ("r2", 1), // 5 == 5
            ("r3", 0), // 5 != 5
            ("r4", 0), // 5 < 5
            ("r5", 1), // 5 <= 5
            ("r6", 0), // 5 > 5
            ("r7", 1), // 5 >= 5
            ("r8", 1), // 5 < 17
            ("r9", 1), // 17 > 5
        ])
    );
}

const TWO_FUNCTION_PROGRAM: &str = "program two.aleo;

function helper:
    input r0 as u32.public;
    add r0 1u32 into r1;
    output r1 as u32.public;

function main:
    input r0 as u32.public;
    input r1 as u32.public;
    add r0 r1 into r2;
    mul r2 r0 into r3;
    output r3 as u32.public;
";

/// Each register is shown on the line of the declaration or instruction
/// that defines it, inside the replayed function — here `main`, the
/// second function of the program (lines 8-13).
#[test]
fn replay_shows_registers_on_their_defining_lines() {
    let doc = replay(TWO_FUNCTION_PROGRAM, "main", &["3u32", "4u32"]);
    assert_eq!(
        register_lines(&doc),
        regs(&[("r0", 9), ("r1", 10), ("r2", 11), ("r3", 12)])
    );
    assert_eq!(
        register_values(&doc),
        regs(&[("r0", 3), ("r1", 4), ("r2", 7), ("r3", 21)])
    );
}

/// The replayed call carries the function's input registers as its
/// arguments, with the values the caller supplied.
#[test]
fn replay_records_inputs_as_call_arguments() {
    let doc = replay(TWO_FUNCTION_PROGRAM, "main", &["3u32", "4u32"]);
    let args = call_args(&doc, "main");
    let names: Vec<&str> = args.iter().map(|(n, _)| n.as_str()).collect();
    assert_eq!(names, ["r0", "r1"]);
    assert_eq!(args[0].1["kind"], "Int", "r0: {}", args[0].1);
    assert_eq!(args[0].1["i"], 3);
    assert_eq!(args[1].1["kind"], "Int", "r1: {}", args[1].1);
    assert_eq!(args[1].1["i"], 4);
}

/// Supplying fewer inputs than the function declares still replays it:
/// the supplied input is recorded, the missing one carries no value.
#[test]
fn replay_with_fewer_inputs_than_declared() {
    let program = "program few.aleo;

function main:
    input r0 as u32.public;
    input r1 as u32.public;
    add r0 r1 into r2;
    output r2 as u32.public;
";
    let doc = replay(program, "main", &["7u32"]);
    let args = call_args(&doc, "main");
    assert_eq!(args.len(), 2);
    assert_eq!(args[0].0, "r0");
    assert_eq!(args[0].1["i"], 7);
    assert_eq!(args[1].0, "r1");
    assert_ne!(
        args[1].1["kind"], "Int",
        "r1 was not supplied: {}",
        args[1].1
    );
}

/// A call whose destinations outnumber the callee's outputs binds the
/// outputs it has and leaves the rest unset, instead of aborting.
#[test]
fn replay_call_with_more_destinations_than_outputs() {
    let program = "program calls.aleo;

function one:
    input r0 as u32.public;
    add r0 1u32 into r1;
    output r1 as u32.public;

function main:
    input r0 as u32.public;
    call one r0 into r1 r2;
    output r1 as u32.public;
";
    let doc = replay(program, "main", &["41u32"]);
    let values = register_values(&doc);
    assert_eq!(values.get("r1"), Some(&42));
    assert_eq!(values.get("r2"), None);
}

/// Inputs take Aleo literal suffixes: an integer type (`u8`..`u128`,
/// `i8`..`i128`) or `scalar`.
#[test]
fn replay_accepts_typed_input_literals() {
    let program = "program lits.aleo;

function main:
    input r0 as u32.public;
    input r1 as i64.public;
    input r2 as scalar.public;
    input r3 as u32.public;
    output r0 as u32.public;
";
    let doc = replay(program, "main", &["10u32", "-5i64", "7scalar", "9"]);
    assert_eq!(
        register_values(&doc),
        regs(&[("r0", 10), ("r1", -5), ("r2", 7), ("r3", 9)])
    );
}

/// `field` and `group` literals are accepted too (`5field`, `3group`):
/// the `i` in `field` and the `u` in `group` do not start an integer
/// type suffix.
#[test]
fn replay_accepts_field_and_group_input_literals() {
    let program = "program lits.aleo;

function main:
    input r0 as field.public;
    input r1 as group.public;
    output r0 as field.public;
";
    let doc = replay(program, "main", &["5field", "3group"]);
    assert_eq!(register_values(&doc), regs(&[("r0", 5), ("r1", 3)]));
}

/// An integer suffix without its bit width (`10u`, `3i`) is not an Aleo
/// literal, and the replay rejects it.
#[test]
fn replay_rejects_a_suffix_without_bit_width() {
    let program = "program p.aleo;

function main:
    input r0 as u32.public;
    output r0 as u32.public;
";
    for bad in ["10u", "3i"] {
        let err = replay_err(program, "main", &[bad]);
        assert!(err.contains("invalid input value"), "{bad}: {err}");
    }
}

/// The CLI `replay` subcommand fetches the program (here from the mock
/// endpoint `ALEO_RPC_MOCK` selects), replays it and writes the bundle.
#[test]
fn cli_replay_writes_a_trace_of_the_fetched_program() {
    let tmp = tempfile::tempdir().expect("tempdir");
    let out_dir = tmp.path().join("out");
    let output = Command::new(env!("CARGO_BIN_EXE_codetracer-leo-recorder"))
        .args([
            "replay",
            "--program-id",
            "hello.aleo",
            "--function",
            "main",
            "--input",
            "3u32",
            "--input",
            "5u32",
            "--endpoint",
            "http://127.0.0.1:1",
            "--out-dir",
        ])
        .arg(&out_dir)
        .env("ALEO_RPC_MOCK", "1")
        .env_remove("CODETRACER_LEO_RECORDER_DISABLED")
        .output()
        .expect("run the recorder");
    assert!(
        output.status.success(),
        "replay failed: {}",
        String::from_utf8_lossy(&output.stderr)
    );
    let doc = dump_full(&out_dir);
    assert_eq!(
        register_values(&doc),
        regs(&[("r0", 3), ("r1", 5), ("r2", 8)])
    );
}
