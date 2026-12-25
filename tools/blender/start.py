"""Started by run.sh: runs a script and keeps what it prints in a file."""
import os, runpy, sys, time, traceback
args = sys.argv[sys.argv.index("--") + 1:]
log = open(args[0], "a", buffering=1, encoding="utf-8")
log.write("started\n")
sys.stdout = sys.stderr = log
sys.path.insert(0, os.path.dirname(args[1]))
sys.argv = args[1:]
began, how = time.time(), "ok"
try:
    runpy.run_path(args[1], run_name="__main__")
except BaseException:
    traceback.print_exc()
    how = "failed"
print(f"FINISHED {how} in {time.time() - began:.0f} s")
log.flush()
os._exit(0)
