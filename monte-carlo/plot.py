"""Plot the Monte Carlo simulation results from simulate.py."""

import random
import statistics

import matplotlib.pyplot as plt
import numpy as np

import simulate as sim


def run_main(n_trials: int = 50_000, seed: int = 42):
    random.seed(seed)
    without, with_ = [], []
    for _ in range(n_trials):
        wake = sim.sample_wake()
        burn = sim.sample_burn()
        delay = sim.sample_start_delay()
        ping_offset = random.randint(0, sim.WINDOW - 1)
        without.append(sim.simulate_without(wake, burn, delay) / 60)
        with_.append(sim.simulate_with(wake, burn, delay, ping_offset) / 60)
    return without, with_


def run_sweep(means, n_trials: int = 10_000, seed: int = 42):
    saved = sim.ENGAGE_MEAN
    rows = []
    for mean_e in means:
        sim.ENGAGE_MEAN = mean_e
        random.seed(seed)
        wo, wi = [], []
        for _ in range(n_trials):
            wake = sim.sample_wake()
            burn = sim.sample_burn()
            delay = sim.sample_start_delay()
            po = random.randint(0, sim.WINDOW - 1)
            wo.append(sim.simulate_without(wake, burn, delay) / 60)
            wi.append(sim.simulate_with(wake, burn, delay, po) / 60)
        rows.append((mean_e, statistics.mean(wo), statistics.mean(wi)))
    sim.ENGAGE_MEAN = saved
    return rows


def percentile(xs, p):
    xs_sorted = sorted(xs)
    return xs_sorted[int(p * len(xs_sorted))]


def main():
    print("Running main simulation...")
    without, with_ = run_main()
    wo_mean, wi_mean = statistics.mean(without), statistics.mean(with_)
    wo_p10, wo_p90 = percentile(without, 0.10), percentile(without, 0.90)
    wi_p10, wi_p90 = percentile(with_, 0.10), percentile(with_, 0.90)
    gain = wi_mean - wo_mean
    pct = gain / wo_mean * 100

    print("Running engagement sweep...")
    sweep = run_sweep([60, 90, 120, 150, 180, 210, 240, 270])

    fig, (ax1, ax2, ax3) = plt.subplots(1, 3, figsize=(16, 5))

    # --- Panel 1: histogram of productive hours/day ---
    bins = np.arange(0, 14.5, 0.25)
    ax1.hist(without, bins=bins, alpha=0.55, label="Without waking CC every 5hr",
             color="#d9534f", edgecolor="white", linewidth=0.3)
    ax1.hist(with_, bins=bins, alpha=0.55, label="With",
             color="#5cb85c", edgecolor="white", linewidth=0.3)
    ax1.axvline(wo_mean, color="#a02622", linestyle="--", linewidth=1.5)
    ax1.axvline(wi_mean, color="#2d7a2d", linestyle="--", linewidth=1.5)
    ax1.set_xlabel("Productive hours / day")
    ax1.set_ylabel("Simulated days")
    ax1.set_title("Distribution of daily productive hours\n(50,000 simulated days)")
    ax1.legend(loc="upper right")
    ax1.grid(alpha=0.25)

    # --- Panel 2: mean + p10/p90 comparison ---
    labels = ["Without waking CC\nevery 5hr", "With"]
    means = [wo_mean, wi_mean]
    p10s = [wo_p10, wi_p10]
    p90s = [wo_p90, wi_p90]
    err_low = [m - lo for m, lo in zip(means, p10s)]
    err_high = [hi - m for m, hi in zip(means, p90s)]
    colors = ["#d9534f", "#5cb85c"]
    x = np.arange(len(labels))
    bars = ax2.bar(x, means, yerr=[err_low, err_high], capsize=10,
                   color=colors, alpha=0.85, edgecolor="black",
                   error_kw={"elinewidth": 1.5, "ecolor": "#333"})
    for bar, m in zip(bars, means):
        ax2.text(bar.get_x() + bar.get_width() / 2, m + 0.1,
                 f"{m:.2f}h", ha="center", va="bottom", fontweight="bold")
    ax2.set_xticks(x)
    ax2.set_xticklabels(labels)
    ax2.set_ylabel("Productive hours / day")
    ax2.set_title(f"Mean (bar) with p10–p90 range (whiskers)\n"
                  f"Gain: +{gain:.2f} hr/day  ({pct:+.1f}%)")
    ax2.set_ylim(0, max(p90s) * 1.15)
    ax2.grid(alpha=0.25, axis="y")

    # --- Panel 3: engagement sweep ---
    eng = [r[0] for r in sweep]
    wo_s = [r[1] for r in sweep]
    wi_s = [r[2] for r in sweep]
    gains = [w - o for w, o in zip(wi_s, wo_s)]
    ax3.plot(eng, wo_s, "o-", color="#d9534f", label="Without waking CC every 5hr",
             linewidth=2, markersize=7)
    ax3.plot(eng, wi_s, "o-", color="#5cb85c", label="With",
             linewidth=2, markersize=7)
    ax3.fill_between(eng, wo_s, wi_s, color="#5cb85c", alpha=0.15)
    for e, o, w, g in zip(eng, wo_s, wi_s, gains):
        ax3.annotate(f"+{g:.2f}h", xy=(e, (o + w) / 2), ha="center",
                     fontsize=8, color="#2d7a2d", fontweight="bold")
    ax3.set_xlabel("Mean per-window engagement (min)")
    ax3.set_ylabel("Productive hours / day")
    ax3.set_title("Sensitivity: gain vs. engagement\n(more engaged = more benefit, plateaus ~+1h)")
    ax3.legend(loc="lower right")
    ax3.grid(alpha=0.25)

    fig.suptitle("Monte Carlo simulation",
                 fontsize=14, fontweight="bold", y=1.02)
    plt.tight_layout()

    out = "monte-carlo/simulation_result.png"
    plt.savefig(out, dpi=150, bbox_inches="tight")
    print(f"Saved: {out}")


if __name__ == "__main__":
    main()
