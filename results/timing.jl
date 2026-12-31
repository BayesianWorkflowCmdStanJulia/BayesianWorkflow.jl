# Time the models of the BW notebooks with one sampler (see timings/README.md). Run it for
# one notebook, with a thread for each chain. The sampler is stan, dhmc or turing:
#
#   julia -t 4 --project=$HOME/.julia/dev/BayesianWorkflowDHMCPluto timing.jl stan 05.01
#   julia -t 4 --project=$HOME/.julia/dev/BayesianWorkflowDHMCPluto timing.jl dhmc 05.01
#   julia -t 4 --project=$HOME/.julia/dev/BayesianWorkflowTuringPluto timing.jl turing 05.01
#
# `timings.sh` runs all notebooks. The script runs the notebook of the active project with its
# Stan comparison on (BWP_STAN=true) and with its own `dhmc_sample` or `turing_sample` and
# `compare_with_stan`. `compare_with_stan` names every model and is given its Stan program,
# data and draws, so a model has the same name with the three samplers. Stan is timed in the
# notebooks of the DHMC project.
#
# The notebooks fit many more models than they compare. Those run once. A model is timed when the
# notebook compares it: it then runs with the seeds 1, 2, ..., its chains at the same time, and
# the files are written, so a later failure does not lose it. A seed that fails is reported in
# <notebook>_failures.csv. The Stan programs are built and run only for the sampler stan. The
# notebook file itself is only read.
#
# To save time the fits of the notebook itself also run their chains at the same time, and its
# simulation-based calibration runs (chapters 14 and 31) use at most 10 simulated datasets.
# Neither is timed. Draws compared with Stan that are not from a sampler (exact draws or an
# approximation) are left out.
#
# The global random numbers are seeded, and are left alone by the samplers, so that the
# notebooks of both projects simulate the same data; `data_crc` in the files checks that.
#
# The files go to timings/<sampler>/, or to the folder in the environment variable BW_TIMINGS.

ENV["BWP_STAN"] = "true"
ENV["GKSwstype"] = "nul"

# In a module, so that the names do not clash with those of the notebook
module Timing

using CRC32c, Dates, Printf, Random, REPL, Statistics

const SAMPLER = ARGS[1]
const NB = ARGS[2]
SAMPLER in ("stan", "dhmc", "turing") || error("the sampler is stan, dhmc or turing, not $SAMPLER")
Threads.nthreads() >= 4 || error("start Julia with -t 4")

@static if ARGS[1] == "turing"
    using BayesianWorkflowTuringPlutoSupport
    import BayesianWorkflowTuringPlutoSupport as Support
else
    using BayesianWorkflowDHMCPlutoSupport
    import BayesianWorkflowDHMCPlutoSupport as Support
end
using CSV, DataFrames
import CmdStan

const FOLDER = joinpath(dirname(Base.active_project()), "notebooks", "BW")
const NOTEBOOK = joinpath(FOLDER,
    only(filter(f -> startswith(f, NB * "-") && endswith(f, ".jl"), readdir(FOLDER))))
const OUT = joinpath(get(ENV, "BW_TIMINGS", joinpath(@__DIR__, "timings")), SAMPLER)
const SHORT_RUN = 2.0             # seconds; shorter runs are repeated more often
const REPEATS = haskey(ENV, "BW_REPEATS") ?      # for a quick test: the same number for all
    (n = parse(Int, ENV["BW_REPEATS"]); (short = n, long = n)) : (short = 5, long = 3)

const IN_ORDER = Float64[]                 # the elapsed times of the fits, in the order of the notebook
const RUNS = NamedTuple[]
const BUILDS = NamedTuple[]
const FAILURES = NamedTuple[]
const COMPILED = Dict{Any,Float64}()       # types of the model and the sampler => seconds
const PROGRAMS = Dict{String,Any}()       # Stan program => its executable and build time
const FITS = Dict{Float64,Any}()           # elapsed time of a fit in the notebook => how to repeat it

function failed(name, seed, err)
    @error "$name failed" seed exception = (err, catch_backtrace())
    push!(FAILURES, (; notebook = NB, model = name, seed,
        error = first(replace(sprint(showerror, err), r"\s+" => " "), 300)))
end

# A checksum of the data of a model, to see that the samplers were given the same
data_crc(::Nothing) = "none"
data_crc(data) = string(crc32c(join((string(k, round.(Float64.(vec(collect(v))); sigdigits = 8))
    for (k, v) in sort(collect(pairs(data)); by = first)), " ")); base = 16)

