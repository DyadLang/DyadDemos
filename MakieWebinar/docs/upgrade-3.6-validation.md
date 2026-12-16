# Dyad 3.6 upgrade validation

Validated on 2026-12-16 with the **Dyad 3.6.0 CLI** and the **dyad-3.6.0** Julia distribution (Julia 1.13.4), against the Dyad 3.5 baseline (`main`, committed 3.5 `generated/`, `julia +dyad-3.5.0`, Julia 1.13.2). Two Julia threads. The earlier [3.5 record](upgrade-3.5-validation.md) is kept unchanged.

Resolved libraries (shared root workspace manifest): BlockComponents 5.1.0, ElectricalComponents 3.0.1, RotationalComponents 3.0.0, ThermalComponents 3.0.0, TranslationalComponents 3.0.1, DyadExampleComponents 2.0.0, DyadInterface 7.6.0, DyadData 2.3.0, ModelingToolkit 11.46.1 (ModelingToolkitBase 1.81.0), SciMLBase 3.58.0, Symbolics 7.49.0, OrdinaryDiffEqDefault 2.6.2, DataInterpolations 10.1.4, Makie 0.24.17, CairoMakie 0.15.17, GLMakie 0.13.17. Scripts environment: DyadControlSystems 2.7.0 (3.5: 2.5.0), OptimizationMOI 1.4.1, OptimizationBase 5.10.1, Ipopt 1.17.3. Docs environment: Documenter 1.20.0.

## Source changes

The coordinator bumped the kernel, compat entries and editor channel and regenerated `generated/` with the 3.6.0 CLI. No `.dyad` source change was needed. Handwritten changes:

- `test/no_damping.jl`: the analytical undamped-oscillator check now passes `alg=ODEAlg.Auto()`. The 3.6 compiler changed the default solver of every generated `TransientAnalysis` from `ODEAlg.Auto()` to `ODEAlg.AutoImplicit()` (`DefaultImplicitODEAlgorithm`). With the new default the check failed: position error 1.636e-3 m (limit 2e-4) and velocity error 1.509e-2 m/s (limit 2e-3); relative energy drift 1.80e-5 still passed. With `ODEAlg.Auto()` the 3.6 errors are exactly the 3.5 values (2.03031e-6 m, 2.23020e-5 m/s). The test tolerances are unchanged; the analysis declaration still uses the new default.
- `test/validate_upgrade.jl`: header updated to 3.6; optional `VALIDATE_ALG` environment variable overrides the solver so the solver-default change can be separated from other changes; the override is recorded in the output.
- `test/compare_upgrade.jl` (new): compares two `validate_upgrade.jl` result files and prints the table below.
- `README.md`: current-usage instructions now name the 3.6.0 distribution and link this record.
- `docs/upgrade-3.6-autotuning.toml` (new): the 3.6 headless autotuning result.

## Results

All 19 declared analyses (`analysis` in `dyad/`, no `partial analysis`) passed on both versions at their declared defaults: successful return code and finite samples. Trajectories are sampled at 51 evenly spaced times over the declared horizon, exactly as in the 3.5 record. All signal names matched between versions. "Final" is the endpoint value of the signal with the largest sampled change; magnitudes are in that signal's native unit. These are diagnostic maxima, not error bounds between samples.

**Declared defaults (3.5 `Auto` vs 3.6 `AutoImplicit`)**:

