# julia --project=<project with CSV and DataFrames> chapters.jl
# Prints the per-chapter table of docs/src/results.md from the files in dhmc/ and turing/.
using CSV, DataFrames, Printf
S = @__DIR__
nbs = [replace(f, ".jl" => "") for f in readdir(expanduser("~/.julia/dev/BayesianWorkflowCmdStanPluto/notebooks/BW")) if endswith(f, ".jl")]
ch(nb) = parse(Int, split(split(nb, '-')[1], '.')[1])
# BW_CHAPTERS="0,1,2": only these chapters' results (the others show as not translated)
only = haskey(ENV, "BW_CHAPTERS") ? parse.(Int, split(ENV["BW_CHAPTERS"], ",")) : nothing
titles = Dict(0 => "A first pass through the workflow", 1 => "Bayesian theory and Bayesian practice",
  2 => "Statistical modeling and workflow", 3 => "Computational tools", 4 => "Introduction to workflow",
  5 => "Building and checking models", 6 => "Using simulation", 7 => "Prediction, generalization, and causal inference",
  8 => "Visualizing and checking fitted models", 9 => "Comparing and improving models",
  10 => "Statistical inference and scientific inference", 11 => "Fitting statistical models",
  12 => "Diagnosing and fixing problems with fitting", 13 => "Approximate algorithms and approximate models",
  14 => "Simulation-based calibration checking", 15 => "Statistical modeling as software development",
  16 => "Coding a series of models: movie ratings", 17 => "Prior specification for regression models: sleep study",
  18 => "Predictive model checking and comparison: clinical trial", 19 => "Building up to a hierarchical model: coronavirus testing",
  20 => "Using a fitted model for decision analysis", 21 => "Posterior predictive checking: dogs",
  22 => "Incremental development and testing: cat adoptions", 23 => "Debugging a model: World Cup football",
  24 => "LOO model checking and comparison: roaches", 25 => "Model building and expansion: golf putting",
  26 => "Markov models for animal movement", 27 => "Time-series decomposition for birthdays",
  28 => "Variable selection: student grades", 29 => "No vehicles in the park", 30 => "Planetary motion",
  31 => "SBC in model development")

# Per chapter: (notebooks run, models compared, max |z|, sampler seconds, Stan chain seconds)
function agg(p, col)
    d = Dict{Int,NTuple{5,Float64}}()
    for nb in nbs
        k = split(nb, '-')[1]; c = ch(nb)
        nn, nm, mz, ts, st = get(d, c, (0.0, 0.0, 0.0, 0.0, 0.0))
        only === nothing || c in only || (d[c] = (nn, nm, mz, ts, st); continue)
        isfile(joinpath(S, p, k * "_nb.txt")) && (nn += 1)
        f = joinpath(S, p, k * "_cmp.csv")
        if isfile(f)
            df = CSV.read(f, DataFrame); nm += length(unique(df.model))
            z = filter(isfinite, collect(skipmissing(abs.(df.z)))); isempty(z) || (mz = max(mz, maximum(z)))
        end
        t = joinpath(S, p, k * "_time.csv")
        if isfile(t); tdf = CSV.read(t, DataFrame); ts += sum(tdf[!, col]); st += sum(tdf.stan_chains_s); end
        d[c] = (nn, nm, mz, ts, st)
    end
    d
end
D = agg("dhmc", :dhmc_s); T = agg("turing", :turing_s)
cell(x) = x[1] == 0 ? "–" : x[2] == 0 ? "0, –" : @sprintf("%d, %.2f", x[2], x[3])
ft(x, i) = x[2] == 0 ? "–" : x[i] >= 100 ? @sprintf("%.0f", x[i]) : @sprintf("%.1f", x[i])
println("| Chapter | DHMC vs Stan: models, max \\|z\\| | Turing vs Stan: models, max \\|z\\| | DHMC (s) | Turing (s) | Stan chains (s) |")
println("|:--|:-:|:-:|--:|--:|--:|")
tot = zeros(5)
for c in sort(collect(keys(D)))
    d = D[c]; t = T[c]
    name = c == 0 ? titles[0] : "$c. $(titles[c])"
    stan = d[2] > 0 ? ft(d, 5) : ft(t, 5)
    println("| $name | $(cell(d)) | $(cell(t)) | $(ft(d, 4)) | $(ft(t, 4)) | $stan |")
    tot .+= [d[2], t[2], d[4], t[4], d[2] > 0 ? d[5] : t[5]]
end
@printf("| **Total** | %d | %d | %.0f | %.0f | %.0f |\n", tot...)
