# Dyad 3.6 upgrade validation

Validated 2026-12-16 with the Dyad 3.6.0 CLI and the `dyad-3.6.0` Julia distribution
(Julia 1.13.4). The baseline is the 3.5 `main` branch run on `dyad-3.5.0` (Julia 1.13.2)
with its committed 3.5-generated code. Package manifests were instantiated and remain
ignored.

Resolved key versions on 3.6: MultibodyComponents **0.3.1** (3.5: 0.3.0),
DyadInterface 7.6.0 (7.5.1), DyadEcosystemDependencies 1.1.0 (0.11.20),
ModelingToolkit 11.46.1, BlockComponents 5.1.0, ElectricalComponents 3.0.1,
TranslationalComponents 3.0.1, RotationalComponents 3.0.0, ThermalComponents 3.0.0,
OrdinaryDiffEqDefault 2.6.2, GLMakie 0.13.17.

## Source changes

The upgrade commit set `[dyad] kernel = "3.6.0"`, the 3.6 compat bounds and editor
channel, and regenerated `generated/` with the 3.6.0 CLI. No `.dyad`, `src/` or `test/`
change was needed. Added `scripts/validate_upgrade.jl`, the comparison runner used below
(it runs unchanged on both versions). README commands now use `julia +dyad-3.6.0`.
The notebook's DyadOrchestrator fallback pin (used only when the package cannot be
found, which does not happen on the distribution) moved from 0.12.0 to 0.16.3, the
version bundled with dyad-3.6.0. The notebook was not executed.

Two upstream changes were examined as causes of the 3.5 → 3.6 differences:

