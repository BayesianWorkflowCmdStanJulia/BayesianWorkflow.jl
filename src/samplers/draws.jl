# The functions for a table of draws that need no sampler.

"""
    diagnostics(post::DataFrame, vars; nchains = 4, divergent = missing, treedepth_hits = missing)

The convergence summary of [`diagnostics`](@ref) from a table of draws with the `nchains`
chains stacked, e.g. after adding transformed parameters to it.
"""
diagnostics(post::DataFrame, vars; nchains::Integer = 4, divergent = missing, treedepth_hits = missing) =
    DataFrame(map(vars) do v
        x = reshape(Float64.(post[!, string(v)]), :, nchains)
        (variable = string(v), mean = mean(x), sd = std(vec(x)), q5 = quantile(vec(x), 0.05),
         q95 = quantile(vec(x), 0.95), rhat = rhat(x), ess_bulk = ess_bulk(x), ess_tail = ess_tail(x),
         divergent, treedepth_hits)
    end)

"""
    draws_nt(r::DHMCResult) -> Vector{NamedTuple}
    draws_nt(chn::Chains) -> Vector{NamedTuple}
    draws_nt(post::DataFrame, vars = names(post))

The draws as NamedTuples of the parameters (on the constrained scale), chains stacked as in
`posterior_df`; for functions that compute generated quantities from one draw.

For a table of draws and for `Chains`, the columns `"b.1"`, `"b.2"`, … become a vector `b`
and the columns `"S.1.1"`, `"S.2.1"`, … a matrix `S` (elements without a column are 0, such
as the upper triangle of the Cholesky factor of `LKJCholesky`).

Needs `using DynamicHMC` for a `DHMCResult`, and `using Turing; using MCMCChains: Chains` for `Chains`.
"""
function draws_nt(post::DataFrame, vars = names(post))
    index = Dict{String, Vector{Pair{Tuple, Vector{Float64}}}}()
    order = String[]
    for c in string.(vars)
        base, idx... = split(c, ".")
        haskey(index, base) || (index[base] = []; push!(order, base))
        push!(index[base], Tuple(parse.(Int, idx)) => post[!, c])
    end
    cols = map(order) do base
        elements = index[base]
        isempty(first(elements[1])) && return last(elements[1])
        dims = Tuple(maximum(e -> first(e)[k], elements) for k in eachindex(first(elements[1])))
        map(1:nrow(post)) do s
            A = zeros(dims)
            for (i, v) in elements
                A[i...] = v[s]
            end
            A
        end
    end
    ks = Tuple(Symbol.(order))
    [NamedTuple{ks}(Tuple(c[s] for c in cols)) for s in 1:nrow(post)]
end

export
    draws_nt
