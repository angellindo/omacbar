# QA amendment of the integration contracts (TB-46 slice 1, TB-48 slice 1)

Integration candidate `b0de64b16c7ae075d876db1039cf83ae641be384` (parents `b1ce152` TB-48 and
`3285da1` TB-46/main). QA work only: no product file, hardware, tracker or other branch changed;
no push. Why each contract changed: `.scratch/TB-48/integration/merged/QA.md` (local) and the new
sections in `.scratch/TB-46/contract/spec-notes.md` (re-spec 3) and
`.scratch/TB-48/contract/spec-notes.md` (integration amendment).

## Seals

| Contract | Before (archived) | After | Changed |
|---|---|---|---|
| TB-46 slice 1 (tooling) | `sha256:c56950dc…` → `.scratch/TB-46/qa-respec-3/archive-cycle-2/` | `sha256:d73153eae23ba4b96b0e35627474b09584120f37e7eef686c53de3f69d5a14cb` | `test_rehearsal_run.py`, `test_hardware_runbook.py`, manifest `reason` |
| TB-48 slice 1 (behavior) | `sha256:0f6f66b3…` → `.scratch/TB-48/qa/integration-respec/archive/` | `sha256:8e999ff4ee486beaf163a0f5f9f2984003fe60b2601b3a7fa7a0b84e6a81cd8e` | `test_state_isolation_rehearsal.py`, manifest `reason` |
| TB-48 slices 2–4 | `7e6bf614…`, `70e1d531…`, `4402224f…` | unchanged | nothing |

Archived byte for byte with `SHA256SUMS`: both manifests, seals, evidence and spec-notes as they
were, the TB-46 final (PASS, 3285da1) and the four TB-48 finals (PASS, b1ce152). Those finals stay
valid for their own SHAs. The live evidence files keep every earlier run (including the failing
runs at b0de64b); the gate only appended.

## Red under the new seals (gate, real baselines)

Both ran with `scripts/pipeline-gate.py` (no flags) in an isolated detached checkout of the base
SHA, with the amended frozen files and contract overlaid (the same method as the 0f6f66b3 red run
on f3d8ec2), its own `CARGO_TARGET_DIR`, private HOME/XDG/TMPDIR, Rust 1.99.1, through the canonical
`thermal-command.py` (shared lock, start ≤65 °C, pause ≥74 °C until ≤64 °C, one CPU, nice 19, one
job, one test thread). The gate appended one run to the checkout's evidence, which started as a copy
of this branch's; the result (branch runs + that run, checked prefix-equal) was copied back. Full
gate logs: `gate-logs/`; wrapper output: `red-*.log`; scripts: `gate-inner.sh`, `thermal-command.py`.