<!-- analysis-results:start -->
| Analysis | 3.5 / 3.6 | Signals (common) | Signal with max sampled change | Final 3.5 | Final 3.6 | Max sampled change | Max endpoint change (all signals) |
|---|---|---:|---|---:|---:|---:|---:|
| `CriticallyDampedAnalysis` | pass / pass | 20 (20) | `circuit₊resistor₊v(t)` | 1.715849e-9 | 2.083168e-9 | 3.782253e-4 | 3.673189e-10 |
| `FastChargeAnalysis` | pass / pass | 22 (22) | `circuit₊capacitor₊p₊v(t)` | 9.999546 | 9.999554 | 9.480018e-5 | 8.447579e-6 |
| `MediumChargeAnalysis` | pass / pass | 22 (22) | `circuit₊capacitor₊p₊v(t)` | 9.999546 | 9.999554 | 9.479555e-5 | 8.44269e-6 |
| `NoDampingAnalysis` | pass / pass | 51 (51) | `system₊fixed₊flange₊f(t)` | 43.11594 | 43.03134 | 0.1564655 | 0.08460042 |
| `OverdampedAnalysis` | pass / pass | 20 (20) | `circuit₊resistor₊v(t)` | 0.06224574 | 0.06224232 | 6.209602e-4 | 3.422124e-6 |
| `SlowChargeAnalysis` | pass / pass | 22 (22) | `circuit₊capacitor₊p₊v(t)` | 9.999546 | 9.999554 | 9.480071e-5 | 8.443883e-6 |
| `StrongDampingAnalysis` | pass / pass | 67 (67) | `system₊fixed₊flange₊f(t)` | 0.4958425 | 0.4958414 | 3.737984e-3 | 1.190863e-6 |
| `TestDiffusion30x30Transient` | pass / pass | 900 (900) | `var"caps⸺435₊C"(t)` | 1.111111 | 1.111109 | 0.04252241 | 2.08314e-6 |
| `TestDiffusion5x5Transient` | pass / pass | 25 (25) | `var"caps⸺13₊C"(t)` | 4.0 | 4.0 | 3.730677e-4 | 2.000018e-10 |
| `TestFHNWave20x20Transient` | pass / pass | 800 (800) | `var"bounds⸺1₊port₊C"(t)` | -2.054779e-4 | -2.05364e-4 | 1.780666e-6 | 1.139212e-7 |
| `TestFHNWaveTransient` | pass / pass | 50 (50) | `var"bounds⸺10₊port₊C"(t)` | 0.003906182 | 0.003906175 | 3.737392e-7 | 7.724549e-9 |
| `TestFitzHughNagumoTransient` | pass / pass | 50 (50) | `var"boundaries⸺10₊port₊C"(t)` | 0.02498821 | 0.02498823 | 1.021091e-7 | 1.756483e-8 |
| `TestReactionDiffusionTransient` | pass / pass | 25 (25) | `var"caps⸺13₊C"(t)` | 0.4877392 | 0.4877443 | 5.67584e-6 | 5.139395e-6 |
| `TestReactionGrowth20x20Transient` | pass / pass | 400 (400) | `var"bounds⸺40₊port₊C"(t)` | 38.21512 | 38.21584 | 7.291909e-4 | 7.291909e-4 |
| `TestReactionGrowthTransient` | pass / pass | 25 (25) | `var"bounds⸺11₊port₊C"(t)` | 643.2071 | 643.5348 | 0.3276305 | 0.3276305 |
| `TestSpringMassTransient` | pass / pass | 24 (24) | `system₊fixed₊flange₊f(t)` | 9.887268 | 9.886484 | 3.332527e-3 | 1.133718e-3 |
| `UnderdampedAnalysis` | pass / pass | 20 (20) | `circuit₊inductor₊p₊v(t)` | 0.8090676 | 0.8096512 | 1.977159e-3 | 5.836103e-4 |
| `WeakDampingAnalysis` | pass / pass | 67 (67) | `system₊fixed₊flange₊f(t)` | 0.2484171 | 0.253119 | 0.01633582 | 4.70187e-3 |
| `World` | pass / pass | 1 (1) | `T(t)` | 300.0 | 300.0 | 1.248328e-3 | 9.280467e-6 |
<!-- analysis-results:end -->

The changes are larger than the 3.4→3.5 changes (mostly below 1e-11) because the default integrator changed. The largest relative changes are in the undamped oscillator (`NoDampingAnalysis`: 0.16 N in a 43 N reaction force, a phase error of the implicit default; see the test above), the exponential-growth case (`TestReactionGrowthTransient`: 0.33 in 643, 5.1e-4 relative, at the endpoint) and `WeakDampingAnalysis` (0.016 N, endpoint 0.0047 N). All are within what 1e-6 relative/absolute tolerances allow for a different integrator family over these horizons; none is a failure.

