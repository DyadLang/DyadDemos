# Dyad 3.6 upgrade comparison runner (also runs unchanged on the 3.5 baseline tree).
# From CFDReducedOrderModeling/:
#   julia +dyad-3.6.0 --startup-file=no --project=. scripts/validate_upgrade.jl results-3.6.toml
#   julia +dyad-3.5.0 --startup-file=no --project=. scripts/validate_upgrade.jl results-3.5.toml
# Runs the five declared transient analyses with the sampling used by test/analyses.jl:
# truth models on the committed CSV time grid (1000 samples, all 20 node temperatures),
# ROMs with saveat = 1 s (201 samples, every zone temperature rise theta_z), then the
# three ROM construction pipelines with the reduced test budgets.
using TOML, CSV, DataFrames
using DyadInterface: symbolic_container
using CFDReducedOrderModeling

const ROOT = dirname(@__DIR__)
output_path = isempty(ARGS) ? joinpath(ROOT, "upgrade-results.toml") : ARGS[1]
results = Dict{String, Any}("project" => "CFDReducedOrderModeling",
    "julia" => string(VERSION), "analyses" => Dict{String, Any}())

function record!(name, f)
    println("START ", name); flush(stdout)
    entry = Dict{String, Any}()
    elapsed = @elapsed try
        f(entry)
        entry["status"] = all(v -> all(isfinite, v), values(entry["samples"])) &&
                          entry["retcode"] == "Success" ? "pass" : "fail"
    catch err
        entry["status"] = "fail"
        entry["error"] = sprint(showerror, err, catch_backtrace())
        showerror(stderr, err, catch_backtrace()); println(stderr)
    end
    entry["seconds"] = elapsed
    results["analyses"][name] = entry
    open(io -> TOML.print(io, results), output_path, "w")
    println("RESULT ", name, " ", entry["status"], " ", elapsed, " s"); flush(stdout)
end

for (analysis, file) in ((CFDTrainingAnalysis, "cfd_training_data.csv"),
                          (CFDValidationAnalysis, "cfd_validation_data.csv"))
    record!(string(nameof(analysis)), entry -> begin
        reference = CSV.read(joinpath(ROOT, "data", file), DataFrame)
        result = analysis(saveat=reference.time[2] - reference.time[1])
        sol = result.sol; model = symbolic_container(result)
        entry["retcode"] = string(sol.retcode)
        entry["times"] = Float64.(sol.t)
        samples = Dict{String, Any}("T[$i]" => Float64.(sol[model.model.T[i]]) for i in 1:20)
        entry["samples"] = samples
        entry["max_abs_diff_vs_csv"] = maximum(maximum(abs.(samples["T[$i]"] .- reference[!, "T_$i"])) for i in 1:20)
    end)
end

for (analysis, zones) in ((SVDThermalNetworkROMTransient, 4),
                          (NeuralODEThermalNetworkROMTransient, 4),
                          (PODDMDcROMTransient, 3))
    record!(string(nameof(analysis)), entry -> begin
        result = analysis(saveat=1.0)
        sol = result.sol; rom = symbolic_container(result).rom
        entry["retcode"] = string(sol.retcode)
        entry["times"] = Float64.(sol.t)
        entry["samples"] = Dict{String, Any}("theta$z" => Float64.(sol[getproperty(rom, Symbol("theta$z"))]) for z in 1:zones)
    end)
end

# ROM construction pipelines with the reduced budgets of test/analyses.jl (execution and
# consistency checks, not converged training). Scalar fit metrics are recorded as
# one-sample "signals" so the same comparison applies.
using Random, LinearAlgebra
record!("RunDataDrivenPOD (test budget)", entry -> begin
    Random.seed!(42)
    pod = RunDataDrivenPOD(verbose=false)
    entry["retcode"] = "Success"; entry["times"] = [0.0]
    entry["samples"] = Dict{String, Any}(
        "train_zone_rmse" => [pod.r.train_zone_rmse], "train_spatial_rmse" => [pod.r.train_spatial_rmse],
        "max_real_eig_A" => [maximum(real.(eigvals(pod.r.A)))])
end)
record!("RunSVDThermalNetwork (N=4, maxiter=10)", entry -> begin
    Random.seed!(42)
    svd = RunSVDThermalNetwork(N_candidates=[4], maxiter=10, verbose=false)
    net = svd.r.network
    entry["retcode"] = "Success"; entry["times"] = [0.0]
    entry["samples"] = Dict{String, Any}("zone_rmse" => [net.zone_rmse], "Gc" => [net.Gc],
        "C_per_node" => [net.C_per_node], ("G[$i]" => [g] for (i, g) in enumerate(net.G))...)
end)
record!("RunLatentNeuralODE (test budget, k=2)", entry -> begin
    Random.seed!(42)
    node = RunLatentNeuralODE(latent_dims=[2], hidden_enc=4, hidden_dyn=4, hidden_dec=4,
        n_epochs=1, n_seeds=1, n_shooting=2, window_len=3, N_candidates=[4], maxiter=10,
        verbose=false)
    entry["retcode"] = "Success"; entry["times"] = [0.0]
    entry["samples"] = Dict{String, Any}("train_rmse[k=2]" => [only(node.r.train_rmse)],
        "network.zone_rmse" => [node.r.network.zone_rmse])
end)
