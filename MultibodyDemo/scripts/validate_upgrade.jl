# Dyad 3.6 upgrade comparison runner (also runs unchanged on the 3.5 baseline tree).
# From MultibodyDemo/:
#   julia +dyad-3.6.0 --startup-file=no --project=. scripts/validate_upgrade.jl results-3.6.toml
#   julia +dyad-3.5.0 --startup-file=no --project=. scripts/validate_upgrade.jl results-3.5.toml
# Runs each declared analysis with its declared defaults and samples the observables
# checked in test/analyses.jl plus all solver unknowns at 101 evenly spaced times.
using TOML
using ModelingToolkit
using DyadInterface: symbolic_container
using MultibodyDemo

output_path = isempty(ARGS) ? joinpath(dirname(@__DIR__), "upgrade-results.toml") : ARGS[1]

observables(name, m) =
    name == "PendulumTransient" ? Dict("revolute.phi" => m.revolute.phi,
        "body.r[1]" => m.body.r[1], "body.r[2]" => m.body.r[2]) :
    name == "SpringDamperSystemTestAnalysis" ? Dict("body.r[1]" => m.body.r[1],
        "body.r[2]" => m.body.r[2]) :
    name == "DyadBalans2DAnalysis" ? Dict("body_mass.body.phi" => m.body_mass.body.phi) :
    Dict("body1.r[1]" => m.body1.r[1], "body1.r[2]" => m.body1.r[2])

results = Dict{String, Any}("project" => "MultibodyDemo", "julia" => string(VERSION),
    "analyses" => Dict{String, Any}())
for analysis in (PendulumTransient, SpringDamperSystemTestAnalysis,
                 DyadBalans2DAnalysis, TwoTrackModelTestAnalysis)
    name = string(nameof(analysis))
    println("START ", name); flush(stdout)
    entry = Dict{String, Any}()
    elapsed = @elapsed try
        result = analysis()
        sol = result.sol
        model = symbolic_container(result)
        times = collect(range(first(sol.t), last(sol.t); length=101))
        samples = Dict{String, Any}()
        for (label, var) in observables(name, model)
            samples[label] = Float64.(vec(Array(sol(times; idxs=var))))
        end
        for var in ModelingToolkit.unknowns(sol.prob.f.sys)
            samples["unknown:" * string(var)] = Float64.(vec(Array(sol(times; idxs=var))))
        end
        entry["status"] = all(v -> all(isfinite, v), values(samples)) ? "pass" : "fail"
        entry["retcode"] = string(sol.retcode)
        entry["times"] = times
        entry["samples"] = samples
        entry["n_steps"] = length(sol.t)
    catch err
        entry["status"] = "fail"
        entry["error"] = sprint(showerror, err, catch_backtrace())
        showerror(stderr, err, catch_backtrace()); println(stderr)
    end
    entry["seconds"] = elapsed
    results["analyses"][name] = entry
    open(io -> TOML.print(io, results), output_path, "w")
    println("RESULT ", name, " ", entry["status"], " ", get(entry, "retcode", "-"), " ", elapsed, " s")
    flush(stdout)
end
