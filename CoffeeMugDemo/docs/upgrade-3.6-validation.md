# Dyad 3.6 upgrade validation

Date: 2026-12-16.

Target: Dyad CLI **3.6.0**, Julia distribution **dyad-3.6.0** (Julia 1.13.4).
Baseline: the 3.5 `main` branch with its committed 3.5 `generated/` code, run
with **dyad-3.5.0** (Julia 1.13.2). Both trees use the shared root workspace
manifest, which the coordinator resolved. This project did not resolve or update it.

Resolved library versions (3.5 → 3.6): ModelingToolkit 11.45.3 → 11.46.1,
SciMLBase 3.57.0 → 3.58.0, DyadInterface 7.5.1 → 7.6.0, BlockComponents
5.0.0 → 5.1.0, ThermalComponents 3.0.0 (unchanged), DyadData 2.3.0 (unchanged),
OrdinaryDiffEqRosenbrock 2.7.5 (unchanged), OrdinaryDiffEqCore 4.18.1 → 4.19.1.

## Source changes

No `.dyad`, `src/` or `test/` changes were needed. The coordinator's kernel
bump, compat bump and regeneration with the 3.6.0 CLI compile and run unchanged.
`README.md` now names Dyad 3.6 / `dyad-3.6.0` and links this report. Model
physics, parameters and solver settings are unchanged.

## Analysis inventory

- EspressoCoolingModular (6000 s, Rodas5P)
- EspressoCoolingWithSpoon (6000 s, Rodas5P)

No training or calibration analyses are defined.

## Results

Both analyses return `Success` on both versions and reach 6000 s. The espresso
temperature was sampled every 60 s (both endpoints included), as in the 3.5
report, by interpolating the solution of the declared analysis.

| Analysis / observable | 3.5 final | 3.6 final | Final change (3.6 − 3.5) | Maximum sampled absolute difference |
|---|---:|---:|---:|---:|
| `EspressoCoolingModular` / espresso (°C) | 33.0013741007 | 33.0013741007 | 0 | 1.84912e-10 |
| `EspressoCoolingWithSpoon` / espresso (°C) | 30.9096441865 | 30.9096441864 | -4.30305e-11 | 1.36785e-08 |

Differences are absolute in the units shown and are at round-off or solver
tolerance level.

## Tests

`Pkg.instantiate()` on dyad-3.6.0 succeeded, using the root workspace
manifest without re-resolving it. `test/runtests.jl` passed **10/10** analysis
assertions. The generated component testset loads and has zero assertions.

`docs/Project.toml` (a member of this project's workspace) instantiates on
dyad-3.6.0. The documentation was not built.

## Reproduction

From the repository root:

```sh
export JULIAUP_SERVER="https://juliahub.com/juliabin"
export JULIAUP_DEPOT_PATH="$HOME/.julia/juliaup-depots/juliahub.com"
export JULIA_NUM_THREADS=2 JULIA_NUM_PRECOMPILE_TASKS=2
julia +dyad-3.6.0 --startup-file=no -O0 --project=CoffeeMugDemo -e 'using Pkg; Pkg.instantiate()'
julia +dyad-3.6.0 --startup-file=no -O0 --project=CoffeeMugDemo CoffeeMugDemo/test/runtests.jl
julia +dyad-3.6.0 --startup-file=no --project=CoffeeMugDemo/docs -e 'using Pkg; Pkg.instantiate()'
```

The 3.5 values came from running the same analyses in the 3.5 checkout with
`julia +dyad-3.5.0`. A temporary scratch script, not committed, sampled the
observable on the 60 s grid in each tree.

## Not run

Documentation rendering, `scripts/simulate_coffee_mug.jl` and interactive
plotting. Their numerical analyses are covered above. No training workloads exist.
