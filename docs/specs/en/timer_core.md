# `timer_core` Design Specification & Verification Plan

> **Dil / Language:** [Türkçe](../tr/timer_core.md) | English

## 1. Overview

`timer_core` is a 32-bit, bus-agnostic bidirectional hardware timer with an auto-reload register (`arr`), a synchronous count clear (`clr`), and an independent rollover/underflow event counter with synchronous clear (`evc`).

## 2. Port Interface

| Signal | Direction | Width | Description |
| :--- | :---: | :---: | :--- |
| `clk` | `input` | 1 | System clock (rising-edge triggered) |
| `rst_n` | `input` | 1 | Asynchronous active-low reset (`count <= 0`, `events <= 0`) |
| `en` | `input` | 1 | Timer enable (`1`: count active, `0`: hold current state) |
| `up` | `input` | 1 | Count direction (`1`: up-counting, `0`: down-counting) |
| `clr` | `input` | 1 | Synchronous clear for `count` (`count <= 0`, blocks event increment on that cycle) |
| `evc` | `input` | 1 | Synchronous clear for `events` (`events <= 0`) |
| `arr` | `input` | 32 | Auto-reload value (upper rollover / underflow wrap bound) |
| `count` | `output` | 32 | Current 32-bit timer value |
| `events` | `output` | 32 | Total number of rollover/underflow events since last reset or `evc` |

## 3. Functional Rules & Priority Hierarchy

### `count` Update Priority (`rst_n > clr > en`)
1. **`!rst_n` (Asynchronous):** Immediately forces `count <= 32'd0`.
2. **`clr` (Synchronous):** On `posedge clk`, clears `count <= 32'd0` regardless of `en`. Does **not** clear `events`, but prevents an event increment on that cycle.
3. **`en == 1` (Synchronous):**
   * **Up-counting (`up == 1`):** If `count == arr`, wrap to `32'd0`; otherwise `count <= count + 32'd1`.
   * **Down-counting (`up == 0`):** If `count == 32'd0`, wrap to `arr`; otherwise `count <= count - 32'd1`.
4. **`en == 0`:** Hold `count`.

### `events` Update Priority (`rst_n > evc > rollover/underflow`)
1. **`!rst_n` (Asynchronous):** Immediately forces `events <= 32'd0`.
2. **`evc` (Synchronous):** On `posedge clk`, clears `events <= 32'd0` regardless of `en` and overrides any rollover/underflow on the same clock edge.
3. **`en == 1 && !clr` (Synchronous):** Increment `events <= events + 32'd1` whenever a wrap occurs:
   * `up == 1` and `count == arr`
   * `up == 0` and `count == 32'd0`

### Edge-Case Policies
* **Down-count from reset:** Because `count` resets to `0`, enabling down-counting (`up == 0, en == 1`) wraps `0 -> arr` on the very first clock edge and increments `events` to `1`.
* **`arr == 0`:** Every enabled clock cycle triggers a wrap (`count` remains `0` and `events` increments by `1` each cycle in both directions).

## 4. Verification Plan (vPlan)

Your self-checking testbench (`tb_timer_core.sv`) must print `PASS` when all tests succeed and terminate with `$fatal(1, ...)` on any mismatch.

### Core Scenarios (Mandatory for PR Merge)

| ID | Scenario | Key Check |
| :---: | :--- | :--- |
| 01 | Async reset while disabled (`en = 0`) | `count` and `events` clear immediately on `rst_n = 0` without a clock edge |
| 02 | Async reset while enabled (`en = 1`) | `count` and `events` clear immediately on `rst_n = 0` without a clock edge |
| 03 | Reset held active across clock edges | Outputs stay `0` even with `en = 1` and rising clocks |
| 04 | Up-counting & rollover (`up = 1`) | Counts `0 -> arr -> 0`, increments `events` on wrap |
| 05 | Down-counting & underflow (`up = 0`) | Wraps `0 -> arr` on first tick, counts down to `0`, increments `events` on each wrap |
| 06 | Mid-flight direction change (`up: 1 -> 0`) | Reverses cleanly without losing count or triggering a false event |
| 07 | Pause / hold mid-count (`en = 0`) | `count` and `events` freeze across multiple clock edges |
| 08 | Pause / hold at rollover boundary (`count == arr`) | Neither rolls over nor increments `events` while `en = 0` |
| 09 | Sync `clr` while enabled (`en = 1`) | Does not clear before `posedge clk`; clears `count` to `0` on the clock edge |
| 10 | Sync `clr` while disabled (`en = 0`) | Clears `count` to `0` on `posedge clk` even when `en = 0` |
| 12 | Sync `evc` while enabled (`en = 1`) | Clears `events` to `0` on `posedge clk` while `count` continues ticking |
| 13 | Sync `evc` while disabled (`en = 0`) | Clears `events` to `0` on `posedge clk` while `count` stays paused |

### Priority & Edge-Case Scenarios (Full Sign-Off)

| ID | Scenario | Key Check |
| :---: | :--- | :--- |
| 11 | `clr` priority at rollover boundary | At `count == arr`, `clr = 1` clears `count` to `0` and **blocks** `events` increment |
| 14 | `evc` priority at rollover boundary | At `count == arr` with `events > 0`, `evc = 1` clears `events` to `0` while `count` rolls over to `0` |
| 15 | `arr = 0` in up-counting mode (`up = 1`) | `count` stays `0`, `events` increments every cycle |
| 16 | `arr = 0` in down-counting mode (`up = 0`) | `count` stays `0`, `events` increments every cycle |

## 5. Local Verification Commands

Follow the standard flow in [`CONTRIBUTING.md`](../../CONTRIBUTING.md):

```bash
verilator --lint-only -Wall timer_core.sv
iverilog -g2012 -o timer_core.vvp timer_core.sv tb_timer_core.sv
vvp timer_core.vvp