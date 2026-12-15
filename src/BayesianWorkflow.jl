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
* The generic functions the support packages add methods to (`posterior_df`,
  `distr`, `pointwise_loglik`, `diagnostics`, `compare_with_stan`, …).

Package extensions: reading CmdStan.jl results (`posterior_df`, `fit_summary`,
`draws_matrix`, `stanc_warnings`, …) needs `using CmdStan`; the plots
(`trankplot`, `sbc_plot`, `pit_ecdf!`, …) need Makie or CairoMakie.

The support packages re-export this package and add their sampler.
"""
module BayesianWorkflow

using Reexport

@reexport using CSV, DataFrames, Distributions
@reexport using StatsBase, Statistics, Random, LinearAlgebra
@reexport using NamedArrays, KernelDensity, LaTeXStrings

using PSIS: PSIS
using StatsFuns: logistic, logsumexp, log1pexp, softmax, logaddexp, log1mexp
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

# Generic functions the support packages and the extensions add methods to
include("interface.jl")

# General helpers
include("general/hpdi.jl")
include("general/PI.jl")
include("general/link.jl")
include("general/lin.jl")
include("general/estimparam.jl")
include("general/meanlowerupper.jl")
include("general/simulate.jl")
include("general/logprob.jl")
include("general/model_summary.jl")
include("general/scale.jl")
include("general/summary_value.jl")

# Model checking and comparison: lppd, PSIS-LOO, LOO-PIT, WAIC, loo_compare and stacking
include("loo/lppd.jl")
include("loo/psis.jl")
include("loo/pit.jl")
include("loo/loo_compare.jl")
include("loo/sample_dataframe.jl")
include("loo/compare_models.jl")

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

# Shared notebook code
include("notebook/layout.jl")

# Internal utilities for the plotting extensions
include("utilities/bin_vector.jl")
include("utilities/rank_vector.jl")

# Function stubs filled in by the Makie extension
include("plotting/stubs.jl")

function __init__()
    Base.Experimental.register_error_hint(cmdstan_error_hint, MethodError)
end

export
    default_figure_resolution,
    bw_datadir,
    logistic,
    logsumexp,
    log1pexp,
    softmax,
    logaddexp,
    log1mexp,
    posterior_df,
    fit_summary,
    stanc_warnings,
    summary_value,
    distr,
    pointwise_loglik,
    divergences,
    divergent_draws,
    diagnostics,
    notebook_layout,
    compare_posteriors,
    compare_transformed,
    compare_with_stan,
    binomial_logit_lpmf,
    poisson_log_lpmf,
    categorical_logit_lpmf,
    neg_binomial_2_log_lpmf,
    ordered_logistic_lpmf,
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
