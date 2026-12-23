# CLibraryIntegration: Dyad 3.6 upgrade validation

Validated 2026-12-16. This project has no 3.5 validation report; the baseline is
the project on the repository's 3.5 `main` branch.

- **Target:** Dyad 3.6.0 CLI (`3.6.0 (97a3db867)`), `dyad-3.6.0` distribution
  (Julia 1.13.4).
- **Baseline:** `dyad-3.5.0` (Julia 1.13.2) with the committed 3.5 `generated/` tree.
- **Platform:** Windows 11 (x86_64), MSYS2 UCRT64 GCC 16.1.0.

Resolved on 3.6 (3.5 in brackets): DiscreteComponents 0.6.2 [0.6.2], SynchToolkit
0.5.2 [0.5.2], ModelingToolkit 11.46.1 [11.45.3], DyadInterface 7.6.0 [7.5.1],
Symbolics 7.49.0, DyadEcosystemDependencies 1.1.0 [0.11.20]. JLLWrappers and the
local `TireModel_jll` (1.0.0+0) are unchanged.

## Source changes

- Kernel pin 3.6.0, compat entries for the 3.6 distribution (including
  `TireModel_jll/Project.toml`, `julia = "1.13.4"`), editor channel `dyad-3.6.0`, and
  `generated/` regenerated with the 3.6.0 CLI. A second `dyad compile .` was
  byte-identical. No `.dyad`, `src/`, C or test changes.
- README: `julia +dyad-3.6.0` commands, "Dyad 3.6.0 / Julia 1.13.4", and a link to
  this report for Windows notes.

### `invalid-clock-usage` warning

`dyad compile .` prints:

```
Warning: dyad\continuous_discrete.dyad:64:3 - invalid-clock-usage: Attempted to combine explicit clocks inclk and outclk.
```

