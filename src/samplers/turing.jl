# The functions for Turing.jl that only this suite has. Their methods are in the TuringExt
# extension, which `using Turing; using MCMCChains: Chains` loads. (MCMCChains exports an `rhat`
# and an `rstar` of its own, so load only `Chains` from it: with all its names, `rhat` is
# ambiguous.)

"""
    treedepth_hits(chn::Chains; max_depth = 10) -> Int

The number of transitions that reached the maximum tree depth (10, the default
of Turing's NUTS, as Stan's).

Needs `using Turing; using MCMCChains: Chains`.
"""
function treedepth_hits end

export
    treedepth_hits
