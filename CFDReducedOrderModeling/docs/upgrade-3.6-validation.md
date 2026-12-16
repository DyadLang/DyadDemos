# Dyad 3.6 upgrade validation

Validated 2026-12-16 with the Dyad 3.6.0 CLI and the `dyad-3.6.0` Julia distribution
(Julia 1.13.4). The baseline is the 3.5 `main` branch run on `dyad-3.5.0` (Julia 1.13.2)
with its committed 3.5-generated code. Package manifests were instantiated and remain
ignored.

Resolved key versions on 3.6: DyadInterface 7.6.0 (3.5: 7.5.1), ModelingToolkit 11.46.1
(11.45.3), BlockComponents 5.1.0 (5.0.0), DyadEcosystemDependencies 1.1.0 (0.11.20),
DyadData 2.3.0, Lux 1.33.0, NNlib 0.9.60 (0.9.45), Zygote 0.7.18 (0.7.13),
Optim 2.3.2, Optimisers 0.4.11, Clustering 0.15.9, CSV 1.3.0, HTTP 2.16.0 (2.9.0),
JSON 1.13.4 (1.10.0), OrdinaryDiffEqDefault 2.6.2. DataInterpolations is not used.

## Source changes

The upgrade commit set `[dyad] kernel = "3.6.0"`, the 3.6 compat bounds and editor
channel, and regenerated `generated/` with the 3.6.0 CLI. No `.dyad`, `src/`, `test/` or
`app/` change was needed. Added `scripts/validate_upgrade.jl`, the comparison runner used
below (it runs unchanged on both versions). README commands now use `julia +dyad-3.6.0`.
The notebook's DyadOrchestrator fallback pin (used only when the package cannot be
found, which does not happen on the distribution) moved from 0.6.2 to 0.16.3, the
version bundled with dyad-3.6.0. The notebook was not executed.

One generated-code change affects numerics: the 3.6 compiler defaults
`TransientAnalysis` to `alg = ODEAlg.AutoImplicit()` (3.5: `ODEAlg.Auto()`;
dyad-lang#2409). None of the five analyses sets `alg`, so all of them now use the new
default. Stop times and tolerances (`reltol = 1e-6`) are unchanged.

## Results

All five declared transient analyses were run on both versions with the sampling used by
`test/analyses.jl`: the two truth-model analyses on the committed CSV time grid
(1000 samples, all 20 node temperatures), the three ROM analyses with `saveat = 1`
(201 samples, every zone temperature rise `theta_z`). Old = 3.5 `main`, new = 3.6.

| Analysis | 3.5 | 3.6 | Signals | Largest final (K) | Max sampled 3.5/3.6 change (K) | Max endpoint change (K) |
|---|---|---|---:|---:|---:|---:|
| `CFDTrainingAnalysis` | pass | pass | 20 | 334.074238 | 0.01142324 (`T[1]`) | 3.98e-04 |
| `CFDValidationAnalysis` | pass | pass | 20 | 346.727005 | 0.001373337 (`T[1]`) | 2.76e-05 |
| `SVDThermalNetworkROMTransient` | pass | pass | 4 | 42.8057146 | 5.835725e-04 (`theta1`) | 3.07e-04 |
| `NeuralODEThermalNetworkROMTransient` | pass | pass | 4 | 45.9137821 | 7.964006e-04 (`theta1`) | 1.10e-04 |
| `PODDMDcROMTransient` | pass | pass | 3 | 43.8488381 | 1.398937e-04 (`theta1`) | 9.78e-05 |

All runs return `Success` with finite samples; sample grids are identical. The changes
are integration-tolerance level (largest relative change 3.4e-05) and consistent with the
solver default change.

Maximum sampled absolute difference from the committed truth-model CSVs (all 20 nodes,
1000 times; test limit 0.02 K):

| | 3.5 (this rerun) | 3.5 report | 3.6 |
|---|---:|---:|---:|
| Training | 0.0122855471 K | 0.0122855471 K | **0.0015552854 K** |
| Validation | 0.0010268080 K | 0.00102721402 K | 0.0013733375 K |

Dashboard validation RMS on the held-out ramp is unchanged to the printed precision on both
versions: SVD network 0.1715 K, neural network 0.1689 K, POD/DMDc 0.1233 K.

ROM construction pipelines were run with the same **reduced budgets** as the tests and the
3.5 report (POD with defaults; SVD network `N_candidates=[4], maxiter=10`; neural
`latent_dims=[2]`, one epoch, one seed, hidden width 4, two shooting windows,
`maxiter=10`; `Random.seed!(42)` before each). Their metrics are bitwise identical on
3.5 and 3.6: POD zone RMSE 0.268258572 K, spatial RMSE 0.322361691 K, largest real
eigenvalue −0.0045477223; SVD network zone RMSE 0.267129233 K (G = 40, Gc = 10);
neural `train_rmse` 30.5563117 and network zone RMSE 0.267129233 K. These are execution
and consistency checks; at these budgets the fits are not converged (for example the
one-epoch neural training RMSE), and the default full training sweep was not run.

## Tests

`Pkg.test()` on 3.6: **119/119 assertions passed** (51 transients, 13 data/persistence,
7 SVD zone orientation, 29 construction/artifacts, 19 dashboard handlers), the same count
as the 3.5 report. The dashboard tests `include("app/app.jl")` and call the training and
all three validation handlers without starting a server, so the app loads on 3.6 (the GUI
was not launched).

The 3.5 baseline suite also passes 119/119, but **only with a workaround**: a fresh
`Pkg.instantiate()` of the 3.5 `main` project today resolves LuxLib 1.16.0, which requires
NNlib ≥ 0.9.55, while `dyad-3.5.0` bundles NNlib 0.9.45. Lux then fails to precompile
(`scaled_dot_product_attention_with_weights not defined in NNlib`). The baseline runs
here used a scratch environment that loads the baseline package by path with
`LuxLib = "~1.15"` (resolved 1.15.15) and `DyadEcosystemDependencies = "0.11.20"`. No
baseline file was changed. The 3.6 environment is unaffected (NNlib 0.9.60 is bundled).

There is no `docs/` or `scripts/` sub-environment.

## Reproduction

From `CFDReducedOrderModeling/` (with `JULIAUP_SERVER`/`JULIAUP_DEPOT_PATH` set for the
JuliaHub channels; `JULIA_NUM_THREADS=2`, `JULIA_NUM_PRECOMPILE_TASKS=2` were used):

```sh
dyad compile .
julia +dyad-3.6.0 --startup-file=no --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.test()'
julia +dyad-3.6.0 --startup-file=no --project=. scripts/validate_upgrade.jl results-3.6.toml
```

Baseline: create an environment with the 3.5 project's `[deps]` and test `[extras]`
plus `LuxLib` and `TOML`, `[sources] CFDReducedOrderModeling = {path = "<3.5 checkout>/CFDReducedOrderModeling"}`
and `[compat] LuxLib = "~1.15"`, then:

```sh
julia +dyad-3.5.0 --startup-file=no --project=<env> -e 'using Pkg; Pkg.instantiate()'
julia +dyad-3.5.0 --startup-file=no --project=<env> -e 'using Test; include("<3.5 checkout>/CFDReducedOrderModeling/test/runtests.jl")'
julia +dyad-3.5.0 --startup-file=no --project=<env> <3.6 checkout>/CFDReducedOrderModeling/scripts/validate_upgrade.jl results-3.5.toml
```

## Not run

- The full default ROM training (neural latent-dimension sweep, default calibration budgets).
- The dashboard server and browser rendering, and the notebook.