The warning comes from the dependency DiscreteComponents 0.6.2 (the same version on
3.5 and 3.6), in its `Sampler` (`y@outclk = sample(u)`). `SampledSlidingAxle` uses
that `Sampler`. `Sampler` crosses from the continuous input clock to the discrete
output clock on purpose. No 3.5 CLI was available on this machine to recompile the
baseline, but the same warning from the same dependency line is recorded for the
3.5 compiler in
[FIRFilterComponents' 3.5 report](../../FIRFilterComponents/docs/upgrade-3.5-validation.md).
It is not new in 3.6. It does not affect results: `StatefulTransient` matches 3.5
to 9e-13 N (below), and the discrete-reference tests pass on both versions.

## Building the C library (Windows)

The README's stages 1–3 assume Linux or macOS. `csrc/Makefile` produces
`libtiremodel.so` (or `.dylib`), `TireModel_jll` runs `make` at precompile time
(`scripts/build.jl`), and stage 2 and `test/loading.jl` use
`LD_LIBRARY_PATH`/`DYLD_LIBRARY_PATH`. This machine has GCC but no `make`. For
validation only, a stand-in `make.exe` outside the repository ran the Makefile's
command with the Windows extension:
`gcc -O2 -fPIC -Wall -Wextra -shared -o build/libtiremodel.dll tiremodel.c -lm`.
It rebuilt only when the sources were newer, as `make` does. The resulting
`csrc/build/` and `TireModel_jll/override/lib/libtiremodel.dll` are git-ignored, as
on Linux. With that, `TireModel_jll` loaded through JLLWrappers' override directory
on both versions.

`Pkg.test()` on 3.6 failed in `test/loading.jl` for two reasons, both POSIX
assumptions in the test and not upgrade regressions:

1. The system-library subprocess sets `LD_LIBRARY_PATH`. Windows searches `PATH`
   for DLLs, so `@ccall "libtiremodel"` cannot find the library.
2. Even with the DLL directory on `PATH`, the JLL subprocess sets
   `JULIA_LOAD_PATH = "@:@stdlib"`. On Windows the separator is `;`, so `Pkg` is not
   found.

In Julia 1.13 an error in a top-level test set aborts the run, so the stateless and
stateful test sets did not run under `Pkg.test()`. To exercise the full suite, an
equivalent runner outside the repository included `generated/tests.jl`,
`test/stateless.jl` and `test/stateful.jl` unchanged. It also included a copy of
`test/loading.jl` with only those two lines adapted (`PATH` with the DLL directory
prepended, and `"@;@stdlib"`). The environment had the package's `[targets] test`
dependencies.

## Results

### Tests

| Version | Runner | Result |
|---|---|---|
| 3.6 | `Pkg.test()` (unmodified, Windows) | **fails**: `Two loading paths` errors as described above; the rest does not run |
| 3.6 | Windows-adapted runner | **36/36 pass** |
| 3.5 | Windows-adapted runner | **36/36 pass** |

The suite covers both loading paths (system library and local JLL with a
`LocalPreferences.toml` override), C-vs-Julia force and derivative references,
symbolic and ForwardDiff derivatives, implicit-solver AD, discrete stepping against
a pure-Julia reference, `remake`/`reinit!` replay, rejected steps under `Rodas5P`,
snapshots and handle cleanup.

### Analyses

Both declared analyses (`dyad/analyses.dyad`) were run at their defaults (2 s,
`abstol = reltol = 1e-9`). Unknowns and observed variables were sampled on 201
equally spaced times. Both return `Success` on both versions with finite samples.

| Analysis | 3.5 | 3.6 | Final values (3.6) | Max sampled 3.5/3.6 difference | Final-value change |
|---|---|---|---|---:|---:|
| `StatelessTransient` | Success, 81 saves | Success, 156 saves | `tire.Fy` = −159.548471 N, `vy` = 0.67145988 m/s | 4.03e-5 N (`tire.Fy`); 2.3e-8 m/s (`vy`) | 2.7e-7 N |
| `StatefulTransient` | Success, 1612 saves | Success, 1614 saves | `hold.y` = −215.659276 N, `vy` = 0.66590333 m/s | 9.1e-13 N (`hold.y`); 1.5e-15 m/s (`vy`) | 0 |

The stateless difference comes from the Dyad 3.6 compiler's new default
`TransientAnalysis` `alg = ODEAlg.AutoImplicit()`
([dyad-lang#2409](https://github.com/JuliaComputing/dyad-lang/pull/2409)), which
replaced `ODEAlg.Auto()`. 3.5 integrates with `Vern7` (default-algorithm choice 2).
3.6 starts on the stiff branch and uses `Rodas5P` (choice 4). The relative
difference in force is 2.5e-7, consistent with the 1e-9 tolerances and dense-output
interpolation. The stateful model's response is set by the 5 ms clock and the C
lag, so it agrees to round-off.

### Solver choice

Both analyses were measured on 3.6 with `ODEAlg.Auto()` and with the 3.6 default
`ODEAlg.AutoImplicit()` at their declared tolerances (1e-9). The error is the largest
absolute difference from a tight reference over the 201-point grid and the signal set
above (unknowns and observed variables). The reference is `Vern9` at abstol = reltol = 1e-12, which agrees
with `Rodas5P` at 1e-10 to 3.2e-7 N in `tire.Fy` (2e-10 relative) and 7e-12 N in `hold.y`.
Times are the best of 3 solves after a warm-up, without problem construction. The library
was built with the stand-in `make` described above. A switch to `Auto()` needed a clearly
smaller error (≥ ~3×) at no more than ~1.5× the time, or similar error at ≥ ~1.5× less time.

| Analysis | Auto err | AutoImplicit err | Auto time | AutoImplicit time | Chosen |
|---|---:|---:|---:|---:|---|
| `StatelessTransient` | 4.2e-05 N (`tire.Fy`) | 2.0e-06 N (`tire.Fy`) | 0.5 ms (81 saves) | 0.8 ms (156) | default: Auto 1.7× faster but 22× less accurate |
| `StatefulTransient` | 6.3e-13 N (`hold.y`) | 1.1e-12 N (`hold.y`) | 2.9 ms (1612) | 2.6 ms (1614) | default: tie (round-off level, same time) |

Both analyses stay on the 3.6 default; no `.dyad` file changed. On the stateless model,
`Auto()` stays on `Vern7` and the 3.6 default uses `Rodas5P`, which is more accurate at
the same tolerance. The 3.5 → 3.6 differences in the table above are therefore all with
the 3.6 default. The measurement script is `scratchpad/sc_sat_mb_la_cl/solver_choice.jl`
with config `cl.jl` (not committed).

## Docs environment

`docs/Project.toml` instantiates on 3.6 (Documenter 1.20.0, Latexify 0.17.0, Plots
1.41.10+dyad.1, CLibraryIntegration via `[sources]`). The docs were not built.

## Reproduction

On Linux or macOS (as the README intends):

```sh
export JULIAUP_SERVER="https://juliahub.com/juliabin"
export JULIAUP_DEPOT_PATH="$HOME/.julia/juliaup-depots/juliahub.com"
cd CLibraryIntegration
make -C csrc
dyad compile .
julia +dyad-3.6.0 --project -e 'using Pkg; Pkg.instantiate(); Pkg.test()'
```

On Windows, as validated here, put a `make` that builds
`csrc/build/libtiremodel.dll` on `PATH`, together with `csrc/build`. Then run the
same tests with `loading.jl` adapted as described above. Run each declared
analysis with `CLibraryIntegration.StatelessTransient()` /
`CLibraryIntegration.StatefulTransient()`, then use `DyadInterface.rebuild_sol` and
sample `unknowns` and `observed` on `range(0, 2; length = 201)`.

## Not run / open items

- Unmodified `Pkg.test()` was not run on Linux or macOS; on Windows it fails in
  `test/loading.jl` as described above. Making the build (`.dll`, no `make`) and the
  loading tests portable to Windows would need changes to `csrc/Makefile` or
  `scripts/build.jl` and to `test/loading.jl`. These are outside the upgrade and
  were not made.
- `dyad document`, the documentation build and the stage 2/3 scripts as
  standalone commands were not run (both loading paths are exercised by the tests).
