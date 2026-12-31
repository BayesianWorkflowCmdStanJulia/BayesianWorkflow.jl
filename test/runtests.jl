using BayesianWorkflow
using BayesianWorkflow: StatBookSuiteTools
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
end

using CmdStan

@testset "BayesianWorkflow" begin
    @test Base.get_extension(BayesianWorkflow, :CmdStanExt) !== nothing
    include(joinpath(@__DIR__, "test_general.jl"))

    # What the notebooks use is exported here, and is the function of StatBookSuiteTools.jl,
    # which has the tests of these functions
    @testset "shared functions" begin
        for f in (:posterior_df, :fit_summary, :distr, :model_summary, :hpdi, :link, :simulate,
                :lppd, :psisloo, :waic, :loglik, :pointwise_loglik, :Regression, :dhmc_sample,
                :dhmc_quap, :turing_sample, :turing_quap, :quap_summary, :compare_with_stan,
                :trankplot, :notebook_layout)
            @test Base.isexported(BayesianWorkflow, f)
            @test getproperty(BayesianWorkflow, f) === getproperty(StatBookSuiteTools, f)
        end
        # Notebooks of chapters 26, 27 and 29 call these two as BayesianWorkflow.flat_names etc.
        θ = (a = 1.0, b = [2.0, 3.0])
        @test BayesianWorkflow.flat_names(θ) == ["a", "b.1", "b.2"]
        @test BayesianWorkflow.flat_values(θ) == [1.0, 2.0, 3.0]
    end

    include(joinpath(@__DIR__, "test_loo.jl"))
    include(joinpath(@__DIR__, "test_diagnostics.jl"))
    include(joinpath(@__DIR__, "test_sbc.jl"))
    include(joinpath(@__DIR__, "test_helpers.jl"))
    include(joinpath(@__DIR__, "test_makie.jl"))
    include(joinpath(@__DIR__, "test_cmdstan.jl"))
    include(joinpath(@__DIR__, "test_dhmc.jl"))
    include(joinpath(@__DIR__, "test_turing.jl"))
end
