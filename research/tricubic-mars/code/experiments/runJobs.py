#!/usr/bin/env python3
"""Run MATLAB jobs in parallel, one `matlab -batch` process per job.

Usage: python3 experiments/runJobs.py JOBFILE [-j N] [--threads T]

Each non-empty, non-# line of JOBFILE is `name<TAB>matlab command`. Every job
runs from the project root after `startup_trimars`, writes its console output
to results/logs/<name>.log, and is skipped if that log already ends in "JOB OK"
(so an interrupted batch can be resumed).
"""
import argparse
import concurrent.futures as cf
import pathlib
import subprocess
import time

MATLAB = "/Applications/MATLAB_R2026b.app/bin/matlab"
ROOT = pathlib.Path(__file__).resolve().parent.parent
LOGS = ROOT / "results" / "logs"


def run(name, cmd, threads):
    log = LOGS / f"{name}.log"
    if log.exists() and log.read_text(errors="replace").rstrip().endswith("JOB OK"):
        return name, "skipped", 0.0
    script = (f"startup_trimars; maxNumCompThreads({threads}); "
              f"try, {cmd}; disp('JOB OK'), "
              f"catch e, disp(getReport(e, 'extended')), exit(1), end")
    t0 = time.time()
    with log.open("w") as f:
        rc = subprocess.run([MATLAB, "-batch", script], cwd=ROOT, stdout=f,
                            stderr=subprocess.STDOUT).returncode
    return name, "ok" if rc == 0 else f"FAILED (rc={rc})", time.time() - t0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("jobfile")
    ap.add_argument("-j", type=int, default=8, help="concurrent MATLAB processes")
    ap.add_argument("--threads", type=int, default=1, help="computational threads per job")
    args = ap.parse_args()

    jobs = []
    for line in pathlib.Path(args.jobfile).read_text().splitlines():
        if line.strip() and not line.lstrip().startswith("#"):
            name, cmd = line.split("\t", 1)
            jobs.append((name.strip(), cmd.strip()))
    LOGS.mkdir(parents=True, exist_ok=True)

    print(f"{len(jobs)} jobs, {args.j} at a time, {args.threads} thread(s) each", flush=True)
    with cf.ThreadPoolExecutor(max_workers=args.j) as pool:
        futures = [pool.submit(run, n, c, args.threads) for n, c in jobs]
        for fut in cf.as_completed(futures):
            name, status, secs = fut.result()
            print(f"{time.strftime('%H:%M:%S')}  {name}: {status} ({secs / 60:.1f} min)", flush=True)


if __name__ == "__main__":
    main()