# Repeat `run(seed)` and measure each; returns the last fit, or nothing if all failed
function repeat_runs(run, measure, name, data; extra...)
    last_fit = nothing
    crc = data_crc(data)
    k, n = 0, REPEATS.short
    while k < n
        k += 1
        load = Sys.loadavg()[1]
        GC.gc()
        try
            wall = @elapsed fit = run(k)
            wall > SHORT_RUN && (n = REPEATS.long)
            r = (; notebook = NB, model = name, seed = k, extra..., wall_s = round(wall; digits = 3),
                measure(fit)..., load_before = round(load; digits = 2), data_crc = crc)
            push!(RUNS, r)
            @printf("%-22s seed %d  wall %8.2f s  chains %8.2f s  min ESS %6.0f  R_hat %.3f  divergent %d\n",
                name, k, wall, r.total_max_s, r.ess_bulk_min, r.rhat_max, r.divergent)
            last_fit = fit
        catch err
            err isa InterruptException && rethrow()
            failed(name, k, err)
        end
        flush(stdout)
    end
    last_fit
end

# The columns that all samplers have; `s` has the columns name, ess and rhat
function ess_columns(s)
    # Constants, such as the first element of a Cholesky factor, have no ESS
    s = filter(row -> isfinite(row.ess), s)
    (; n_parameters = nrow(s),
        ess_bulk_min = round(minimum(s.ess); digits = 1),
        ess_bulk_median = round(median(s.ess); digits = 1),
        slowest_parameter = s.name[argmin(s.ess)],
        rhat_max = round(maximum(filter(isfinite, s.rhat)); digits = 5))
end
time_columns(seconds) = (; total_max_s = round(maximum(seconds); digits = 3),
    total_sum_s = round(sum(seconds); digits = 3))

# --- DynamicHMC and Turing

@static if ARGS[1] == "turing"
    # The chains run at the same time. Turing.jl gives each its own copy of the model
    sample(model, seed; kwargs...) =
        Support.turing_sample(model; kwargs..., rng = Xoshiro(100seed), ensemble = MCMCThreads())

    # The same sampler with a short warmup, for the runs that only compile the code
    short_warmup(s::NUTS{AD,M}) where {AD,M} =
        NUTS(min(s.n_adapts, 20), s.δ, s.max_depth, s.Δ_max, s.ϵ, M; adtype = s.adtype)

    function turing_sample(model; sampler = NUTS(1000, 0.8), rng = Random.default_rng(), ensemble = nothing, kwargs...)
        remember((typeof(model), typeof(sampler)), rng,
            () -> sample(model, 0; kwargs..., sampler = short_warmup(sampler), ndraws = 10),
            seed -> sample(model, seed; kwargs..., sampler))
    end

    turing_sbc_run(model, generate, S; kwargs...) =
        Support.turing_sbc_run(model, generate, min(S, 10); kwargs...)

    function measure(chn)
        s = turing_summary(chn)
        s = DataFrame(name = s.parameters, ess = ifelse.(s.std .> 1e-12, s.ess, NaN), rhat = s.rhat)
        seconds = vec(collect(Float64, chn.info.stop_time .- chn.info.start_time))
        length(seconds) == size(chn, 3) || error("no time for each chain")
        internal(name) = skipmissing(vec(chn[name].data))
        (; chains = size(chn, 3), num_samples = size(chn, 1), time_columns(seconds)..., ess_columns(s)...,
            divergent = Int(sum(internal(:numerical_error))),
            max_treedepth = count(>=(10), internal(:tree_depth)),
            leapfrog_steps = Int(sum(internal(:n_steps))))
    end
    elapsed(x) = Support.turing_elapsed(x)
    const LABEL = "turing"
