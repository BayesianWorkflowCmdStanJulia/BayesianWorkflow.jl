# Using a sampler

BayesianWorkflow.jl works with three samplers. The code for each is a [package extension](https://pkgdocs.julialang.org/v1/creating-packages/#Conditional-loading-of-code-in-packages-(Extensions)): it loads when you load the packages of that sampler next to BayesianWorkflow.jl. The extensions are in [StatBookSuiteTools.jl](https://github.com/StatisticalRethinkingJulia/StatBookSuiteTools.jl), which BayesianWorkflow.jl loads, and in BayesianWorkflow.jl itself for what only this suite has.

| Sampler | Load with | Adds |
|:--|:--|:--|
| CmdStan.jl | `using BayesianWorkflow, CmdStan` | `posterior_df`, `fit_summary`, `distr`, `draws_matrix` and `loglik` for Stan results, `stanc_warnings`, `sbc_run`, `compare_with_stan`, `cmdstan_info` |
| DynamicHMC.jl | `using BayesianWorkflow, DynamicHMC, TransformVariables` | `dhmc_sample`, `dhmc_quap`, `dhmc_laplace`, `advi`, `pathfinder`, `dhmc_sbc_run`, and `posterior_df`, `diagnostics`, `pointwise_loglik` and more for their results |
| Turing.jl | `using BayesianWorkflow, Turing` and `using MCMCChains: Chains` | `turing_sample`, `turing_quap`, `turing_sbc_run`, and `posterior_df`, `diagnostics`, `pointwise_loglik` and more for their results |

The packages of the sampler must be in your environment, for example after `Pkg.add(["BayesianWorkflow", "Turing", "MCMCChains"])`. TransformVariables.jl has the transformations (`as`, `asℝ`, `asℝ₊`) that a DynamicHMC model needs. From MCMCChains.jl, load only `Chains`: it exports an `rhat` and an `rstar` of its own, and with both packages' versions loaded, neither works without the package name in front.

The examples below fit a linear trend to the summer temperatures at Kilpisjärvi, Finland, from 1952 to 2013, with simple priors.

## CmdStan.jl

```julia
using BayesianWorkflow, CmdStan

kilpis = CSV.read(bw_datadir("kilpisjarvi", "kilpisjarvi-summer-temp.csv"), DataFrame)
decade = (kilpis.year .- mean(kilpis.year)) ./ 10
temp = kilpis[:, "temp.summer"]

m = StanModel("kilpisjarvi", "
data { int N; vector[N] decade; vector[N] temp; }
parameters { real a; real b; real<lower=0> sigma; }
model {
    a ~ normal(9, 10);
    b ~ normal(0, 1);
    sigma ~ exponential(1);
    temp ~ normal(a + b * decade, sigma);
}")

fit = stan(m, Sample(); data = (; N = length(temp), decade, temp))
post = posterior_df(fit)
model_summary(post, [:a, :b, :sigma])     # b: change in °C per decade
```

## DynamicHMC.jl

A struct holds the data, and calling it with the parameters `θ` returns the log density. The transformation has the constraints of the parameters.

```julia
using BayesianWorkflow, DynamicHMC, TransformVariables

kilpis = CSV.read(bw_datadir("kilpisjarvi", "kilpisjarvi-summer-temp.csv"), DataFrame)
decade = (kilpis.year .- mean(kilpis.year)) ./ 10
temp = kilpis[:, "temp.summer"]

struct Kilpis
    decade::Vector{Float64}
    temp::Vector{Float64}
end
(m::Kilpis)(θ) = logpdf(Normal(9, 10), θ.a) + logpdf(Normal(0, 1), θ.b) +
    logpdf(Exponential(1), θ.sigma) +
    sum(logpdf.(Normal.(θ.a .+ θ.b .* m.decade, θ.sigma), m.temp))

t = as((a = asℝ, b = asℝ, sigma = asℝ₊))

r = dhmc_sample(Kilpis(decade, temp), t)
diagnostics(r, ["a", "b", "sigma"])
post = posterior_df(r)

q = dhmc_quap(Kilpis(decade, temp), t; init = (a = 9.0, b = 0.0, sigma = 1.0))   # quadratic approximation
```

## Turing.jl

Constraints come from the support of the priors: `sigma ~ Exponential(1)` keeps `sigma` positive.

```julia
using BayesianWorkflow, Turing
using MCMCChains: Chains

kilpis = CSV.read(bw_datadir("kilpisjarvi", "kilpisjarvi-summer-temp.csv"), DataFrame)
decade = (kilpis.year .- mean(kilpis.year)) ./ 10
temp = kilpis[:, "temp.summer"]

@model function kilpis_model(decade, temp)
    a ~ Normal(9, 10)
    b ~ Normal(0, 1)
    sigma ~ Exponential(1)
    for i in eachindex(temp)
        temp[i] ~ Normal(a + b * decade[i], sigma)
    end
end

chn = turing_sample(kilpis_model(decade, temp))
diagnostics(chn, ["a", "b", "sigma"])
post = posterior_df(chn)

q = turing_quap(kilpis_model(decade, temp); init = (a = 9.0, b = 0.0, sigma = 1.0))   # quadratic approximation
```

Stan's `ordered` is `ordered` of Bijectors.jl: `using Turing.Bijectors: ordered`.

## Comparing with Stan

After `using CmdStan`, [`compare_with_stan`](@ref) runs the Stan version of a model and puts its posterior next to DynamicHMC or Turing draws.

## Moving from the support packages

With v0.1, each sampler had a support package that re-exported BayesianWorkflow.jl. Their code is now in BayesianWorkflow.jl, under the same names. Replace the `using` line, and in your environment the support package by BayesianWorkflow.jl v0.2 and the packages of the sampler:

| Before | After |
|:--|:--|
| `using BayesianWorkflowCmdStanPlutoSupport` | `using BayesianWorkflow, CmdStan` |
| `using BayesianWorkflowDHMCPlutoSupport` | `using BayesianWorkflow, DynamicHMC, TransformVariables` |
| `using BayesianWorkflowTuringPlutoSupport` | `using BayesianWorkflow, Turing` and `using MCMCChains: Chains` |

What else is different:

* The Turing support package also exported `ordered`: add `using Turing.Bijectors: ordered` where you use it.
* The DynamicHMC support package also re-exported LogDensityProblems.jl and TransformedLogDensities.jl: load them yourself if you call them.
* A hand-written gradient ([`ManualGradient`](@ref)) added a method to the support package's `ADgradient`. That function is from LogDensityProblemsAD.jl: load that package, and write `LogDensityProblemsAD.ADgradient(...) = ...`.
* ForwardDiff.jl, ReverseDiff.jl and Optim.jl were within reach as, for example, `BayesianWorkflowTuringPlutoSupport.ForwardDiff`: add and load them yourself.

The support packages only work with v0.1, so an environment can't hold both.
