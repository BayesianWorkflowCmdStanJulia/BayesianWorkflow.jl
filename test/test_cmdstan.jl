@testset "CmdStan.jl helpers" begin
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

        @test stanc_warnings(m) == ""
        w = stanc_warnings("data { int N; vector[N] y; } parameters { real mu; } model { y ~ normal(mu, 1); }")
        @test occursin("mu has no priors", w)
        @test stanc_warnings("parameters { real mu; } model { mu ~ normal(0, 1); }"; pedantic = false) == ""
        @test_throws ErrorException stanc_warnings("parameters { real mu } model { }")

        dm = draws_matrix(fit, "mu")
        @test size(dm) == (1000, 4) && dm[:, 1] == post.mu[1:1000]
        @test rhat(dm) < 1.05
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
    @test cmdstan_info().bayesianworkflow == pkgversion(BayesianWorkflow)
    @test cmdstan_info().cmdstan_jl >= v"7"
end
