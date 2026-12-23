# Dyad 3.6 upgrade

The demos now target the `dyad-3.6.0` JuliaHub distribution (Julia 1.13.4) and the
Dyad **3.6.0** CLI. All 19 projects were regenerated with the 3.6.0 CLI, and their tests
and every concrete declared analysis were run on 3.6 and compared against the 3.5.0
release (`main` at `fbed9dc`, run on `dyad-3.5.0`). Validation ran on Windows on
2026-12-16. Per-project details are in each `docs/upgrade-3.6-validation.md`.
[UPGRADE_3_5.md](UPGRADE_3_5.md) is kept as the 3.5 record.

## What changed

- **Kernel and compat.** `[dyad] kernel = "3.6.0"` everywhere. Compat lower bounds follow
  the 3.6 distribution: julia 1.13.4, DyadEcosystemDependencies 1.1.0 (was 0.11.20, so
  the old bound excluded it), BlockComponents 5.1.0, ElectricalComponents and
  TranslationalComponents 3.0.1, MultibodyComponents 0.3.1, DyadModelOptimizer 15.5.2,
  DyadInterface 7.6.0, ModelingToolkit 11.46.1. These match Dyad Studio's 3.6.0 migration.
- **Editor and CI.** `.vscode/settings.json`, the CI channel, and CLI provisioning
  (`.ci/setup-dyad-cli.sh` downloads the `v3.6.0` release) point at 3.6.0.
- **Strict JSON in `.vscode/settings.json`.** The Dyad CLI chooses its Julia from
  `JULIA_EXECUTABLE`, then `.vscode/settings.json`, then `julia` on PATH. Three settings
  files (FrictionBrakeDemo, MakieWebinar, QuarterTruckSciML) had trailing commas or
  comments, so the CLI silently fell back to PATH `julia` when compiling locally. CI was
  unaffected because it sets `JULIA_EXECUTABLE`. All settings files are now strict JSON.
- **Enum-typed DyadModelOptimizer options.** Dyad 3.6 rejects string values for
  `calibration_alg` and `optimizer`. DrivelineSciML and QuarterTruckSciML now use
  `DyadModelOptimizer.CalibrationAlg.SingleShooting()` and
  `DyadModelOptimizer.OptimizerAlg.Auto()` / `.Adam()` / `.LBFGS()`.
- **`fix_analysis_codegen.jl` removed.** The 3.5-RC2 workaround for dyad-lang#1958 (now
  closed) is gone from DrivelineSciML, QuarterTruckSciML and `.ci/run.jl`. The 3.6
  compiler no longer emits the patched `@parameters (data::...)` line, and every affected
  analysis constructs and runs without it.
- **Pins.** MotorTemperatureSciML's LazyArrays cap (`≤ 2.14.4`, needed for ArrayLayouts
  1.14 on 3.5) is lifted to `2.13.1 - 2`, which resolves to 2.14.13 with ArrayLayouts
  1.16.1. MakieWebinar's `OptimizationMOI = "=1.4.1"` pin was kept in the upgrade and later removed, see Decisions.
  The notebooks' fallback DyadOrchestrator pin is now 0.16.3 (the bundled version).
- **Solver choice.** 39 transient analyses now declare `alg = ODEAlg.Auto()`, each one
  measured, see below.
- **Small fixes.** DynamicSteadyState: trailing comments that 3.6 reports as
  `misplace-comment` were moved, and the generated code is byte-identical. README and
  script commands now use `julia +dyad-3.6.0`.

## Behaviour change: default transient solver, and per-analysis choice

