@testset "CmdStan.jl helpers" begin
    @test notebook_layout() isa HTML
    @test occursin("38%", repr("text/html", notebook_layout(right = "max(200px, 38%)")))

    if haskey(ENV, "CMDSTAN")
        stan_model = "
        data { int N; vector[N] y; }
        parameters { real mu; real<lower=0> sigma; vector[2] b; }
        model { mu ~ normal(0, 5); sigma ~ exponential(1); b ~ normal(0, 1);
                y ~ normal(mu, sigma); }"
        Random.seed!(1)
        m = StanModel("bwdsupport", stan_model)
        data = (N = 50, y = randn(50) .+ 3)
        fit = stan(m, Sample(); data, seed = 1)

        post = posterior_df(fit)
        @test names(post) == ["mu", "sigma", "b.1", "b.2"]
        @test nrow(post) == 4000
        @test mean(post.mu) ≈ 3 atol = 0.5

        # A chain that stopped early (here: its output file cut short) or
        # failed is left out, with a warning, instead of the whole result.
        short = stan(m, Sample(); data, seed = 1)
        lines = readlines(short.output_files[4])
        first_draw = findfirst(l -> !startswith(l, "#") && !startswith(l, "lp__"), lines)
        write(short.output_files[4], join(lines[1:first_draw + 344], "\n") * "\n")
        ps = @test_logs (:warn, r"using Stan chains \[1, 2, 3\] only; draws per chain: \[1000, 1000, 1000, 345\]") posterior_df(short)
        @test nrow(ps) == 3000 && names(ps) == ["mu", "sigma", "b.1", "b.2"]
        @test ps.mu == post.mu[1:3000]
        dm = @test_logs (:warn,) draws_matrix(short, "mu")
        @test size(dm) == (1000, 3)
        @test BayesianWorkflow.incomplete_chains(short) == [4]
        @test isempty(BayesianWorkflow.incomplete_chains(fit))

        fs = fit_summary(fit, [:mu, :b, :nothere])
        @test fs.name == ["mu", "b[1]", "b[2]"]
        @test nrow(fit_summary(fit)) > 4

        q = quap(m; data, init = (mu = 3.0, sigma = 1.0, b = [0.0, 0.0]), seed = 1)
        @test distr(q) isa MvNormal && length(distr(q)) == 4
        @test names(posterior_df(q)) == ["mu", "sigma", "b.1", "b.2"]

        q1 = quap(StanModel("bwdsupport1",
            "data { int W; int L; } parameters { real<lower=0, upper=1> p; }
             model { W ~ binomial(W + L, p); }"); data = (W = 6, L = 3), init = (p = 0.5,))
        @test distr(q1) isa Normal
        @test mean(distr(q1)) ≈ 2 / 3 atol = 0.01

        @test stanc_warnings(m) == ""
        w = stanc_warnings("data { int N; vector[N] y; } parameters { real mu; } model { y ~ normal(mu, 1); }")
        @test occursin("mu has no priors", w)
        @test stanc_warnings("parameters { real mu; } model { mu ~ normal(0, 1); }"; pedantic = false) == ""
        @test_throws ErrorException stanc_warnings("parameters { real mu } model { }")

        dm = draws_matrix(fit, "mu")
        @test size(dm) == (1000, 4) && dm[:, 1] == post.mu[1:1000]
        @test rhat(dm) < 1.05

        # loglik of a StanResult and a QuapResult
        ll_model = "
        data { int N; vector[N] y; real mu0; }
        parameters { real<lower=0> sigma; }
        model { sigma ~ exponential(1); y ~ normal(mu0, sigma); }
        generated quantities { vector[N] log_lik;
            for (i in 1:N) log_lik[i] = normal_lpdf(y[i] | mu0, sigma); }"
        mll = StanModel("bwdsupport_ll", ll_model)
        fit_good = stan(mll, Sample(); data = (data..., mu0 = 3.0), seed = 1)
        q_poor = quap(mll; data = (data..., mu0 = 0.0), init = (sigma = 3.0,), seed = 1)
        @test size(loglik(fit_good)) == (4000, 50)
        @test size(loglik(q_poor), 2) == 50
    else
        @info "CMDSTAN not set: skipping the CmdStan.jl tests"
    end
end

@testset "sbc_run" begin
    if haskey(ENV, "CMDSTAN")
        m = StanModel("bwsupport_sbc", "
        data { int N; vector[N] y; }
        parameters { real mu; real<lower=0> sigma; }
        model { mu ~ normal(0, 5); sigma ~ exponential(1); y ~ normal(mu, sigma); }")
        sbc = sbc_run(m, rng -> ((mu = 3.0, sigma = 1.0), (N = 20, y = 3 .+ randn(rng, 20))), 3;
            vars = ["mu", "sigma"], M = 50, sampler = Sample(num_samples = 250))
        @test nrow(sbc) == 6 && all(0 .<= sbc.rank .<= 50)
        @test names(sbc) == ["sim", "variable", "rank", "truth", "mean", "sd", "divergent", "max_rhat"]
        # cleanup = true leaves no output files behind
        @test !any(endswith(".csv"), readdir(m.tmpdir))
    else
        @info "CMDSTAN not set: skipping the CmdStan.jl tests"
    end
end

@testset "cmdstan_info" begin
    info = cmdstan_info()
    @test info.bayesianworkflow >= v"0.2"
    @test info.cmdstan_jl >= v"7"
    if haskey(ENV, "CMDSTAN")
        @test info.cmdstan_home == ENV["CMDSTAN"]
        @test info.cmdstan_version isa VersionNumber
    end
    # Without any CmdStan location set
    withenv("CMDSTAN" => nothing, "JULIA_CMDSTAN_HOME" => nothing, "CMDSTAN_HOME" => nothing) do
        if CmdStan._CMDSTAN_HOME[] == ""
            @test cmdstan_info().cmdstan_home === nothing
            @test cmdstan_info().cmdstan_version === nothing
        end
    end
end
