using CairoMakie

@testset "Makie extension" begin
    @test Base.get_extension(BayesianWorkflow, :MakieExt) !== nothing

    Random.seed!(1)
    df = DataFrame(a = randn(4000), b = randn(4000))   # 4 chains of 1000 draws

    f = trankplot(df, "a")
    @test f isa Figure
    ax = only(filter(x -> x isa Axis, f.content))
    @test length(ax.scene.plots) == 4 * 81

    @test plot_chains(df, [:a, :b]) isa Figure

    sbc = DataFrame(variable = repeat(["a", "b"]; inner = 200), rank = rand(0:99, 400))
    @test sbc_plot(sbc; M = 99) isa Figure
    @test sbc_plot(sbc; M = 99, kind = :hist) isa Figure
    f = Figure()
    @test pit_ecdf!(Axis(f[1, 1]), rand(Xoshiro(1), 200)) isa Bool
    @test pit_ecdf!(Axis(f[1, 2]), rand(Xoshiro(1), 200); difference = true) isa Bool
    @test reliability_diagram!(Axis(f[2, 1]), rand(Xoshiro(2), 100), rand(Xoshiro(3), 100) .< 0.5; nsim = 50) isa Axis
    @test rootogram!(Axis(f[2, 2]), rand(Xoshiro(4), 0:5, 20, 30), rand(Xoshiro(5), 0:5, 30); maxy = 8) isa Axis
    post_ps = DataFrame(a = randn(Xoshiro(6), 1000), lprior = randn(Xoshiro(7), 1000), log_lik = randn(Xoshiro(8), 1000))
    @test powerscale_dens(post_ps, ["a"]) isa Figure
end

