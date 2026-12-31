```@meta
CurrentModule = BayesianWorkflow
```

# Functions

The functions that the notebooks of other books use too come from [StatBookSuiteTools.jl](https://github.com/StatisticalRethinkingJulia/StatBookSuiteTools.jl) and are exported here.

```@docs
BayesianWorkflow
```

## Data and notebooks

```@docs
bw_datadir
default_figure_resolution
notebook_layout
```

## Generic functions

These functions get their methods when the package of the sampler is loaded; see [Using a sampler](@ref).

```@docs
posterior_df
fit_summary
distr
pointwise_loglik
divergences
divergent_draws
diagnostics
```

## Summaries and intervals

```@docs
model_summary
post_summary
add_affine!
hpdi
spin
link
simulate
sample(::DataFrame, ::Any)
```

## Convergence diagnostics

As in the posterior R package, on an iterations × chains matrix
(`rstar` takes several variables at once). `ess_mean` is
another name for `ess_basic`.

```@docs
draws_matrix
draws_summary
rhat
rhat_basic
rhat_nested
rstar
rank_normalize
ess_bulk
ess_tail
ess_basic
ess_quantile
mcse_mean
mcse_quantile
```

## Model checking and comparison

```@docs
lppd
loglik
psisloo
waic
psis_weights
importance_weights
pk_qualify
var2
loo_pit
pit_ecdf_band
pit_discrete
pav
loo_compare
stacking_weights
```

## Simulation-based calibration

```@docs
sbc_rank
sbc_gamma
sbc_gamma_threshold
sbc_ecdf_band
```

## Comparing two posteriors

```@docs
compare_posteriors
compare_transformed
```

## Stan-style log densities

`logistic`, `logsumexp`, `log1pexp`, `logaddexp` and `log1mexp` are re-exported
from [StatsFuns.jl](https://github.com/JuliaStats/StatsFuns.jl).

```@docs
binomial_logit_lpmf
poisson_log_lpmf
neg_binomial_2_log_lpmf
bernoulli_logit_sum
bernoulli_log_sum
guessing_lpmf
normal_lpdf_sum
student_t_lpdf
normal_interval_lpdf
```

## Transforms, quadrature and the HSGP basis

```@docs
sum_to_zero
sum_to_zero_adjoint
gauss_hermite
gauss_legendre
PHI
PHI_periodic
diagSPD_EQ
```

## Plots

These need Makie.jl, e.g. `using CairoMakie`.

```@docs
trankplot
plot_chains
sbc_plot
pit_ecdf!
rootogram!
reliability_diagram!
powerscale_dens
```

## CmdStan.jl

These need `using CmdStan`.

```@docs
compare_with_stan
cmdstan_info
stanc_warnings
incomplete_chains
sbc_run
posterior_df(::Main.CmdStan.StanResult)
distr(::Main.CmdStan.QuapResult)
```

## DynamicHMC.jl

These need `using DynamicHMC`.

```@docs
dhmc_sample
DHMCResult
dhmc_summary
draws_array
draws_nt
tree_summary
dhmc_elapsed
post_means
lp_draws
dhmc_quap
DHMCQuap
quap_summary
OrderedVector
dhmc_sbc_run
```

Starting values and hand-written gradients:

```@docs
stan_init
dhmc_sample_inits
dhmc_sample_stan_inits
dhmc_sample_gradient
ManualGradient
manual_logdensity_and_gradient
```

Optimization and approximate inference:

```@docs
unconstrained_logdensity
draws_df
optim_runs
optim_init
dhmc_laplace
laplace_pareto_k
advi
pathfinder
```

## Turing.jl

These need `using Turing; using MCMCChains: Chains`. [`draws_array`](@ref), [`draws_nt`](@ref) and [`quap_summary`](@ref) also work on Turing results.

```@docs
turing_sample
turing_summary
sampler_summary
turing_elapsed
treedepth_hits
turing_quap
TuringQuap
turing_sbc_run
```

## Regression models

A Gaussian linear regression that both DynamicHMC.jl and Turing.jl can fit.

```@docs
Regression
transformation
turing_model
```
