module CmdStanExt

# The parts of BayesianWorkflow that need CmdStan.jl, loaded with `using CmdStan`:
# reading CmdStan.jl results, comparing a DynamicHMC or Turing translation with Stan
# (`compare_with_stan`) and simulation-based calibration checking (`sbc_run`).

using BayesianWorkflow
import BayesianWorkflow: posterior_df, fit_summary, distr, loglik,
    stanc_warnings, draws_matrix, incomplete_chains, compare_with_stan, cmdstan_info, sbc_run
using BayesianWorkflow: draws_sampler, sbc_rows
using BayesianWorkflow.DataFrames
using BayesianWorkflow.Distributions: Normal, MvNormal
using CmdStan

"""
    posterior_df(fit::StanResult) -> DataFrame
    posterior_df(q::QuapResult) -> DataFrame

The draws as a `DataFrame` with one column per program variable element
(`"mu"`, `"b.1"`, …), chains stacked: `DataFrame(fit)` without the `chain`,
`draw` and `__` columns. This is what v10's `read_samples(m, :dataframe)`
returned.

Chains with fewer draws than asked for (a chain that stopped early, or failed
in a run with `throw_on_error = false`) are left out, with a warning; with
complete chains this is `DataFrame(fit)` as it is.

For a `QuapResult` these are the draws of the quadratic approximation
(CmdStan's Laplace draws at the mode); v10's `sample(qm)`.

### Example
```julia
fit = stan(m, Sample(); data)
post = posterior_df(fit)
model_summary(post, [:a, :b, :sigma])
```
"""
function posterior_df(fit::StanResult)
    df = chains_df(fit)
    select!(df, Not(Cols(:chain, :draw, r"__$")))
end

# The chains of a Sample run that have all their draws, and the number of
# draws of every chain. A chain can stop early (fewer draws) or fail (none);
# CmdStan.jl's readers then refuse the whole result, so `chains_df` reads the
# complete chains only.
function complete_chains(fit::StanResult)
    csvs = CmdStan.stan_csvs(fit)
    n = [length(CmdStan.draw_rows(fit, c)) for c in csvs]
    fit.method isa Sample || return collect(eachindex(csvs)), n
    expected = maximum(cld(get(c.config, "sample.num_samples", 0), get(c.config, "sample.thin", 1))
        for c in csvs)
    expected > 0 || (expected = maximum(n))
    findall(==(expected), n), n
end

function incomplete_chains(fit::StanResult)
    keep, n = complete_chains(fit)
    setdiff(eachindex(n), keep)
end

# DataFrame(fit), with the `chain` and `draw` columns, of the complete chains
# only; warns when chains are left out.
function chains_df(fit::StanResult)
    keep, n = complete_chains(fit)
    length(keep) == length(n) && return DataFrame(fit)
    isempty(keep) && error("`$(fit.model.name)`: no Stan chain is complete (draws per chain: $n)")
    @warn "`$(fit.model.name)`: using Stan chains $keep only; draws per chain: $n"
    csvs = CmdStan.stan_csvs(fit)
    blocks = [csvs[i].data[CmdStan.draw_rows(fit, csvs[i]), :] for i in keep]
    df = DataFrame(reduce(vcat, blocks), CmdStan.column_names(fit))
    insertcols!(df, 1, :chain => reduce(vcat, [fill(i, size(b, 1)) for (i, b) in zip(keep, blocks)]),
        :draw => reduce(vcat, [1:size(b, 1) for b in blocks]))
end
posterior_df(q::QuapResult) = posterior_df(q.laplace)

function fit_summary(fit::StanResult, pars = nothing; kwargs...)
    df = DataFrame(stan_summary(fit; kwargs...))
    isnothing(pars) && return df
    want = string.(pars)
    keep = [any(p -> n == p || startswith(n, p * "["), want) for n in df.name]
    df[keep, :]
end

