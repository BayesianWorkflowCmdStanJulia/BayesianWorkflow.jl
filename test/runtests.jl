using BayesianWorkflow
using Test

# Before a sampler is loaded, an error says which package to load
@testset "Without the samplers" begin
    hint(f, args...) = try
        f(args...)
    catch e
        sprint(showerror, e)
    end
    @test Base.get_extension(BayesianWorkflow, :CmdStanExt) === nothing
    @test Base.get_extension(BayesianWorkflow, :DynamicHMCExt) === nothing
    @test Base.get_extension(BayesianWorkflow, :TuringExt) === nothing
    @test occursin("using CmdStan", hint(compare_with_stan, "m", "", nothing, DataFrame()))
    @test occursin("using CmdStan", hint(cmdstan_info))
    @test occursin("using CmdStan", hint(fit_summary, nothing))
    @test occursin("using CmdStan", hint(stanc_warnings, "parameters { real mu; } model { }"))
    @test occursin("using CmdStan", hint(sbc_run, nothing, identity, 1))
    @test occursin("using DynamicHMC", hint(dhmc_sample, identity, nothing))
    @test occursin("using DynamicHMC", hint(OrderedVector, 2))
    @test occursin("using DynamicHMC", hint(dhmc_quap, identity, nothing))
    @test occursin("using DynamicHMC", hint(pathfinder, identity, nothing))
    @test occursin("using Turing; using MCMCChains: Chains", hint(turing_sample, nothing))
    @test occursin("using Turing; using MCMCChains: Chains", hint(turing_quap, nothing))
    @test isfile(bw_datadir("bioassay", "bioassay.csv"))
    # The sampler of a table of draws
    post = DataFrame(a = [1.0, 2.0])
    @test_throws "sampler" BayesianWorkflow.draws_sampler(post)
    metadata!(post, "turing_elapsed", 1.0; style = :note)
    @test BayesianWorkflow.draws_sampler(post) == "turing"
end

using CmdStan

@testset "BayesianWorkflow" begin
    @test Base.get_extension(BayesianWorkflow, :CmdStanExt) !== nothing
    include(joinpath(@__DIR__, "test_general.jl"))
    include(joinpath(@__DIR__, "test_comparison.jl"))
    include(joinpath(@__DIR__, "test_loo.jl"))
    include(joinpath(@__DIR__, "test_diagnostics.jl"))
    include(joinpath(@__DIR__, "test_sbc.jl"))
    include(joinpath(@__DIR__, "test_helpers.jl"))
    include(joinpath(@__DIR__, "test_makie.jl"))
    include(joinpath(@__DIR__, "test_cmdstan.jl"))
    include(joinpath(@__DIR__, "test_dhmc.jl"))
    include(joinpath(@__DIR__, "test_turing.jl"))
end
