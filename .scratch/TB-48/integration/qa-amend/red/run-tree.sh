#!/bin/bash
# $1 = tree dir (git archive of a commit, or a control mutant), $2 = log. Contract checks of the
# amended files only (python), private HOME/XDG/TMPDIR, nice 19, one CPU. No cargo.
set -u
cd "$1" || exit 99
H=$(mktemp -d /tmp/tb-qa-amend-home.XXXXXX); mkdir -p "$H/tmp" "$H/run"; chmod 700 "$H/run"
{
for pat in 'test_rehearsal*.py' test_hardware_runbook.py 'test_state_isolation_*.py'; do
  echo "== $pat tree=$1 $(date -u +%FT%TZ)"
  env -i PATH="$PATH" HOME="$H" XDG_CONFIG_HOME="$H/.config" XDG_STATE_HOME="$H/.local/state" \
    XDG_DATA_HOME="$H/.local/share" XDG_CACHE_HOME="$H/.cache" XDG_RUNTIME_DIR="$H/run" TMPDIR="$H/tmp" LANG=C.UTF-8 \
    nice -n 19 taskset -c 7 python3 -B -m unittest discover -s scripts/tests -p "$pat" -v
  echo "== rc=$?"
done
} > "$2" 2>&1
rm -rf "$H"
