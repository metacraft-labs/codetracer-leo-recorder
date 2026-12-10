#!/usr/bin/env bash
# `tests/verify-cli-convention-no-silent-skip.sh` must check the recorder
# that Cargo actually built, wherever Cargo's configuration puts it.
#
# Cargo writes its output to the directory `CARGO_TARGET_DIR` (or
# `build.target-dir`, or `--target-dir`) selects, and some CI hosts point
# it outside the checkout. The CLI verifier used to run the binary from a
# hard-coded `<checkout>/target/debug/`, so on such a host it stopped with
# "recorder binary not found", and with an older build left in `target/`
# it checked that stale binary instead of the one just built.
#
# The verifier runs on a scratch copy of this checkout (its sibling
# checkouts, which `Cargo.toml` reaches by relative path, are symlinked next
# to the copy), so this script never writes to the real checkout and does
# not depend on whether it already has a `target/` directory. It asserts:
#
#   1. With `CARGO_TARGET_DIR` pointing at an empty scratch directory, the
#      verifier exits 0, the recorder is built in that directory, and no
#      `target/` directory appears in the checkout.
#   2. With a stale recorder left at `target/debug/` (one whose `--help`
#      breaks the conventions), the verifier still exits 0: it checks the
#      binary Cargo built, not the stale one.
#   3. When the build cannot run (a `cargo` that always fails is first on
#      PATH), the verifier exits non-zero and reports no success.
#
# Case 1 builds the recorder from scratch, so this script takes about as
# long as a clean debug build.
#
# Wire-up: `just lint` runs this script (`just verify-cli-convention-target-dir`).
#
# Exit codes: 0 every assertion held; 1 an assertion failed (printed first).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
WORKSPACE="$(cd "${REPO_ROOT}/.." && pwd)"
REPO_NAME="$(basename "${REPO_ROOT}")"
RECORDER="codetracer-leo-recorder"

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

SCRATCH="$(mktemp -d)"
trap 'rm -rf "${SCRATCH}"' EXIT

# A copy of the checkout without its build output or VCS metadata, beside
# symlinks to every sibling of the real checkout.
COPY_WORKSPACE="${SCRATCH}/workspace"
COPY="${COPY_WORKSPACE}/${REPO_NAME}"
mkdir -p "${COPY}"
for sibling in "${WORKSPACE}"/* "${WORKSPACE}"/.[!.]*; do
  [[ -e "${sibling}" ]] || continue
  [[ "$(basename "${sibling}")" == "${REPO_NAME}" ]] && continue
  ln -s "${sibling}" "${COPY_WORKSPACE}/$(basename "${sibling}")"
done
tar -C "${REPO_ROOT}" --exclude=./target --exclude=./.git -cf - . | tar -C "${COPY}" -xf -
VERIFIER="${COPY}/tests/verify-cli-convention-no-silent-skip.sh"

TARGET_DIR="${SCRATCH}/cargo-target"
mkdir -p "${TARGET_DIR}"

run_verifier() {
  # run_verifier <log> [env assignments...]: the verifier's exit status.
  local log="$1"
  shift
  local status=0
  env "$@" CARGO_TARGET_DIR="${TARGET_DIR}" bash "${VERIFIER}" > "${log}" 2>&1 || status=$?
  return "${status}"
}

# ---------------------------------------------------------------------------
# 1. The verifier follows CARGO_TARGET_DIR.
# ---------------------------------------------------------------------------

status=0
run_verifier "${SCRATCH}/fresh.log" || status=$?
if [[ "${status}" -ne 0 ]]; then
  cat "${SCRATCH}/fresh.log" >&2
  fail "verifier exited ${status} with CARGO_TARGET_DIR outside the checkout; expected 0"
fi
echo "ok: verifier exits 0 with CARGO_TARGET_DIR outside the checkout"

if [[ ! -x "${TARGET_DIR}/debug/${RECORDER}" && ! -x "${TARGET_DIR}/debug/${RECORDER}.exe" ]]; then
  fail "the recorder was not built in CARGO_TARGET_DIR (${TARGET_DIR}/debug)"
fi
echo "ok: the recorder was built in CARGO_TARGET_DIR"

[[ ! -e "${COPY}/target" ]] ||
  fail "the verifier created target/ in the checkout although CARGO_TARGET_DIR points elsewhere"
echo "ok: no target/ directory created in the checkout"

# ---------------------------------------------------------------------------
# 2. A stale binary under target/debug/ is not what gets verified.
# ---------------------------------------------------------------------------

mkdir -p "${COPY}/target/debug"
for stale in "${COPY}/target/debug/${RECORDER}" "${COPY}/target/debug/${RECORDER}.exe"; do
  cat > "${stale}" <<'EOF'
#!/usr/bin/env bash
# A stale recorder build: its --help still offers --format.
echo "stale codetracer-leo-recorder --format <FORMAT> --out-dir --help --version ct print"
EOF
  chmod +x "${stale}"
done

status=0
run_verifier "${SCRATCH}/stale.log" || status=$?
if [[ "${status}" -ne 0 ]]; then
  cat "${SCRATCH}/stale.log" >&2
  fail "verifier exited ${status} with a stale binary in target/debug/; it must check the binary Cargo built"
fi
echo "ok: verifier ignores a stale binary in target/debug/"
rm -rf "${COPY}/target"

# ---------------------------------------------------------------------------
# 3. A build that cannot run still fails the verifier.
# ---------------------------------------------------------------------------

STUB_BIN="${SCRATCH}/failing-cargo"
mkdir -p "${STUB_BIN}"
cat > "${STUB_BIN}/cargo" <<'EOF'
#!/usr/bin/env bash
echo "stub cargo: refusing to build" >&2
exit 1
EOF
chmod +x "${STUB_BIN}/cargo"

status=0
run_verifier "${SCRATCH}/failing.log" PATH="${STUB_BIN}:${PATH}" || status=$?
if [[ "${status}" -eq 0 ]] || grep -q "all checks passed" "${SCRATCH}/failing.log"; then
  cat "${SCRATCH}/failing.log" >&2
  fail "verifier passed although cargo could not build the recorder"
fi
echo "ok: verifier fails (exit ${status}) when the build fails"

echo "verify-cli-convention-target-dir: all checks passed"