else
    # The chains at the same time, each with its own random numbers, joined into one result.
    # `run_chain(c, rng)` runs chain c
    function run_chains(run_chain, nchains, seed)
        tasks = map(c -> Threads.@spawn(run_chain(c, Xoshiro(100seed + c))), 1:nchains)
        join_chains(fetch.(tasks))
    end
    join_chains(rs) = DHMCResult(first(rs).transformation, first(rs).names,
        reduce(vcat, [r.chains for r in rs]), reduce(vcat, [r.elapsed for r in rs]))

    # For the runs that only compile the code
    const QUICK = (; ndraws = 10, warmup_stages = default_warmup_stages(; middle_steps = 20, doubling_stages = 1))

    function dhmc_sample(model, t; nchains = 4, rng = Random.default_rng(), kwargs...)
        sample(seed; kw...) = run_chains(nchains, seed) do c, rng
            Support.dhmc_sample(model, t; kwargs..., kw..., nchains = 1, rng)
        end
        remember((typeof(model), typeof(t), typeof(get(kwargs, :ad, :ForwardDiff)), get(kwargs, :ad, :ForwardDiff)),
            rng, () -> sample(0; QUICK...), sample)
    end

    # One chain from each initial value
    function dhmc_sample_inits(model, t, inits; rng = Random.default_rng(), kwargs...)
        sample(seed; kw...) = run_chains(length(inits), seed) do c, rng
            Support.dhmc_sample(model, t; kwargs..., kw..., nchains = 1, rng, init = inits[c])
        end
        remember((typeof(model), typeof(t), get(kwargs, :ad, :ForwardDiff)), rng, () -> sample(0; QUICK...), sample)
    end

    # Stan's random initial values. A chain that stops with an error is left out, as in the notebook
    function dhmc_sample_stan_inits(model, t; nchains = 4, rng = Random.default_rng(), kwargs...)
        chains(seed; kw...) = fetch.(map(1:nchains) do c
            Threads.@spawn try
                Support.dhmc_sample_stan_inits(model, t; kwargs..., kw..., nchains = 1, rng = Xoshiro(100seed + c)).r
            catch err
                c => first(split(sprint(showerror, err), "\n"))
            end
        end)
        failures = Ref{Any}([])
        sample(seed; kw...) = begin
            rs = chains(seed; kw...)
            failures[] = filter(r -> r isa Pair, rs)
            all(r -> r isa Pair, rs) && error("all chains failed: $rs")
            join_chains(filter(r -> !(r isa Pair), rs))
        end
        quick() = sample(0; QUICK...)
        r = remember((typeof(model), typeof(t), get(kwargs, :ad, :ForwardDiff)), rng, quick, sample)
        (; r, failed = failures[])
    end

    # A log density with its own gradient
    function dhmc_sample_gradient(grad, t; nchains = 4, rng = Random.default_rng(), kwargs...)
        sample(seed; kw...) = run_chains(nchains, seed) do c, rng
            Support.dhmc_sample_gradient(deepcopy(grad), t; kwargs..., kw..., nchains = 1, rng)
        end
        remember((typeof(grad), typeof(t)), rng, () -> sample(0; QUICK...), sample)
    end

    # A sampling function that the notebook itself defines (see `wrap_samplers`). With one chain
    # for each call every chain finds its own initial metric, which the notebook does once
    function own_sample(f, model; nchains = 4, rng = Random.default_rng(), kwargs...)
        sample(seed; kw...) = run_chains((c, rng) -> f(model; kwargs..., kw..., nchains = 1, rng), nchains, seed)
        remember((typeof(f), typeof(model)), rng, () -> sample(0; QUICK...), sample)
    end

    dhmc_sbc_run(model, t, generate, S; kwargs...) =
        Support.dhmc_sbc_run(model, t, generate, min(S, 10); kwargs...)

    function measure(r)
        s = dhmc_summary(r)
        s = DataFrame(name = s.parameters, ess = s.ess, rhat = s.rhat)
        trees = tree_summary(r)
        (; chains = length(r.chains), num_samples = size(first(r.chains).posterior_matrix, 2),
            time_columns(r.elapsed)..., ess_columns(s)...,
            divergent = trees.termination_counts.divergence,
            max_treedepth = trees.termination_counts.max_depth,
            leapfrog_steps = sum(x -> x.steps, reduce(vcat, [ch.tree_statistics for ch in r.chains])))
    end
    elapsed(x) = Support.dhmc_elapsed(x)
    const LABEL = "dhmc"
end

# A fit of the notebook that fails, by an unlucky seed, gets four more tries
function first_fit(run, seed)
    for k in 0:3
        try
            return run(seed + k)
        catch err
            err isa InterruptException && rethrow()
            println("a fit in the notebook failed with seed $(seed + k): ",
                first(replace(sprint(showerror, err), r"\s+" => " "), 300))
        end
    end
    run(seed + 4)
end

# Run a fit of the notebook, and keep what is needed to time it later. The first fit with a type
# of model starts with `quick`, a short run that compiles the code. The seed of the fit comes
# from the notebook's `rng`
function remember(types, rng, quick, run)
    state = copy(Random.default_rng())
    seed = rand(copy(rng), 1000:10^6)
    get!(COMPILED, types) do
        try
            (@timed quick()).compile_time
        catch err          # a short run can fail where the full one does not
            err isa InterruptException && rethrow()
            NaN
        end
    end
    fit = first_fit(run, seed)
    copy!(Random.default_rng(), state)
    FITS[elapsed(fit)] = (; run, compile_s = COMPILED[types])
    push!(IN_ORDER, elapsed(fit))
    fit
