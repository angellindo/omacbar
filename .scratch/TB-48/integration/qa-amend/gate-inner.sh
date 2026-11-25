#!/bin/bash
# $1 = checkout dir, $2 = ticket, $3 = slice, $4.. = extra gate flags. Private HOME/XDG/TMPDIR,
# own CARGO_TARGET_DIR inside the checkout (or $GATE_TARGET: a short private path, since the frozen
# socket case binds under CARGO_TARGET_TMPDIR and needs it below SUN_LEN), Rust 1.99.1 directly (RUSTUP_TOOLCHAIN from the wrapper).
set -u
cd "$1" || exit 99
H=$(mktemp -d /tmp/tb-qa-amend-gate.XXXXXX); mkdir -p "$H/tmp" "$H/run"; chmod 700 "$H/run"
echo "head=$(git rev-parse HEAD) seal=$(cat .scratch/$2/contract/slice-$3.seal) start=$(date -u +%FT%TZ) toolchain=$RUSTUP_TOOLCHAIN"
env -i PATH="$HOME_CARGO/bin:/usr/local/bin:/usr/bin" CARGO_HOME="$HOME_CARGO" RUSTUP_HOME="$RUSTUP_HOME_DIR" \
  RUSTUP_TOOLCHAIN="$RUSTUP_TOOLCHAIN" CARGO_BUILD_JOBS=1 RUST_TEST_THREADS=1 LP_NUM_THREADS=1 \
  CARGO_TARGET_DIR="${GATE_TARGET:-$1/target}" HOME="$H" XDG_CONFIG_HOME="$H/.config" XDG_STATE_HOME="$H/.local/state" \
  XDG_DATA_HOME="$H/.local/share" XDG_CACHE_HOME="$H/.cache" XDG_RUNTIME_DIR="$H/run" TMPDIR="$H/tmp" LANG=C.UTF-8 \
  python3 -B scripts/pipeline-gate.py "$2" --slice "$3" "${@:4}"
rc=$?; echo "gate rc=$rc end=$(date -u +%FT%TZ)"; rm -rf "$H"; exit $rc