1. **Solver default.** The 3.6 compiler defaults `TransientAnalysis` to
   `alg = ODEAlg.AutoImplicit()` (3.5: `ODEAlg.Auto()`; dyad-lang#2409). No analysis here
   set `alg`. After the measurement in "Solver choice" below, `PendulumTransient` and
   `SpringDamperSystemTestAnalysis` declare `alg = ODEAlg.Auto()`, which puts them back on
   the 3.5 solver. `DyadBalans2DAnalysis` and `TwoTrackModelTestAnalysis` use the new
   default. Stop times and tolerances are unchanged.
2. **MultibodyComponents 0.3.0 → 0.3.1.** The package ships no CHANGELOG; the source diff
   between the two bundled copies shows:
   - `PlanarMechanics.SlipBasedWheelJoint` (used four times in `TwoTrackModelTest`): the slip
     speed regularization changed from `sqrt(v_long^2 + v_lat^2) + 1e-4` to
     `sqrt(v_long^2 + v_lat^2 + v_small^2)` with a new parameter `v_small = 1e-4`, and
     `r / sqrt(r'r)` became `r / norm(r)`. The 3D `SlipWheelJoint` got the same
     regularization change.
   - The package's `mtkcompile` wrapper no longer passes `optimize = [LDIV_RULE]`.
   - `dyad_balans` feedforward matrices are read at package load instead of at call time
     (relocation fix), plus path-planning type and test-model changes that this demo does not
     use.

   These package changes do not explain the TwoTrack difference; see "Attribution" below.

## Results

All four declared analyses were run with their declared defaults on both versions by
`scripts/validate_upgrade.jl`, sampling at 101 evenly spaced times the observables that
`test/analyses.jl` checks plus every solver unknown. Old = 3.5 `main`, new = 3.6.

| Analysis | Observable | 3.5 final | 3.6 final | Final change | Max sampled change |
|---|---|---:|---:|---:|---:|
| `PendulumTransient` (3 s, `Auto()`) | `revolute.phi` (rad) | -1.13539968 | -1.13539968 | 8.4e-12 | 6.8e-11 |
| | `body.r[1]` (m) | 0.42177007 | 0.42177007 | 7.6e-12 | 6.7e-11 |
| | `body.r[2]` (m) | -0.90670282 | -0.90670282 | 3.6e-12 | 4.8e-11 |
| `SpringDamperSystemTestAnalysis` (10 s, `Auto()`) | `body.r[1]` (m) | -1.00001619 | -1.00001619 | 5.8e-13 | 4.4e-11 |
| | `body.r[2]` (m) | -0.98068104 | -0.98068104 | 5.8e-13 | 4.4e-11 |
| `DyadBalans2DAnalysis` (10 s) | `body_mass.body.phi` (rad) | 0.00550404 | 0.00550401 | 2.5e-08 | 2.28e-06 |
| `TwoTrackModelTestAnalysis` (10 s) | `body1.r[1]` (m) | 1.00615138 | 0.98817006 | 0.0180 | 0.0513 |
| | `body1.r[2]` (m) | 2.00239914 | **9.62058384** | **7.618** | **7.618** |

All runs return `Success` with finite samples on both versions; sample grids are identical.
Largest differences over all sampled unknowns: Pendulum 8.9e-10 (`revolute.phi_t`),
SpringDamper 1.5e-10 (`body.v[1]`), DyadBalans2D 2.4e-04 (`wheelinertia.w`),
TwoTrack 30.8 rad (`inertia.phi`, wheel angle 3.97 → 34.76 rad).

The Pendulum and SpringDamper rows were rerun after those analyses were switched to
`Auto()` and were compared with the saved 3.5 output (same step counts, 41 and 136).
On the 3.6 default they had differed by up to 1.71e-04 rad / 1.55e-04 m (Pendulum,
`revolute.phi` final -1.13522850) and 9.04e-05 m (SpringDamper), and over all unknowns
by 3.1e-04 (`revolute.phi_t`) and 2.9e-04 (`body.v[1]`). The DyadBalans2D and TwoTrack
rows are on the 3.6 default (rerun with the same results).

### Attribution (cross-runs)

These cross-runs were made before the solver choice below, when all four analyses used the
3.6 default. To separate the two upstream changes, each version was also run with the other version's
default solver (`analysis(alg = MultibodyDemo.ODEAlg.X())`, a diagnostic only):

- 3.6 with `alg = Auto()` reproduces the 3.5 finals of the Pendulum, SpringDamper and
  DyadBalans2D analyses to ≤ 1e-9 (same step counts: 41, 136, 686), and 3.5 with
  `AutoImplicit()` reproduces the 3.6 finals. Their changes come entirely from the solver
  default and are within the 1e-6 tolerances' integration error.
- `TwoTrackModelTestAnalysis` on 3.6 with `Auto()` still ends at `body1.r = [0.98817, 9.62060]`,
  so its change is not the solver default. It is not the MultibodyComponents 0.3.1
  update either: MultibodyComponents 0.3.0 on Dyad 3.6 also gives 9.62 m. The 3.5 value
  was wrong because 3.5's aggressively optimized right-hand side did not match the
  model's equations; 3.5 with `optimize = OptimizationLevel.None()` gives 9.6207 m.
  On 3.5 with its default optimization, the analysis with `AutoImplicit()` **fails at
  t = 0** (`Unstable`, dt below epsilon), so the 3.5 model would not even run with the
  3.6 default solver.

The 3.6 TwoTrack result is the physically plausible one: a constant 25 N·m engine torque
on 0.25 m wheels pushes about 100 N on roughly 660 kg of effective mass (600 kg of bodies
plus four 1 kg·m² wheel inertias), about 0.15 m/s², or about 7.5 m in 10 s. 3.6 travels
8.6 m and ends at 6.6 rad/s wheel speed (1.7 m/s). 3.5 traveled only about 1 m. The
original test assertion (displacement > 0.1 m) passed in both, so the suite did not detect
this behavioral change. The test now also pins `last(y) ≈ 9.6205` (atol 1e-3).

## Solver choice

Each analysis was measured on 3.6 with `ODEAlg.Auto()` and with the 3.6 default
`ODEAlg.AutoImplicit()` at its declared tolerances (1e-6). The error is the largest absolute
difference from a tight reference over the 101-point grid and the signal set used above
(test observables and all unknowns). The reference is `Vern9` at abstol = reltol = 1e-12. It agrees
with `Rodas5P` at 1e-10 to ≤ 7e-9 on every analysis. Times are the best of 3 solves after
a warm-up, without problem construction. A switch to `Auto()` needed a clearly smaller error
(≥ ~3×) at no more than ~1.5× the time, or similar error at ≥ ~1.5× less time.

| Analysis | Auto err | AutoImplicit err | Auto time | AutoImplicit time | Chosen |
|---|---:|---:|---:|---:|---|
| `PendulumTransient` | 1.0e-05 (`revolute.phi_t`) | 3.1e-04 (`revolute.phi_t`) | 0.6 ms (41 saves) | 0.7 ms (208) | **`Auto()`**: 30× more accurate, 1.3× faster |
| `SpringDamperSystemTestAnalysis` | 7.0e-06 (`body.v[1]`) | 2.9e-04 (`body.v[1]`) | 0.7 ms (136) | 1.0 ms (432) | **`Auto()`**: 41× more accurate, 1.4× faster |
| `DyadBalans2DAnalysis` | 2.4e-04 (`wheelinertia.w`) | 4.8e-04 (`wheelinertia.w`) | 6.8 ms (686) | 6.8 ms (757) | default: 2× more accurate at equal time, below the 3× threshold |
| `TwoTrackModelTestAnalysis` | 4.4e-04 (`inertia1.phi`) | 4.0e-04 (`inertia1.phi`) | 57 ms (1419) | 72 ms (1381) | default: same accuracy, Auto only 1.26× faster |

On `TwoTrackModelTestAnalysis` and `DyadBalans2DAnalysis`, `Auto()` switches to its stiff
branch during the run, so the two solvers end up doing similar work. With `Auto()`, the
TwoTrack car still ends at `body1.r[2]` ≈ 9.62 m. The measurement script is
`scratchpad/sc_sat_mb_la_cl/solver_choice.jl` with config `mb.jl` (not committed).

## Tests

`Pkg.test()` on 3.6 (with precompiled modules, unlike the 3.5 run, which used
`--compiled-modules=no`): **31/31 assertions passed**: 3 generated simulation tests
(2 min 29 s, including compilation) and 28 declared-analysis assertions (19.5 s).
No warnings or errors were logged. After the switch to `Auto()`, `dyad compile .` is clean
and `Pkg.test()` again passes 31/31 (3 + 28). The follow-up TwoTrack pin adds one
assertion (32 in total).

There is no `docs/` or `scripts/` sub-environment.

## Reproduction

From `MultibodyDemo/` (with `JULIAUP_SERVER`/`JULIAUP_DEPOT_PATH` set for the JuliaHub
channels; `JULIA_NUM_THREADS=2`, `JULIA_NUM_PRECOMPILE_TASKS=2` were used):

```sh
dyad compile .
julia +dyad-3.6.0 --startup-file=no --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.test()'
julia +dyad-3.6.0 --startup-file=no --project=. scripts/validate_upgrade.jl results-3.6.toml
```

Baseline, from `MultibodyDemo/` in a checkout of the 3.5 `main` branch, using this
tree's runner:

```sh
julia +dyad-3.5.0 --startup-file=no --project=. -e 'using Pkg; Pkg.instantiate()'
julia +dyad-3.5.0 --startup-file=no --project=. /path/to/3.6/MultibodyDemo/scripts/validate_upgrade.jl results-3.5.toml
```

## Not run

- GLMakie rendering (`scripts/main.jl`), video output and the notebook.
- No training or calibration analyses are defined in this project.
