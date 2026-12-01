import csv
import statistics
import subprocess

PAT = "./pat"
SAVINA = "test/examples/savina/"
OUTPUT = "bench/results.csv"
RUNS = 5

# (name, file, parameter that is varied, sizes, fixed arguments)
BENCHMARKS = [
    ("ping_pong", "ping_pong.pat", "pings", [25000, 50000, 75000, 100000], []),
    ("ping_pong_strict", "ping_pong_strict.pat", "pings", [25000, 50000, 75000, 100000], []),
    ("count", "count.pat", "messages", [25000, 50000, 75000, 100000], []),
    ("kfork", "kfork.pat", "messages", [1250, 2500, 3750, 5000], []),
    ("philosopher", "philosopher.pat", "rounds", [1250, 2500, 3750, 5000], []),
    ("thread_ring", "thread_ring.pat", "rounds", [25000, 50000, 75000, 100000], ["--actors", "100"]),
    ("fib", "fib.pat", "n", [5, 10, 15, 20], []),
    ("fib_pairs", "fib_pairs.pat", "n", [5, 10, 15, 20], []),
    ("fib_tree", "fib_tree.pat", "n", [5, 10, 15, 20], []),
    ("lists_robotsn", "lists/robotsn.pat", "robots", [1250, 2500, 3750, 5000], []),
]


def interpreter_ms(path, args):
    result = subprocess.run(
        [PAT, "--no-print", "--no-sleep", "--time-interpreter", path, "--"] + args,
        check=True,
        capture_output=True,
        text=True,
    )
    return float(result.stderr)


def main():
    with open(OUTPUT, "w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["benchmark", "parameter", "size", "run", "ms"])
        for name, file, parameter, sizes, fixed in BENCHMARKS:
            for size in sizes:
                times = []
                for run in range(1, RUNS + 1):
                    ms = interpreter_ms(SAVINA + file, ["--" + parameter, str(size)] + fixed)
                    writer.writerow([name, parameter, size, run, ms])
                    times.append(ms)
                print(f"{name:>16} {parameter}={size:<8} median {statistics.median(times):10.1f} ms")


if __name__ == "__main__":
    main()
