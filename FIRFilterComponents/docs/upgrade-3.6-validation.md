# Dyad 3.6 upgrade validation

Validated 2026-12-16.

- **Target:** Dyad 3.6.0 CLI (`3.6.0 (97a3db867)`), `dyad-3.6.0` distribution
  (Julia 1.13.4).
- **Baseline:** this project on the repository's 3.5 `main` branch, run with
  `dyad-3.5.0` (Julia 1.13.2) and its committed 3.5 `generated/` tree.

Resolved on 3.6 (3.5 in brackets): BlockComponents 5.1.0 [5.0.0], DiscreteComponents
0.6.2 [0.6.2], SynchToolkit 0.5.2 [0.5.2], DyadInterface 7.6.0 [7.5.1],
ModelingToolkit 11.46.1 [11.45.3], DyadEcosystemDependencies 1.1.0 [0.11.20].

## Source changes

- Kernel pin 3.6.0, compat entries for the 3.6 distribution, editor channel
  `dyad-3.6.0`, and `generated/` regenerated with the 3.6.0 CLI. A second
  `dyad compile .` was byte-identical.
- `dyad/hello.dyad`: `World` now sets `alg = ODEAlg.Auto()`, the 3.5 default, because
  it is more accurate and faster than the new 3.6 default (see
  [Solver choice](#solver-choice)). `generated/` was recompiled; only
  `World_definition.jl` changed. `TestFIRFilterAnalysis` stays on the 3.6 default.
- `test/solver_choice.jl` (new, not run by `runtests.jl`): the `Auto()` vs
  `AutoImplicit()` measurement.
- `scripts/analysis-notebook.ipynb`: the fallback `DyadOrchestrator` install pin
  went from 0.15.0 to 0.16.3, the version bundled with 3.6.
- README links this report.

### `invalid-clock-usage` warning

The 3.6 compiler prints:

```
Warning: dyad\continuous_discrete.dyad:64:3 - invalid-clock-usage: Attempted to combine explicit clocks inclk and outclk.
```

The warning comes from the **dependency** DiscreteComponents 0.6.2 (the same
version on 3.5 and 3.6), line 64 of its `Sampler` component:
`y@outclk = sample(u)`. `Sampler` deliberately crosses from its continuous input
clock to its discrete output clock. The 3.5 compiler printed the same warning; the
[3.5 report](upgrade-3.5-validation.md) records it. This project's sources do not
trigger it, and compilation succeeds. It does not affect results: the native clock
still ticks 26 times from 0 to 6.25 s, and the FIR output matches the
coefficient recurrence exactly on both versions (see below).

## Results

All runs use the declared analysis settings. Each trajectory is sampled at 51
evenly spaced times, as in the 3.5 validation. Magnitudes are in each signal's
native units.

| Analysis | 3.5 | 3.6 | Largest final magnitude (3.6) | Max sampled 3.5/3.6 change | Max endpoint change |
|---|---|---|---:|---:|---:|
| `TestFIRFilterAnalysis` | pass (5 signals) | pass (5 signals) | 0.978340551 | 4.814669e-07 (`integrator₊x(t)`) | 3.389026e-08 |
| `World` (final, `alg = ODEAlg.Auto()`) | pass (1 signal) | pass (1 signal) | 299.999990711 | 0.0 (bit-identical) | 0.0 |
| `World` (3.6 default `AutoImplicit`, before the solver choice) | pass (1 signal) | pass (1 signal) | 299.999999991 | 1.248328e-03 (`T(t)`) | 9.280467e-06 |

On the 3.6 default the changes were larger than at 3.4 → 3.5 (1.7e-9 and 5.7e-14)
because the solver changed. **The Dyad 3.6 compiler changed the default `TransientAnalysis` `alg`
from `ODEAlg.Auto()` to `ODEAlg.AutoImplicit()`**
([dyad-lang#2409](https://github.com/JuliaComputing/dyad-lang/pull/2409)).
`AutoImplicit()` resolves to `DefaultImplicitODEAlgorithm`, which starts on the
stiff branch. The 3.6 generated `World` and `TestFIRFilterAnalysis` start with
`Rosenbrock23`, while 3.5 started with `Tsit5` (checked through `sol.alg_choice`).
The tolerances are unchanged (`abstol = reltol = 1e-6`). The resulting differences
are interpolation and tolerance level:

- `World` has an exact solution, T(t) = 300 + 20·exp(−0.7t/0.12). Against it,
  the largest sampled error is 1.25e-3 K at t = 0.4 s on 3.6 and 1.9e-4 K on 3.5
  (relative error about 4e-6). The final-time error is 8.8e-9 K on 3.6 and 9.3e-6 K
  on 3.5. The 3.6 maximum is a dense-output interpolation error early in the fast
  transient. `World` now declares `Auto()`, so it again gives the 3.5 numbers.
- `TestFIRFilterAnalysis`: the 3.6 solve uses 4 Jacobians and then switches to
  `Tsit5`, with 114 accepted steps (111 on 3.5).

### Native clock

The clocked parameter timeseries were read through `sol[result."sampler.y"]` and
`sol[result."firfilter.realoutput"]` after `DyadInterface.rebuild_sol(result)`.
Both versions record **26 ticks** (0 to 6.25 s in 0.25 s steps). The largest 3.5/3.6
change is 8.2e-8 in the sampled input and 3.2e-8 in the FIR output. These come
from the continuous input signal, which is now solved by a different method. The
3.6 peak output magnitude is 0.308362700. On **both** versions the maximum error
against the recurrence with coefficients `[-3/16, 31/32, 0, -31/32, 3/16]` (zero
initial delay history) is **0.0**. [The complete clocked comparison](upgrade-3.6-clocked.csv)
is kept with this report.

## Solver choice

Each analysis's `ODEProblem` was built once with `DyadInterface.setup_analysis` at
its declared settings and solved as `run_analysis` does, with `Auto()` and
`AutoImplicit()` at the declared tolerances. The reference is `Rodas5P` at 1e-10. It
agrees with `Tsit5` at 1e-12 to 1.0e-9 K (`World`) and 2.9e-11
(`TestFIRFilterAnalysis`), and for `World` it matches the exact solution. Errors are
over the continuous states on the 51-point grid. Times are the best of 3 solves after
warm-up (solve only, two threads). All runs returned `Success`.

| Analysis | `Auto` err | `AutoImplicit` err | `Auto` time | `AutoImplicit` time | Accepted steps (`Auto` / `AutoImplicit`) | Chosen |
|---|---:|---:|---:|---:|---:|---|
| `World` | 1.9e-4 K (final 9.3e-6) | 1.25e-3 K (final 8.8e-9) | 0.064 ms | 0.20 ms | 35 / 66 | `Auto()`: 6.7× smaller peak error, 3.2× faster |
| `TestFIRFilterAnalysis` | 6.0e-7 (`integrator.x`, final 3.1e-8) | 4.1e-7 (final 2.9e-9) | 0.89 ms | 0.77 ms | 111 / 114 | default: slightly more accurate and no slower |

For `World`, `AutoImplicit()` has the more accurate final value, but at 9.3e-6 K
(3e-8 relative) the `Auto()` final value is well within tolerance. The peak error
seen in a plot is 6.7× smaller with `Auto()`. `TestFIRFilterAnalysis` keeps the
default, so its clocked/discrete behaviour above is unchanged (the tests and the
51-point trace are identical before and after this change).

## Tests

`Pkg.test(; allow_reresolve=false)` passed **7/7** assertions on 3.6, both before
and after `World` switched to `Auto()`, with the same
7/7 on the 3.5 baseline: two generated checks and five native-clock FIR checks
(sample count, finite values, recurrence, nonzero output).

## Reproduction

```sh
export JULIAUP_SERVER="https://juliahub.com/juliabin"
export JULIAUP_DEPOT_PATH="$HOME/.julia/juliaup-depots/juliahub.com"
export JULIA_NUM_THREADS=2
cd FIRFilterComponents
dyad compile .
julia +dyad-3.6.0 --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.test(;allow_reresolve=false)'
julia +dyad-3.6.0 --project=. test/validate_upgrade.jl results36.toml
julia +dyad-3.6.0 --project=. test/solver_choice.jl FIRFilterComponents 51 World TestFIRFilterAnalysis
# Baseline: the same two Julia commands with +dyad-3.5.0 in the 3.5 checkout.
```

`test/validate_upgrade.jl` discovers analyses from the `.dyad` files and keeps the
default horizons and tolerances. It records return codes and 51-point sampled
trajectories in TOML. The two TOML files were compared by signal name. The
clocked series were dumped with `rebuild_sol` as described above.

## Not run

No training is defined. The interactive notebook was not executed; its two
declared analyses are covered above. This project has no `docs/` or `scripts/`
Julia environment.
