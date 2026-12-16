# `timer_core` Design Specification & Verification Plan

> **Dil / Language:** [Türkçe](../tr/timer_core.md) | English

## 1. Overview

`timer_core` is a 32-bit, bus-agnostic bidirectional hardware timer with an auto-reload bound (`arr`), asynchronous active-low reset (`rst_n`), synchronous count clear (`clr`), and an independent rollover/underflow event counter (`events`) with synchronous clear (`evc`).

## 2. Port Interface

| Signal | Direction | Width | Description |
| :--- | :---: | :---: | :--- |
| `clk` | `input` | 1 | System clock (rising-edge triggered) |
| `rst_n` | `input` | 1 | Asynchronous active-low reset (`count <= 0`, `events <= 0`) |
| `en` | `input` | 1 | Timer enable (`1`: count active, `0`: hold current state) |
| `up` | `input` | 1 | Count direction (`1`: up-counting, `0`: down-counting) |
| `clr` | `input` | 1 | Synchronous clear for `count` (`count <= 0`, blocks `events` increment on that cycle) |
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
4. **Otherwise:** Hold `events`.

### Edge-Case Policies
* **Down-count from reset:** Because `count` resets to `0`, enabling down-counting (`up == 0`, `en == 1`) wraps `0 -> arr` on the first rising clock edge and increments `events` to `1`.
* **`arr == 0`:** Every enabled clock cycle triggers a wrap (`count` remains `0` and `events` increments by `1` each cycle in both directions).

## 4. Verification Plan (vPlan)

The self-checking testbench (`tb_timer_core.sv`) must print `PASS` when all scenarios pass and terminate with `$fatal(1, ...)` on any mismatch.

### Core Scenarios (Mandatory for PR Merge)

| ID | Scenario | Stimulus & Expected Behavior |
| :---: | :--- | :--- |
| 01 | Asynchronous reset while disabled (`rst_n = 0`, `en = 0`) | Advance to non-zero `count` and `events`, set `en = 0`, assert `rst_n = 0` without a clock edge; verify `count == 0` and `events == 0` immediately |
| 02 | Asynchronous reset while enabled (`rst_n = 0`, `en = 1`) | Advance to non-zero `count` and `events` with `en = 1`, assert `rst_n = 0` without a clock edge; verify `count == 0` and `events == 0` immediately |
| 03 | Asynchronous reset held active across clock edges (`rst_n = 0`, `en = 1`) | Hold `rst_n = 0` with `en = 1` across multiple rising clock edges; verify `count == 0` and `events == 0` remain zero |
| 04 | Up-counting and rollover to `0` (`up = 1`) | From reset with `en = 1, up = 1`, step `arr + 1` cycles; verify `count` wraps `0 -> arr -> 0` and `events == 1` |
| 05 | Down-counting and underflow wrap to `arr` (`up = 0`) | From reset with `en = 1, up = 0`, step `arr + 2` cycles; verify `0 -> arr` on cycle 1, down-count to `0`, second wrap to `arr`, and `events == 2` |
| 06 | Mid-flight direction change (`up: 1 -> 0`) | Count up mid-range (`0 < count < arr`), switch `up = 0`, step 1 cycle; verify `count` decrements by `1` with `events == 0` |
| 07 | Pause / hold mid-count (`en = 0`) | Advance mid-range (`0 < count < arr`), set `en = 0`, step multiple cycles; verify `count` and `events` hold constant |
| 08 | Pause / hold at rollover boundary (`en = 0`, `count == arr`) | Advance to `count == arr`, set `en = 0`, step multiple cycles; verify `count == arr` (no rollover) and `events` does not increment |
| 09 | Synchronous count clear while enabled (`clr = 1`, `en = 1`) | Advance to non-zero `count`, assert `clr = 1` with `en = 1`; verify `count` holds before `posedge clk`, then clears to `0` on the rising edge (`events` unchanged) |
| 10 | Synchronous count clear while disabled (`clr = 1`, `en = 0`) | Advance to non-zero `count`, set `en = 0` and `clr = 1`; verify `count` holds before `posedge clk`, then clears to `0` on the rising edge |
| 12 | Synchronous event clear while enabled (`evc = 1`, `en = 1`) | Reach `events > 0`, assert `evc = 1` with `en = 1`; verify `events` holds before `posedge clk`, then clears to `0` on the rising edge while `count` keeps ticking |
| 13 | Synchronous event clear while disabled (`evc = 1`, `en = 0`) | Reach `events > 0`, set `en = 0` and `evc = 1`; verify `events` holds before `posedge clk`, then clears to `0` on the rising edge while `count` holds |

### Priority & Edge-Case Scenarios (Full Sign-Off)

| ID | Scenario | Stimulus & Expected Behavior |
| :---: | :--- | :--- |
| 11 | Synchronous count clear priority at rollover boundary (`clr = 1`, `count == arr`) | Advance to `count == arr` with `en = 1`, assert `clr = 1`; verify `count` holds before `posedge clk`, then clears to `0` on the rising edge while **blocking** `events` increment |
| 14 | Synchronous event clear priority at rollover boundary (`evc = 1`, `count == arr`) | Reach `events > 0` and `count == arr` with `en = 1`, assert `evc = 1`; verify `events` holds before `posedge clk`, then clears to `0` on the rising edge (overriding increment) while `count` wraps to `0` |
| 15 | Edge case `arr = 0` in up-counting mode (`up = 1`) | Set `arr = 0, en = 1, up = 1`, step `N` cycles; verify `count == 0` and `events == N` |
| 16 | Edge case `arr = 0` in down-counting mode (`up = 0`) | Set `arr = 0, en = 1, up = 0`, step `N` cycles; verify `count == 0` and `events == N` |

## 5. Local Verification Commands

Follow the standard flow in [`CONTRIBUTING.md`](../../../CONTRIBUTING.md):

```bash
verilator --lint-only -Wall timer_core.sv
iverilog -g2012 -o timer_core.vvp timer_core.sv tb_timer_core.sv
vvp timer_core.vvp
```