# Sampling with DynamicHMC.jl, loaded with `using DynamicHMC`.

module DynamicHMCExt

using BayesianWorkflow
using BayesianWorkflow: flat_names, flat_values, unflatten, summary_df, sbc_rows
import BayesianWorkflow: posterior_df, pointwise_loglik, draws_matrix, divergences,
    divergent_draws, diagnostics, dhmc_sample, draws_array, dhmc_summary, tree_summary,
    dhmc_quap, transformation, OrderedVector, post_means, lp_draws, stan_init,
    dhmc_sample_inits, dhmc_sample_stan_inits, dhmc_sample_gradient,
    manual_logdensity_and_gradient, unconstrained_logdensity, draws_df, optim_runs,
    optim_init, dhmc_laplace, laplace_pareto_k, advi, pathfinder, dhmc_sbc_run, draws_nt
using DynamicHMC, LogDensityProblems, TransformVariables, TransformedLogDensities
using LogDensityProblemsAD: ADgradient
import ForwardDiff
import ReverseDiff
import Optim

include("sampling.jl")
include("results.jl")
include("quap.jl")
include("ordered.jl")
include("summaries.jl")
include("sampling_extra.jl")
include("approximations.jl")
include("sbc.jl")

transformation(m::Regression) =
    as(NamedTuple{(:a, keys(m.x)..., :sigma)}((asℝ, map(_ -> asℝ, values(m.x))..., asℝ₊)))

end # module