**Same solver as 3.5 (3.6 run with `VALIDATE_ALG=Auto`)**, to separate the solver default from other 3.6 changes: CriticallyDamped, FastCharge, MediumCharge, SlowCharge, NoDamping, Overdamped, Underdamped, TestSpringMass and World are bit-identical on the sample grid (max change 0). Largest remaining sampled changes: `TestDiffusion30x30Transient` 1.049e-3 (endpoint 1.14e-7; the 3.4→3.5 value for this case was 2.62e-3, from adaptive save-grid interpolation), `TestDiffusion5x5Transient` 1.95e-6, `WeakDampingAnalysis` 4.12e-7, `StrongDampingAnalysis` 1.15e-10, `TestFitzHughNagumoTransient` 4.86e-9, all others ≤1.3e-11. So, apart from the solver default, the 3.6 stack reproduces 3.5 numerically.

## Tests

`Pkg.test(; allow_reresolve=false)` **passed: 5 assertions** (two generated checks, three analytical oscillator checks) after the `no_damping.jl` change. Before the change: 3 passed, 2 failed (the position and velocity bounds, as above). With `saveat=0.1` and `ODEAlg.Auto()`: position error 2.03031e-6 m, velocity error 2.23020e-5 m/s, relative energy drift 4.47140e-6 (same as 3.5). No GLMakie/DISPLAY error was logged in this run.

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

**The pin was not lifted in this checkout.** Because `scripts/` shares the root workspace manifest, editing its compat changes the workspace project hash: every workspace member (all seven root-workspace projects) then warns "The project dependencies or compat requirements have changed since the manifest was last resolved" until the shared manifest is re-resolved. That is a shared-manifest decision for the workspace owner. The tested replacement is:

```toml
# Dyad 3.5 needed an exact 1.4.1 pin (OptimizationBase 5.7; MOI 1.4.2+ requires 5.8+).
# Dyad 3.6 ships OptimizationBase 5.10.1, which also satisfies MOI 1.6.x (needs 5.10+).
OptimizationMOI = "1.4.1"
```

followed by a root `Pkg.resolve()` (keeps 1.4.1) or `Pkg.update("OptimizationMOI")` (moves to 1.6.3, the only change).

Warnings seen in the autotuning run (also present in 3.5): underdetermined linearization initialization (0 equations for 11 unknowns), frequency grid below the Nyquist-constraint frequency, and RobustAndOptimalControl "Connected signals have different names".

## Reproduction

From the project directory, with `JULIA_NUM_THREADS=2`:

```sh
julia +dyad-3.6.0 --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.test(;allow_reresolve=false)'
julia +dyad-3.6.0 --project=. test/validate_upgrade.jl results36.toml
VALIDATE_ALG=Auto julia +dyad-3.6.0 --project=. test/validate_upgrade.jl results36_auto.toml
# In the 3.5 baseline checkout (its validate_upgrade.jl has no VALIDATE_ALG option; declared defaults = Auto):
julia +dyad-3.5.0 --project=. test/validate_upgrade.jl results35.toml
julia +dyad-3.6.0 --project=. test/compare_upgrade.jl results35.toml results36.toml
```

Headless autotuning: load `DyadExampleComponents`, `DyadControlSystems` and `DyadInterface` in `--project=scripts`, build `model` and `spec` exactly as in `scripts/05_autotuning_analysis.jl`, and call `DyadInterface.run_analysis(spec)` instead of `launch_pid_autotuning_designer(spec)`; the result's `sol.p`, `sol.cost`, `sol.sol.retcode` and `length(sol.prob.w)` give the recorded values.

## Not run

No training is defined. GUI interaction, GLMakie windows, live sliders, video recording, the PID autotuning designer and the tutorial scripts `01`–`04` and `visualize_flat_mesh.jl` were not run (headless). Documentation was not built; only the docs environment was instantiated. The 3.6 optimized PID controller was not simulated in closed loop.
