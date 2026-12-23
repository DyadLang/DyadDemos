# Compare two result files written by test/validate_upgrade.jl (old first, new second):
#   julia +dyad-3.6.0 --project=. test/compare_upgrade.jl results35.toml results36.toml
# Prints one Markdown table row per analysis. Signals are matched by name; the sampled
# change is max(abs(new-old)) over the shared 51-point grid, in each signal's native unit.
# The final-value columns show the signal with the largest sampled change.
using TOML

old = TOML.parsefile(ARGS[1])["analyses"]
new = TOML.parsefile(ARGS[2])["analyses"]
fmt(x) = string(round(x; sigdigits=7))
println("| Analysis | 3.5 / 3.6 | Signals 3.5 / 3.6 (common) | Signal with max sampled change | Final 3.5 | Final 3.6 | Max sampled change | Max endpoint change (all signals) |")
println("|---|---|---:|---|---:|---:|---:|---:|")
for name in sort(collect(union(keys(old), keys(new))))
    o = get(old, name, Dict("status" => "missing"))
    n = get(new, name, Dict("status" => "missing"))
    status = string(o["status"], " / ", n["status"])
    if o["status"] != "pass" || n["status"] != "pass"
        println("| `$name` | $status | | | | | | |")
        continue
    end
    tdiff = maximum(abs, n["times"] .- o["times"])
    tdiff > 0 && @warn "$name: sample grids differ by $tdiff"
    common = intersect(keys(o["samples"]), keys(n["samples"]))
    maxchange, endchange, worst = -1.0, 0.0, ""
    for s in sort(collect(common))
        d = maximum(abs, n["samples"][s] .- o["samples"][s])
        endchange = max(endchange, abs(last(n["samples"][s]) - last(o["samples"][s])))
        d > maxchange && ((maxchange, worst) = (d, s))
    end
    isempty(common) && (println("| `$name` | $status | no common signals | | | | | |"); continue)
    println("| `$name` | $status | $(length(o["samples"])) / $(length(n["samples"])) ($(length(common))) | `", worst, "` | ",
        fmt(last(o["samples"][worst])), " | ", fmt(last(n["samples"][worst])), " | ",
        fmt(maxchange), " | ", fmt(endchange), " |")
end
