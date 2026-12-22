@testset "diagnostics" begin
    rng = Xoshiro(1)
    x = randn(rng, 1000, 4)
    @test isapprox(rhat(x), 1; atol = 0.01)
    @test 3000 < ess_bulk(x) < 5000
    @test 3000 < ess_tail(x) < 5000
    @test isapprox(mcse_mean(x), 1 / sqrt(4000); rtol = 0.2)
    @test 0.02 < mcse_quantile(x, 0.05) < 0.08
    y = zeros(1000, 4)
    for j in 1:4, t in 2:1000
        y[t, j] = 0.9y[t - 1, j] + randn(rng)
    end
    @test 100 < ess_bulk(y) < 350
    z = hcat(randn(rng, 1000), randn(rng, 1000) .+ 1)
    @test rhat(z) > 1.1
    s = draws_summary(x)
    @test s.q_lo < 0 < s.q_hi
end

@testset "nested R-hat" begin
    # Chain means 2, 4, 6, 8 and variances 2, so by hand:
    x = [1 3 5 7; 3 5 7 9]
    @test rhat_nested(x, [1, 1, 2, 2]) ≈ sqrt(1 + 8 / (2 + 2))
    @test rhat_nested(x, [1, 2, 1, 2]) ≈ sqrt(1 + 2 / (2 + 8))
    @test rhat_nested(x, ["a", "a", "b", "b"]) ≈ sqrt(3)
    @test rhat_nested(x, 1:4) ≈ sqrt(1 + (20 / 3) / 2)               # one chain per superchain
    @test rhat_nested([2 4 6 8], [1, 1, 2, 2]) ≈ sqrt(1 + 8 / 2)     # one draw per chain
    @test isnan(rhat_nested(x, [1, 1, 1, 1]))
    @test isnan(rhat_nested([1.0 NaN; 2.0 3.0], [1, 2]))
    @test isnan(rhat_nested(ones(10, 4), [1, 1, 2, 2]))
    @test_throws ArgumentError rhat_nested(x, [1, 2])
    @test_throws ArgumentError rhat_nested(x, [1, 1, 1, 2])

    rng = Xoshiro(2)
    ids = repeat(1:4; inner = 4)
    y = randn(rng, 500, 16)
    @test 1 <= rhat_nested(y, ids) < 1.01
    @test rhat_nested(y .+ ids', ids) > 1.3
end

@testset "R*" begin
    rng = Xoshiro(3)
    x = randn(rng, 1000, 4, 3)
    @test isapprox(rstar(x; rng), 1; atol = 0.25)
    @test isapprox(rstar(x; split = false, rng), 1; atol = 0.2)
    @test isapprox(rstar(x[:, :, 1]; rng), 1; atol = 0.25)

    # One chain shifted in one variable
    y = copy(x)
    y[:, 4, 2] .+= 3
    @test rstar(y; rng) > 1.5
    @test rstar(y; split = false, rng) > 1.5
    # All chains far apart: every draw is recognized
    @test rstar(x .+ 20 .* (1:4)'; split = false, rng) ≈ 4 atol = 0.01
    # The same marginal distributions, but one chain has correlated variables
    z = randn(rng, 1000, 2, 2)
    z[:, 2, 2] = 0.95z[:, 2, 1] + sqrt(1 - 0.95^2) * z[:, 2, 2]
    @test rhat(z[:, :, 2]) < 1.02
    @test rstar(z; split = false, rng) > 1.3
    # A trend within the chains is seen only when they are split
    t = randn(rng, 1000, 2) .+ range(-3, 3; length = 1000)
    @test rstar(t; rng) > 1.5
    @test rstar(t; split = false, rng) < 1.3

    u = rstar(x; uncertainty = true, nsimulations = 200, rng)
    @test length(u) == 200
    @test isapprox(mean(u), 1; atol = 0.1)
    @test mean(rstar(y; uncertainty = true, rng)) > 1.3

    @test rstar(y; rng = Xoshiro(4)) == rstar([y[:, :, v] for v in 1:3]; rng = Xoshiro(4))
    @test isnan(rstar([1.0 NaN; 2.0 3.0]))
    @test_throws DimensionMismatch rstar([ones(10, 2), ones(9, 2)])
    @test_throws ArgumentError rstar(x; training_proportion = 1)
    @test_throws ArgumentError rstar(x; uncertainty = true, nsimulations = 0)
end
