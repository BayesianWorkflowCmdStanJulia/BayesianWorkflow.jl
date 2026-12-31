# The Turing extension, loaded as in a Turing notebook
module TuringTests

using BayesianWorkflow, Turing, Test
using MCMCChains: Chains
using CmdStan: CmdStan, StanModel     # for compare_with_stan

@test Base.get_extension(BayesianWorkflow, :TuringExt) !== nothing

# A test model, the same as the Stan program of "Same posterior as Stan" below
@model function test_model(y)
    mu ~ Normal(0, 5)
    sigma ~ Exponential(1)
    b ~ filldist(Normal(0, 1), 2)
    for i in eachindex(y)
        y[i] ~ Normal(mu, sigma)
    end
end

@testset "Turing.jl helpers" begin
    Random.seed!(1)
    y = randn(50) .+ 3
    m = test_model(y)
    chn = turing_sample(m; ndraws = 500, nchains = 2, rng = Xoshiro(1))

    post = posterior_df(chn)
    @test names(post) == ["mu", "sigma", "b.1", "b.2"]
    @test nrow(post) == 1000
    @test mean(post.mu) ≈ 3 atol = 0.5
    @test all(post.sigma .> 0)
    # chains stacked, in order
    @test post.mu[501:1000] == vec(chn[:mu].data[:, 2])

    # elapsed time, kept with the draws
    @test turing_elapsed(chn) > 0
    @test turing_elapsed(post) == turing_elapsed(chn)
    @test turing_elapsed(post[:, ["mu", "sigma"]]) == turing_elapsed(chn)
    @test ismissing(turing_elapsed(DataFrame(mu = [1.0])))

    s = turing_summary(chn)
    @test s.parameters == names(post)
    @test all(s.rhat .< 1.05)
    ss = sampler_summary(chn)
    @test nrow(ss) == 2 && all(0 .< ss.acceptance_rate .<= 1)
    @test size(draws_array(chn)) == (500, 2, 4)

    # divergences, and the convergence summary of the CmdStan notebooks
    @test divergences(chn) == count(divergent_draws(chn)) == sum(ss.divergences)
    @test length(divergent_draws(chn)) == 1000
    @test treedepth_hits(chn) == 0 && treedepth_hits(chn; max_depth = 1) == 1000
    d = diagnostics(chn, ["mu", "b.2"])
    @test d.mean == [mean(post.mu), mean(post[!, "b.2"])] && all(d.rhat .< 1.05)
    @test d.divergent[1] == divergences(chn)
    @test diagnostics(post, [:mu]; nchains = 2).ess_bulk == d.ess_bulk[1:1]

    # the draws as NamedTuples, with vectors and matrices for the elements
    θs = draws_nt(chn)
    @test length(θs) == 1000 && θs[7] == (mu = post.mu[7], sigma = post.sigma[7], b = [post[7, "b.1"], post[7, "b.2"]])
    L2 = draws_nt(DataFrame("L.1.1" => [1.0, 1.0], "L.2.1" => [0.3, 0.4], "L.2.2" => [0.9, 0.8]))
    @test L2[2].L == [1.0 0.0; 0.4 0.8]

    # starting values: one for all chains, one per chain, Stan's uniform ones
    θ0 = (mu = 3.0, sigma = 1.0, b = [0.0, 0.0])
    for init in (θ0, [θ0, merge(θ0, (mu = 2.0,))], InitFromUniform(-0.1, 0.1))
        c = turing_sample(m; ndraws = 100, nchains = 2, rng = Xoshiro(2), init)
        @test mean(posterior_df(c).mu) ≈ 3 atol = 0.5
    end

    # simulation-based calibration checking
    gen(rng) = (mu = 5randn(rng); (truth = (; mu), data = mu .+ randn(rng, 10)))
    @model function sbc_model(y)
        mu ~ Normal(0, 5)
        for i in eachindex(y)
            y[i] ~ Normal(mu, 1)
        end
    end
    sbc = turing_sbc_run(sbc_model, gen, 5; vars = [:mu], ndraws = 200, nchains = 2)
    @test nrow(sbc) == 5 && all(0 .<= sbc.rank .<= 100) && cor(sbc.truth, sbc.mean) > 0.9

    # draws of one parameter element, iterations × chains, for the diagnostics
    dm = draws_matrix(chn, "b.2")
    @test size(dm) == (500, 2) && dm[:, 1] == post[1:500, "b.2"]
    @test draws_matrix(chn, "b[2]") == dm
    @test draws_matrix(post, "b.2"; nchains = 2) == dm
    @test_throws ArgumentError draws_matrix(chn, "nothere")
    @test rhat(draws_matrix(chn, :mu)) < 1.05
    @test ess_bulk(draws_matrix(chn, :mu)) > 100

    @testset "pointwise_loglik" begin
        ll = pointwise_loglik(m, chn)
        @test size(ll) == (1000, 50)
        @test ll[:, 7] ≈ logpdf.(Normal.(post.mu, post.sigma), y[7])
        @test isfinite(first(psisloo(ll)))
    end

    @testset "turing_quap" begin
        # A regression of the Kilpisjärvi summer temperatures on the year, with flat
        # priors: the mode of a and b is the least squares fit, and sigma the maximum
        # likelihood estimate
        kilpis = CSV.read(bw_datadir("kilpisjarvi", "kilpisjarvi-summer-temp.csv"), DataFrame;
            delim = ';')
        xh, yh = kilpis.year .- 1980.0, Float64.(kilpis[!, "temp.summer"])
        X = [ones(length(xh)) xh]
        β = X \ yh
        σ_ml = sqrt(sum(abs2, yh .- X * β) / length(yh))
        @model function m_kilpis(x, y)
            a ~ Flat()
            b ~ Flat()
            sigma ~ FlatPos(0.0)
            for i in eachindex(y)
                y[i] ~ Normal(a + b * x[i], sigma)
            end
        end
        q = turing_quap(m_kilpis(xh, yh); init = (a = 9.0, b = 0.0, sigma = 1.0))
        @test q.converged
        @test q.names == ["a", "b", "sigma"]
        @test q.mode ≈ [β; σ_ml] rtol = 1e-3
        @test distr(q) isa MvNormal
        @test quap_summary(q).parameters == ["a", "b", "sigma"]
        @test occursin("Quadratic approximation", sprint(show, MIME"text/plain"(), q))
    end

    if haskey(ENV, "CMDSTAN")
        @testset "Same posterior as Stan" begin
            stan_model = "
            data { int N; vector[N] y; }
            parameters { real mu; real<lower=0> sigma; vector[2] b; }
            model { mu ~ normal(0, 5); sigma ~ exponential(1); b ~ normal(0, 1);
                    y ~ normal(mu, sigma); }"
            post2 = posterior_df(turing_sample(m; rng = Xoshiro(2)))
            res = compare_with_stan("m.test", stan_model, (N = 50, y = y), post2; seed = 1)
            @test res.comparison.model == fill("m.test", 4)
            @test all(abs.(res.comparison.z) .< 0.15)
            @test res.timing.model == "m.test"
            @test res.model isa StanModel
            @test res.timing.turing_s == turing_elapsed(post2)
            @test isempty(res.dropped_chains)
            @test "mean_turing" in names(res.comparison) && "mean_stan" in names(res.comparison)
            @test res.timing.stan_s > 0 && res.timing.stan_chains_s > 0 && res.timing.stan_compile_s >= 0
        end
    end
end

end # module
