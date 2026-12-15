# The sampler-independent helpers that came from the DynamicHMC notebooks:
# summaries of draws, transforms and quadrature, log densities, posterior checks,
# the HSGP basis and comparing two posteriors.

@testset "helpers shared by the notebooks" begin
    @testset "summaries of draws" begin
        post = DataFrame(mu = randn(Xoshiro(1), 1000), sigma = exp.(randn(Xoshiro(2), 1000)))
        s = post_summary(post, [:mu, :sigma])
        @test s.name == ["mu", "sigma"]
        @test s.Mean ≈ [mean(post.mu), mean(post.sigma)]
        @test names(s) == ["name", "Mean", "StdDev", "5%", "50%", "95%"]
        p2 = add_affine!(DataFrame("z.1" => [1.0, 2.0], "s" => [2.0, 3.0]), "x", "z", 1;
            offset = 1.0, multiplier = "s")
        @test p2[!, "x.1"] == [3.0, 7.0]
    end

    @testset "comparing two posteriors" begin
        a, b = DataFrame(m = randn(Xoshiro(3), 4000)), DataFrame(m = randn(Xoshiro(4), 4000))
        c = compare_posteriors(a, b; labels = ("dhmc", "stan"))
        @test names(c) == ["parameters", "mean_dhmc", "mean_stan", "sd_dhmc", "sd_stan", "z"]
        @test abs(only(c.z)) < 0.1
        @test_throws UndefKeywordError compare_posteriors(a, b)
    end

    @testset "transforms and quadrature" begin
        x = randn(Xoshiro(11), 6)
        a = sum_to_zero(x)
        @test length(a) == 7 && abs(sum(a)) < 1e-12 && sum(abs2, a) ≈ sum(abs2, x)
        g = randn(Xoshiro(12), 7)
        # sum_to_zero is linear, so its adjoint satisfies <g, A x> = <A' g, x>
        @test dot(g, sum_to_zero(x)) ≈ dot(sum_to_zero_adjoint(g), x)
        xh, wh = gauss_hermite(20)
        @test sum(wh) ≈ sqrt(π) && sum(wh .* xh .^ 2) ≈ sqrt(π) / 2
        xl, wl = gauss_legendre(10)
        @test sum(wl) ≈ 2 && sum(wl .* xl .^ 4) ≈ 2 / 5
    end

    @testset "log densities" begin
        yb, eta = [1, 0, 1], [0.3, -1.0, 2.0]
        @test bernoulli_logit_sum(yb, eta) ≈ sum(logpdf.(Bernoulli.(logistic.(eta)), yb))
        lp = log.([0.2, 0.5, 0.9])
        @test bernoulli_log_sum(yb, lp) ≈ sum(logpdf.(Bernoulli.(exp.(lp)), yb))
        @test guessing_lpmf(1, 0.4) ≈ log(0.25 + 0.75 * logistic(0.4))
        @test guessing_lpmf(0, 0.4) ≈ log(0.75 * (1 - logistic(0.4)))
        @test isfinite(guessing_lpmf(0, 800.0))
        yy, mu = [1.0, 2.0, 0.5], [0.5, 1.5, 1.0]
        @test normal_lpdf_sum(yy, mu, 2.0) ≈ sum(logpdf.(Normal.(mu, 2.0), yy)) + 3 * log(2π) / 2
        c = logpdf(TDist(4), 0.0) + 0.0   # the terms that depend on nu only
        @test student_t_lpdf(1.3, 4, 0.5, 2.0) ≈ logpdf(TDist(4), (1.3 - 0.5) / 2.0) - log(2.0) - c
        @test normal_interval_lpdf(-1.0, 1.0, 0.0, 1.0) ≈ log(cdf(Normal(), 1) - cdf(Normal(), -1))
        @test normal_interval_lpdf(30.0, 31.0, 0.0, 1.0) ≈ logccdf(Normal(), 30) atol = 1e-6
    end

    @testset "posterior checks and HSGP basis" begin
        x = randn(Xoshiro(14), 10_000)
        lo, hi = spin(x)
        @test hi - lo < quantile(x, 0.975) - quantile(x, 0.025) + 0.05 && isapprox(lo, -1.96; atol = 0.1)
        @test first(spin(rand(Xoshiro(15), Exponential(1), 1000); lower = 0.0)) == 0.0
        @test pav([1, 0, 1, 0, 0, 1]) ≈ [0.4, 0.4, 0.4, 0.4, 0.4, 1.0]
        @test issorted(pav(rand(Xoshiro(16), 50)))
        yrep = [0 1; 1 1; 2 1; 0 3]
        pit = pit_discrete(yrep, [1, 1], fill(0.25, 4, 2); rng = Xoshiro(1))
        @test 0.5 <= pit[1] <= 0.75 && 0 <= pit[2] <= 0.75
        P = PHI(5, 2.0, range(-2, 2; length = 4000))     # orthonormal on [-L, L]
        @test size(P) == (4000, 5)
        @test (P' * P) .* (4 / 4000) ≈ I(5) atol = 0.01
        @test size(PHI_periodic(3, 2π, [0.0, 0.5])) == (2, 6)
        @test length(diagSPD_EQ(1.0, 0.5, 2.0, 5)) == 5 && issorted(diagSPD_EQ(1.0, 0.5, 2.0, 5); rev = true)
    end

    @testset "draws_matrix of a table of draws" begin
        post = DataFrame(a = 1.0:8.0)
        @test draws_matrix(post, :a; nchains = 2) == [1.0 5.0; 2.0 6.0; 3.0 7.0; 4.0 8.0]
    end
end
