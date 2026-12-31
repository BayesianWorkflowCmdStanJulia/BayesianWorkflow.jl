# What only this suite has for DynamicHMC.jl, loaded with `using DynamicHMC`. `dhmc_sample`,
# `dhmc_quap` and the functions for their results are in StatBookSuiteTools.jl.

module DynamicHMCExt

using BayesianWorkflow
using BayesianWorkflow: sbc_rows
using BayesianWorkflow.StatBookSuiteTools: flat_names, flat_values
import BayesianWorkflow: draws_matrix, divergences, divergent_draws, diagnostics, post_means,
    lp_draws, stan_init, dhmc_sample_inits, dhmc_sample_stan_inits, dhmc_sample_gradient,
    manual_logdensity_and_gradient, unconstrained_logdensity, draws_df, optim_runs,
    optim_init, dhmc_laplace, laplace_pareto_k, advi, pathfinder, dhmc_sbc_run, draws_nt
using DynamicHMC, LogDensityProblems, TransformVariables, TransformedLogDensities
using LogDensityProblemsAD: ADgradient
import ForwardDiff
import ReverseDiff      # for `ad = :ReverseDiff`
import Optim

include("summaries.jl")
include("sampling_extra.jl")
include("approximations.jl")
include("sbc.jl")

end # module
