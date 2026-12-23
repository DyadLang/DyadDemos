# QuarterTruckSciML: Dyad 3.6 upgrade validation

Date: 2026-12-16.

Target: Dyad CLI **3.6.0**, Julia distribution **dyad-3.6.0** (Julia 1.13.4).
Baseline: the same project on the 3.5 `main` branch, run with **dyad-3.5.0**
(Julia 1.13.2) and its committed 3.5 `generated/` code (not recompiled).
All runs used two Julia threads (`JULIA_NUM_THREADS=2`) on the same machine.

Key library versions resolved (3.5 baseline → 3.6):

| Package | 3.5 | 3.6 |
|---|---|---|
| ModelingToolkit | 11.45.3 | 11.46.1 |
| SciMLBase | 3.57.0 | 3.58.0 |
| DyadInterface | 7.5.1 | 7.6.0 |
| DyadModelOptimizer | 15.5.1 | 15.5.2 |
| DyadModelDiscovery | 0.6.0 | 0.6.0 |
| BlockComponents | 5.0.0 | 5.1.0 |
| TranslationalComponents | 3.0.0 | 3.0.1 |
| MadNLP / OptimizationMadNLP | 0.10.1 / 2.3.1 | 0.11.0 / 2.3.3 |
| Optim / OptimizationOptimJL | 2.3.2 / 0.4.21 | 2.3.2 / 0.4.23 |
| OptimizationOptimisers | 0.3.25 | 0.3.26 |
| ForwardDiff | 1.4.6 | 1.5.0 |
| DataInterpolations | 9.5.0 | 10.1.4 |
| Lux / LuxLib / NNlib | 1.33.0 / 1.15.9 / 0.9.45 | 1.33.0 / 1.16.0 / 0.9.60 |
| ModelingToolkitNeuralNets | 2.8.1 | 2.8.1 |

The 3.5 baseline's ignored manifest had to be resolved fresh. The resolver
picked LuxLib 1.16.0, which calls an NNlib function missing from the NNlib
0.9.45 bundled with dyad-3.5.0, so Lux failed to precompile. The baseline
manifest alone was moved to LuxLib 1.15.9 (its tracked `Project.toml` is
unchanged). This affects only the baseline environment. The 3.6 distribution
bundles NNlib 0.9.60 and uses LuxLib 1.16.0 without problems.

## Source changes

- `dyad/*.dyad`: the coordinator had already converted `calibration_alg` /
  `optimizer` from strings to `DyadModelOptimizer.CalibrationAlg.SingleShooting()`
  and `DyadModelOptimizer.OptimizerAlg.Auto()` / `.Adam()` / `.LBFGS()`. No
  further `.dyad` changes were needed. Julia code in `src/`, `test/` and
  `scripts/` never compares these fields with strings, so the enum change needed
  no Julia edits. (`scripts/train.jl` compares `string(retcode) == "Default"`; that
  is an optimizer return code, not an enum field.)
- `scripts/fix_analysis_codegen.jl`: **removed.** It was the 3.5-RC2 workaround
  for dyad-lang#1958, which rewrote `@parameters (data::DyadData.DyadTimeseries)`.
  The 3.6 `generated/` code has no such line, so the script did nothing. Without it,
  all eight analyses construct and run on 3.6, including the calibration and both
  NN training analyses.
