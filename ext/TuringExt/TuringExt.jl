# Sampling with Turing.jl, loaded with `using Turing; using MCMCChains: Chains`.

module TuringExt

using BayesianWorkflow
using BayesianWorkflow: flat_names, flat_values, unflatten, summary_df, sbc_rows
import BayesianWorkflow: posterior_df, pointwise_loglik, draws_matrix, divergences,
    divergent_draws, diagnostics, turing_sample, draws_array, turing_summary,
    sampler_summary, turing_elapsed, treedepth_hits, turing_quap, turing_model,
    turing_sbc_run, draws_nt
using Turing
using Turing: DynamicPPL
using MCMCChains: Chains, replacenames
import ForwardDiff
import ReverseDiff      # for `AutoReverseDiff`

include("sampling.jl")
include("results.jl")
include("quap.jl")
include("regression.jl")
include("diagnostics.jl")
include("sbc.jl")

end # module
