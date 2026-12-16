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
  1.16.1. MakieWebinar's `OptimizationMOI = "=1.4.1"` pin is **kept**, see open decisions.
  The notebooks' fallback DyadOrchestrator pin is now 0.16.3 (the bundled version).
- **Small fixes.** DynamicSteadyState: trailing comments that 3.6 reports as
  `misplace-comment` were moved, and the generated code is byte-identical. MakieWebinar's
  `no_damping.jl` accuracy test pins `alg = ODEAlg.Auto()`, see below. README and script
  commands now use `julia +dyad-3.6.0`.

## Behaviour change: default transient solver

The 3.6 compiler changes the default `alg` of every `TransientAnalysis` from
`ODEAlg.Auto()` to `ODEAlg.AutoImplicit()` (dyad-lang#2409). No demo sets `alg`
explicitly, so every transient now starts on a stiff solver (Rosenbrock23/Rodas5P instead
of Tsit5/Vern7). Most 3.5 → 3.6 differences come from this, and they are larger than the
3.4 → 3.5 differences. When 3.6 is rerun with `Auto()` (MakieWebinar, FrictionBrakeDemo,
MultibodyDemo) or both versions are run at tight tolerances (TurkeyDemo,
ThermalHouseDemo), the results agree with 3.5 to about 1e-9 or to the earlier 3.4 → 3.5
sensitivity. The models themselves are unchanged. Side effects at the declared
tolerances: PassiveSuspension's passive wheel velocity is about 100× less accurate
against a tight reference (5.9e-4 vs 6.9e-6 m/s), and some solves save more steps
(FrictionBrake's VehicleCycle saves 2.2× as many).

## Validation results

92 analyses were run, and tests passed 4,166 assertions with one failure. The failure
also occurs on 3.5.0 (QuarterTruckSciML, see below).

| Project / detailed results | Analyses | Result and observed 3.5 → 3.6 changes |
|---|---:|---|
| [CoffeeMugDemo](CoffeeMugDemo/docs/upgrade-3.6-validation.md) | 2 | All Success; 10/10 tests; largest change 1.37e-8 °C. |
| [TurkeyDemo](TurkeyDemo/docs/upgrade-3.6-validation.md) | 1 | Success; 6/6 tests; largest change 3.57e-3 K (center). Within 4e-9 K at tight tolerances (solver path). |
| [ThermalHouseDemo](ThermalHouseDemo/docs/upgrade-3.6-validation.md) | 2 | All Success; 11/11 tests; largest change 3.46e-4 K indoor, 7.1e-4 W heater. Within 6e-10 K at tight tolerances. |
| [DynamicSteadyState](DynamicSteadyState/docs/upgrade-3.6-validation.md) | 3 | All Success; 15/15 tests; sizing ≤ 2.3e-13 W; diurnal zone temperatures ≤ 1.28 mK sampled, < 1 µK final. |
| [FrictionBrakeDemo](FrictionBrakeDemo/docs/upgrade-3.6-validation.md) | 9 | All Success; 2121/2121 tests; vehicle position 0.020 m of 2431 m, disk temperature 0.024 K. With `Auto()` ≤ 0.035 K (3.4 → 3.5 level). |
| [HybridTransmission](HybridTransmission/docs/upgrade-3.6-validation.md) | 1 | Success; 407/407 tests; all 7 states identical to rounding (fuel 1291.969317 g on both). |
| [PassiveSuspension](PassiveSuspension/docs/upgrade-3.6-validation.md) | 2 | Both pass; 701/701 tests; passive wheel velocity 5.97e-4 m/s (`AutoImplicit` is less accurate here than 3.5's Tsit5). |
| [LinearActuatorSystem](LinearActuatorSystem/docs/upgrade-3.6-validation.md) | 7 | All Success; 514/514 tests on both; `hall.n` 9.8e-4 rpm, current 1.5e-5 A. |
| [DrivelineSciML](DrivelineSciML/docs/upgrade-3.6-validation.md) | 7 | All Success; 27/27 tests; engine speed ≤ 0.0111 rad/s; calibration parameters ≤ 0.044%. Chained Stage 2 Success on 3.6, `Infeasible` on 3.5.0. |
| [QuarterTruckSciML](QuarterTruckSciML/docs/upgrade-3.6-validation.md) | 8 | 5 transients Success, finals within 6e-10; calibration `MaxIters` at 100 iterations on **both** versions; bounded Adam/LBFGS (25/10) change ≤ 3.1e-6; tests 33/34. |
| [MotorTemperatureSciML](MotorTemperatureSciML/docs/upgrade-3.6-validation.md) | 11 | 11/11 Success on 3.6; 103/103 tests; quick training (A2) Success at 10 outer iterations, 3.6 only; largest change 0.0043 °C story RMS. |
| [HL20Demo](HL20Demo/docs/upgrade-3.6-validation.md) | 0 | No declared analyses; 20/20 tests; aerodynamic core constructs. |
| [SatelliteGNC](SatelliteGNC/docs/upgrade-3.6-validation.md) | 7 | All Success; states ≤ 1.7e-3 m / 9.6e-5 rad; largest sampled change 0.0145 in a 6-DOF jet command (on [-1, 1]). The test suite has 0 assertions. |
| [MakieWebinar](MakieWebinar/docs/upgrade-3.6-validation.md) | 19 | All Success; 5/5 tests; NoDamping 0.156 N of 43 N (phase), ReactionGrowth 0.33 of 643. With `Auto()` ≤ 1.05e-3, 9 bit-identical. PID autotune: see open decisions. |
| [FIRFilterComponents](FIRFilterComponents/docs/upgrade-3.6-validation.md) | 2 | Both pass; 7/7 tests; clocked FIR exact against the recurrence (26 ticks); World 1.25e-3 K (relative 4e-6). |
| [CLibraryIntegration](CLibraryIntegration/docs/upgrade-3.6-validation.md) | 2 | Both Success; 36/36 tests on both using a Windows-adapted runner; tire force 4.0e-5 N; stateful ≤ 9e-13. |
| [MultibodyDemo](MultibodyDemo/docs/upgrade-3.6-validation.md) | 4 | All Success; 31/31 tests; **TwoTrack car displacement 2.0 → 9.6 m** (MultibodyComponents 0.3.1 wheel-slip change, not the solver). Others ≤ 3e-4. |
| [CFDReducedOrderModeling](CFDReducedOrderModeling/docs/upgrade-3.6-validation.md) | 5 | All Success; 119/119 tests; largest change 0.0114 K; dashboard RMS identical. |

The full 5000/200 QuarterTruck training, MotorTemperature's standalone long-training
scripts, documentation builds, GUIs and dashboards, and animation export were not run.
The docs and scripts environments were instantiated where they exist.

## Open decisions

1. **Default solver.** Keep `AutoImplicit()` as the 3.6 default (current state), or set
   `alg = ODEAlg.Auto()` in the `.dyad` analyses that are more accurate or faster with it
   (PassiveSuspension, FrictionBrakeDemo, MakieWebinar). That would restore 3.5 numerics.
2. **QuarterTruckSciML "Physical calibration converges" test** fails on both 3.5.0 and
   3.6.0: MadNLP stops at the 100-iteration limit with parameters within 0.1% of truth.
   The README's "Success in 43 iterations" was measured on 3.5-RC2. CI will fail on this
   until the budget, test or algorithm changes.
3. **MultibodyDemo TwoTrack.** The new 9.6 m displacement looks physically more
   plausible (a rough estimate gives about 7.5 m). Its test only checks > 0.1 m, so
   consider tightening it.
4. **MakieWebinar PID autotune.** On 3.6 it succeeds with a near-identical cost
   (0.000232913 vs 0.000232781), but Ipopt stops at "Solved To Acceptable Level" and kp/ki
   differ greatly from 3.5 (kp about 8e6×, ki about 150×). This is likely a flat cost
   surface plus DyadControlSystems 2.5 → 2.7. The closed loop was not simulated.
5. **OptimizationMOI pin.** It could be relaxed to `"1.4.1"`: OptimizationMOI 1.6.3
   resolves with OptimizationBase 5.10.1 and the autotune result is unchanged. But
   `MakieWebinar/scripts` is a member of the root workspace, so this needs a root
   `Pkg.resolve`/`update`. It was left pinned.
6. **`SatelliteGNC/.migration-backups/`** contains Dyad Studio snapshots committed by
   accident (it is not in that project's `.gitignore`). It is probably safe to delete.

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
