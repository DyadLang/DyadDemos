# Dyad 3.6 upgrade validation — PassiveSuspension

Validated 2026-12-16.

- **Target:** Dyad 3.6.0 CLI, `dyad-3.6.0` distribution (Julia 1.13.4).
- **Baseline:** this project on the repository's 3.5 `main` branch, run with
  `dyad-3.5.0` (Julia 1.13.2) and its committed 3.5 `generated/` tree.

Resolved on 3.6 (3.5 in brackets): BlockComponents 5.1.0 [5.0.0],
TranslationalComponents 3.0.1 [3.0.0], ElectricalComponents 3.0.1 [3.0.0],
RotationalComponents 3.0.0, ThermalComponents 3.0.0, DyadExampleComponents 2.0.0,
DyadInterface 7.6.0 [7.5.1], ModelingToolkit 11.46.1 [11.45.3].

## Source changes

- Kernel pin 3.6.0, compat entries for the 3.6 distribution, editor channel
  `dyad-3.6.0`, and `generated/` regenerated with the 3.6.0 CLI.
- `dyad/passivesuspension.dyad`, `dyad/myactivesuspension.dyad`: both analyses now
  set `alg = ODEAlg.Auto()`, the 3.5 default, because it is more accurate and/or
  faster here than the new 3.6 default (see [Solver choice](#solver-choice)).
  `generated/` was recompiled.
- `scripts/solver_choice.jl` (new): the `Auto()` vs `AutoImplicit()` measurement.
- `scripts/analysis-notebook.ipynb`: the fallback `DyadOrchestrator` install pin
  went from 0.15.0 to 0.16.3, the version bundled with 3.6.
- README: "Requires Dyad 3.6 (Julia 1.13.4)" and a link to this report.

## Every defined analysis

Both analyses passed on both versions at their declared settings: successful return code,
full 10 s horizon, and finite samples. As in the 3.5 validation, dense solutions
were compared on the same **201 equally spaced times**, with states matched by
symbolic name. Errors are absolute, in each state's units.

| Analysis | Stop (s) | 3.5 / 3.6 | Compared states | State with largest difference | Max difference | RMS (same state) | Final-value change |
|---|---:|---|---:|---|---:|---:|---:|
| `ActiveSuspensionTransient` | 10 | PASS / PASS | 8 of 8 | `wheel.mass.v` | 2.88e-13 | 2.05e-14 | 1.4e-16 |
| `PassiveSuspensionTransient` | 10 | PASS / PASS | 6 of 6 | `wheel.mass.v` | 2.93e-06 | 4.18e-07 | 3.2e-10 |

These numbers are for the final state of the upgrade, with both analyses on
`alg = ODEAlg.Auto()`. Active is identical to rounding. Passive's 2.9e-6 m/s is
below the 6.9e-6 m/s error of either version against the tight reference. All eight
active states match by name, including the PID integrator state, which had a
different retained name between 3.4 and 3.5.

Before the solver choice below, on the 3.6 default `AutoImplicit()`, the same
comparison gave 4.50e-5 for active (`wheel.mass.v`, final change 2.2e-7) and
5.97e-4 for passive (`wheel.mass.v`, RMS 2.8e-4, final change 8.7e-5). Other maxima
then were passive seat position 2.16e-6 m and seat velocity 1.85e-5 m/s, and active
seat position 8.35e-6 m.

**Why the differences grew on the 3.6 default (3.4 → 3.5 was 3.2e-7 / 3.6e-13).** The Dyad 3.6
compiler changed the default `TransientAnalysis` `alg` from `ODEAlg.Auto()` to
`ODEAlg.AutoImplicit()`
([dyad-lang#2409](https://github.com/JuliaComputing/dyad-lang/pull/2409)). The
regenerated analyses now default to `alg = ODEAlg.AutoImplicit()`. The tolerances
(`abstol = reltol = 1e-6`) and `dtmax = 0.01` are unchanged. The 3.6 solves run
`Rosenbrock23` from the start: 35,521 saved points for passive and 8,248 for
active, compared with 1,923 and 1,156 on 3.5.

An independent reference was computed on 3.6 with `Rodas5P` at 1e-10. It agrees
with `Tsit5` at 1e-12 to 4e-10 (passive) and 2e-9 (active). Against that
reference, the maximum state error was:

| Analysis | 3.5 default (`Auto`) | 3.6 default (`AutoImplicit`) | `ODEAlg.Auto()` on 3.6 |
|---|---:|---:|---:|
| Passive | 6.9e-6 (`Tsit5`) | 5.9e-4 (`Rosenbrock23`) | 6.9e-6 (`Tsit5`) |
| Active | 5.4e-4 (`Tsit5` → `Rosenbrock23`) | 5.7e-4 (`Rosenbrock23`) | 5.4e-4 |

The largest error is in wheel velocity in both cases. Errors at the solver's own
step points are the same size, so this is global integration error, not
dense-output interpolation. The 3.6 default is therefore about 100× less accurate
for the passive wheel velocity (about 0.2% of its 0.3 m/s final value). This
comes from the compiler's default solver change; the model is unchanged. Setting
`alg = ODEAlg.Auto()` on 3.6 reproduces the 3.5 result, so both analyses now
declare it.

## Solver choice

Each analysis's `ODEProblem` was built once with `DyadInterface.setup_analysis` at
its declared settings and solved as `run_analysis` does, with `Auto()` and
`AutoImplicit()` at the declared tolerances. The reference is `Rodas5P` at 1e-10; it
agrees with `Tsit5` at 1e-12 to 4.3e-10 (passive) and 2.2e-9 (active). Errors are the
maximum over all states on the 201-point grid. Times are the best of 3 solves after
warm-up (solve only, two threads).

| Analysis | `Auto` err | `AutoImplicit` err | `Auto` time | `AutoImplicit` time | Accepted steps (`Auto` / `AutoImplicit`) | Chosen |
|---|---:|---:|---:|---:|---:|---|
| `PassiveSuspensionTransient` | 6.9e-6 (final 3.1e-6) | 5.9e-4 (final 8.4e-5) | 5.5 ms | 184 ms | 1,920 / 35,520 | `Auto()`: 86× more accurate, 33× faster |
| `ActiveSuspensionTransient` | 5.4e-4 (final 1.1e-4) | 5.7e-4 (final 1.2e-4) | 1.8 ms | 15.4 ms | 1,155 / 8,247 | `Auto()`: as accurate, 8.6× faster |

The largest error is `wheel.mass.v` (passive) and `seat.mass.v` (active) for both
solvers. All runs returned `Success`. `Auto()` stays on `Tsit5` for passive and
switches from `Tsit5` to `Rosenbrock23` for active. `AutoImplicit()` runs
`Rosenbrock23` throughout.

## Existing tests

`Pkg.test(; allow_reresolve=false)` on 3.6 **passed 701/701 assertions** (the same
count as 3.5), using the regenerated code and **unchanged snapshots**, both before
and after the switch to `Auto()`. The snapshot tests cover the active reference.
The generated passive test file is empty.

The `docs/` environment instantiates on 3.6 (Documenter 1.20.0, Plots
1.41.10+dyad.1, PassiveSuspension via `[sources]`). The docs were not built.

## Reproduction

```sh
export JULIAUP_SERVER="https://juliahub.com/juliabin"
export JULIAUP_DEPOT_PATH="$HOME/.julia/juliaup-depots/juliahub.com"
export JULIA_NUM_THREADS=2
cd PassiveSuspension
julia +dyad-3.6.0 --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.test(; allow_reresolve=false)'
julia +dyad-3.6.0 --project=. scripts/validate_upgrade.jl /path/to/v36
julia +dyad-3.6.0 --project=docs -e 'using Pkg; Pkg.instantiate()'
julia +dyad-3.6.0 --project=. scripts/solver_choice.jl PassiveSuspension 201 PassiveSuspensionTransient ActiveSuspensionTransient
# Baseline, in the 3.5 checkout:
julia +dyad-3.5.0 --project=. scripts/validate_upgrade.jl /path/to/v35
```

`scripts/validate_upgrade.jl` writes `analyses.tsv` and one 201-point state trace
per analysis. The traces were compared column by column by state name. The
reference solves used `<Analysis>__Spec(; alg = ODEAlg.Rodas5P(), abstol = 1e-10,
reltol = 1e-10)` (and `Tsit5` at 1e-12) through `DyadInterface.run_analysis`.

## Not run

No training or parameter optimization is defined. The interactive notebook,
the documentation HTML build and manual plotting were not run. No snapshots were
refreshed. The 3.5 baseline test suite was not rerun; its count of 701 comes from
the 3.5 report.
