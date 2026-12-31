# The DynamicHMC extension, loaded as in a DynamicHMC notebook
module DHMCTests

using BayesianWorkflow, DynamicHMC, TransformVariables, Test
using CmdStan     # for compare_with_stan
# for the hand-written gradient; dependencies of BayesianWorkflow.jl
const DHMCExt = Base.get_extension(BayesianWorkflow, :DynamicHMCExt)
using .DHMCExt: ForwardDiff, LogDensityProblems, TransformedLogDensity

@test DHMCExt !== nothing

# The same model as in test_cmdstan.jl, written for DynamicHMC.jl
struct TestModel
    y::Vector{Float64}
end

loglik_terms(m::TestModel, θ) = [logpdf(Normal(θ.mu, θ.sigma), y) for y in m.y]
(m::TestModel)(θ) = logpdf(Normal(0, 5), θ.mu) + logpdf(Exponential(1), θ.sigma) +
    sum(x -> logpdf(Normal(0, 1), x), θ.b) + sum(loglik_terms(m, θ))

@testset "DynamicHMC.jl helpers" begin
    Random.seed!(1)
    m = TestModel(randn(50) .+ 3)
    t = as((mu = asℝ, sigma = asℝ₊, b = as(Vector, 2)))
    r = dhmc_sample(m, t; ndraws = 500, nchains = 2, rng = Xoshiro(1))

    post = posterior_df(r)
    @test names(post) == ["mu", "sigma", "b.1", "b.2"]
    @test nrow(post) == 1000
    @test mean(post.mu) ≈ 3 atol = 0.5
    @test all(post.sigma .> 0)

    # elapsed time per chain, kept with the draws
    @test length(r.elapsed) == 2 && all(r.elapsed .> 0)
    @test dhmc_elapsed(r) == sum(r.elapsed)
    @test dhmc_elapsed(post) == dhmc_elapsed(r)
    @test dhmc_elapsed(post[:, ["mu", "sigma"]]) == dhmc_elapsed(r)
    @test ismissing(dhmc_elapsed(DataFrame(mu = [1.0])))

    # draws of one parameter element, iterations × chains, for the diagnostics
    dm = draws_matrix(r, "b.2")
    @test size(dm) == (500, 2)
    @test vec(dm) == post[!, "b.2"]
    @test rhat(dm) < 1.05 && ess_bulk(dm) > 100
    @test_throws ArgumentError draws_matrix(r, "nothere")

    s = dhmc_summary(r)
    @test s.parameters == names(post)
    @test all(s.rhat .< 1.05)
    @test occursin("acceptance rate", sprint(show, tree_summary(r)))

    @testset "pointwise_loglik" begin
        ll = pointwise_loglik(θ -> loglik_terms(m, θ), r)
        @test size(ll) == (1000, 50)
        @test ll[:, 7] ≈ logpdf.(Normal.(post.mu, post.sigma), m.y[7])
        @test isfinite(first(psisloo(ll)))
    end

    @testset "dhmc_quap" begin
        # The Kilpisjärvi summer temperature regression with flat priors: the mode of
        # a and b is the least squares fit, and sigma the maximum likelihood estimate
        kilpis = CSV.read(bw_datadir("kilpisjarvi", "kilpisjarvi-summer-temp.csv"), DataFrame; delim = ';')
        xh, yh = kilpis.year .- 1952.0, kilpis[!, "temp.summer"]
        X = [ones(length(xh)) xh]
        β = X \ yh
        σ_ml = sqrt(sum(abs2, yh .- X * β) / length(yh))
        m_kilpis(θ) = sum(logpdf(Normal(θ.a + θ.b * xh[i], θ.sigma), yh[i]) for i in eachindex(yh))
        q = dhmc_quap(m_kilpis, as((a = asℝ, b = asℝ, sigma = asℝ₊)); init = (a = 9.0, b = 0.0, sigma = 1.0))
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
            post2 = posterior_df(dhmc_sample(m, t; rng = Xoshiro(2)))
            res = compare_with_stan("m.test", stan_model, (N = 50, y = m.y), post2; seed = 1)
            @test res.comparison.model == fill("m.test", 4)
            @test all(abs.(res.comparison.z) .< 0.15)
            @test res.timing.model == "m.test"
            @test res.model isa StanModel
            @test res.timing.dhmc_s == dhmc_elapsed(post2)
            @test res.timing.stan_s > 0 && res.timing.stan_chains_s > 0 && res.timing.stan_compile_s >= 0
        end
    end
