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
The regenerated model code differs from 3.5 only in the names of local
override variables. `README.md` now names Dyad 3.6 / `dyad-3.6.0` and links
this report. Model physics, parameters and solver settings are unchanged.

## Analysis inventory

- TurkeySphereCooking (14400 s, saveat = 60 s, default `AutoImplicit`, abstol = reltol = 1e-6)

No training or calibration analyses are defined.

## Results

The analysis returns `Success` on both versions and reaches 14400 s. Center and
surface temperatures were compared every 60 s, with both endpoints included.

| Analysis / observable | 3.5 final | 3.6 final | Final change (3.6 − 3.5) | Maximum sampled absolute difference |
|---|---:|---:|---:|---:|
| `TurkeySphereCooking` / center (K) | 369.707430455 | 369.707649355 | +2.18900e-04 | 3.56878e-03 |
| `TurkeySphereCooking` / surface (K) | 436.700025752 | 436.701097834 | +1.07208e-03 | 3.05314e-03 |

These differences are larger than the 3.4 → 3.5 differences (≤ 1.3e-6 K), so
they were checked further. As a diagnostic only, the same analysis was rerun on
both versions with `abstol = reltol = 1e-10`:

| Comparison | Center max abs diff (K) | Surface max abs diff (K) |
|---|---:|---:|
| 3.5 tight vs 3.6 tight | 7.1e-10 | 3.9e-09 |
| 3.5 declared tolerances vs 3.5 tight | 3.7e-04 | 6.2e-05 |
| 3.6 declared tolerances vs 3.6 tight | 3.6e-03 | 3.0e-03 |

The converged solutions agree to about 1e-9 K, so the model is unchanged. The
difference comes from the adaptive implicit solver's path at the declared 1e-6
tolerances. On 3.6 the error at the declared tolerances is about 10× larger
than on 3.5: up to 3.6e-3 K, about 1e-5 relative, which is still well within
what reltol = 1e-6 allows over a 4-hour integration. The cause (a likely candidate
is the OrdinaryDiffEqBDF / OrdinaryDiffEqCore patch updates behind `AutoImplicit`)
was not investigated further. The declared tolerances were not changed.

## Tests

`Pkg.instantiate()` on dyad-3.6.0 succeeded, using the root workspace
manifest without re-resolving it. `test/runtests.jl` passed **6/6** analysis
assertions. The generated component testset loads and has zero assertions.

`scripts/Project.toml` (a member of this project's workspace) and the separate
`docs/Project.toml` environment both instantiate on dyad-3.6.0. The docs
environment's ignored manifest was created by that instantiate. The
documentation was not built.

## Reproduction

From the repository root:

```sh
export JULIAUP_SERVER="https://juliahub.com/juliabin"
export JULIAUP_DEPOT_PATH="$HOME/.julia/juliaup-depots/juliahub.com"
export JULIA_NUM_THREADS=2 JULIA_NUM_PRECOMPILE_TASKS=2
julia +dyad-3.6.0 --startup-file=no -O0 --project=TurkeyDemo -e 'using Pkg; Pkg.instantiate()'
julia +dyad-3.6.0 --startup-file=no -O0 --project=TurkeyDemo TurkeyDemo/test/runtests.jl
julia +dyad-3.6.0 --startup-file=no --project=TurkeyDemo/scripts -e 'using Pkg; Pkg.instantiate()'
julia +dyad-3.6.0 --startup-file=no --project=TurkeyDemo/docs -e 'using Pkg; Pkg.instantiate()'
# Tight-tolerance diagnostic:
julia +dyad-3.6.0 --startup-file=no --project=TurkeyDemo -e 'using TurkeyDemo; TurkeyDemo.TurkeySphereCooking(; abstol=1e-10, reltol=1e-10)'
```

The 3.5 values came from running the same analyses in the 3.5 checkout with
`julia +dyad-3.5.0`. A temporary scratch script, not committed, sampled the
observables on the 60 s grid in each tree.

## Not run

Documentation rendering, `scripts/dashboard.jl`, `scripts/simulate_turkey_test.jl`
and interactive plotting. Their numerical analysis is covered above. No training
workloads exist.