The 3.6 compiler changes the default `alg` of every `TransientAnalysis` from
`ODEAlg.Auto()` to `ODEAlg.AutoImplicit()` (dyad-lang#2409), so transients start on a
stiff solver (Rosenbrock23/Rodas5P instead of Tsit5/Vern7). Before the solver choice
below, this caused most of the 3.5 → 3.6 differences. When 3.6 was rerun with `Auto()`,
or both versions at tight tolerances, the results agreed with 3.5 to about 1e-9 or to the
earlier 3.4 → 3.5 sensitivity. The models themselves are unchanged.

Neither default is uniformly better. Every transient analysis that did not already set
`alg` (76 in 16 projects; CoffeeMugDemo already sets its solvers, and HL20Demo has none)
was solved at its declared tolerances with both `Auto()` and `AutoImplicit()`. Each was
compared with a tight-tolerance reference (Rodas5P at 1e-10, cross-checked against a
second tight solver), and timed. Calibration and training analyses were left alone.

**Rule:** declare `alg = ODEAlg.Auto()` when it is clearly more accurate (≥ ~3× smaller
error) and not meaningfully slower (≤ ~1.5×), or about as accurate and clearly faster
(≥ ~1.5×). Otherwise keep the 3.6 default.

**Result: 39 analyses now declare `Auto()`. 37 keep `AutoImplicit()`, including 11
signal-only harnesses with no states.** Each project's validation doc has a "Solver
choice" table with both errors and times.

| Project | Now `Auto()` | Notable |
|---|---|---|
| MakieWebinar | 17 of 19 | 5–430× more accurate (NoDamping 0.156 → 2e-4). TestDiffusion30x30 and TestFHNWave20x20 stay on the default, which is more accurate there. The `no_damping.jl` test pin was removed. |
| FrictionBrakeDemo | 5 of 9 | Vehicle runs 630–730× more accurate. VehicleCycle 2.4× faster. Brake/driver analyses stay on the default (up to 26× more accurate there). |
| PassiveSuspension | 2 of 2 | Passive 86× more accurate and 33× faster. Active 8.6× faster. |
| CFDReducedOrderModeling | 3 of 5 | The three ROM transients run 20–30× faster and match 3.5 exactly. The CFD truth analyses stay on the default (15× more accurate). |
| DrivelineSciML | 2 of 5 | MaxwellOnly chirp 29× more accurate, SlowCycle 1.55× faster. |
| MultibodyDemo | 2 of 4 | Pendulum and SpringDamper 30–41× more accurate. |
| SatelliteGNC | 1 of 7 | ClosedLoop 5.6× more accurate. FullGNC/6-DOF stay on the default (20–30× more accurate there). |
| TurkeyDemo, ThermalHouseDemo, DynamicSteadyState | 1 each | Turkey 10× and open-loop house about 5000× more accurate. Diurnal 2.1× faster. |
| LinearActuatorSystem, FIRFilterComponents | 1 each (`World`) | 6–7× more accurate. |
| MotorTemperatureSciML | 1 of 4 | TestTNNModel 490× more accurate. |
| QuarterTruckSciML | 1 of 5 | AnalysisFullNNSin 8.7× more accurate. |
| HybridTransmission, CLibraryIntegration | 0 | Hybrid is a mass-matrix DAE, where both choices give Rodas5P. In CLib's stateless transient the default is 22× more accurate. |

Several decisions involve sub-millisecond solves, where timing ratios are noisy (±10%
on a shared machine). DrivelineSciML SlowCycle (1.55×) is right at the threshold.

## Validation results

92 analyses were run, and tests passed 4,166 assertions with one failure. The failure
also occurs on 3.5.0 (QuarterTruckSciML, see below).

| Project / detailed results | Analyses | Result and observed 3.5 → 3.6 changes |
|---|---:|---|
| [CoffeeMugDemo](https://github.com/DyadLang/CoffeeMugDemo/blob/main/docs/upgrade-3.6-validation.md) | 2 | All Success; 10/10 tests; largest change 1.37e-8 °C. |
| [TurkeyDemo](https://github.com/DyadLang/TurkeyDemo/blob/main/docs/upgrade-3.6-validation.md) | 1 | Success on `Auto()`; 6/6 tests; matches 3.5 to 2.7e-9 K (was 3.6e-3 K on the 3.6 default). |
| [ThermalHouseDemo](https://github.com/DyadLang/ThermalHouseDemo/blob/main/docs/upgrade-3.6-validation.md) | 2 | All Success; 11/11 tests; open-loop house on `Auto()` matches 3.5 to 5.3e-11 K; controlled house (default) heater 7.1e-4 W. |
| [DynamicSteadyState](https://github.com/DyadLang/DynamicSteadyState/blob/main/docs/upgrade-3.6-validation.md) | 3 | All Success; 15/15 tests; sizing ≤ 2.3e-13 W; diurnal on `Auto()` ≤ 2.5 mK, the same size as either solver's error at the declared 1e-6. |
| [FrictionBrakeDemo](https://github.com/DyadLang/FrictionBrakeDemo/blob/main/docs/upgrade-3.6-validation.md) | 9 | All Success; 2121/2121 tests; 5 on `Auto()`; vehicle positions bit-identical to 3.5; largest change 0.024 K heat-cutoff disk temperature (default solver). |
| [HybridTransmission](https://github.com/DyadLang/HybridTransmission/blob/main/docs/upgrade-3.6-validation.md) | 1 | Success; 407/407 tests; all 7 states identical to rounding (fuel 1291.969317 g on both). |
| [PassiveSuspension](https://github.com/DyadLang/PassiveSuspension/blob/main/docs/upgrade-3.6-validation.md) | 2 | Both pass on `Auto()`; 701/701 tests; passive wheel velocity 2.9e-6 m/s, active identical to rounding. |
| [LinearActuatorSystem](https://github.com/DyadLang/LinearActuatorSystem/blob/main/docs/upgrade-3.6-validation.md) | 7 | All Success; 514/514 tests on both; `World` on `Auto()` identical to 3.5; `hall.n` 9.8e-4 rpm, current 1.5e-5 A. |
| [DrivelineSciML](https://github.com/DyadLang/DrivelineSciML/blob/main/docs/upgrade-3.6-validation.md) | 7 | All Success; 27/27 tests; 2 transients on `Auto()` (MaxwellOnly now 3.5e-4 rad/s from 3.5, was 0.0111); calibration parameters ≤ 0.044%. Chained Stage 2 Success on 3.6, `Infeasible` on 3.5.0. |
| [QuarterTruckSciML](https://github.com/DyadLang/QuarterTruckSciML/blob/main/docs/upgrade-3.6-validation.md) | 8 | 5 transients Success, finals within 6e-10 (measured before AnalysisFullNNSin moved to `Auto()`); calibration `MaxIters` at 100 iterations on **both** versions; bounded Adam/LBFGS (25/10) change ≤ 3.1e-6; tests 33/34. |
| [MotorTemperatureSciML](https://github.com/DyadLang/MotorTemperatureSciML/blob/main/docs/upgrade-3.6-validation.md) | 11 | 11/11 Success on 3.6; 103/103 tests; quick training (A2) Success at 10 outer iterations, 3.6 only; TestTNNModel on `Auto()` (final change 3.2e-11); largest change 0.0043 °C story RMS. |
| [HL20Demo](https://github.com/DyadLang/HL20Demo/blob/main/docs/upgrade-3.6-validation.md) | 0 | No declared analyses; 20/20 tests; aerodynamic core constructs. |
| [SatelliteGNC](https://github.com/DyadLang/SatelliteGNC/blob/main/docs/upgrade-3.6-validation.md) | 7 | All Success; ClosedLoop on `Auto()` matches 3.5 to 6e-14; largest change 0.0145 in a 6-DOF jet command (on [-1, 1], default solver, which is more accurate there). The test suite has 0 assertions. |
| [MakieWebinar](https://github.com/DyadLang/MakieWebinar/blob/main/docs/upgrade-3.6-validation.md) | 19 | All Success; 5/5 tests; 17 on `Auto()`, 9 of them bit-identical to 3.5; Diffusion30x30 0.043 sampled (the default is more accurate; 3.5 was off by about that much). PID autotune: see Decisions. |
| [FIRFilterComponents](https://github.com/DyadLang/FIRFilterComponents/blob/main/docs/upgrade-3.6-validation.md) | 2 | Both pass; 7/7 tests; clocked FIR exact against the recurrence (26 ticks); `World` on `Auto()` bit-identical to 3.5. |
| [CLibraryIntegration](https://github.com/DyadLang/CLibraryIntegration/blob/main/docs/upgrade-3.6-validation.md) | 2 | Both Success; 36/36 tests on both using a Windows-adapted runner; tire force 4.0e-5 N (default solver, more accurate); stateful ≤ 9e-13. |
| [MultibodyDemo](https://github.com/DyadLang/MultibodyDemo/blob/main/docs/upgrade-3.6-validation.md) | 4 | All Success; 31/31 tests (32/32 with the TwoTrack pin); **TwoTrack car final y 2.0 → 9.6 m** (3.5's default code optimization; not the solver or MultibodyComponents 0.3.1). Pendulum/SpringDamper on `Auto()` ≤ 9e-10; DyadBalans2D 2.4e-4. |
| [CFDReducedOrderModeling](https://github.com/DyadLang/CFDReducedOrderModeling/blob/main/docs/upgrade-3.6-validation.md) | 5 | All Success; 119/119 tests; 3 ROMs on `Auto()` identical to 3.5; largest change 0.0114 K (training truth, default solver); dashboard RMS identical. |

The full 5000/200 QuarterTruck training, MotorTemperature's standalone long-training
scripts, documentation builds, GUIs and dashboards, and animation export were not run.
The docs and scripts environments were instantiated where they exist.

## Decisions

Accepted:

- **MultibodyDemo TwoTrack.** The new final position y = 9.6 m (was 2.0 m on 3.5; 8.6 m
  of travel against a rough estimate of about 7.5 m) is accepted as the physically
  plausible result. It does not come from the MultibodyComponents 0.3.1 wheel-slip change:
  on Dyad 3.6, MultibodyComponents 0.3.0 and 0.3.1 give the same result. The 3.5 value
  came from 3.5's code generation at its default optimization level; 3.5 with
  `optimize = OptimizationLevel.None()` gives 9.6207 m.
- **`SatelliteGNC/.migration-backups/`** was committed by accident and has been deleted.
  It is now ignored, as in the other demos.

Deferred to follow-up work:

- **QuarterTruckSciML "Physical calibration converges" test** fails on both 3.5.0 and
  3.6.0: MadNLP stops at the 100-iteration limit with parameters within 0.1% of truth.
  The README's "Success in 43 iterations" was measured on 3.5-RC2. Resolved
  after the upgrade by tightening the calibration's ODE tolerances to `1e-10`.
- **MakieWebinar PID autotune.** On 3.6 it succeeds with a near-identical cost
  (0.000232913 vs 0.000232781), but Ipopt stops at "Solved To Acceptable Level" and kp/ki
  differ greatly from 3.5 (kp about 8e6×, ki about 150×). This is likely a flat cost
  surface plus DyadControlSystems 2.5 → 2.7. The closed loop was not simulated.

Resolved in a follow-up:

- **OptimizationMOI pin:** removed, together with the direct dependency in
  `MakieWebinar/scripts`, which existed only to hold the 3.5 pin. DyadControlSystems'
  own compat now decides the version: 1.6.3, with an identical autotune result. Existing
  checkouts should run `Pkg.resolve()` once at the repository root.

## Notes

- **3.5 baselines no longer instantiate cleanly.** A fresh resolve on `dyad-3.5.0` now
  picks LuxLib 1.16, which needs a newer NNlib than 3.5 bundles (0.9.45), so Lux fails to
  precompile (CFDReducedOrderModeling, QuarterTruckSciML, MotorTemperatureSciML).
  Baselines were run with LuxLib held at 1.15.x in scratch environments. 3.6 bundles
  NNlib 0.9.60 and is unaffected.
- **DrivelineSciML chained Stage 2 on the 3.5.0 release** returns `Infeasible` (dual
  1.155e-4 against a 1e-4 tolerance). The 3.5 follow-up record says `Success`, but that
  was measured on RC2.
- **CLibraryIntegration's `test/loading.jl`** assumes Linux/macOS (`LD_LIBRARY_PATH`,
  `:`-separated `JULIA_LOAD_PATH`), and its Makefile builds `.so`. On Windows the
  unmodified `Pkg.test()` fails for that reason, independent of the upgrade. CI (Linux)
  is unaffected.
- The `invalid-clock-usage` warning in FIRFilterComponents and CLibraryIntegration comes
  from DiscreteComponents' `Sampler` (an intentional clock crossing). 3.5 printed it too.