end

# --- Stan

function measure_stan(fit)
    t = CmdStan.stan_metadata(fit).timing
    warmup = [x["Warm-up"] for x in t]
    sampling = [x["Sampling"] for x in t]
    s = DataFrame(CmdStan.stan_summary(fit))
    # Only the variables of the `parameters` block, which every sampler has
    pars = CmdStan.parameter_names(fit.model)
    s = s[[any(p -> n == p || startswith(n, p * "["), pars) for n in s.name], :]
    hmc = CmdStan.method_variables(fit)
    depth = something(fit.method.max_depth, 10)
    (; chains = length(t), num_samples = something(fit.method.num_samples, 1000),
        time_columns(warmup .+ sampling)...,
        warmup_max_s = maximum(warmup), sampling_max_s = maximum(sampling),
        ess_columns(DataFrame(name = s.name, ess = s.ESS_bulk, rhat = s.R_hat))...,
        divergent = Int(sum(hmc.divergent__)),
        max_treedepth = count(>=(depth), hmc.treedepth__),
        leapfrog_steps = Int(sum(hmc.n_leapfrog__)))
end

time_stan(name, prog, data, method; kwargs...) = begin
    stan_name = replace(name, r"[^A-Za-z0-9_]" => "_") * "s"
    # A program that the notebook uses for several models is built once
    (; sm, build_s) = get!(PROGRAMS, prog) do
        build_s = @elapsed sm = CmdStan.StanModel(stan_name, prog; cache = false)
        (; sm, build_s)
    end
    push!(BUILDS, (; notebook = NB, model = name, build_s = round(build_s; digits = 2)))
    fit = repeat_runs(k -> CmdStan.stan(sm, method; data, kwargs..., seed = k), measure_stan, name, data)
    (; fit, build_s, model = sm)
end

# The notebook can join four fits of one chain (13.02): time them together, as one fit
function joined_fits(total)
    SAMPLER == "dhmc" || return false
    for i in 1:(length(IN_ORDER) - 3)
        four = IN_ORDER[i:(i + 3)]
        isapprox(sum(four), total; rtol = 1e-9) || continue
        runs = [FITS[x].run for x in four]
        FITS[total] = (; run = seed -> join_chains(fetch.([Threads.@spawn(run(10seed + c)) for (c, run) in enumerate(runs)])),
            compile_s = FITS[four[1]].compile_s)
        return true
    end
    false
end

function time_julia(name, data, post)
    haskey(FITS, elapsed(post)) || joined_fits(elapsed(post)) ||
        error("the draws of $name are not of a fit in the notebook")
    (; run, compile_s) = FITS[elapsed(post)]
    repeat_runs(run, measure, name, data; compile_s = round(compile_s; digits = 2))
end

# A name that the notebook uses again gets a number: "treat_err", "treat_err (2)", ...
const NAMES = Dict{String,Int}()
function unique_name(name)
    n = NAMES[name] = get(NAMES, name, 0) + 1
    n == 1 ? String(name) : "$name ($n)"
end

# Called by the notebook for every model that is compared: time it here
function compare_with_stan(name, prog, data, post; method = CmdStan.Sample(),
        params = Symbol.(names(post)), seed = nothing, sampler = nothing, kwargs...)
    label = name
    name = unique_name(name)
    state = copy(Random.default_rng())
    r = (; fit = nothing, build_s = missing, model = nothing)
    try
        if ismissing(elapsed(post))
            println("$name: not timed, the draws are not from a sampler")
        elseif SAMPLER == "stan"
            r = time_stan(name, prog, data, method; kwargs...)
        else
            time_julia(name, data, post)
        end
    catch err
        err isa InterruptException && rethrow()
        failed(name, 0, err)
    end
    copy!(Random.default_rng(), state)
    save()
    # What the notebook shows. Without a Stan run its draws are compared with themselves
    stan_post = r.fit === nothing ? post : posterior_df(r.fit)
    comparison = insertcols!(compare_posteriors(post, stan_post, params;
        labels = (LABEL, "stan")), 1, :model => label)
    timing = (; :model => String(label), Symbol(LABEL, "_s") => elapsed(post), :stan_s => missing,
        :stan_chains_s => missing, :stan_compile_s => r.build_s)
    (; comparison, timing, r.fit, r.model, dropped_chains = Int[])
