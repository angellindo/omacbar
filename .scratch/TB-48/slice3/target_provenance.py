"""TB-48 slice 3: prove the gate ran test binaries built from this checkout only.

1. Every `Running ... (<exe>)` line of the gate's cargo logs names an executable under
   /tmp/tb48t (the symlink to this checkout's target/), and that link resolves here.
2. Every dep-info file (`.d`) of those executables, of touchbar-recover and of the workspace
   crates the cases link, lists only sources in this checkout, the cargo/rustup homes or the
   target itself: no path from another checkout or copy of the workspace.
3. Each executable is newer than the start of this run (argv[2], epoch seconds), and every
   package under test was compiled in this run from this checkout (`Compiling` lines);
   the inner script cleans those packages first so nothing can be reused.
Relative paths in dep-info cannot tell a copy of the workspace from this checkout; 3 can.
Usage: target_provenance.py <gate-log-dir> <run-start-epoch>
"""
import re
import sys
from pathlib import Path

W = Path("/home/angellindo/.t3/worktrees/touchbar-customizer/t3-2f77e6de-239ed761e7311b5b")
TARGET = Path("/tmp/tb48t")
ALLOWED = (str(W) + "/", str(TARGET) + "/", "/home/angellindo/.cargo/", "/home/angellindo/.rustup/")
logdir, start = Path(sys.argv[1]), float(sys.argv[2])
assert TARGET.resolve() == W / "target", f"{TARGET} -> {TARGET.resolve()}"
bad = []
exes = []
for log in sorted(logdir.glob("cargo-*.log")):
    for exe in re.findall(r"Running [^(\n]+\(([^)]+)\)", log.read_text()):
        exes.append(Path(exe))
        if not exe.startswith(str(TARGET) + "/"):
            bad.append(f"{log.name}: ran {exe} outside {TARGET}")
deps = TARGET / "debug/deps"
dfiles = [Path(str(e) + ".d") for e in exes]
for stem in ("touchbar_recover", "tb_app", "tb_config", "tb_core", "tb_render"):
    dfiles += sorted(deps.glob(f"{stem}-*.d"))
seen = 0
for d in dfiles:
    if not d.is_file():
        bad.append(f"no dep-info {d}")
        continue
    seen += 1
    text = d.read_text().replace("\\ ", " ")
    for token in re.findall(r"(?:^|\s)(/[^\s:]+)", text, re.M):
        if not token.startswith(ALLOWED):
            bad.append(f"{d.name}: source outside this checkout: {token}")
for e in exes:
    if e.stat().st_mtime < start:
        bad.append(f"{e} predates this run: cargo reused a binary this run did not build")
compiled = {}
for log in sorted(logdir.glob("cargo-*.log")):
    for name, where in re.findall(r"Compiling (tb-[a-z]+) v[^ ]+ \(([^)]+)\)", log.read_text()):
        compiled.setdefault(name, set()).add(where)
for name, wheres in sorted(compiled.items()):
    for where in wheres:
        print(f"  compiled {name} from {where}")
        if where != f"{W}/crates/{name}":
            bad.append(f"{name} compiled from {where}, not this checkout")
for pkg in sorted({log.name.split("-test-")[0].removeprefix("cargo-") for log in logdir.glob("cargo-*-test-*.log")}):
    if pkg not in compiled:
        bad.append(f"{pkg} was not compiled in this run (its test binary may be stale)")
print(f"executables ran: {len(exes)}; dep-info files checked: {seen}")
for e in exes:
    print(f"  ran {e}")
if bad:
    print("CONTAMINATION:\n  " + "\n  ".join(sorted(set(bad))[:50]))
    sys.exit(1)
print("provenance: every executable and every source it was built from is this checkout's")
