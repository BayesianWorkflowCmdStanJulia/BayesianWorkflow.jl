using BayesianWorkflow
using Test

# Before CmdStan.jl is loaded: the package works without it
@testset "Without CmdStan.jl" begin
    @test Base.get_extension(BayesianWorkflow, :CmdStanExt) === nothing
    @test !isdefined(@__MODULE__, :StanModel)
    err = try
        fit_summary(nothing)
    catch e
        e
    end
    @test err isa MethodError
    @test occursin("using CmdStan", sprint(showerror, err))
    @test_throws MethodError stanc_warnings("parameters { real mu; } model { }")
    @test isfile(bw_datadir("bioassay", "bioassay.csv"))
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
end
