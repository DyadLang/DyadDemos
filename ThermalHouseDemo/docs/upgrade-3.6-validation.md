# Dyad 3.6 upgrade validation

Date: 2026-12-16.

Target: Dyad CLI **3.6.0**, Julia distribution **dyad-3.6.0** (Julia 1.13.4).
Baseline: the 3.5 `main` branch with its committed 3.5 `generated/` code, run
with **dyad-3.5.0** (Julia 1.13.2). Both trees use the shared root workspace
manifest, which the coordinator resolved. This project did not resolve or update it.

Resolved library versions (3.5 → 3.6): ModelingToolkit 11.45.3 → 11.46.1,
SciMLBase 3.57.0 → 3.58.0, DyadInterface 7.5.1 → 7.6.0, BlockComponents
5.0.0 → 5.1.0, ThermalComponents 3.0.0 (unchanged), DyadData 2.3.0 (unchanged),
OrdinaryDiffEqBDF 2.4.12 → 2.4.14, OrdinaryDiffEqCore 4.18.1 → 4.19.1.

## Source changes

No `.dyad`, `src/` or `test/` changes were needed to compile and run. The
coordinator's kernel bump, compat bump and regeneration with the 3.6.0 CLI
compile and run unchanged. `README.md` now names Dyad 3.6 / `dyad-3.6.0` and
links this report. Model physics and parameters are unchanged.

