"""
    BayesianWorkflow

The shared base of the Bayesian Workflow notebook projects
(BayesianWorkflowCmdStanPluto, BayesianWorkflowDHMCPluto and
BayesianWorkflowTuringPluto): the datasets of the book used by the notebooks
(`bw_datadir`) and the functions that do not depend on the sampler.

* Posterior summaries and intervals: `hpdi`, `link`, `simulate`,
  `model_summary`, `post_summary`, `spin`, `add_affine!`.
* Convergence diagnostics on an iterations × chains matrix (`draws_matrix`):
  `rhat`, `ess_bulk`, `ess_tail`, `mcse_mean`, `draws_summary`, ….
* PSIS-LOO, LOO-PIT and model comparison: `psisloo`, `waic`, `loo_pit`,
  `loo_compare`, `stacking_weights`, `pit_ecdf_band`, `pit_discrete`, `pav`.
* Simulation-based calibration: `sbc_rank`, `sbc_gamma`, `sbc_ecdf_band`.
* Stan's log densities written in Julia (`binomial_logit_lpmf`,
  `student_t_lpdf`, …), transforms and quadrature (`sum_to_zero`,
  `gauss_hermite`, the HSGP basis `PHI`), and `compare_posteriors`.
* The functions that every sampler has methods for (`posterior_df`, `distr`,
  `pointwise_loglik`, `diagnostics`, `compare_with_stan`, …).

The code for each sampler and the plots live in package extensions, which load with these
packages:

* `using CmdStan`: `posterior_df`, `fit_summary`, `draws_matrix` and more for CmdStan.jl
  results, `stanc_warnings`, `sbc_run`, `compare_with_stan`, `cmdstan_info`;
* `using DynamicHMC`: `dhmc_sample`, `dhmc_quap`, `advi`, `pathfinder`, `dhmc_sbc_run` and
  the functions for their results;
* `using Turing; using MCMCChains: Chains`: `turing_sample`, `turing_quap`, `turing_sbc_run` and the
  functions for their results;
* `using Makie` or `using CairoMakie`: the plots (`trankplot`, `sbc_plot`, `pit_ecdf!`, …).
"""
module BayesianWorkflow

using Reexport

@reexport using CSV, DataFrames, Distributions
@reexport using StatsBase, Statistics, Random, LinearAlgebra
@reexport using NamedArrays, KernelDensity, LaTeXStrings

using PSIS: PSIS
using MCMCDiagnosticTools: ess_rhat
using StatsFuns: logistic, logsumexp, log1pexp, logaddexp, log1mexp
using SpecialFunctions: loggamma, logabsbinomial
using CategoricalArrays: CategoricalArrays
using DocStringExtensions: SIGNATURES

"""
Default figure size used by the plotting functions and the notebooks.
"""
default_figure_resolution = (1100, 600)

"""
    bw_datadir(parts...)

Path to a dataset shipped with BayesianWorkflow.jl (see `data/README.md`).

### Example
```julia
df = CSV.read(bw_datadir("bioassay", "bioassay.csv"), DataFrame)
```
"""
bw_datadir(parts...) = normpath(joinpath(@__DIR__, "..", "data", parts...))

# Generic functions the sampler extensions add methods to
include("interface.jl")

# General helpers
include("general/hpdi.jl")
include("general/link.jl")
include("general/simulate.jl")
include("general/model_summary.jl")

# Model checking and comparison: lppd, PSIS-LOO, LOO-PIT, WAIC, loo_compare and stacking
include("loo/lppd.jl")
include("loo/psis.jl")
include("loo/pit.jl")
include("loo/loo_compare.jl")
include("loo/sample_dataframe.jl")
include("loo/loglik.jl")

# Convergence diagnostics, ESS and MCSE (posterior package), SBC, summaries of draws
include("diagnostics/posterior.jl")
include("diagnostics/sbc.jl")
include("diagnostics/summaries.jl")

# Predictive checks, intervals and comparing two posteriors
include("checks/checks.jl")
include("checks/compare.jl")

# Stan's log densities in Julia, transforms and quadrature, the HSGP basis
include("lpdf/lpmf.jl")
include("transforms/transforms.jl")
include("transforms/hsgp.jl")

# Functions of the sampler extensions: stubs, and what needs no sampler package
include("samplers/draws.jl")
include("samplers/dhmc.jl")
include("samplers/approximations.jl")
include("samplers/turing.jl")
include("samplers/quap.jl")
include("samplers/regression.jl")
include("samplers/stan.jl")
include("samplers/sbc.jl")

# Shared notebook code
include("notebook/layout.jl")

# Internal utilities for the plotting extensions
include("utilities/bin_vector.jl")
include("utilities/rank_vector.jl")

# Function stubs filled in by the Makie extension
include("plotting/stubs.jl")

function __init__()
    Base.Experimental.register_error_hint(extension_error_hint, MethodError)
end

export
    default_figure_resolution,
    bw_datadir,
    logistic,
    logsumexp,
    log1pexp,
    logaddexp,
    log1mexp,
    posterior_df,
    fit_summary,
    stanc_warnings,
    distr,
    pointwise_loglik,
    divergences,
    divergent_draws,
    diagnostics,
    notebook_layout,
    compare_posteriors,
    compare_transformed,
    binomial_logit_lpmf,
    poisson_log_lpmf,
    neg_binomial_2_log_lpmf,
    bernoulli_logit_sum,
    bernoulli_log_sum,
    guessing_lpmf,
    normal_lpdf_sum,
    student_t_lpdf,
    normal_interval_lpdf,
    post_summary,
    add_affine!,
    sum_to_zero,
    sum_to_zero_adjoint,
    gauss_hermite,
    gauss_legendre,
    spin,
    pav,
    pit_discrete,
    PHI,
    PHI_periodic,
    diagSPD_EQ

end # module
