# Diagnostics of Turing chains: the counterparts of the CmdStan and DynamicHMC
# methods of the functions declared in src/interface.jl.

"""
    divergent_draws(chn::Chains) -> Vector{Bool}

Whether each draw ended with a divergent transition, chains stacked as in
`posterior_df(chn)`.
"""
divergent_draws(chn::Chains) = vec(chn[:numerical_error].data) .== 1

"""
    divergences(chn::Chains) -> Int

The number of divergent transitions of all chains.
"""
divergences(chn::Chains) = count(divergent_draws(chn))

treedepth_hits(chn::Chains; max_depth::Integer = 10) =
    count(>=(max_depth), chn[:tree_depth].data)

"""
    diagnostics(chn::Chains, vars) -> DataFrame

Convergence summary of the parameter elements `vars` (names as the columns of
`posterior_df(chn)`): mean, sd, 5% and 95% quantiles, R-hat, bulk and tail ESS,
and the numbers of divergent transitions and of transitions that hit the maximum
tree depth, as `diagnostics(fit, vars)` in the CmdStan notebooks.
"""
diagnostics(chn::Chains, vars) =
    diagnostics(posterior_df(chn), vars; nchains = size(chn, 3),
        divergent = divergences(chn), treedepth_hits = treedepth_hits(chn))

draws_nt(chn::Chains) = draws_nt(posterior_df(chn))

# The draws of one parameter element of a Turing run, iterations × chains
# (docstring with the other methods in src/diagnostics/posterior.jl).
function draws_matrix(chn::Chains, name)
    i = findfirst(==(string(name)), names(posterior_df(chn)))
    isnothing(i) && (i = findfirst(==(string(name)), string.(names(chn, :parameters))))
    isnothing(i) && throw(ArgumentError("no parameter $(name) in the chains"))
    draws_array(chn)[:, :, i]
end
