@testset "lppd" begin
    df = DataFrame(:mu => [0.0, 1.0])
    @test lppd(df, (r, x) -> Normal(r.mu + x, 1.0), 0:3, 3:-1:0) ≈
        [-3.5331959794720684, -1.1380087295845114, -1.9106724357818656, -6.082335295491998]
end

@testset "sample rows of a DataFrame" begin
    df = DataFrame(a = 1:10, b = 11:20)
    s = sample(df, 25)
    @test s isa DataFrame
    @test nrow(s) == 25
    @test all(s.b .== s.a .+ 10)          # rows stay intact
    s = sample(Random.Xoshiro(1), df, 10; replace=false, ordered=true)
    @test s.a == 1:10
    @test sample(Random.Xoshiro(2), df, 5) == sample(Random.Xoshiro(2), df, 5)
end

@testset "logistic" begin
    @test logistic(0.0) == 0.5
end

@testset "psisloo and waic" begin
    # Normal model with known sd: compare with exact leave-one-out
    rng = Random.Xoshiro(7)
    y = randn(rng, 20)
    n = length(y)
    mu = mean(y) .+ randn(rng, 4000) ./ sqrt(n)
    ll = [logpdf(Normal(m, 1), yi) for m in mu, yi in y]
    exact = [logpdf(Normal((sum(y) - yi) / (n - 1), sqrt(1 + 1 / (n - 1))), yi) for yi in y]

    loo, loos, ks = psisloo(ll)
    @test loos ≈ exact atol = 0.03
    @test loo ≈ sum(loos)
    @test length(ks) == n
    @test psisloo(collect(ll')')[2] ≈ loos     # also accepts an adjoint

    w = waic(ll)
    @test w.WAIC ≈ -2loo atol = 0.1
    @test w.WAIC ≈ -2 * (w.lppd - w.penalty)
    @test sum(waic(ll; pointwise = true).WAIC) ≈ w.WAIC

    @test var2([1, 2, 3]) ≈ 2 / 3
    @test pk_qualify([0.1, 0.5, 0.6, 0.7, 0.9, 1.0, 1.1, Inf, NaN]) ==
        (good = 2, ok = 2, bad = 2, very_bad = 3)
end