end

# The DynamicHMC helpers moved from the notebooks: diagnostics, sampling variants,
# approximations and SBC.

struct NormalMean
    y::Vector{Float64}
end
(m::NormalMean)(θ) = sum(logpdf.(Normal(θ.mu, θ.sigma), m.y)) + logpdf(Normal(0, 10), θ.mu) +
    logpdf(Exponential(1), θ.sigma)

@testset "helpers moved from the notebooks" begin
    rng = Xoshiro(1)
    y = 1.0 .+ 2.0 .* randn(rng, 50)
    m = NormalMean(y)
    t = as((mu = asℝ, sigma = asℝ₊))

    @testset "summaries and diagnostics" begin
        r = dhmc_sample(m, t; ndraws = 500, rng = Xoshiro(2))
        post = posterior_df(r)
        @test divergences(r) == count(divergent_draws(r))
        @test length(divergent_draws(r)) == nrow(post)
        d = diagnostics(r, ["mu", "sigma"])
        @test d.variable == ["mu", "sigma"]
        @test all(d.rhat .< 1.05)
        @test isapprox(d.mean[1], mean(y); atol = 0.2)
        @test_throws ArgumentError diagnostics(r, ["nope"])
        pm = post_means(post, t)
        @test pm.mu ≈ mean(post.mu) && pm.sigma ≈ mean(post.sigma)
        lp = lp_draws(r, m)
        @test length(lp) == nrow(post) && all(isfinite, lp)
    end

    @testset "sampling variants" begin
        init = stan_init(Xoshiro(3), t; mu = 0.5)
        @test init.mu == 0.5 && init.sigma > 0
        r = dhmc_sample_inits(m, t, [init, (mu = 1.0, sigma = 1.0)]; ndraws = 200, rng = Xoshiro(4))
        @test length(r.chains) == 2 && length(r.elapsed) == 2
        res = dhmc_sample_stan_inits(m, t; nchains = 2, ndraws = 200, rng = Xoshiro(5))
        @test length(res.r.chains) == 2 && isempty(res.failed)
        # a hand-written gradient against ForwardDiff
        function f(θ)
            r = y .- θ.mu
            v = -sum(abs2, r) / (2θ.sigma^2) - length(y) * log(θ.sigma) - θ.mu^2 / 200 - θ.sigma
            v, Dict(:mu => sum(r) / θ.sigma^2 - θ.mu / 100,
                :sigma => sum(abs2, r) / θ.sigma^3 - length(y) / θ.sigma - 1)
        end
        ℓ = TransformedLogDensity(t, m)
        g = ManualGradient(ℓ, f)
        x = [0.3, -0.2]
        lp, G = LogDensityProblems.logdensity_and_gradient(g, x)
        lp_fd(x) = (θ = TransformVariables.transform(t, x); f(θ)[1] + x[2])
        @test G ≈ ForwardDiff.gradient(lp_fd, x)
        @test lp ≈ lp_fd(x)
        rg = dhmc_sample_gradient(g, t; ndraws = 300, nchains = 2, rng = Xoshiro(6))
        @test isapprox(mean(posterior_df(rg).mu), mean(y); atol = 0.3)
    end

    @testset "approximations" begin
        X = randn(Xoshiro(7), 2, 5)
        df = draws_df(t, X)
        @test names(df) == ["mu", "sigma"] && df.sigma ≈ exp.(X[2, :])
        lpu = unconstrained_logdensity(m, t)
        @test lpu([0.0, 0.0]) ≈ m((mu = 0.0, sigma = 1.0))
        runs = optim_runs(m, t; starts = 4)
        @test nrow(runs) == 4 && all(runs.converged)
        θ̂ = optim_init(m, t; starts = 3)
        @test θ̂.mu ≈ runs.θ[argmax(runs.lp)].mu atol = 1e-4
        la = dhmc_laplace(m, t; ndraws = 2000, rng = Xoshiro(8))
        @test la.converged && isapprox(mean(la.post.mu), mean(y); atol = 0.2)
        @test laplace_pareto_k(m, t, θ̂) < 0.7
        a = advi(m, t; n_mc = 100, draws = 1000, rng = Xoshiro(9))
        @test isapprox(mean(a.mu), mean(y); atol = 0.3) && "log_g__" in names(a)
        af = advi(m, t; family = :fullrank, n_mc = 100, draws = 1000, rng = Xoshiro(9))
        @test isapprox(mean(af.mu), mean(y); atol = 0.3)
        p = pathfinder(m, t; init = [3.0, 1.0], draws = 1000, rng = Xoshiro(10))
        @test isapprox(mean(p.mu), mean(y); atol = 0.3) && "lp_approx__" in names(p)
    end

    @testset "dhmc_sbc_run" begin
        generate(rng) = (mu = randn(rng); ((mu = mu,), (y = mu .+ randn(rng, 10),)))
        model(d) = θ -> sum(logpdf.(Normal(θ.mu, 1), d.y)) + logpdf(Normal(), θ.mu)
        res = dhmc_sbc_run(model, as((mu = asℝ,)), generate, 4; vars = [:mu], M = 20,
            ndraws = 100, nchains = 2)
        @test nrow(res) == 4 && all(0 .<= res.rank .<= 20)
        @test names(res) == ["sim", "variable", "rank", "truth", "mean", "sd", "divergent", "max_rhat"]
    end

    @testset "draws_nt" begin
        r = dhmc_sample(m, t; ndraws = 200, nchains = 2, rng = Xoshiro(13))
        nts = draws_nt(r)
        @test length(nts) == 400 && [θ.mu for θ in nts] ≈ posterior_df(r).mu
    end
