# AI-Assisted Dynamic Power-Gating for Runtime Leakage Reduction in SoC Design

A small SoC (SRAM, MAC, timer, UART on a simple bus) with an **activity monitor**, a hardware
**integer logistic-regression controller** trained on public data-centre workload traces, and
**per-block clock gating with same-cycle wake-on-demand**. Written in Verilog and evaluated in
Vivado on an Artix-7 (xc7a100t) with three workloads (busy, mixed, mostly idle).

> **Honest scope note:** an FPGA cannot power-gate its fabric, so device static power is fixed
> (0.091 W). Dynamic power is measured; leakage savings are *estimated* with an area-proportional
> model. See the report in `docs/` for the method and limitations.

## How it works

1. `activity_monitor` counts each block's active cycles in 64-cycle windows.
2. `gate_ctrl_shared` scales the counts, keeps the last four windows per block and evaluates the
   integer model: gate if `144*a(t-3) + 28*a(t-2) + 1*a(t-1) + 472*a(t) <= 4427`.
3. `clk_gate` (latch + AND) stops the clock of a gated block. A request restarts it in the same
   cycle (`run = ~gate_en | active`), so no request is lost.

## Results (Vivado 2026.1, xc7a100tcsg324-1, 100 MHz)

| Design | LUT | FF | DSP | WNS (ns) | Monitor + controller (LUT/FF/DSP) |
|---|---|---|---|---|---|
| Baseline (no gating) | 267 | 128 | 1 | +3.640 | - |
| v1: four controllers | 706 | 627 | 5 | +1.765 | 431 / 495 / 4 |
| v2: shared controller | 532 | 323 | 2 | +1.460 | 246 / 191 / 1 |
| **v3: final (this repo)** | **494** | **295** | **1** | **+1.976** | **222 / 163 / 0** |

Dynamic power from post-synthesis SAIF analysis (mW):

| Workload | Baseline | v1 | v2 | v3 (final) |
|---|---|---|---|---|
| Busy | 13 | 30 | 28 | 19 |
| Mixed | 3 | 14 | 12 | 10 |
| Mostly idle | 3 | 12 | 7 | 9 |

<p align="center">
  <img src="screenshots/powergraph.png" alt="SAIF analysis" width="500">
</p>

Cycles gated in the final design: mostly idle workload SRAM 91.4%, MAC 91.2%, TIMER 96.6%,
UART 96.5% (4 sleep entries for 4 bursts). Estimated leakage saving before overhead: about 89%
in the mostly-idle workload; net break-even needs gated blocks about 1.1x larger than this
toy SoC.

## Repository layout

```
rtl/          Verilog design sources (soctop, gating_unit, activity_monitor, gate_ctrl_shared, clk_gate, blocks)
tb/           Testbenches
constraints/  clk.xdc (10 ns clock)
scripts/      create_project.tcl (rebuilds the Vivado project), copy_from_vivado.sh
ml/           Training notebook and exported model weights
docs/         Project report and figures
results/      Result summaries
```

`rtl/gate_ctrl.v` with `tb/tb_gate_ctrl.v` is the earlier per-block controller, kept for
reference; it is not instantiated in the final design. `rtl/soctop_base.v` is the ungated
baseline used for comparison.

## Requirements

- Xilinx/AMD Vivado 2026.1 or newer (the free Standard edition supports the xc7a100t device).
- Linux or Windows. No board is needed: everything runs in simulation and synthesis.

## Quick start

```bash
git clone https://github.com/joshuafelix/ai-power-gating-soc.git
cd ai-power-gating-soc
vivado -mode batch -source scripts/create_project.tcl   # creates vivado_proj/soc_gating.xpr
vivado vivado_proj/soc_gating.xpr                        # open it
```

In Vivado: **Flow Navigator -> Run Simulation -> Run Behavioral Simulation**, then in the Tcl
console type `run all`. The default simulation top is `tb_soc_gating`.

Expected output:

```
before idle: SRAM[0] = deadbeef  gate_en = 0000
after idle : gate_en = 1111
after wake : SRAM[0] = deadbeef  gate_en = 1110
gated cycles: SRAM=636 MAC=759 TIMER=752 UART=745 of 1030 total
SOC GATING TEST PASSED
```

For synthesis, set `soctop` as top (the script does) and click **Run Synthesis**. You should see
about 494 LUT, 295 FF and a worst slack near +1.98 ns (small differences between Vivado
versions are normal).

## Testbenches

| Testbench | Checks | Expected |
|---|---|---|
| `tb_gating_unit` | Monitor + controller: busy 1110, idle 1111, wake 1110 | three matching lines |
| `tb_soc_gating` | Whole SoC, data intact after wake | `SOC GATING TEST PASSED` |
| `tb_soc_power` | Three workloads (`parameter SCEN` = 0, 1, 2) with SRAM data check | `errors=0`, `POWER TB PASSED` |
| `tb_gate_ctrl` | Earlier per-block controller (reference) | `ALL TESTS PASSED` |

`tb_soc_power.v` has two optional defines at the top: `` `define STATS `` (prints gated cycles and
sleep entries, behavioral runs only) and `` `define BASELINE `` (instantiates `soctop_base`; set
`soctop_base` as the synthesis top when using it).

## Reproducing the power numbers

Run `tb_soc_power` as a post-synthesis functional simulation for each `SCEN`, record a SAIF file
(`open_saif`, `log_saif`, `run all`, `close_saif`), then `read_saif -strip_path tb_soc_power/dut`
into the synthesized design and `report_power`. The exact commands are in Appendix B of the
report in `docs/`. SAIF files are not stored in this repository.

<p align="center">
  <img src="screenshots/power-report.png" alt="Power Report" width="500">
</p>

## Prediction model

Logistic regression trained on the Kaggle "Cloud Datacenter Workload" trace
(`ashikhassan007/workloadtrace`), windows of 8 samples, last 4 windows as features, label
"idle for the next 3 windows", converted to integer weights (-144, -28, -1, -472), threshold
-4427. Accuracy 0.928 on 3 unseen virtual machines. The notebook is in `ml/`. The dataset itself
is not redistributed here; download it from Kaggle.

<p align="center">
  <img src="screenshots/ml-output.png" alt="ML Result" width="500">
</p>

## License

MIT, see `LICENSE`.
