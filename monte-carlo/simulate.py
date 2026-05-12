"""
Monte Carlo simulation: how much does 5hr Energy actually help?

Model
-----
- Dev sleeps 11pm-7am (16 waking hours/day).
- A 5hr token window starts on the first prompt sent into a "cold" state.
- Burn duration: minutes of active coding before tokens deplete in a window.
- Without 5hr Energy: dev's first prompt of the day starts window 1. Each
  subsequent window starts the moment the previous one ends.
- With 5hr Energy: pings own the window boundaries. First ping lands at a
  random time of day, then every 5 hours after.

Random variables (per simulated day)
- Wake time:         normal(7:30am, 30min), clipped to [7:00, 9:00].
- Start delay:       uniform[0, 60min] — wake-to-first-prompt lag.
- Burn duration:     normal(120min, 20min), clipped to [90, 150].
- Per-window
  engagement:        normal(180min, 60min), clipped to [15, 300]. Fresh each
                     window — captures meetings, lunch, low-CC days, etc.
- First ping offset: uniform[0, 5hr) — when the keep-alive schedule lands.

Metric: productive coding minutes per day (summed across all windows).
"""

import random
import statistics

# All times are minutes-from-midnight.
WINDOW = 300            # 5 hours
BEDTIME = 23 * 60       # 11pm

WAKE_MEAN, WAKE_STD = 7 * 60 + 30, 30
WAKE_MIN, WAKE_MAX = 7 * 60, 9 * 60

BURN_MEAN, BURN_STD = 120, 20
BURN_MIN, BURN_MAX = 90, 150

START_DELAY_MAX = 60

ENGAGE_MEAN, ENGAGE_STD = 180, 60
ENGAGE_MIN, ENGAGE_MAX = 15, 300


def sample_wake() -> int:
    return max(WAKE_MIN, min(WAKE_MAX, int(random.gauss(WAKE_MEAN, WAKE_STD))))


def sample_burn() -> int:
    return max(BURN_MIN, min(BURN_MAX, int(random.gauss(BURN_MEAN, BURN_STD))))


def sample_start_delay() -> int:
    return random.randint(0, START_DELAY_MAX)


def sample_engagement() -> int:
    return max(ENGAGE_MIN, min(ENGAGE_MAX, int(random.gauss(ENGAGE_MEAN, ENGAGE_STD))))


def simulate_without(wake: int, burn: int, start_delay: int) -> int:
    """Dev's first prompt sets window boundaries. Per-window engagement varies."""
    productive = 0
    now = wake + start_delay
    while now < BEDTIME:
        window_end = min(BEDTIME, now + WINDOW)
        engagement = sample_engagement()
        productive += min(engagement, burn, window_end - now)
        # Dev waits out the window (whether blocked or satisfied); next prompt
        # opens the next window immediately.
        now = window_end
    return productive


def simulate_with(wake: int, burn: int, start_delay: int, ping_offset: int) -> int:
    """Pings fix window boundaries; per-window engagement is independent."""
    productive = 0
    now = wake + start_delay
    while now < BEDTIME:
        k = (now - ping_offset) // WINDOW
        window_end = min(BEDTIME, ping_offset + (k + 1) * WINDOW)
        engagement = sample_engagement()
        productive += min(engagement, burn, window_end - now)
        now = window_end
    return productive


def summary(name: str, xs_hours: list[float]) -> None:
    xs_sorted = sorted(xs_hours)
    p10 = xs_sorted[int(0.10 * len(xs_sorted))]
    p90 = xs_sorted[int(0.90 * len(xs_sorted))]
    print(f"{name:<26} {statistics.mean(xs_hours):>6.2f} "
          f"{statistics.median(xs_hours):>7.2f} {p10:>5.2f} {p90:>5.2f}")


def run(n_trials: int = 50_000, seed: int = 42):
    random.seed(seed)
    without, with_ = [], []
    for _ in range(n_trials):
        wake = sample_wake()
        burn = sample_burn()
        delay = sample_start_delay()
        ping_offset = random.randint(0, WINDOW - 1)
        without.append(simulate_without(wake, burn, delay) / 60)
        with_.append(simulate_with(wake, burn, delay, ping_offset) / 60)

    print(f"Monte Carlo — {n_trials:,} simulated days   |   random ping offset\n")
    print(f"{'Scenario':<26} {'mean':>6} {'median':>7}  {'p10':>4}  {'p90':>4}  (hours/day)")
    print("-" * 60)
    summary("Without 5hr Energy", without)
    summary("With 5hr Energy", with_)
    gain = statistics.mean(with_) - statistics.mean(without)
    pct = gain / statistics.mean(without) * 100
    print("-" * 60)
    print(f"Gain: {gain:+.2f} hr/day  ({pct:+.1f}%)")
    print()

    # Sensitivity: how does gain depend on average engagement?
    print("Sensitivity: gain vs. mean per-window engagement (std 60min):")
    print(f"{'mean engage':>14} {'without':>10} {'with':>9} {'gain':>9}")
    print("-" * 46)
    global ENGAGE_MEAN
    saved = ENGAGE_MEAN
    for mean_e in [60, 90, 120, 150, 180, 210, 240, 270]:
        ENGAGE_MEAN = mean_e
        random.seed(seed)
        wo, wi = [], []
        for _ in range(10_000):
            wake = sample_wake()
            burn = sample_burn()
            delay = sample_start_delay()
            po = random.randint(0, WINDOW - 1)
            wo.append(simulate_without(wake, burn, delay) / 60)
            wi.append(simulate_with(wake, burn, delay, po) / 60)
        wm, wim = statistics.mean(wo), statistics.mean(wi)
        print(f"{mean_e:>10}min  {wm:>9.2f}h {wim:>8.2f}h {wim-wm:>+8.2f}h")
    ENGAGE_MEAN = saved


if __name__ == "__main__":
    run()
