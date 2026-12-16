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
compile and run unchanged. The regenerated model code differs from 3.5 only in
the names of local override variables. `README.md` now names Dyad 3.6 /
`dyad-3.6.0` and links this report. Model physics and parameters are unchanged.

After the first validation, `dyad/TurkeyDiscretizedSphere.dyad` was changed so
that `TurkeySphereCooking` declares `alg = ODEAlg.Auto()` (the Dyad 3.5 default)
instead of relying on the 3.6 default `AutoImplicit()`. See
[Solver choice](#solver-choice). `generated/TurkeySphereCooking_definition.jl` was
regenerated with `dyad compile .`; only its `alg` default changed.

## Analysis inventory

- TurkeySphereCooking (14400 s, saveat = 60 s, abstol = reltol = 1e-6; `alg = ODEAlg.Auto()` declared since the solver choice, previously the 3.6 default `AutoImplicit`)

No training or calibration analyses are defined.

## Results

The analysis returns `Success` on both versions and reaches 14400 s. Center and
surface temperatures were compared every 60 s, with both endpoints included.

**After the solver choice** (3.6 declares `Auto()`, the solver 3.5 used by default):

| Analysis / observable | 3.5 final | 3.6 final | Final change (3.6 − 3.5) | Maximum sampled absolute difference |
|---|---:|---:|---:|---:|
| `TurkeySphereCooking` / center (K) | 369.707430455 | 369.707430456 | +1.26829e-09 | 2.72962e-09 |
| `TurkeySphereCooking` / surface (K) | 436.700025752 | 436.700025752 | -4.46221e-11 | 5.52234e-10 |

3.6 now reproduces 3.5 to about 3e-9 K, about the same as the 3.4 → 3.5 change (≤ 1.3e-6 K).

**Before the solver choice** (3.6 on its default `AutoImplicit()`):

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
tolerances. With the `AutoImplicit()` default, the 3.6 error at the declared tolerances was about
10× larger than on 3.5: up to 3.6e-3 K, about 1e-5 relative, which is still within
what reltol = 1e-6 allows over a 4-hour integration. The cause is the solver
default (`Auto()` → `AutoImplicit()`, dyad-lang#2409), not a library change: with
`Auto()` the 3.6 result matches 3.5 to 3e-9 K (table above). The declared
tolerances were not changed.

## Solver choice

Dyad 3.6 changed the default `alg` of every `TransientAnalysis` from `Auto()` to
`AutoImplicit()`. `TurkeySphereCooking` did not set `alg`, so both were measured:

- **Reference:** `Rodas5P` at abstol = reltol = 1e-10, checked against `Vern9` at
  1e-12 (10 states, identity mass matrix). The two references agree to 3.9e-9 K.
- **Runs:** `Auto()` and `AutoImplicit()` at the declared settings (only `alg`
  changed). Error = maximum absolute error against the reference over center and
  surface temperature on the 60 s grid. Time = best of 3 `run_analysis(setup)`
  calls after one warm-up (problem construction excluded). Both returned `Success`.

| Analysis | Auto err (K) | AutoImplicit err (K) | Auto time (ms) | AutoImplicit time (ms) | Accepted steps Auto / AutoImplicit | Chosen |
|---|---:|---:|---:|---:|---:|---|
| `TurkeySphereCooking` | 3.69e-4 (center; surface 6.2e-5) | 3.58e-3 (center; surface 3.0e-3) | 0.39 | 0.66 | 40 / 104 | `Auto()` |

`Auto()` is about 10× more accurate (final error 1.4e-4 K vs 1.1e-3 K) and 1.7×
faster, so the analysis now declares `alg = ODEAlg.Auto()`. The measurement used a
temporary script (not committed) that builds `setup_analysis(TurkeySphereCooking__Spec())`
once and changes `alg`/tolerances with `update_parameters`.

## Tests

`Pkg.instantiate()` on dyad-3.6.0 succeeded, using the root workspace
manifest without re-resolving it. `test/runtests.jl` passed **6/6** analysis
assertions, both before and after the solver choice. The generated component testset loads and has zero assertions.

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