"""
    distr(q::QuapResult)

The quadratic approximation as a Distributions.jl distribution: `Normal`
for a model with one parameter, otherwise `MvNormal` over `q.names`
(in that order). Replaces v10's `qm.distr`.

### Example
```julia
q = quap(m; data, init)
lines!(x, pdf.(distr(q), x))
```
"""
function distr(q::QuapResult)
    length(q.mode) == 1 && return Normal(q.mode[1], sqrt(q.vcov[1, 1]))
    MvNormal(q.mode, (q.vcov + q.vcov') / 2)
end

function stanc_warnings(source::AbstractString; pedantic::Bool = true)
    dir = mktempdir()
    file = joinpath(dir, "model.stan")
    write(file, source)
    stanc = joinpath(cmdstan_home(), "bin", "stanc")
    flags = pedantic ? ["--warn-pedantic"] : String[]
    err = IOBuffer()
    cmd = `$stanc $flags $file --o $(joinpath(dir, "model.hpp"))`
    ok = success(pipeline(ignorestatus(cmd); stdout = devnull, stderr = err))
    msg = replace(String(take!(err)), file => "model.stan")
    ok || error("stanc could not compile the program:\n" * msg)
    msg
end
stanc_warnings(m::StanModel; kwargs...) = stanc_warnings(m.source; kwargs...)

# The draws of one variable element of a fit, iterations × chains (see `draws_matrix`)
function draws_matrix(fit::StanResult, name)
    df = chains_df(fit)
    chains = sort(unique(df.chain))
    reduce(hcat, [Float64.(df[df.chain .== c, string(name)]) for c in chains])
end

# Pointwise log likelihood of a fit, from its `log_lik` columns (see `loglik`)
loglik(fit::Union{StanResult, QuapResult}) = Matrix(select(posterior_df(fit), r"^log_lik"))

# Run the Stan version of a model next to its DynamicHMC or Turing translation
function compare_with_stan(name::AbstractString, prog::AbstractString, data, post::DataFrame; kwargs...)
    stan_name = replace(name, r"[^A-Za-z0-9_]" => "_") * "s"
    compile_s = @elapsed sm = StanModel(stan_name, prog)
    compare_with_stan(name, sm, data, post; compile_s, kwargs...)
end

function compare_with_stan(name::AbstractString, sm::StanModel, data, post::DataFrame;
        sampler = nothing, method = Sample(), params = Symbol.(names(post)), compile_s = 0.0,
        kwargs...)
    label = isnothing(sampler) ? draws_sampler(post) : string(sampler)
    label in ("dhmc", "turing") ||
        throw(ArgumentError("`sampler` must be \"dhmc\" or \"turing\", not \"$label\""))
    elapsed = label == "dhmc" ? dhmc_elapsed(post) : turing_elapsed(post)
    stan_s = @elapsed fit = stan(sm, method; data, kwargs...)
    comparison = insertcols!(compare_posteriors(post, posterior_df(fit), params;
        labels = (label, "stan")), 1, :model => name)
    chains_s = sum(t -> get(t, "Total", get(t, "Warm-up", 0.0) + get(t, "Sampling", 0.0)),
        stan_metadata(fit).timing; init = 0.0)
    timing = (; :model => String(name), Symbol(label, "_s") => elapsed, :stan_s => stan_s,
        :stan_chains_s => chains_s, :stan_compile_s => compile_s)
    (; comparison, timing, fit, model = sm, dropped_chains = incomplete_chains(fit))
end

function cmdstan_info()
    home = try cmdstan_home() catch; nothing end
    (bayesianworkflow = pkgversion(BayesianWorkflow),
     cmdstan_jl = pkgversion(CmdStan),
     cmdstan_home = home,
     cmdstan_version = isnothing(home) ? nothing : cmdstan_version(home))
end

# Simulation-based calibration checking (see `sbc_run`)
function sbc_run(model::StanModel, generate, S::Integer; vars, M::Integer=100, sampler=Sample(),
        seed::Integer=1, ntasks::Integer=1, cleanup::Bool=true, kwargs...)
    rng = Random.Xoshiro(seed)
    sims = [generate(rng) for _ in 1:S]
    results = asyncmap(1:S; ntasks) do s
        truth, data = sims[s]
        fit = stan(model, sampler; data, seed=seed + s, throw_on_error=false, kwargs...)
        df = try
            DataFrame(fit)
        catch
            DataFrame()
        end
        cleanup && _remove_run_files(fit)
        nrow(df) == 0 && return NamedTuple[]
        div = hasproperty(df, :divergent__) ? sum(df.divergent__) : 0
        chains = hasproperty(df, :chain) ? sort(unique(df.chain)) : [1]
        chain_matrix(v) = hasproperty(df, :chain) ?
            reduce(hcat, [Float64.(df[df.chain .== c, string(v)]) for c in chains]) :
            reshape(Float64.(df[!, string(v)]), :, 1)
        mr = maximum(v -> rhat(chain_matrix(v)), vars)
        sbc_rows(s, truth, df, vars; M, seed, divergent = div, max_rhat = mr)
    end
    DataFrame(reduce(vcat, results; init=NamedTuple[]))
end

# Delete the files a finished run left in the model's directory.
function _remove_run_files(fit)
    hasproperty(fit, :output_files) || return
    files = String[fit.output_files; fit.log_files; fit.init_files; fit.diagnostic_files; fit.profile_files]
    fit.data_file === nothing || push!(files, fit.data_file)
    foreach(f -> rm(f; force=true), files)
end

end # module
