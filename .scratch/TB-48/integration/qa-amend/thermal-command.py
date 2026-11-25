"""Like .scratch/overnight-command.py, but pause the job's process group only for TEMPERATURE.

Same shared lock (.scratch/overnight-command.lock), same start barrier (<=65 C), same pause (>=74 C)
and resume (<=64 C) thresholds, same one CPU / nice 19 / uclamp max 128 / one job / one test thread.
Difference: no regular 24 ms run / 70 ms SIGSTOP duty cycle. Temperature is sampled every 100 ms
without stopping the job; every thermal pause is logged with wall-clock start and end (UTC, ns)
to $THERMAL_LOG so a pause inside a timing window can be matched against the test output.
"""
import fcntl
import os
import signal
import subprocess
import sys
import time
from pathlib import Path

REPO = Path("/home/angellindo/Documents/proyectos/touchbar-customizer")
if len(sys.argv) < 2:
    sys.exit("supply a command")
log = open(os.environ["THERMAL_LOG"], "a", buffering=1)


def note(msg):
    line = f"{time.time_ns()} {time.strftime('%FT%TZ', time.gmtime())} {msg}"
    log.write(line + "\n")
    print(line, flush=True)


lockfile = (REPO / ".scratch/overnight-command.lock").open("a")
note("waiting for shared thermal lock")
fcntl.flock(lockfile, fcntl.LOCK_EX)
note("lock acquired")
sensors = [
    s for n in Path("/sys/class/hwmon").glob("hwmon*/name")
    if n.read_text().strip() == "coretemp" for s in n.parent.glob("temp*_input")
]
if not sensors:
    sys.exit("CPU temperature unavailable")


def temperature():
    return max(int(s.read_text()) for s in sensors) / 1000


while temperature() > 65:
    time.sleep(0.4)
cpu = max(os.sched_getaffinity(0))
env = dict(os.environ, CARGO_BUILD_JOBS="1", RUST_TEST_THREADS="1", LP_NUM_THREADS="1", RUSTUP_TOOLCHAIN="1.99.1")
note(f"start: CPU {cpu}, {temperature():.0f} C")
proc = subprocess.Popen(["nice", "-n", "19", "taskset", "-c", str(cpu), "uclampset", "-M", "128", *sys.argv[1:]],
                        env=env, start_new_session=True)


def send(sig):
    try:
        os.killpg(proc.pid, sig)
    except ProcessLookupError:
        pass


def interrupted(signum, _frame):
    raise SystemExit(128 + signum)


for sig in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
    signal.signal(sig, interrupted)
peak = 0
pauses = 0
try:
    while proc.poll() is None:
        time.sleep(0.1)
        temp = temperature()
        peak = max(peak, temp)
        if temp >= 74:
            send(signal.SIGSTOP)
            pauses += 1
            note(f"PAUSE start at {temp:.0f} C")
            while temperature() > 64 and proc.poll() is None:
                time.sleep(0.35)
            send(signal.SIGCONT)
            note(f"PAUSE end at {temperature():.0f} C")
finally:
    if proc.poll() is None:
        send(signal.SIGCONT)
        send(signal.SIGKILL)
        proc.wait()
        note("job killed on stop")
note(f"end: peak {peak:.0f} C, thermal pauses {pauses}, exit {proc.returncode}")
sys.exit(proc.returncode if proc.returncode >= 0 else 128 - proc.returncode)
