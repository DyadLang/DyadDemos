# Dyad 3.6 upgrade validation — FrictionBrakeDemo

Validated on 2026-12-16 with the **Dyad 3.6.0 CLI** and the **dyad-3.6.0** Julia distribution (Julia 1.13.4), against the Dyad 3.5 baseline (`main`, committed 3.5 `generated/`, `julia +dyad-3.5.0`, Julia 1.13.2). Two Julia threads. The earlier [3.5 record](upgrade-3.5-validation.md) is kept unchanged.

Resolved libraries (shared root workspace manifest): BlockComponents 5.1.0, RotationalComponents 3.0.0, ThermalComponents 3.0.0, TranslationalComponents 3.0.1, DyadInterface 7.6.0, DyadData 2.3.0, ModelingToolkit 11.46.1 (ModelingToolkitBase 1.81.0), SciMLBase 3.58.0, Symbolics 7.49.0, OrdinaryDiffEqDefault 2.6.2, DataInterpolations 10.1.4. Docs environment: Documenter 1.20.0.

## Source changes

The coordinator bumped the kernel, compat entries and editor channel and regenerated `generated/` with the 3.6.0 CLI. No `.dyad`, test or snapshot change was needed. Handwritten changes:

- `scripts/validate_upgrade.jl`: header updated to 3.6; optional `VALIDATE_ALG` environment variable overrides the analysis solver.
- `scripts/compare_upgrade.jl` (new): compares two `validate_upgrade.jl` output directories and prints the tables below.
- `README.md`: now says Dyad 3.6 (Julia 1.13.4) and links this record.

One relevant 3.6 change: the compiler now gives every generated `TransientAnalysis` the default solver `ODEAlg.AutoImplicit()` (`DefaultImplicitODEAlgorithm`) instead of `ODEAlg.Auto()`. None of these analyses sets `alg`, so all nine changed solver. The comparison is therefore run twice.

## Every defined analysis

All 9 analyses passed on both versions at their declared defaults: successful return code, full configured horizon, finite state samples. Errors compare dense solutions on the same **201 equally spaced times** including both endpoints, matching states by symbolic name, as in the 3.5 record. Max and RMS errors are absolute, in each state's units; they are not bounds between samples. Unlike 3.4→3.5, **all states matched by name** (3 of 3 for the driver tests, 7 of 7 for the vehicle cycle), so the PID states are now included.

**Declared defaults (3.5 `Auto` vs 3.6 `AutoImplicit`)**:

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

**Same solver as 3.5 (3.6 run with `VALIDATE_ALG=Auto`)**:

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

With the declared defaults the largest change is in the cumulative vehicle position (0.020 m of 2431 m, 8e-6 relative) and the heat-cutoff disk temperature (0.024 K peak, 6e-6 K at the end). The brake test's final wheel speed differs by 3.7e-3 rad/s (2.2e-4 relative). These are integrator-family differences at the declared tolerances: with the 3.5 solver, five analyses are identical or differ by ≤2e-11, the constant-load thermal case differs by 9e-6 K, and the three that differ most (heat-cutoff step, powertrain spline torque, vehicle cycle) are of the same size as the 3.4→3.5 changes recorded before (0.0376 K, 0.0115 N·m, 2.7e-4 N·m), i.e. the event/spline-driven cases that were already sensitive. No tolerance, horizon, equation or snapshot was changed.

Cost of the new default: `VehicleCycleAnalysis` saves 505,871 solver steps with `AutoImplicit` versus 231,955 (3.5) / 232,167 (3.6 with `Auto`); the other analyses also take 1.2–6.2× more steps (e.g. CoastDown 78 vs 16, BrakeThermal_Constant 128 vs 36, TestPowertrainTransient 720 vs 187).

## Tests and reproduction

`Pkg.test(; allow_reresolve=false)` **passed: 2121 assertions** (same as 3.5), with the regenerated code, the new default solver and the unchanged snapshots. The `docs/` environment instantiates on 3.6 (Documenter 1.20.0). `scripts/` has no `Project.toml` (listed in the workspace but absent, as in 3.5).

From this project:

```sh
julia +dyad-3.6.0 --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.test(;allow_reresolve=false)'
julia +dyad-3.6.0 --project=. scripts/validate_upgrade.jl /path/to/out36
VALIDATE_ALG=Auto julia +dyad-3.6.0 --project=. scripts/validate_upgrade.jl /path/to/out36_auto
# In the 3.5 baseline checkout (declared defaults there are ODEAlg.Auto):
julia +dyad-3.5.0 --project=. scripts/validate_upgrade.jl /path/to/out35
julia +dyad-3.6.0 scripts/compare_upgrade.jl /path/to/out35 /path/to/out36
```

## Not run

No training or optimization analyses are defined. Interactive notebook cells, documentation HTML rendering and the manual plotting scripts (`scripts/simulate_*.jl`) were not run; their underlying analyses and the regression suite were exercised as above. No snapshots were refreshed.
