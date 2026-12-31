# The parts of BayesianWorkflow that need CmdStan.jl, loaded with `using CmdStan`: stanc's
# warnings, `draws_matrix` and simulation-based calibration checking (`sbc_run`). Reading
# CmdStan.jl results and comparing with Stan are in StatBookSuiteTools.jl.

module CmdStanExt

using BayesianWorkflow
import BayesianWorkflow: stanc_warnings, draws_matrix, sbc_run
using BayesianWorkflow: sbc_rows
using BayesianWorkflow.StatBookSuiteTools: chains_df
using BayesianWorkflow.DataFrames
using CmdStan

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
