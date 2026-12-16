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

No `.dyad`, `src/` or `test/` changes were needed. The coordinator's kernel
bump, compat bump and regeneration with the 3.6.0 CLI compile and run unchanged.
`README.md` now names Dyad 3.6 / `dyad-3.6.0` and links this report. Model
physics, parameters and solver settings are unchanged.

## Analysis inventory

- TestHouseWinterDesign (7200 s, default `AutoImplicit`)
- TestControlledHouseWinterDesign (7200 s, default `AutoImplicit`)

No training or calibration analyses are defined.

## Results

Both analyses return `Success` on both versions and reach 7200 s. Observables
were compared every 60 s, with both endpoints included.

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

The converged solutions agree, so the model is unchanged. On 3.6 the open-loop
solve at the declared tolerances lands further from the converged solution than
on 3.5. The error is still about 1e-6 relative. Both versions show the same
0.29 W heater-power solver error at the declared tolerances. The cause (a likely
candidate is the OrdinaryDiffEqBDF / OrdinaryDiffEqCore patch updates behind
`AutoImplicit`) was not investigated further. The declared tolerances were not changed.

As on 3.5, both versions emit the existing small-initial-timestep warning
(`dt_epsilon`, falling back to `dt = 1e-6`) for the controlled analysis, and
both complete successfully.

## Tests

`Pkg.instantiate()` on dyad-3.6.0 succeeded, using the root workspace
manifest without re-resolving it. `test/runtests.jl` passed **11/11** analysis
assertions. The generated component testset loads and has zero assertions.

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