- TB-46 slice 1 at `3285da1` (TB-46 as approved): `tests` FAILED, `runbook` FAILED. Failing tests
  (5 of 62, plus 1 of 12): the nominal run (both classes: "scenario symlink: missing or invalid
  save receipt", i.e. it still expects a save through the link), the target edit (both classes:
  the injection is never reached), `link-saved` (the run passes over an unprotected save that
  replaced the link), and `test_reset_personal_restore_and_key_mode_are_three_things` ("not
  implemented … follow-up"). The other 57 rehearsal tests and 11 runbook tests stay green.
- TB-48 slice 1 at `f3d8ec2` (slice 1 contract commit before the implementation): QA-01…QA-33
  `RED_MISSING_SYMBOL` (`tb_config::Backups` and the rest of the API absent), QA-34…38 and
  QA-40…43 `RED_BEHAVIOR` (no generation kept, new config 0644 instead of 0600), QA-39 (preserve)
  GREEN, `launcher-state` and `spawn-isolation` FAILED. seen_red = all 42 required, never_red empty.

## Relevant red with control inputs (python only, no cargo)

`red/run-tree.sh` ran the three amended checks (`test_rehearsal*.py`, `test_hardware_runbook.py`,
`test_state_isolation_*.py`) on `git archive` trees plus the amended test files, private HOME/XDG,
nice 19, one CPU. rc per check, failing tests count; mutants in `red/controls.diff`.

| Tree | rehearsal | runbook | isolation | What fails |
|---|---|---|---|---|
| 3285da1 (TB-46) | 1 | 1 | 1 | as in the gate run above; isolation: run stops at the symlink save |
| b1ce152 (TB-48, pre-receipt rehearsal) | 1 | 1 | 1 | 20; isolation: run stops at the first scenario, daemon never starts |
| b0de64b (integrated) | 0 | 0 | 0 | none (62 + 12 + 5 green) |
| control: caller `XDG_*` handed to the binaries | 1 | 0 | 1 | isolation: "was not handed the caller's XDG_STATE_HOME"; nominal: store outside the profile |
| control: simulator never starts the daemon | 1 | 0 | 1 | isolation and nominal: "simulator stage failed"; target edit never reached |
| control: cleanup deletes the generation store | 1 | 0 | 0 | nominal (both classes): generations gone |
| control: cleanup removes changed own files | 1 | 0 | 0 | nominal (both classes): the changed artifact removed |
| control: any save over the link accepted | 1 | 0 | 0 | `link-other-refusal` passes the run |
| control: settle adopts the current link target | 1 | 0 | 0 | target edit (both classes): run passes and restores over it |

`link-saved` under the "any save accepted" control still fails the run through `verify` (the link
is gone), so that case is held twice; it went red on the real 3285da1 tree.

## Theme-fixture environment changes

Scope noted in TB-48's spec-notes: only `env_remove("XDG_STATE_HOME")` (+ comment) at spawn sites;
`git diff 3285da1 b0de64b` over those files removes 0 lines; no assertion dropped.

## Green on the integrated tree and final records

Contract commit `995c21ea6dc75b2fbb58f5ab023708fda41d252f` (amended tests, seals, archives, red
evidence; no product file). `scripts/pipeline-gate.py --final` for all five slices, one at a time
through the same thermal wrapper, with `scripts/check.sh` (mirrors, 190 Python tests, fmt, clippy
`-D warnings`, `cargo test --workspace`, file size) green in each run:

| Slice | Seal | Final record |
|---|---|---|
| TB-46 s1 | `d73153ea…` | PASS @ 995c21ea, log `final-gate-logs/TB-46-2026-11-25T032821Z-slice-1-final` |
| TB-48 s1 | `8e999ff4…` | PASS @ 995c21ea (seen_red all 42 required, never_red empty), `final-gate-logs/TB-48-2026-11-25T035324Z-slice-1-final` |
| TB-48 s2 | `7e6bf614…` | PASS @ 995c21ea, `final-gate-logs/TB-48-2026-11-25T035902Z-slice-2-final` |
| TB-48 s3 | `70e1d531…` | PASS @ 995c21ea, `final-gate-logs/TB-48-2026-11-25T040320Z-slice-3-final` |
| TB-48 s4 | `4402224f…` | PASS @ 995c21ea, `final-gate-logs/TB-48-2026-11-25T040736Z-slice-4-final` |

The commit after 995c21e adds only these records, the appended evidence and logs under `.scratch/`.

### Two failed --final attempts first (environment, kept in full)

1. `attempt1-long-target/`: worktree `target/` (`CARGO_TARGET_DIR=<worktree>/target`). Every
   contract was green, but `check.sh` failed on TB-48 s1 QA-19
   (`a_socket_or_a_directory_at_the_config_path_is_refused`): `UnixListener::bind` inside the test
   panics with "path must be shorter than SUN_LEN". The fixture binds at
   `CARGO_TARGET_TMPDIR/config_generation_refusals/socket/home/.config/touchbar-customizer/config.toml`,
   169 bytes under the worktree path (limit 108). The panic is in the test's own setup, before
   any product code runs: an environment limit, not a product defect. The gate's own case run
   reported it GREEN because that `target/` had been seeded from `/tmp/tb48t`. Cargo reused a
   per-package test binary with `/tmp/tb48t/tmp` compiled in; check.sh's workspace build then
   rebuilt it with the long path. The same applies to the earlier QA-19 GREEN at b0de64b
   (`integration/merged`). TB-48's own approved finals ran with `CARGO_TARGET_DIR=/tmp/tb48t`.
2. `attempt2-tmpfs-quota/`: fresh short target in `/tmp`. The `/tmp` tmpfs quota ran out during
   linking (`LLVM ERROR: IO failure on output stream: Disk quota exceeded`); contracts showed
   COMPILE_ERROR / RED_BEHAVIOR from the broken build, nothing about the code.
3. Passing run: fresh private target `/var/tmp/tbqa-t` on disk. The socket path is 98 bytes there,
   and every binary was built in that target. `gate-inner.sh` takes it through `GATE_TARGET`.

Every attempt's run is in the evidence files (the gate appended; nothing removed). The previous
final records were archived before the gate deleted them.

Follow-up for the contract owner (not done here: sealed Rust file, outside this amendment): QA-19
passes only when `CARGO_TARGET_DIR` gives a socket path under 108 bytes. A checkout at a long path
with the default `target/` fails `check.sh` for that reason alone.