- `README.md`: commands now use `julia +dyad-3.6.0`, the recompile section no
  longer requires the fix script, the calibration section recorded the `MaxIters`
  outcome (below; since fixed, see
  [Follow-up: calibration tolerance](#follow-up-calibration-tolerance)), and the
  validation section points here.

No model physics, parameters, solver settings, horizons or optimizer budgets
were changed.

## Analysis inventory

| Analysis | Kind | Declared budget |
|---|---|---|
| TestHalfSineBumpTransient | transient (signal) | declared horizon |
| TestISO8608RoadTransient | transient (signal) | declared horizon |
| TestDenseISO8608RoadTransient | transient (signal) | declared horizon |
| QuarterTruckReferenceTransient | transient (vehicle) | declared horizon |
| AnalysisFullNNSin | transient (vehicle + NN) | stop = 5 s, saveat = 0.01 |
| QuarterTruckCalibrationAnalysis | calibration (MadNLP via `Auto`) | 100 iterations (declared) |
| TruckFullNNTrainingAnalysis | NN training, Adam | declared 5000, **run at 25** |
| TruckFullNNTrainingAnalysisLBFGS | NN training, LBFGS | declared 200, **run at 10** |

The training analyses used the same **reduced limits as the 3.5 validation:
25 Adam iterations, then 10 LBFGS iterations** starting from the exported Adam
weights. The `.dyad` defaults remain 5000 / 200. The full schedule was not run
(the 3.5 follow-up measured roughly 83 min for it).

## Results

### Transients (full horizon)

All five transients return `Success` on both versions and reach the requested
final time. Signals (`unknowns`, or observed outputs for the pure signal
harnesses) are matched by name on identical saved time grids. The table gives
the largest absolute sampled difference across signals, and the RMS difference
of the signal where that maximum occurs.

| Analysis | Samples | Distinct signals | Signal with largest change | Largest absolute change | RMS change at that signal |
|---|---:|---:|---|---:|---:|
| AnalysisFullNNSin | 501 | 10 | `model.tire.v` (m/s) | 4.679581e-05 | 4.206776e-06 |
| QuarterTruckReferenceTransient | 501 | 10 | `model.road.v` (m/s) | 2.221708e-06 | 9.925862e-08 |
| TestDenseISO8608RoadTransient | 10001 | 51 | `road.y` (m) | 1.379105e-16 | 2.382219e-17 |
| TestHalfSineBumpTransient | 501 | 1 | `bump.y` (m) | 0 | 0 |
| TestISO8608RoadTransient | 10001 | 1 | `road.y` (m) | 2.602085e-18 | 3.619604e-19 |

Final values agree to better than 6e-10 in every vehicle signal. The mid-trajectory
differences in the two vehicle harnesses are larger than the 3.4→3.5 differences
(which were below 6e-10). The largest is 4.7e-5 m/s, against a `tire.v` range of
about ±0.45 m/s (about 1e-4 relative). Displacement differences are at most
6.5e-7 m. The signal-only harnesses are unchanged to round-off. The vehicle
differences come from the 3.6 default solver change (`ODEAlg.Auto()` →
`ODEAlg.AutoImplicit()`, see [Solver choice](#solver-choice)): against a tight
reference, `AnalysisFullNNSin` on the 3.6 default has a `tire.v` error of 4.6e-5 m/s,
the size of the 3.5 → 3.6 change, while `Auto()` has 5.3e-6 m/s. These 3.5 → 3.6
numbers were measured with the 3.6 default, before `AnalysisFullNNSin` was switched
to `Auto()`.

### Solver choice

Each transient was solved at its declared tolerances (abstol = reltol = 1e-6,
declared `saveat`) with `ODEAlg.Auto()` and with the 3.6 default
`ODEAlg.AutoImplicit()`, and compared with a Rodas5P reference at abstol = reltol =
1e-10. The reference was cross-checked against Vern9 at 1e-12: `tire.v` agrees to
1.0e-10 m/s and all states to 2e-9 relative. Errors are the maximum `tire.v` error
(m/s) on the 0.01 s grid. Times are the best of 10 `run_analysis` calls on a prebuilt
setup after a warm-up, on a shared machine. All runs returned `Success`.

| Analysis | Auto err | AutoImplicit err | Auto time | AutoImplicit time | Chosen |
|---|---:|---:|---:|---:|---|
| QuarterTruckReferenceTransient | 8.18e-6 | 7.72e-6 | 1.09 s | 1.26 s | AutoImplicit (default): same accuracy (both run Rosenbrock, about 352,600 steps), only 1.16× faster with `Auto()` |
| AnalysisFullNNSin | 5.32e-6 | 4.63e-5 | 3.97 s | 3.76 s | **`Auto()`**: 8.7× more accurate, 1.06× slower (a plain transient of the NN model, not a training analysis) |
| TestHalfSineBumpTransient | — | — | — | — | AutoImplicit (default): signal-only, no states |
| TestISO8608RoadTransient | — | — | — | — | AutoImplicit (default): signal-only, no states |
| TestDenseISO8608RoadTransient | — | — | — | — | AutoImplicit (default): signal-only, no states |

`dyad/nn_analyses.dyad` now declares `alg=ODEAlg.Auto()` on `AnalysisFullNNSin`.
After recompiling, only `generated/AnalysisFullNNSin_definition.jl` changed (the `alg`
default), and the analysis returns `Success` over the full 5 s (501 samples). The
3.5 → 3.6 table above was measured before this change, with the 3.6 default. With
`Auto()` the analysis uses the same solver family as 3.5.
`QuarterTruckReferenceTransient` is the source
of the committed training set `assets/data/truck_sin_full_train.csv`
(`scripts/generate_training_data.jl`). It keeps its solver and the file was not
regenerated. The calibration and NN training analyses keep their own settings.

### Physical calibration (declared 100-iteration limit)

**Neither version converges.** Both reach the 100-iteration limit with
`MaxIters` (MadNLP status `MAXIMUM_ITERATIONS_EXCEEDED`), with finite
parameters and `likely_wrong=false`. The project's acceptance check
(`check_calibration`, which requires `SOLVE_SUCCEEDED`) and the calibration test
reject both. This is **not a 3.6 regression**: the 3.5.0 distribution on this
machine behaves the same way. The README's "`Success` in 43 iterations" was
measured on the 3.5.0-rc2 runtime and does not reproduce on 3.5.0 or 3.6.0.

| Parameter | Truth | 3.5 result | 3.6 result | 3.6 − 3.5 | 3.6 relative error vs truth |
|---|---:|---:|---:|---:|---:|
| body_m | 315 | 315.0000008270 | 315.0000007616 | -6.54e-08 | 2.4e-09 |
| tire_to_body_c | 22000 | 22000.0074732 | 22000.0072976 | -1.757e-04 | 3.3e-07 |
| tire_to_body_d | 1800 | 1801.57155735 | 1801.44303863 | -0.1285 | 8.0e-04 |
| friction_Fc | 750 | 749.845090895 | 749.858090723 | +0.0130 | 1.9e-04 |

| | 3.5 | 3.6 |
|---|---:|---:|
| Objective | 0.005850707297802867 | 0.005850711802069243 |
| Dual infeasibility at stop | 1.67e-06 | 1.26e-06 |
| Iterations / f-evals / grad-evals | 100 / 2117 / 101 | 100 / 2548 / 101 |
| Optimizer time | 347.1 s | 473.1 s |

The objective changes by 4.5e-9 (absolute). All parameters stay within 0.1% of
truth on both versions, and the weakly identified damping/friction pair moves the
most. MadNLP moved from 0.10 to 0.11. On 3.6 the solver took about 20% more
function evaluations and about 36% more optimizer time in this one measurement.

### Neural-network training (bounded: Adam 25 → LBFGS 10)

Run with a temporary scratch driver (not committed). It runs
`TruckFullNNTrainingAnalysis(; optimizer_maxiters=25)`, exports its weights even
though the status is `Default`, then runs
`TruckFullNNTrainingAnalysisLBFGS(; optimizer_maxiters=10, initial_values_path=<adam weights>)`.
It replicates the 3.5 bounded validation. (`scripts/validate_upgrade.jl` now
rejects Adam's `Default` before export, so it cannot chain the bounded stages.)

| Analysis | Iterations (3.5 / 3.6) | Status (3.5 / 3.6) | Objective 3.5 | Objective 3.6 | Absolute change | Max abs weight change (68) |
|---|---:|---|---:|---:|---:|---:|
| TruckFullNNTrainingAnalysis | 25 / 25 | Default / Default | 46.86387443431369 | 46.86387443427036 | 4.3e-11 | 6.7e-09 |
| TruckFullNNTrainingAnalysisLBFGS | 10 / 10 | MaxIters / MaxIters | 3.985487740232255 | 3.985484611754169 | 3.1e-06 | 6.9e-07 |

All weights are finite and `likely_wrong=false` on both versions. Neither stage
converges at these budgets. Adam stops at its limit with `Default`. LBFGS stops
at its limit with gradient residual 3.632 (> 1e-8 required by
`check_lbfgs_optimality`), so its weights would not be accepted by
`scripts/train.jl`. The two versions follow the same optimization path.
Optimizer time: Adam 52.5 s (3.5) vs 39.7 s (3.6); LBFGS 35.2 s vs 13.6 s.

These 3.5 numbers differ from the 3.5 upgrade report (LBFGS `Success` after nine
iterations, objective 5.11). That report used the RC2 runtime and the earlier
Enzyme default. The analyses now declare `adtype = ForwardDiff()`, and today's
3.5.0 baseline reproduces the 3.4 values in that report (Adam 46.8638744342,
LBFGS `MaxIters` 3.98548).

### Held-out validation with the committed pretrained weights

`scripts/validate.jl` with `assets/data/nn_weights_full_sin_lbfgs.csv`, ISO 8608
Class A (output written to a scratch directory):

| Observable | Truth signal RMS | Linear error / RMS (3.5 → 3.6) | NN error / RMS (3.5 → 3.6) |
|---|---:|---:|---:|
| Tire position | 0.0005433 m | 87.65% → 87.65% | 11.47% → 11.47% |
| Driver position | 0.0006548 m | 147.09% → 147.09% | 56.77% → 56.77% |
| Driver acceleration | 0.07255 m/s² | 115.11% → 115.11% | 44.44% → 44.44% |

Full-precision metrics differ by less than 3e-9 relative. On 3.6 the script
completes and writes the PNG. On the 3.5 baseline it wrote the metrics CSV, then
exited with an error from the Plots/PlotlyKaleido export: the bundled `kaleido.exe`
artifact path is missing. That is a 3.5-environment issue, not a 3.6 one.

## Tests

`Pkg.instantiate()` and `Pkg.test()` on dyad-3.6.0 (15 min 52 s including
precompilation): **18 assertions passed, 1 failed**.

- Generated component tests: 0 assertions (empty bodies).
- Demo smoke tests: 12/12 pass.
- Calibration/training analysis construction (without the removed fix script): 3/3 pass.
- Physical calibration: 3 pass, **1 fails**: `successful_retcode(result.r.retcode)`
  evaluates to `MaxIters`. Finiteness, the 0.1% truth bound and
  `objective < 0.006` pass.
- Because that testset throws, `Pkg.test` stops before `test/result_checks.jl`.
  Run on its own on 3.6, it passes **16/16** (12 optimizer-acceptance + 4
  transient-horizon assertions).

In total, 34 assertions: 33 pass, 1 fails. `Pkg.test` was not run on 3.5. The
same analysis returns `MaxIters` there (see above), so the failing assertion
would fail on 3.5 as well. The test and the calibration settings are unchanged.
Making it pass would need a deliberate budget, tolerance or algorithm decision.

## Follow-up: calibration tolerance

After this validation, `optimizer_abstol` in `dyad/calibration.dyad` was loosened
from 1e-8 to 1e-6 (the `generated/` default changed with it). On 3.6 the calibration
now returns MadNLP `SOLVE_SUCCEEDED` in 40 iterations and still recovers all four
parameters within 0.1% of truth. The calibration test now also checks the raw MadNLP
status, and `Pkg.test` passes 36/36. The calibration results above were measured at
1e-8.

## Reproduction

```sh
export JULIAUP_SERVER="https://juliahub.com/juliabin"
export JULIAUP_DEPOT_PATH="$HOME/.julia/juliaup-depots/juliahub.com"
export JULIA_NUM_THREADS=2 JULIA_NUM_PRECOMPILE_TASKS=2
cd QuarterTruckSciML
dyad compile .                     # Dyad 3.6.0 CLI; no post-processing step
julia +dyad-3.6.0 --startup-file=no --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.test()'
julia +dyad-3.6.0 --startup-file=no --project=. -e 'using Test; include("test/result_checks.jl")'
# Transients + calibration (writes <name>.txt and <name>-states.tsv):
DYAD_UPGRADE_ONLY=TestHalfSineBumpTransient,TestISO8608RoadTransient,TestDenseISO8608RoadTransient,QuarterTruckReferenceTransient,AnalysisFullNNSin,QuarterTruckCalibrationAnalysis \
DYAD_UPGRADE_OUTPUT=/path/to/v36 julia +dyad-3.6.0 --startup-file=no --project=. scripts/validate_upgrade.jl
QUARTERTRUCK_VALIDATION_OUTPUT=/path/to/heldout36 julia +dyad-3.6.0 --startup-file=no --project=. scripts/validate.jl
```

At the original 1e-8 tolerance the validator exited 1 because calibration failed
`check_calibration`. Its evidence files are still written. The baseline used the
same commands from the 3.5 checkout with `julia +dyad-3.5.0`. Bounded training
used a scratch driver equivalent to:

```julia
using QuarterTruckSciML, DyadInterface
adam = QuarterTruckSciML.TruckFullNNTrainingAnalysis(; optimizer_maxiters=25, results_path="out/adam_weights.csv")
artifacts(adam, :ResultsExport)   # exported despite Default, as in the 3.5 bounded validation
lbfgs = QuarterTruckSciML.TruckFullNNTrainingAnalysisLBFGS(; optimizer_maxiters=10,
    initial_values_path="out/adam_weights.csv", results_path="out/lbfgs_weights.csv")
```

## Not run

- The full declared 5000 Adam / 200 LBFGS training schedule (`scripts/train.jl`),
  on either version.
- `Pkg.test()` on the 3.5 baseline (its analyses were run directly instead).
- `scripts/run_calibration.jl`, `evaluate_training_fit.jl`,
  `export_validation_csv.jl`, the data generators and the notebook. Their
  analyses are covered above.
- Documentation build. This project has no `docs/Project.toml` or
  `scripts/Project.toml` environment to instantiate.