end

# --- the notebook

# The notebooks activate their project in ~/.julia/dev; keep the one given by --project
is_activate(ex) = ex isa Expr && ex.head === :call && ex.args[1] == :(Pkg.activate)
strip_activate(ex) = is_activate(ex) ? nothing :
    ex isa Expr ? Expr(ex.head, map(strip_activate, ex.args)...) : ex

# The cells `if compare_stan ... end` hold the Stan comparisons. Their statements run one by one,
# because some use the Stan fit, which only the sampler stan has: such a statement is skipped
statements(ex) = ex isa Expr && ex.head === :block ? reduce(vcat, map(statements, ex.args); init = []) :
    ex isa LineNumberNode ? [] : [ex]
is_comparison(ex) = ex isa Expr && ex.head === :if && ex.args[1] === :compare_stan && length(ex.args) == 2
# Also `x = if compare_stan ... end`
comparison_body(ex) = is_comparison(ex) ? ex.args[2] :
    ex isa Expr && ex.head === :(=) && is_comparison(ex.args[2]) ? Expr(:(=), ex.args[1], ex.args[2].args[2]) : nothing
function run_comparison(body)
    for ex in statements(body)
        try
            Core.eval(Main, REPL.softscope(ex))
        catch err
            err isa InterruptException && rethrow()
            println("statement skipped: ", first(replace(string(ex), r"\s+" => " "), 120), "\n    ",
                first(replace(sprint(showerror, err), r"\s+" => " "), 200))
        end
    end
end
# `park_sample` of the DHMC notebooks 29.02 and 29.03 calls DynamicHMC directly: keep it under
# another name, and let `own_sample` call that
defines_sampler(ex) = ex isa Expr && ex.head === :function && ex.args[1] isa Expr &&
    ex.args[1].head === :call && ex.args[1].args[1] === :park_sample
wrap_samplers(ex) = defines_sampler(ex) ?
    Expr(:block, Expr(:function, Expr(:call, :park_sample_notebook, ex.args[1].args[2:end]...), ex.args[2]),
        :(park_sample(m; kwargs...) = Timing.own_sample(park_sample_notebook, m; kwargs...))) :
    ex isa Expr && ex.head in (:block, :toplevel) ? Expr(ex.head, map(wrap_samplers, ex.args)...) : ex

function prepare(ex)
    SAMPLER == "turing" || (ex = wrap_samplers(ex))
    body = comparison_body(ex)
    body === nothing ? REPL.softscope(strip_activate(ex)) :
        :(Timing.run_comparison($(QuoteNode(strip_activate(body)))))
end

function save()
    mkpath(OUT)
    for (what, rows) in ("runs" => RUNS, "builds" => BUILDS, "failures" => FAILURES)
        isempty(rows) || CSV.write(joinpath(OUT, "$(NB)_$what.csv"), DataFrame(rows))
    end
end

end # module

# The notebook finds these before the ones exported by the support package
const compare_with_stan = Timing.compare_with_stan
@static if ARGS[1] == "turing"
    const turing_sample = Timing.turing_sample
    const turing_sbc_run = Timing.turing_sbc_run
else
    const dhmc_sample = Timing.dhmc_sample
    const dhmc_sample_inits = Timing.dhmc_sample_inits
    const dhmc_sample_stan_inits = Timing.dhmc_sample_stan_inits
    const dhmc_sample_gradient = Timing.dhmc_sample_gradient
    const dhmc_sbc_run = Timing.dhmc_sbc_run
end

# Build and run a small model first, so that the first one of the notebook is like the others
if Timing.SAMPLER == "stan"
    let m = Timing.CmdStan.StanModel("first_build", "parameters { real x; } model { x ~ std_normal(); }"; cache = false)
        Timing.measure_stan(Timing.CmdStan.stan(m, Timing.CmdStan.Sample(); data = (N = 1,), seed = 1))
    end
end

println("===== ", Timing.SAMPLER, "  ", basename(Timing.NOTEBOOK), "  ", Timing.now())
Timing.Random.seed!(1)
include(Timing.prepare, Timing.NOTEBOOK)
let models = length(unique(r.model for r in Timing.RUNS)), n = length(Timing.RUNS)
    if isempty(Timing.FAILURES)
        println("===== done: $models models, $n runs  ", Timing.now())
    else
        println("===== FAILED: $(length(Timing.FAILURES)) failures; $models models, $n runs  ", Timing.now())
        exit(1)
    end
end
