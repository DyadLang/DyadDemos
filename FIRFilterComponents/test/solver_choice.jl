# Measures Auto() vs AutoImplicit() for transient analyses (Dyad 3.6 solver-default choice).
# Run from the project: julia +dyad-3.6.0 --project=. scripts/solver_choice.jl <Module> <npts> <Analysis> [<Analysis> ...]
# Env: REF2=Tsit5|FBDF|Rodas5P (second reference solver, default Tsit5), REFTOL2 (its tolerance, default 1e-12)
# For each analysis: build the setup once at the declared settings, then solve the same ODEProblem with
#  - Rodas5P at 1e-10 (reference) and REF2 at REFTOL2 (check that the reference is trustworthy)
#  - Auto() and AutoImplicit() at the declared tolerances (exactly what run_analysis does).
# Errors: per unknown, on an npts grid over [start, stop] (dense output), or on the saveat points.
# Times: best of 3 solves after a warm-up solve.
using DyadInterface, ModelingToolkit
@eval using $(Symbol(ARGS[1]))
const M = getfield(Main, Symbol(ARGS[1]))
npts = parse(Int, ARGS[2])
const A = DyadInterface.ODEAlg
const SOLVE = DyadInterface.solve
ref2name = get(ENV, "REF2", "Tsit5"); reftol2 = parse(Float64, get(ENV, "REFTOL2", "1e-12"))
ref2alg = Dict("Tsit5" => A.Tsit5(), "FBDF" => A.FBDF(), "Rodas5P" => A.Rodas5P())[ref2name]

function dosolve(setup, alg; kw...)
    base = DyadInterface.ode_solve_kwargs(setup.config)
    SOLVE(setup.prob, DyadInterface.interpret_ode_alg(alg); base..., kw..., verbose = setup.config.verbose)
end
function timed(setup, alg; n = 3)
    sol = dosolve(setup, alg)               # warm-up
    best = Inf
    for _ in 1:n
        t0 = time_ns(); sol = dosolve(setup, alg); best = min(best, (time_ns() - t0) / 1e9)
    end
    sol, best
end
function errs(sol, ref, st, grid)
    out = Tuple{String,Float64,Float64,Float64}[]   # name, max abs err, final abs err, scale
    for s in st
        r = [ref(t; idxs = s) for t in grid]; v = [sol(t; idxs = s) for t in grid]
        push!(out, (string(s), maximum(abs.(v .- r)), abs(v[end] - r[end]), max(maximum(abs, r), 1e-12)))
    end
    out
end
summ(e) = (w = argmax(x -> x[2], e); ws = argmax(x -> x[2] / x[4], e); wf = argmax(x -> x[3], e);
    (maxabs = w[2], maxabs_state = w[1], maxscaled = ws[2] / ws[4], maxscaled_state = ws[1], final = wf[3], final_state = wf[1]))

for an in ARGS[3:end]
    spec = getfield(M, Symbol(an, "__Spec"))(; progress = false)
    println("\n######## ", an, "  declared alg=", spec.alg, " abstol=", spec.abstol, " reltol=", spec.reltol,
        " dtmax=", spec.dtmax, " saveat=", spec.saveat, " stop=", spec.stop); flush(stdout)
    setup = DyadInterface.setup_analysis(spec)
    st = ModelingToolkit.unknowns(DyadInterface.symbolic_container(setup.prob.f))
    ref = dosolve(setup, A.Rodas5P(); abstol = 1e-10, reltol = 1e-10)
    ref2 = dosolve(setup, ref2alg; abstol = reftol2, reltol = reftol2)
    grid = spec.saveat > 0 ? ref.t : collect(range(spec.start, spec.stop; length = npts))
    println("ref Rodas5P 1e-10: retcode=", ref.retcode, " naccept=", ref.stats.naccept, " tend=", ref.t[end])
    r2 = summ(errs(ref2, ref, st, grid))
    println("ref2 ", ref2name, " ", reftol2, ": retcode=", ref2.retcode, " agreement maxabs=", r2.maxabs, " (", r2.maxabs_state,
        ") maxscaled=", r2.maxscaled, " final=", r2.final); flush(stdout)
    for (lbl, alg) in (("Auto", A.Auto()), ("AutoImplicit", A.AutoImplicit()))
        sol, t = timed(setup, alg)
        e = errs(sol, ref, st, grid); s = summ(e)
        println(lbl, ": retcode=", sol.retcode, " time=", round(t; sigdigits = 4), " s  saved=", length(sol.t),
            " naccept=", sol.stats.naccept, " nreject=", sol.stats.nreject, " nf=", sol.stats.nf, " njac=", sol.stats.njacs,
            " alg_choice=", hasproperty(sol, :alg_choice) && sol.alg_choice !== nothing ? unique(sol.alg_choice) : "-")
        println("   maxabs=", s.maxabs, " (", s.maxabs_state, ")  maxscaled=", s.maxscaled, " (", s.maxscaled_state,
            ")  final=", s.final, " (", s.final_state, ")")
        for x in sort(e; by = x -> -x[2]); println("     ", x[1], ": max=", x[2], " final=", x[3], " scale=", x[4]); end
        flush(stdout)
    end
end
