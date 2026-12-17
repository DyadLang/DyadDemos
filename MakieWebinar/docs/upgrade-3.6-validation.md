# Dyad 3.6 upgrade validation

Validated on 2026-12-16 with the **Dyad 3.6.0 CLI** and the **dyad-3.6.0** Julia distribution (Julia 1.13.4), against the Dyad 3.5 baseline (`main`, committed 3.5 `generated/`, `julia +dyad-3.5.0`, Julia 1.13.2). Two Julia threads. The earlier [3.5 record](upgrade-3.5-validation.md) is kept unchanged.

Resolved libraries (shared root workspace manifest): BlockComponents 5.1.0, ElectricalComponents 3.0.1, RotationalComponents 3.0.0, ThermalComponents 3.0.0, TranslationalComponents 3.0.1, DyadExampleComponents 2.0.0, DyadInterface 7.6.0, DyadData 2.3.0, ModelingToolkit 11.46.1 (ModelingToolkitBase 1.81.0), SciMLBase 3.58.0, Symbolics 7.49.0, OrdinaryDiffEqDefault 2.6.2, DataInterpolations 10.1.4, Makie 0.24.17, CairoMakie 0.15.17, GLMakie 0.13.17. Scripts environment: DyadControlSystems 2.7.0 (3.5: 2.5.0), OptimizationMOI 1.4.1 (1.6.3 after the follow-up below), OptimizationBase 5.10.1, Ipopt 1.17.3. Docs environment: Documenter 1.20.0.

## Source changes

The coordinator bumped the kernel, compat entries and editor channel and regenerated `generated/` with the 3.6.0 CLI. No `.dyad` change was needed to compile or run. Changes:

