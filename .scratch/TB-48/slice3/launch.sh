#!/bin/bash
# TB-48 slice 3: run one inner script (arg 1, a path) under the shared thermal lock in a
# systemd --user unit, with a private HOME/XDG and this checkout's own target (/tmp/tb48t ->
# <worktree>/target). Prints the run dir. Receipt: <run>/receipt.txt and <run>/done.
set -eu
W=/home/angellindo/.t3/worktrees/touchbar-customizer/t3-2f77e6de-239ed761e7311b5b
S=$W/.scratch/TB-48/slice3; S2=$W/.scratch/TB-48/slice2
label=$1; inner=$2
ts=$(date -u +%Y%m%dT%H%M%SZ)
R=$S/$label-$ts; mkdir -p $R
cp "$inner" $R/inner.sh; chmod +x $R/inner.sh
U=tb48-s3-$label-$ts.service
cat > $R/run.sh <<EOS
#!/bin/bash
R=$R
cd $W || exit 99
source $S2/path.env; export PATH
export CARGO_HOME=/home/angellindo/.cargo RUSTUP_HOME=/home/angellindo/.rustup
export GIT_AUTHOR_NAME="\$(git config user.name)" GIT_AUTHOR_EMAIL="\$(git config user.email)"
export GIT_COMMITTER_NAME="\$GIT_AUTHOR_NAME" GIT_COMMITTER_EMAIL="\$GIT_AUTHOR_EMAIL"
export HOME=\$R/home XDG_STATE_HOME=\$R/xdg/state XDG_CONFIG_HOME=\$R/xdg/config XDG_CACHE_HOME=\$R/xdg/cache XDG_DATA_HOME=\$R/xdg/data
mkdir -p \$HOME \$XDG_STATE_HOME \$XDG_CONFIG_HOME \$XDG_CACHE_HOME \$XDG_DATA_HOME
git config --global --add safe.directory '*'
export CARGO_TARGET_DIR=/tmp/tb48t THERMAL_LOG=\$R/thermal-events.log RUN=\$R SEAL3=$(cat $W/.scratch/TB-48/contract/slice-3.seal)
finish() {
  rc=\$?
  { echo "unit=$U"; echo "label=$label"; echo "head_at_end=\$(git rev-parse HEAD)"
    echo "dirty=\$(git status --short --untracked-files=no -- crates scripts docs Cargo.toml Cargo.lock | wc -l)"
    echo "seal1=\$(cat .scratch/TB-48/contract/slice-1.seal)"; echo "seal2=\$(cat .scratch/TB-48/contract/slice-2.seal)"; echo "seal3=\$(cat .scratch/TB-48/contract/slice-3.seal 2>/dev/null)"
    echo "inner.rc=\$(cat \$R/inner.rc 2>/dev/null)"; echo "exit=\$rc"; echo "finished=\$(date -u +%FT%TZ)"; } > \$R/receipt.txt
  date -u +%FT%TZ > \$R/done
}
trap finish EXIT
trap 'exit 143' TERM INT HUP
echo "started=\$(date -u +%FT%TZ) pid=\$\$ head=\$(git rev-parse HEAD)" > \$R/start.txt
python3 $S2/thermal-command.py \$R/inner.sh > \$R/job.log 2>&1
EOS
chmod +x $R/run.sh
systemd-run --user --unit=$U --description="TB-48 slice 3 $label, temperature-only pauses" $R/run.sh >/dev/null
echo "$R"
