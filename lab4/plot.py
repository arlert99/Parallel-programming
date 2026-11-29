import csv
from collections import defaultdict
from pathlib import Path
import matplotlib.pyplot as plt

WORK_DIR = Path(__file__).resolve().parent
CSV_PATH = WORK_DIR / "result.csv"


def load_results(csv_path: Path):
    # raw[block][size] = [t1, t2, ...]
    raw = defaultdict(lambda: defaultdict(list))
    blocks_order = []
    sizes_set = set()

    with csv_path.open("r", newline="", encoding="utf-8-sig") as f:
        reader = csv.DictReader(f)
        for row in reader:
            n = int(row["size"])
            blk = row["block"].strip()
            t = float(row["time_sec"])

            sizes_set.add(n)
            if blk not in blocks_order:
                blocks_order.append(blk)
            raw[blk][n].append(t)

    sizes = sorted(sizes_set)
    avg_data = {
        blk: {n: sum(ts) / len(ts) for n, ts in sizes_map.items()}
        for blk, sizes_map in raw.items()
    }
    return sizes, blocks_order, avg_data


def plot_execution_time(sizes, blocks_order, avg_data, out_path: Path):
    plt.figure(figsize=(10, 6))

    for blk in blocks_order:
        xs = [n for n in sizes if n in avg_data[blk]]
        ys = [avg_data[blk][n] for n in xs]
        plt.plot(xs, ys, marker="o", linewidth=2, label=f"Block {blk}")

    plt.title("CUDA: Execution Time vs Matrix Size")
    plt.xlabel("Matrix Size (N)")
    plt.ylabel("Time (seconds)")
    plt.xticks(sizes)
    plt.grid(True, which="both", linestyle="--", alpha=0.5)
    plt.legend()
    plt.tight_layout()
    plt.savefig(out_path, dpi=200)
    plt.close()


def plot_speedup(sizes, blocks_order, avg_data, out_path: Path):
    base_blk = "8x8" if "8x8" in avg_data else blocks_order[0]
    plt.figure(figsize=(10, 6))

    for blk in blocks_order:
        xs = []
        ys = []
        for n in sizes:
            if n in avg_data[blk] and n in avg_data[base_blk] and avg_data[blk][n] > 0:
                xs.append(n)
                ys.append(avg_data[base_blk][n] / avg_data[blk][n])
        plt.plot(xs, ys, marker="o", linewidth=2, label=f"{base_blk} / {blk}")

    plt.axhline(1.0, color="gray", linestyle="--", linewidth=1.2, label=f"Baseline ({base_blk})")
    plt.title(f"CUDA: Speedup vs {base_blk}")
    plt.xlabel("Matrix Size (N)")
    plt.ylabel(f"Speedup S = T_{base_blk} / T_block")
    plt.xticks(sizes)
    plt.grid(True, which="both", linestyle="--", alpha=0.5)
    plt.legend()
    plt.tight_layout()
    plt.savefig(out_path, dpi=200)
    plt.close()


def main():
    if not CSV_PATH.exists():
        raise FileNotFoundError(f"Не найден файл {CSV_PATH}")

    sizes, blocks_order, avg_data = load_results(CSV_PATH)
    plot_execution_time(sizes, blocks_order, avg_data, WORK_DIR / "graph_time_cuda.png")
    plot_speedup(sizes, blocks_order, avg_data, WORK_DIR / "graph_speedup_cuda.png")
    print("Готово: созданы graph_time_cuda.png и graph_speedup_cuda.png")


if __name__ == "__main__":
    main()