After the first validation, `dyad/ThermalHouse.dyad` was changed so that
`TestHouseWinterDesign` declares `alg = ODEAlg.Auto()` (the Dyad 3.5 default)
instead of relying on the 3.6 default `AutoImplicit()`.
`TestControlledHouseWinterDesign` stays on the default. See
[Solver choice](#solver-choice). `generated/TestHouseWinterDesign_definition.jl`
was regenerated with `dyad compile .`; only its `alg` default changed.

## Analysis inventory

- TestHouseWinterDesign (7200 s, `alg = ODEAlg.Auto()` declared since the solver choice, previously the 3.6 default `AutoImplicit`)
- TestControlledHouseWinterDesign (7200 s, default `AutoImplicit`)

No training or calibration analyses are defined.

## Results

Both analyses return `Success` on both versions and reach 7200 s. Observables
were compared every 60 s, with both endpoints included.

**After the solver choice** (`TestHouseWinterDesign` declares `Auto()`, the solver
3.5 used by default; `TestControlledHouseWinterDesign` is unchanged):

| Analysis / observable | 3.5 final | 3.6 final | Final change (3.6 − 3.5) | Maximum sampled absolute difference |
|---|---:|---:|---:|---:|
| `TestHouseWinterDesign` / indoor (K) | 301.165778263 | 301.165778263 | -1.59162e-12 | 5.28075e-11 |
| `TestControlledHouseWinterDesign` / indoor (K) | 294.259309799 | 294.259309797 | -1.49277e-09 | 1.57712e-07 |
| `TestControlledHouseWinterDesign` / heater (W) | 3478.31126280 | 3478.31121640 | -4.63983e-05 | 7.08334e-04 |

The open-loop indoor temperature now matches 3.5 to 5e-11 K, about the 3.4 → 3.5
change (2.8e-9 K). The controlled analysis is the same run as below.

**Before the solver choice** (both analyses on the 3.6 default `AutoImplicit()`):

| Analysis / observable | 3.5 final | 3.6 final | Final change (3.6 − 3.5) | Maximum sampled absolute difference |
|---|---:|---:|---:|---:|
| `TestHouseWinterDesign` / indoor (K) | 301.165778263 | 301.166122352 | +3.44089e-04 | 3.45812e-04 |
| `TestControlledHouseWinterDesign` / indoor (K) | 294.259309799 | 294.259309797 | -1.49277e-09 | 1.57712e-07 |
| `TestControlledHouseWinterDesign` / heater (W) | 3478.31126280 | 3478.31121640 | -4.63983e-05 | 7.08334e-04 |

The open-loop indoor temperature moves more than it did from 3.4 to 3.5
(2.8e-9 K). As a diagnostic only, both analyses were rerun on both versions with
`abstol = reltol = 1e-10`:

| Comparison | Open-loop indoor (K) | Controlled indoor (K) | Heater (W) |
|---|---:|---:|---:|
| 3.5 tight vs 3.6 tight (max abs diff) | 2.5e-10 | 6.0e-10 | 2.7e-06 |
| 3.5 declared vs 3.5 tight | 6.6e-08 | 3.2e-05 | 0.29 |
| 3.6 declared vs 3.6 tight | 3.5e-04 | 3.2e-05 | 0.29 |

The converged solutions agree, so the model is unchanged. With the `AutoImplicit()` default, the 3.6
open-loop solve at the declared tolerances landed further from the converged
solution than on 3.5 (still about 1e-6 relative). Both versions show the same
0.29 W heater-power solver error at the declared tolerances. The cause is the
solver default (`Auto()` → `AutoImplicit()`, dyad-lang#2409), not a library
change: with `Auto()` the open-loop result matches 3.5 to 5e-11 K (table above).
The declared tolerances were not changed.

## Solver choice

Dyad 3.6 changed the default `alg` of every `TransientAnalysis` from `Auto()` to
`AutoImplicit()`. Neither analysis set `alg`, so both were measured:

- **Reference:** `Rodas5P` at abstol = reltol = 1e-10, checked against a second
  tight solver: `Vern9` at 1e-12 for the open-loop house (agreement 2.5e-10 K) and
  `FBDF` at 1e-12 for the controlled house, where `Vern9` stopped at `MaxIters`
  because the controller makes the problem stiff (agreement 1.2e-5 W in the heater power).
- **Runs:** `Auto()` and `AutoImplicit()` at the declared settings (only `alg`
  changed). Error = maximum absolute error against the reference over the
  observables above, on the 60 s grid. Time = best of 5 `run_analysis(setup)` calls
  after one warm-up (problem construction excluded). All returned `Success`.

| Analysis | Auto err | AutoImplicit err | Auto time (ms) | AutoImplicit time (ms) | Accepted steps Auto / AutoImplicit | Chosen |
|---|---:|---:|---:|---:|---:|---|
| `TestHouseWinterDesign` | 6.6e-8 K | 3.5e-4 K | 0.32 | 0.33 | 6 / 11 | `Auto()` |
| `TestControlledHouseWinterDesign` | 0.291 W (heater) | 0.291 W (heater) | 0.81 | 1.09 | 268 / 342 | `AutoImplicit()` (default) |

`TestHouseWinterDesign`: `Auto()` is about 5000× more accurate at the same speed.
`TestControlledHouseWinterDesign`: both solvers have the same error (heater 0.29 W;
indoor about 3.2e-5 K on both versions, see the tight-tolerance table), and `Auto()`
is only 1.3× faster on a 1 ms solve, below the 1.5× threshold, so it stays on the
default. Both solvers still emit the `dt_epsilon` initial-step warning for the
controlled analysis. The measurement used a temporary script (not committed) that
builds `setup_analysis(<Analysis>__Spec())` once and changes `alg`/tolerances with
`update_parameters`.

As on 3.5, both versions emit the existing small-initial-timestep warning
(`dt_epsilon`, falling back to `dt = 1e-6`) for the controlled analysis, and
both complete successfully.

## Tests

`Pkg.instantiate()` on dyad-3.6.0 succeeded, using the root workspace
manifest without re-resolving it. `test/runtests.jl` passed **11/11** analysis
assertions, both before and after the solver choice. The generated component testset loads and has zero assertions.

`docs/Project.toml` (a member of this project's workspace) instantiates on
dyad-3.6.0. The documentation was not built. This project has no `scripts/`
directory, although its workspace lists one.

## Reproduction

From the repository root:

```sh
export JULIAUP_SERVER="https://juliahub.com/juliabin"
export JULIAUP_DEPOT_PATH="$HOME/.julia/juliaup-depots/juliahub.com"
export JULIA_NUM_THREADS=2 JULIA_NUM_PRECOMPILE_TASKS=2
julia +dyad-3.6.0 --startup-file=no -O0 --project=ThermalHouseDemo -e 'using Pkg; Pkg.instantiate()'
julia +dyad-3.6.0 --startup-file=no -O0 --project=ThermalHouseDemo ThermalHouseDemo/test/runtests.jl
julia +dyad-3.6.0 --startup-file=no --project=ThermalHouseDemo/docs -e 'using Pkg; Pkg.instantiate()'
# Tight-tolerance diagnostic:
julia +dyad-3.6.0 --startup-file=no --project=ThermalHouseDemo -e 'using ThermalHouseDemo; ThermalHouseDemo.TestHouseWinterDesign(; abstol=1e-10, reltol=1e-10)'
```

The 3.5 values came from running the same analyses in the 3.5 checkout with
`julia +dyad-3.5.0`. A temporary scratch script, not committed, sampled the
observables on the 60 s grid in each tree.

## Not run

Documentation rendering and interactive plotting. The numerical analyses are
covered above. No training workloads exist.
