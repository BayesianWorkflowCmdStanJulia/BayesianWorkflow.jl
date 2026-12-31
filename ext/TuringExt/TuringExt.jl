# What only this suite has for Turing.jl, loaded with `using Turing; using MCMCChains: Chains`.
# `turing_sample`, `turing_quap` and the functions for their results are in StatBookSuiteTools.jl.

module TuringExt

using BayesianWorkflow
using BayesianWorkflow: sbc_rows
import BayesianWorkflow: draws_matrix, divergences, divergent_draws, diagnostics,
    treedepth_hits, turing_sbc_run, draws_nt
using Turing
using MCMCChains: Chains

include("diagnostics.jl")
include("sbc.jl")

end # module