end

@testset "compare_with_stan" begin
    if haskey(ENV, "CMDSTAN")
        stan_model = "
        data { int N; vector[N] y; }
        parameters { real mu; real<lower=0> sigma; vector[2] b; }
        model { mu ~ normal(0, 5); sigma ~ exponential(1); b ~ normal(0, 1);
                y ~ normal(mu, sigma); }"
        Random.seed!(1)
        data = (N = 50, y = randn(50) .+ 3)
        tm = TestModel(data.y)
        t = as((mu = asℝ, sigma = asℝ₊, b = as(Vector, 2)))
        post = posterior_df(dhmc_sample(tm, t; rng = Xoshiro(1)))
        res = compare_with_stan("complete", stan_model, data, post; seed = 1)
        @test isempty(res.dropped_chains)
        @test res.comparison.model == fill("complete", 4)
        @test names(res.comparison) ==
            ["model", "parameters", "mean_dhmc", "mean_stan", "sd_dhmc", "sd_stan", "z"]
        @test all(abs.(res.comparison.z) .< 0.3)
        @test keys(res.timing) == (:model, :dhmc_s, :stan_s, :stan_chains_s, :stan_compile_s)
        @test res.timing.dhmc_s > 0 && res.timing.stan_chains_s > 0
        @test res.fit isa StanResult && res.model isa StanModel

        rc = compare_transformed(res, post, x -> 2x; labels = ("dhmc", "stan"), from = "mu")
        @test rc.comparison.parameters == ["u"]
        @test rc.comparison.mean_stan[1] ≈ 2 * mean(posterior_df(res.fit).mu)
    else
        @info "CMDSTAN not set: skipping the CmdStan.jl tests"
    end
end

end # module