- `dyad/*.dyad` (solver choice, see [Solver choice](#solver-choice)): 17 of the 19 analyses now declare `alg = ODEAlg.Auto()` (the Dyad 3.5 default), each with a one-line comment giving the measured gain. `TestDiffusion30x30Transient` and `TestFHNWave20x20Transient` keep the 3.6 default `AutoImplicit()`. `generated/` was regenerated with `dyad compile .`; only the `alg` default of those 17 `*Analysis_definition.jl`/`*Transient_definition.jl`/`World_definition.jl` files changed.
- `test/no_damping.jl`: back to its 3.5 form (`NoDampingAnalysis(saveat=0.1)`, no solver pin). During the first 3.6 validation, the test was pinned to `alg=ODEAlg.Auto()` because the 3.6 compiler had changed the default solver of every generated `TransientAnalysis` from `ODEAlg.Auto()` to `ODEAlg.AutoImplicit()` (`DefaultImplicitODEAlgorithm`). With that default the check failed: position error 1.636e-3 m (limit 2e-4), velocity error 1.509e-2 m/s (limit 2e-3); relative energy drift 1.80e-5 still passed. `NoDampingAnalysis` now declares `Auto()`, so the pin is no longer needed. The test tolerances are unchanged.
- `test/validate_upgrade.jl`: header updated to 3.6; optional `VALIDATE_ALG` environment variable overrides the solver so the solver-default change can be separated from other changes; the override is recorded in the output.
- `test/compare_upgrade.jl` (new): compares two `validate_upgrade.jl` result files and prints the table below.
- `README.md`: current-usage instructions now name the 3.6.0 distribution and link this record.
- `docs/upgrade-3.6-autotuning.toml` (new): the 3.6 headless autotuning result.

## Results

All 19 declared analyses (`analysis` in `dyad/`, no `partial analysis`) passed on both versions at their declared defaults: successful return code and finite samples. Trajectories are sampled at 51 evenly spaced times over the declared horizon, exactly as in the 3.5 record. All signal names matched between versions. "Final" is the endpoint value of the signal with the largest sampled change; magnitudes are in that signal's native unit. These are diagnostic maxima, not error bounds between samples.

**Declared settings after the solver choice (3.5 `Auto` vs 3.6 declared `alg`: `Auto()` for 17 analyses, `AutoImplicit()` for `TestDiffusion30x30Transient` and `TestFHNWave20x20Transient`)**:

<!-- analysis-results:start -->
| Analysis | 3.5 / 3.6 | Signals 3.5 / 3.6 (common) | Signal with max sampled change | Final 3.5 | Final 3.6 | Max sampled change | Max endpoint change (all signals) |
|---|---|---:|---|---:|---:|---:|---:|
| `CriticallyDampedAnalysis` | pass / pass | 20 / 20 (20) | `circuit₊capacitor₊i(t)` | -2.714951e-11 | -2.714951e-11 | 0.0 | 0.0 |
| `FastChargeAnalysis` | pass / pass | 22 / 22 (22) | `circuit₊capacitor₊i(t)` | 4.541338e-6 | 4.541338e-6 | 0.0 | 0.0 |
| `MediumChargeAnalysis` | pass / pass | 22 / 22 (22) | `circuit₊capacitor₊i(t)` | 4.541289e-7 | 4.541289e-7 | 0.0 | 0.0 |
| `NoDampingAnalysis` | pass / pass | 51 / 51 (51) | `system₊control_force₊f(t)` | 0.0 | 0.0 | 0.0 | 0.0 |
| `OverdampedAnalysis` | pass / pass | 20 / 20 (20) | `circuit₊capacitor₊i(t)` | -0.0003112287 | -0.0003112287 | 0.0 | 0.0 |
| `SlowChargeAnalysis` | pass / pass | 22 / 22 (22) | `circuit₊capacitor₊i(t)` | 4.541301e-8 | 4.541301e-8 | 0.0 | 0.0 |
| `StrongDampingAnalysis` | pass / pass | 67 / 67 (67) | `system₊control_force₊f(t)` | 0.4957519 | 0.4957519 | 1.152163e-10 | 1.583955e-12 |
| `TestDiffusion30x30Transient` | pass / pass | 900 / 900 (900) | `var"caps⸺435₊C"(t)` | 1.111111 | 1.111109 | 0.04252241 | 2.08314e-6 |
| `TestDiffusion5x5Transient` | pass / pass | 25 / 25 (25) | `var"caps⸺13₊C"(t)` | 4.0 | 4.0 | 1.954832e-6 | 1.24345e-14 |
| `TestFHNWave20x20Transient` | pass / pass | 800 / 800 (800) | `var"bounds⸺1₊port₊C"(t)` | -0.0002054779 | -0.000205364 | 1.780666e-6 | 1.139212e-7 |
| `TestFHNWaveTransient` | pass / pass | 50 / 50 (50) | `var"caps⸺24₊u"(t)` | 0.003906175 | 0.003906175 | 1.245217e-11 | 2.548383e-13 |
| `TestFitzHughNagumoTransient` | pass / pass | 50 / 50 (50) | `var"caps⸺10₊u"(t)` | 0.0249882 | 0.02498819 | 4.859269e-9 | 1.670043e-9 |
| `TestReactionDiffusionTransient` | pass / pass | 25 / 25 (25) | `var"caps⸺17₊C"(t)` | 0.4877392 | 0.4877392 | 6.628753e-12 | 5.195455e-12 |
| `TestReactionGrowth20x20Transient` | pass / pass | 400 / 400 (400) | `var"caps⸺110₊C"(t)` | 38.10179 | 38.10179 | 1.681322e-12 | 1.705303e-13 |
| `TestReactionGrowthTransient` | pass / pass | 25 / 25 (25) | `var"caps⸺7₊C"(t)` | 643.194 | 643.194 | 1.364242e-12 | 1.364242e-12 |
| `TestSpringMassTransient` | pass / pass | 24 / 24 (24) | `step_force₊y(t)` | 5.0 | 5.0 | 0.0 | 0.0 |
| `UnderdampedAnalysis` | pass / pass | 20 / 20 (20) | `circuit₊capacitor₊i(t)` | -0.002803532 | -0.002803532 | 0.0 | 0.0 |
| `WeakDampingAnalysis` | pass / pass | 67 / 67 (67) | `system₊control_force₊f(t)` | 0.09617855 | 0.09617859 | 4.117799e-7 | 3.715525e-8 |
| `World` | pass / pass | 1 / 1 (1) | `T(t)` | 300.0 | 300.0 | 0.0 | 0.0 |
<!-- analysis-results:end -->

With `Auto()` declared, the 17 analyses on `Auto()` reproduce 3.5: 9 are bit-identical on the sample grid. The largest remaining changes are `TestDiffusion5x5Transient` 1.95e-6 and `WeakDampingAnalysis` 4.1e-7 N, the same as in the `VALIDATE_ALG=Auto` run below. The two analyses kept on `AutoImplicit()` show the solver-family change. `TestDiffusion30x30Transient` differs by up to 0.043 early in the transient (endpoint 2.1e-6). Against a tight reference it is the 3.5 `Auto()` result that carries this error (0.041), not 3.6 (5.8e-6). `TestFHNWave20x20Transient` differs by 1.8e-6 in a signal of about 2e-3. Before the solver choice, the 3.6 run with the `AutoImplicit()` default for all 19 analyses changed more. Largest relative changes: `NoDampingAnalysis` 0.16 N in a 43 N reaction force (a phase error of the implicit default; see the test note above), `TestReactionGrowthTransient` 0.33 in 643, `WeakDampingAnalysis` 0.016 N. Those numbers were measured with the 3.6 default before the solver choice (reproduce with `VALIDATE_ALG=AutoImplicit`).

**Same solver as 3.5 for all 19 (3.6 run with `VALIDATE_ALG=Auto`, measured before the solver choice)**, to separate the solver default from other 3.6 changes: CriticallyDamped, FastCharge, MediumCharge, SlowCharge, NoDamping, Overdamped, Underdamped, TestSpringMass and World are bit-identical on the sample grid (max change 0). Largest remaining sampled changes: `TestDiffusion30x30Transient` 1.049e-3 (endpoint 1.14e-7; the 3.4→3.5 value for this case was 2.62e-3, from adaptive save-grid interpolation), `TestDiffusion5x5Transient` 1.95e-6, `WeakDampingAnalysis` 4.12e-7, `StrongDampingAnalysis` 1.15e-10, `TestFitzHughNagumoTransient` 4.86e-9, all others ≤1.3e-11. So, apart from the solver default, the 3.6 stack reproduces 3.5 numerically.

## Solver choice

Dyad 3.6 changed the default `alg` of every `TransientAnalysis` from `Auto()` to `AutoImplicit()`. None of the 19 analyses set `alg`, so each was measured to decide whether to declare `Auto()`:

- **Reference:** `Rodas5P` at abstol = reltol = 1e-10, checked against `Vern9` at 1e-12 (all 19 models have an identity mass matrix). The two references agree to at most 1.6e-9 (absolute) and 3e-9 (relative to each signal's range), 100× or more below every error in the table.
- **Runs:** `Auto()` and `AutoImplicit()` at the declared settings (abstol = reltol = 1e-6, declared `saveat`; only `alg` changed). Error = maximum absolute error against the reference over all signals compared above, on the same 51-point grid, in the signal's native unit. Time = best of 3 `run_analysis(setup)` calls after one warm-up (problem construction excluded); rows marked * were re-timed as best of 20 because they were close calls. All runs returned `Success`.
- **Rule:** choose `Auto()` if it is ≥ ~3× more accurate and at most ~1.5× slower, or about as accurate and ≥ ~1.5× faster.

| Analysis | Auto err | AutoImplicit err | Auto time (ms) | AutoImplicit time (ms) | Accepted steps Auto / AutoImplicit | Chosen |
|---|---:|---:|---:|---:|---:|---|
| `CriticallyDampedAnalysis` | 1.02e-6 | 3.78e-4 | 0.33 | 0.60 | 48 / 210 | `Auto()` |
| `FastChargeAnalysis` | 2.19e-7 | 9.50e-5 | 0.37 | 0.89 | 29 / 152 | `Auto()` |
| `MediumChargeAnalysis` | 2.24e-7 | 9.50e-5 | 0.34 | 0.47 | 31 / 152 | `Auto()` |
| `NoDampingAnalysis` | 2.03e-4 | 0.156 | 0.51 | 5.72 | 438 / 3697 | `Auto()` |
| `OverdampedAnalysis` | 1.02e-4 | 6.16e-4 | 0.45* | 0.55* | 115 / 190 | `Auto()` |
| `SlowChargeAnalysis` | 2.19e-7 | 9.50e-5 | 0.34* | 0.49* | 34 / 152 | `Auto()` |
| `StrongDampingAnalysis` | 8.13e-4 | 3.74e-3 | 0.60 | 0.86 | 253 / 431 | `Auto()` |
| `TestDiffusion30x30Transient` | 4.15e-2 | 5.85e-6 | 44.8 | 67.4 | 212 / 260 | `AutoImplicit()` (default) |
| `TestDiffusion5x5Transient` | 1.54e-5 | 3.73e-4 | 0.54 | 3.49 | 79 / 259 | `Auto()` |
| `TestFHNWave20x20Transient` | 1.27e-6 | 5.15e-7 | 36.1* | 38.9* | 105 / 123 | `AutoImplicit()` (default) |
| `TestFHNWaveTransient` | 1.89e-6 | 1.91e-6 | 1.09* | 2.74* | 64 / 113 | `Auto()` |
| `TestFitzHughNagumoTransient` | 1.65e-6 | 1.66e-6 | 0.90* | 2.50* | 65 / 124 | `Auto()` |
| `TestReactionDiffusionTransient` | 6.15e-5 | 6.66e-5 | 0.79* | 1.25* | 72 / 109 | `Auto()` |
| `TestReactionGrowth20x20Transient` | 2.65e-6 | 7.27e-4 | 1.46 | 173 | 39 / 96 | `Auto()` |
| `TestReactionGrowthTransient` | 3.80e-5 | 0.328 | 0.48 | 2.44 | 54 / 323 | `Auto()` |
| `TestSpringMassTransient` | 2.65e-4 | 3.07e-3 | 0.47 | 1.00 | 76 / 504 | `Auto()` |
| `UnderdampedAnalysis` | 3.60e-6 | 1.97e-3 | 0.53 | 1.76 | 127 / 987 | `Auto()` |
| `WeakDampingAnalysis` | 2.52e-5 | 1.63e-2 | 0.73 | 2.87 | 351 / 2043 | `Auto()` |
| `World` | 1.88e-4 | 1.25e-3 | 0.37* | 0.42* | 35 / 66 | `Auto()` |

Notes: `TestDiffusion30x30Transient` is the one case where `Auto()` is much less accurate (0.041 early in the transient, endpoint 1.6e-7), so it stays on the default. `TestFHNWave20x20Transient` is 2.5× more accurate on `AutoImplicit()` at about the same speed, so it stays too. `TestFHNWaveTransient`, `TestFitzHughNagumoTransient` and `TestReactionDiffusionTransient` are equally accurate on both and 1.6–2.8× faster on `Auto()`. `OverdampedAnalysis`, `World`, `MediumChargeAnalysis`, `SlowChargeAnalysis` and `StrongDampingAnalysis` are sub-millisecond solves where the time difference is small, so they were decided on accuracy (5–430×). The measurement used a temporary script (not committed) that builds `setup_analysis(<Analysis>__Spec())` once and changes `alg`/tolerances with `update_parameters`.

## Tests

`Pkg.test(; allow_reresolve=false)` after the solver choice **passed: 5 assertions** (two generated checks, three analytical oscillator checks), with `test/no_damping.jl` back to the declared analysis settings (no solver pin): position error 2.03031e-6 m, velocity error 2.23020e-5 m/s, relative energy drift 4.47140e-6, the same as 3.5. Earlier, with the `AutoImplicit()` default and no pin, the same test gave 3 passed and 2 failed (the position and velocity bounds, as above). No GLMakie/DISPLAY error was logged.

## Environments

`docs/` (Documenter 1.20.0) and `scripts/` instantiate on 3.6 without resolving. Both are members of this package's nested workspace and therefore resolve into the **shared root `Manifest.toml`**; they are not independent environments.

### Autotuning script and the OptimizationMOI pin

`scripts/Project.toml` pins `OptimizationMOI = "=1.4.1"` because Dyad 3.5 shipped OptimizationBase 5.7.0 and OptimizationMOI 1.4.2+ requires 5.8+. Dyad 3.6 ships OptimizationBase 5.10.1. The General registry shows OptimizationMOI 1.6.x requires OptimizationBase 5.10+ and ModelingToolkitBase 1.77+ (resolved: 1.81.0).

Lifting the pin to a caret bound (`"1.4.1"`) was tested in an isolated copy of the scripts environment (seeded with a copy of the root manifest, so nothing shared was touched): `Pkg.update("OptimizationMOI")` resolved to **OptimizationMOI 1.6.3** and changed no other package. The headless autotuning check (model/spec from `scripts/05_autotuning_analysis.jl`, `DyadInterface.run_analysis(spec)` instead of the designer) succeeded with both versions and gave **identical** results:

| | 3.5 (MOI 1.4.1) | 3.6, MOI 1.4.1 | 3.6, MOI 1.6.3 |
|---|---|---|---|
| Ipopt exit | Optimal Solution Found | Solved To Acceptable Level | Solved To Acceptable Level |
| retcode | Success | Success | Success |
| cost | 0.000232781153 | 0.000232913218 | 0.000232913218 |
| `[kp, ki, kd, Tf]` | `[0.01086, 8.675e5, 2.911e5, 3.025e-4]` | `[8.815e4, 1.305e8, 2.875e5, 2.983e-4]` | same as MOI 1.4.1 |
| frequencies | 567 | 567 | 567 |
| `run_analysis` time | 130.0 s | 241.1 s | 193.2 s |

The 3.6 optimum has nearly the same cost (+0.06 %) and a similar `kd`/`Tf`, but `kp` and `ki` are about 8×10⁶ and 150× larger, and Ipopt now stops at its "acceptable" tolerance level instead of full optimality. Since the MOI version does not change the result, this comes from the rest of the 3.6 stack (DyadControlSystems 2.5.0→2.7.0, ModelingToolkit, linearization). The cost surface is evidently flat in `kp`/`ki`; the 3.6 controller was not simulated or compared further. Disk-based margins of the 3.6 result: gain margins 0.4 and 2.8, phase margin 50.8°. The record is [upgrade-3.6-autotuning.toml](upgrade-3.6-autotuning.toml).

**Follow-up (2026-12-17): the pin and the direct dependency were removed.** Nothing in `scripts/` imports OptimizationMOI. It was a direct dependency only so the 3.5 pin could be declared (commit `f42d15f`). DyadControlSystems depends on it, so its version is now governed by DyadControlSystems' own compat. Re-resolving the root workspace manifest and running `Pkg.update("OptimizationMOI")` changed exactly one entry, **OptimizationMOI 1.4.1 → 1.6.3**. That is the version a fresh resolve (as in CI) picks. On that manifest:

- The headless autotuning check reproduced the 3.6 record to every digit: parameters `[88152.6009461555, 1.305412037580204e8, 287453.0211838735, 0.00029827304504617783]`, cost `0.00023291321759383302`, 567 frequencies, `Success` ("Solved To Acceptable Level"), 215 s.
- `Pkg.test()` passed 5/5.

Anyone with an existing checkout should run `Pkg.resolve()` once at the repository root. Otherwise the workspace members warn that the project changed since the manifest was resolved.

Warnings seen in the autotuning run (also present in 3.5): underdetermined linearization initialization (0 equations for 11 unknowns), frequency grid below the Nyquist-constraint frequency, and RobustAndOptimalControl "Connected signals have different names".

## Reproduction

From the project directory, with `JULIA_NUM_THREADS=2`:

```sh
julia +dyad-3.6.0 --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.test(;allow_reresolve=false)'
dyad compile .
julia +dyad-3.6.0 --project=. test/validate_upgrade.jl results36.toml   # declared alg (Auto() on 17 since the solver choice)
VALIDATE_ALG=AutoImplicit julia +dyad-3.6.0 --project=. test/validate_upgrade.jl results36_implicit.toml   # the pre-choice state
VALIDATE_ALG=Auto julia +dyad-3.6.0 --project=. test/validate_upgrade.jl results36_auto.toml
# In the 3.5 baseline checkout (its validate_upgrade.jl has no VALIDATE_ALG option; declared defaults = Auto):
julia +dyad-3.5.0 --project=. test/validate_upgrade.jl results35.toml
julia +dyad-3.6.0 --project=. test/compare_upgrade.jl results35.toml results36.toml
```

Headless autotuning: load `DyadExampleComponents`, `DyadControlSystems` and `DyadInterface` in `--project=scripts`, build `model` and `spec` exactly as in `scripts/05_autotuning_analysis.jl`, and call `DyadInterface.run_analysis(spec)` instead of `launch_pid_autotuning_designer(spec)`; the result's `sol.p`, `sol.cost`, `sol.sol.retcode` and `length(sol.prob.w)` give the recorded values.

## Not run

No training is defined. GUI interaction, GLMakie windows, live sliders, video recording, the PID autotuning designer and the tutorial scripts `01`–`04` and `visualize_flat_mesh.jl` were not run (headless). Documentation was not built; only the docs environment was instantiated. The 3.6 optimized PID controller was not simulated in closed loop.
