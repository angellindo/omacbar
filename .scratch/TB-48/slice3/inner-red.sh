#!/bin/bash
# TB-48 slice 3 red run on the implementation of slices 1-2 (5889053): lint the two new
# contract targets, run the gate under the slice 3 seal, then prove target provenance.
set -u
start=$(date +%s)
expected=5889053
head=$(git rev-parse HEAD)
echo "HEAD after lock: $head ($(date -u +%FT%TZ))"
case $head in $expected*) ;; *) echo "HEAD mismatch"; echo 97 > $RUN/inner.rc; exit 97;; esac
seal=$(cat .scratch/TB-48/contract/slice-3.seal); echo "seal3=$seal"
[ "$seal" = "$SEAL3" ] || { echo "seal3 mismatch"; echo 97 > $RUN/inner.rc; exit 97; }
real=$(realpath /tmp/tb48t); [ "$real" = "$PWD/target" ] || { echo "target mismatch $real"; echo 96 > $RUN/inner.rc; exit 96; }
pgrep -af 'pipeline-gate.py TB-48' | grep -v $$ && { echo "another TB-48 gate is running"; echo 94 > $RUN/inner.rc; exit 94; }
echo "env: HOME=$HOME XDG_STATE_HOME=$XDG_STATE_HOME CARGO_TARGET_DIR=$CARGO_TARGET_DIR JOBS=$CARGO_BUILD_JOBS TT=$RUST_TEST_THREADS TC=$RUSTUP_TOOLCHAIN"
git status --short --untracked-files=no -- crates scripts docs Cargo.toml Cargo.lock
echo "== clean the packages under test so the gate builds them from this checkout"
cargo clean -p tb-app -p tb-config 2>&1 | tail -2
echo "== clippy $(date -u +%FT%TZ)"
cargo clippy -p tb-config --test recover_terminal_validation --locked -- -D warnings 2>&1 | tail -40; c1=${PIPESTATUS[0]}
cargo clippy -p tb-app --test configurator_factory_reset --locked -- -D warnings 2>&1 | tail -40; c2=${PIPESTATUS[0]}
echo "clippy rc tb-config=$c1 tb-app=$c2" | tee $RUN/clippy.rc
echo "== gate $(date -u +%FT%TZ)"
python3 scripts/pipeline-gate.py TB-48 --slice 3 2>&1 | tee $RUN/gate.out; g=${PIPESTATUS[0]}
log=$(sed -n 's/^  log: //p' $RUN/gate.out)
echo "== provenance $(date -u +%FT%TZ)"
python3 -B .scratch/TB-48/slice3/target_provenance.py "$log" "$start" 2>&1 | tee $RUN/provenance.out; p=${PIPESTATUS[0]}
echo "gate.rc=$g provenance.rc=$p clippy=$c1/$c2"
[ $p = 0 ] && [ $c1 = 0 ] && [ $c2 = 0 ] && rc=0 || rc=1
echo $rc > $RUN/inner.rc; exit $rc
