# Dyad 3.6 upgrade validation — FrictionBrakeDemo

Validated on 2026-12-16 with the **Dyad 3.6.0 CLI** and the **dyad-3.6.0** Julia distribution (Julia 1.13.4), against the Dyad 3.5 baseline (`main`, committed 3.5 `generated/`, `julia +dyad-3.5.0`, Julia 1.13.2). Two Julia threads. The earlier [3.5 record](upgrade-3.5-validation.md) is kept unchanged.

Resolved libraries (shared root workspace manifest): BlockComponents 5.1.0, RotationalComponents 3.0.0, ThermalComponents 3.0.0, TranslationalComponents 3.0.1, DyadInterface 7.6.0, DyadData 2.3.0, ModelingToolkit 11.46.1 (ModelingToolkitBase 1.81.0), SciMLBase 3.58.0, Symbolics 7.49.0, OrdinaryDiffEqDefault 2.6.2, DataInterpolations 10.1.4. Docs environment: Documenter 1.20.0.

## Source changes

The coordinator bumped the kernel, compat entries and editor channel and regenerated `generated/` with the 3.6.0 CLI. No test or snapshot change was needed. Handwritten changes:

- `dyad/BrakeThermal.dyad` (`BrakeThermalAnalysis_Constant`), `dyad/SimpleVehicle.dyad` (`SimpleVehicleTestAnalysis_Constant`, `SimpleVehicleTestAnalysis_CoastDown`), `dyad/SimplePowertrain.dyad` (`TestPowertrainTransient`) and `dyad/VehicleCycleTest.dyad` (`VehicleCycleAnalysis`): these five analyses now set `alg = ODEAlg.Auto()`, the 3.5 default, because it is more accurate or as accurate and faster than the new 3.6 default (see [Solver choice](#solver-choice)). `generated/` was recompiled. The other four stay on the 3.6 default.
- `scripts/validate_upgrade.jl`: header updated to 3.6; optional `VALIDATE_ALG` environment variable overrides the analysis solver.
- `scripts/compare_upgrade.jl` (new): compares two `validate_upgrade.jl` output directories and prints the tables below.
- `scripts/solver_choice.jl` (new): the `Auto()` vs `AutoImplicit()` measurement.
- `README.md`: now says Dyad 3.6 (Julia 1.13.4) and links this record.

One relevant 3.6 change: the compiler now gives every generated `TransientAnalysis` the default solver `ODEAlg.AutoImplicit()` (`DefaultImplicitODEAlgorithm`) instead of `ODEAlg.Auto()`. None of these analyses set `alg`, so all nine changed solver. The comparison was therefore run twice, once with all nine on the 3.6 default and once with all nine on `Auto()`. After the [solver choice](#solver-choice), the five analyses that now declare `Auto()` give exactly the second table's results, and the other four give exactly the first table's (checked by rerunning `validate_upgrade.jl` at the final declared settings).

## Every defined analysis

All 9 analyses passed on both versions, with either solver: successful return code, full configured horizon, finite state samples. Errors compare dense solutions on the same **201 equally spaced times** including both endpoints, matching states by symbolic name, as in the 3.5 record. Max and RMS errors are absolute, in each state's units; they are not bounds between samples. Unlike 3.4→3.5, **all states matched by name** (3 of 3 for the driver tests, 7 of 7 for the vehicle cycle), so the PID states are now included.

**3.6 default solver for all nine (3.5 `Auto` vs 3.6 `AutoImplicit`)**. Final declared settings for `BrakeThermalAnalysis_Step`, `FrictionBrakeTestAnalysis` and both `TestDriverAnalysis_*`:

| Analysis | Stop (s) | 3.5 / 3.6 | States (common) | State with largest difference | Final 3.5 | Final 3.6 | Max error | RMS error (same state) |
|---|---:|---|---:|---|---:|---:|---:|---:|
| `BrakeThermalAnalysis_Constant` | 1800 | PASS / PASS | 2 (2) | `brake_thermal.disk_mass.T` | 513.567992 | 513.568003 | 0.00494018 | 0.00196218 |
| `BrakeThermalAnalysis_Step` | 5000 | PASS / PASS | 2 (2) | `brake_thermal.disk_mass.T` | 293.156049 | 293.156043 | 0.0243135 | 0.00291815 |
| `FrictionBrakeTestAnalysis` | 4.75 | PASS / PASS | 2 (2) | `inertia.w` | 16.2535167 | 16.2498625 | 0.0036542 | 0.00145804 |
| `SimpleVehicleTestAnalysis_CoastDown` | 100 | PASS / PASS | 2 (2) | `vehicle.vehicle_mass.s` | 1687.37582 | 1687.39084 | 0.0151557 | 0.0098585 |
| `SimpleVehicleTestAnalysis_Constant` | 100 | PASS / PASS | 2 (2) | `vehicle.vehicle_mass.s` | 2430.78552 | 2430.76531 | 0.0203717 | 0.0101193 |
| `TestDriverAnalysis_Braking` | 12 | PASS / PASS | 3 (3) | `vehicle_speed` | 9.91990161 | 9.9199078 | 0.000774997 | 0.000168733 |
| `TestDriverAnalysis_Constant` | 10 | PASS / PASS | 3 (3) | `driver.speed_pid.derivative.x` | -20.1872563 | -20.1872547 | 2.30387e-5 | 5.96724e-6 |
| `TestPowertrainTransient` | 50 | PASS / PASS | 3 (3) | `load.spline_a.tau` | -1.3443e-12 | 1.0e-20 | 0.012372 | 0.00137994 |
| `VehicleCycleAnalysis` | 1000 | PASS / PASS | 7 (7) | `powertrain.torque` | 723.842934 | 723.842934 | 0.000135769 | 2.87462e-5 |

**Same solver as 3.5 (3.6 run with `VALIDATE_ALG=Auto`)**. Final declared settings for `BrakeThermalAnalysis_Constant`, both `SimpleVehicleTestAnalysis_*`, `TestPowertrainTransient` and `VehicleCycleAnalysis`:

| Analysis | State with largest difference | Final 3.5 | Final 3.6 | Max error | RMS error (same state) |
|---|---|---:|---:|---:|---:|
| `BrakeThermalAnalysis_Constant` | `brake_thermal.disk_mass.T` | 513.567992 | 513.567992 | 9.07632e-6 | 3.53215e-6 |
| `BrakeThermalAnalysis_Step` | `brake_thermal.disk_mass.T` | 293.156049 | 293.15605 | 0.034962 | 0.00442308 |
| `FrictionBrakeTestAnalysis` | — | | | 0 | 0 |
| `SimpleVehicleTestAnalysis_CoastDown` | — | | | 0 | 0 |
| `SimpleVehicleTestAnalysis_Constant` | — | | | 0 | 0 |
| `TestDriverAnalysis_Braking` | `driver.speed_pid.derivative.x` | -9.91937191 | -9.91937191 | 2.16662e-11 | 3.30355e-12 |
| `TestDriverAnalysis_Constant` | `driver.speed_pid.derivative.x` | -20.1872563 | -20.1872563 | 3.55271e-15 | 3.54387e-16 |
| `TestPowertrainTransient` | `load.spline_a.tau` | -1.3443e-12 | -1.2948e-12 | 0.00380629 | 0.000319144 |
| `VehicleCycleAnalysis` | `powertrain.torque` | 723.842934 | 723.842934 | 0.000219003 | 3.74937e-5 |

With all nine on the 3.6 default the largest change was in the cumulative vehicle position (0.020 m of 2431 m, 8e-6 relative) and the heat-cutoff disk temperature (0.024 K peak, 6e-6 K at the end). At the final declared settings the vehicle positions are bit-identical to 3.5, and the largest changes are the heat-cutoff disk temperature (0.024 K peak, on `AutoImplicit`), the powertrain spline torque (3.8e-3 N·m) and the brake test's final wheel speed (3.7e-3 rad/s, 2.2e-4 relative, on `AutoImplicit`). These are integrator-family differences at the declared tolerances: with the 3.5 solver, five analyses are identical or differ by ≤2e-11, the constant-load thermal case differs by 9e-6 K, and the three that differ most (heat-cutoff step, powertrain spline torque, vehicle cycle) are of the same size as the 3.4→3.5 changes recorded before (0.0376 K, 0.0115 N·m, 2.7e-4 N·m), i.e. the event/spline-driven cases that were already sensitive. No tolerance, horizon, equation or snapshot was changed.

Cost of the new default: `VehicleCycleAnalysis` saves 505,871 solver steps with `AutoImplicit` versus 231,955 (3.5) / 232,167 (3.6 with `Auto`); the other analyses also take 1.2–6.2× more steps (e.g. CoastDown 78 vs 16, BrakeThermal_Constant 128 vs 36, TestPowertrainTransient 720 vs 187). Those five now declare `Auto()`.

## Solver choice

Each analysis's `ODEProblem` was built once with `DyadInterface.setup_analysis` at its declared settings and solved as `run_analysis` does, with `Auto()` and `AutoImplicit()` at the declared tolerances. The reference is `Rodas5P` at 1e-10, which agrees with `Tsit5` at 1e-12 to ≤2.3e-7 (heat-cutoff disk temperature) and ≤9e-8 for every other analysis. Errors are the maximum absolute error over all states on the 201-point grid (largest state in brackets), with the largest final-time error after "f". Times are the best of 3 solves after warm-up (solve only, two threads). All runs returned `Success`.

| Analysis | `Auto` err | `AutoImplicit` err | `Auto` time | `AutoImplicit` time | Accepted steps (`Auto` / `AutoImplicit`) | Chosen |
|---|---:|---:|---:|---:|---:|---|
| `BrakeThermalAnalysis_Constant` | 1.4e-5 K (disk T), f 6.1e-6 | 4.9e-3 K (disk T), f 1.0e-3 | 0.06 ms | 0.25 ms | 35 / 127 | `Auto()`: 360× more accurate, 4.2× faster |
| `BrakeThermalAnalysis_Step` | 1.6e-2 K (disk T), f 3.5e-5 | 6.6e-3 K (pad T), f 2.1e-3 | 0.16 ms | 0.97 ms | 81 / 301 | default: `Auto()` has 2.4× the peak error (around the heat cutoff), though 60× smaller final error and 6× faster |
| `FrictionBrakeTestAnalysis` | 3.5e-3 rad/s (`inertia.w`), f 3.5e-3 | 1.4e-4 rad/s, f 1.4e-4 | 0.11 ms | 0.15 ms | 17 / 26 | default: `AutoImplicit()` 26× more accurate |
| `SimpleVehicleTestAnalysis_CoastDown` | 2.1e-5 m (position), f 3.8e-6 | 1.5e-2 m, f 1.5e-2 | 0.05 ms | 0.14 ms | 15 / 77 | `Auto()`: 730× more accurate, 2.7× faster |
| `SimpleVehicleTestAnalysis_Constant` | 3.3e-5 m (position), f 5.9e-6 | 2.0e-2 m, f 2.0e-2 | 0.05 ms | 0.17 ms | 20 / 130 | `Auto()`: 630× more accurate, 3.7× faster |
| `TestDriverAnalysis_Braking` | 9.2e-4 (`vehicle_speed`), f 1.9e-5 | 1.5e-4 (PID derivative state), f 2.6e-5 | 0.39 ms | 0.61 ms | 253 / 308 | default: `AutoImplicit()` 6× more accurate |
| `TestDriverAnalysis_Constant` | 2.26e-4 (PID derivative state), f 6.3e-5 | 2.24e-4, f 6.2e-5 | 0.20 ms | 0.26 ms | 146 / 172 | default: same accuracy, only 1.35× faster |
| `TestPowertrainTransient` | 8.6e-3 N·m (spline torque), f 7.1e-5 | 1.2e-2 N·m, f 7.3e-5 | 0.16 ms | 0.76 ms | 182 / 719 | `Auto()`: as accurate (1.4× smaller error), 4.8× faster |
| `VehicleCycleAnalysis` | 1.08e-3 N·m (powertrain torque), f 4.4e-4 | 1.07e-3 N·m, f 4.5e-4 | 1.20 s | 2.90 s | 232,166 / 505,870 | `Auto()`: as accurate, 2.4× faster |

`Auto()` stays on `Tsit5` for the thermal and vehicle tests and switches to `Rosenbrock23` for the driver, powertrain and vehicle-cycle tests. `AutoImplicit()` runs `Rosenbrock23` throughout. For `BrakeThermalAnalysis_Step` the result was mixed. Both solvers are sub-millisecond, and the peak error is the measure used here, so it stays on the default. With `Auto()` its result also moved by 0.035 K between 3.5 and 3.6 (table above).

## Tests and reproduction

`Pkg.test(; allow_reresolve=false)` **passed: 2121 assertions** (same as 3.5), with the regenerated code and the unchanged snapshots, both with all analyses on the 3.6 default and after the solver choice. The tests are generated from the test components, not from the analyses, so the solver choice does not reach them. The `docs/` environment instantiates on 3.6 (Documenter 1.20.0). `scripts/` has no `Project.toml` (listed in the workspace but absent, as in 3.5).

Follow-up: the `FrictionBrakeTest` `case1` test now sets `"automatic_discontinuity_detection": true`, so the solver steps onto the brake step at t = 4 s. Its three snapshots were refreshed and match the exact solution (w = 10 + 25t up to 4 s, then 110 − 125(t − 4); disk and pad `Q_flow` = −180 w and −120 w after 4 s) to within 2.5e-14 relative. The old snapshots were off by a constant 3.5e-3 rad/s in `inertia.w` after 4 s (2.2e-4 relative). `Pkg.test` still passes 2121 assertions.

From this project:

```sh
julia +dyad-3.6.0 --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.test(;allow_reresolve=false)'
julia +dyad-3.6.0 --project=. scripts/validate_upgrade.jl /path/to/out36   # final declared settings
VALIDATE_ALG=AutoImplicit julia +dyad-3.6.0 --project=. scripts/validate_upgrade.jl /path/to/out36_implicit   # first table
VALIDATE_ALG=Auto julia +dyad-3.6.0 --project=. scripts/validate_upgrade.jl /path/to/out36_auto   # second table
julia +dyad-3.6.0 --project=. scripts/solver_choice.jl FrictionBrakeDemo 201 BrakeThermalAnalysis_Constant BrakeThermalAnalysis_Step FrictionBrakeTestAnalysis SimpleVehicleTestAnalysis_CoastDown SimpleVehicleTestAnalysis_Constant TestDriverAnalysis_Braking TestDriverAnalysis_Constant TestPowertrainTransient VehicleCycleAnalysis
# In the 3.5 baseline checkout (declared defaults there are ODEAlg.Auto):
julia +dyad-3.5.0 --project=. scripts/validate_upgrade.jl /path/to/out35
julia +dyad-3.6.0 scripts/compare_upgrade.jl /path/to/out35 /path/to/out36
```

## Not run

No training or optimization analyses are defined. Interactive notebook cells, documentation HTML rendering and the manual plotting scripts (`scripts/simulate_*.jl`) were not run; their underlying analyses and the regression suite were exercised as above. No snapshots were refreshed during the upgrade (the `FrictionBrakeTest` `case1` snapshots were refreshed in a follow-up; see Tests).
