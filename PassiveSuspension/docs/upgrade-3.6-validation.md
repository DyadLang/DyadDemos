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
  `dyad-3.6.0`, and `generated/` regenerated with the 3.6.0 CLI. No `.dyad` source
  changes.
- `scripts/analysis-notebook.ipynb`: the fallback `DyadOrchestrator` install pin
  went from 0.15.0 to 0.16.3, the version bundled with 3.6.
- README: "Requires Dyad 3.6 (Julia 1.13.4)" and a link to this report.

## Every defined analysis

Both analyses passed on both versions at their defaults: successful return code,
full 10 s horizon, and finite samples. As in the 3.5 validation, dense solutions
were compared on the same **201 equally spaced times**, with states matched by
symbolic name. Errors are absolute, in each state's units.

| Analysis | Stop (s) | 3.5 / 3.6 | Compared states | State with largest difference | Max difference | RMS (same state) | Final-value change |
|---|---:|---|---:|---|---:|---:|---:|
| `ActiveSuspensionTransient` | 10 | PASS / PASS | 8 of 8 | `wheel.mass.v` | 4.49510e-05 | 3.39660e-06 | 2.16e-07 |
| `PassiveSuspensionTransient` | 10 | PASS / PASS | 6 of 6 | `wheel.mass.v` | 5.97031e-04 | 2.80915e-04 | 8.66e-05 |

Other maxima: passive seat position 2.16e-6 m and seat velocity 1.85e-5 m/s; active
seat position 8.35e-6 m. All eight active states now match by name, including the
PID integrator state, which had a different retained name between 3.4 and 3.5.

**Why the differences grew (3.4 → 3.5 was 3.2e-7 / 3.6e-13).** The Dyad 3.6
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
`alg = ODEAlg.Auto()` on 3.6 reproduces the 3.5 result. The project analyses were
left on the new default, because the brief keeps solver settings unchanged.

## Existing tests

`Pkg.test(; allow_reresolve=false)` on 3.6 **passed 701/701 assertions** (the same
count as 3.5), using the regenerated code and **unchanged snapshots**. The
snapshot tests cover the active reference; their tolerances absorb the solver
change. The generated passive test file is empty.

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
