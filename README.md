# 5hr Energy for Claude Code

A little caffeine shot for your Claude Code usage window. ☕

## The Problem

Claude Code's usage limit resets on a rolling 5-hour window — but here's the catch: **the clock doesn't start until you send your first prompt.**

Here's how it usually plays out: you sit down to code, send your first prompt, and the window starts ticking. Then you go *hard* — and within the first 1–2 hours, you've burnt through all your tokens. Now you're stuck twiddling your thumbs for the remaining 3–4 hours of a window you can't even use, waiting for the next cycle to start. Painful.

## The Solution

What if the window had already been ticking for 3 hours **before** you sat down? Then you'd burn through your tokens in the last 2 hours of that cycle, and right as you're hitting your stride — *boom* — a brand new 5-hour window kicks in with a fresh tank of tokens. Two full token allowances back-to-back, instead of one + a long sad wait.

This project automatically says **"hi"** to Claude Code every 5 hours, so by the time *you* show up to work, the window is already nicely worn in. It's basically a tiny robot that pokes Claude awake on your behalf, so the timing works in your favor.

## How It Works

A scheduled task (launchd on macOS, Task Scheduler on Windows) runs Claude Code in the background at set intervals and sends it a harmless prompt. That's it. No magic, just well-timed greetings.

[![demo video](https://img.youtube.com/vi/mKxMDE5DtVk/0.jpg)](https://www.youtube.com/watch?v=mKxMDE5DtVk)

## How Much Does It Actually Help?

A Monte Carlo simulation ([monte-carlo/simulate.py](monte-carlo/simulate.py)) over 50,000 simulated days models a heavy user with realistic behavior — wake time ~7:30am, a 0–60 min lag before the first prompt, burn budget ~2hr per window, and per-window engagement that varies (mean 3hr, std 1hr, capturing meetings, lunch, low-CC days). The keep-alive's first ping of the day lands at a random time:

![Simulation result](monte-carlo/simulation_result.png)

| Scenario | Productive hrs/day (mean) | p10 | p90 |
|---|---|---|---|
| Without 5hr Energy | 5.89 | 4.67 | 7.13 |
| With 5hr Energy | 6.84 | 5.40 | 8.33 |
| **Gain** | **+0.95 hr/day (+16.0%)** | | |

### Where does the gain come from?

Entirely from windows where the dev engages enough to hit the rate limit. In low-engagement windows the dev never burns the budget, so 5hr Energy can't help. Sweeping mean per-window engagement shows the effect plateauing at ~1hr/day once engagement comfortably exceeds the burn budget:

| Avg engagement/window | Without | With | Gain |
|---|---|---|---|
| 60 min  | 3.27h | 3.82h | +0.55h |
| 120 min | 4.97h | 5.79h | +0.83h |
| 180 min | 5.89h | 6.84h | **+0.95h** |
| 240 min | 6.14h | 7.11h | +0.97h |
| 270 min | 6.17h | 7.13h | +0.97h |

The project's value scales with how often you're token-limited. Light-CC users get proportionally less; for a heavy user, it buys back roughly **+1 productive hour per day**.

### Lifetime Gain by Using This Project 🚀

Assume +1 productive hour/day, every day, for 50 years:

`1 hr/day × 365.25 days × 50 years = 18,262.5 hours`

That extra hour, compounded over half a century, buys you:

- 🛌 **~761 days** of pure, uninterrupted, 24/7 coding (≈ **2.08 years** of your life back)
- 💼 **~2,283 extra workdays** — or **~9.1 work-years** at a normal 8h/day, 250 days/year pace
- 🏗️ Almost enough hours to build the Great Pyramid of Giza (~20-year project).
- 🎧 Time to listen to **every Blur studio album back-to-back ~2,285 times** — from *Leisure* through *The Ballad of Darren* — and still have a couple hours left over

## How to Use

In Claude Code run skill:

`/hydrate-cc-with-5hr-energy`

## Disclaimer

- Windows script has **NOT** been tested. If anyone can help, please test.
- This doesn't give you more tokens — it just helps the 5-hour window line up with when you actually work. (see the simulation result)
- Don't drink this project.
