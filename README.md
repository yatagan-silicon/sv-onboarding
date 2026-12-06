# sv-onboarding

Onboarding and engineering workflow repository for **Yatağan Silicon** (the chip design team under the Yatağan student community), preparing for the **TEKNOFEST Chip Design Competition** and **Teknocak**.

## Purpose

Before starting work on our main RISC-V SoC repository, this repo serves as a controlled sandbox with two goals:

1. **Engineering Workflow:** Establish a disciplined, remote-ready Git workflow—Conventional Commits, branch naming standards, 1:1 Issue-to-PR tracking, Kanban board management, and mandatory code reviews.
2. **Hardware Fundamentals:** Ramp the team up on synthesizable SystemVerilog, linting, and self-checking testbenches so everyone shares the same technical baseline before splitting into specialized SoC roles.

## Repository Structure & Issue Convention

Unlike a production repository where one issue maps to one feature, **the same exercise issue is intentionally opened once per team member** (e.g., `feat(base): ... - <member>`).

Every member works inside an isolated `workspace/<member>/` directory and completes the full lifecycle independently—branching, simulation, linting, PR submission, and review—without creating merge conflicts or skipping steps.

## Toolchain

Exercises transition from visual digital logic prototyping (Makerchip / TL-Verilog) to a standard open-source SystemVerilog flow:

- **Simulation:** Icarus Verilog (`iverilog` / `vvp`)
- **Linting:** Verilator (`verilator --lint-only -Wall`)

## Next Phase

Once the team clears the core RTL and verification milestones here, development moves to the main SoC repository, where members take ownership of dedicated subsystems (CPU & AXI-Lite integration, Boot/QSPI, Peripherals & FPGA, AI Accelerator, and Verification).