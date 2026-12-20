# Compare two output directories written by scripts/validate_upgrade.jl (old first, new second):
#   julia +dyad-3.6.0 --project=. scripts/compare_upgrade.jl /path/to/old /path/to/new
# Matches state columns by symbolic name on the shared 201-point grid and prints one
# Markdown row per analysis: the state with the largest absolute difference, its final
# values, and its max and RMS absolute difference (in that state's units).
function readtrace(path)
    lines = readlines(path)
    header = split(lines[1], '\t')
    data = [parse.(Float64, split(l, '\t')) for l in lines[2:end] if !isempty(l)]
    Dict(String(h) => [row[i] for row in data] for (i, h) in enumerate(header))
end
function readindex(dir)
    rows = split.(readlines(joinpath(dir, "analyses.tsv"))[2:end], '\t')
    Dict(String(r[1]) => String(r[2]) for r in rows)
end
old_dir, new_dir = ARGS
old_index, new_index = readindex(old_dir), readindex(new_dir)
println("| Analysis | 3.5 / 3.6 | States 3.5 / 3.6 (common) | State with largest difference | Final 3.5 | Final 3.6 | Max error | RMS error (same state) |")
println("|---|---|---:|---|---:|---:|---:|---:|")
for name in sort(collect(union(keys(old_index), keys(new_index))))
    status = string(get(old_index, name, "missing"), " / ", get(new_index, name, "missing"))
    if get(old_index, name, "") != "PASS" || get(new_index, name, "") != "PASS"
        println("| `$name` | $status | | | | | | |"); continue
    end
    o, n = readtrace(joinpath(old_dir, name * ".tsv")), readtrace(joinpath(new_dir, name * ".tsv"))
    maximum(abs, o["t"] .- n["t"]) > 1e-9 && @warn "$name: time grids differ"
    common = sort(collect(setdiff(intersect(keys(o), keys(n)), ["t"])))
    worst, maxerr = "", -1.0
    for s in common
        d = maximum(abs, n[s] .- o[s])
        d > maxerr && ((worst, maxerr) = (s, d))
    end
    rms = sqrt(sum(abs2, n[worst] .- o[worst]) / length(o[worst]))
    println("| `$name` | $status | $(length(o)-1) / $(length(n)-1) ($(length(common))) | `$worst` | ",
        round(last(o[worst]); sigdigits=9), " | ", round(last(n[worst]); sigdigits=9), " | ",
        round(maxerr; sigdigits=6), " | ", round(rms; sigdigits=6), " |")
    extra_o, extra_n = setdiff(keys(o), keys(n)), setdiff(keys(n), keys(o))
    isempty(extra_o) && isempty(extra_n) || println(stderr, "$name unmatched: 3.5 only $(collect(extra_o)); 3.6 only $(collect(extra_n))")
end
