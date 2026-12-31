# Convergence diagnostics, effective sample size and Monte Carlo standard error
# as in Vehtari, Gelman, Simpson, Carpenter and Bürkner (2021), "Rank-normalization,
# folding, and localization: an improved R-hat", and the R `posterior` package.
#
# Draws are given as a matrix with one column per chain (iterations × chains).

"""
    draws_matrix(fit::StanResult, name) -> Matrix{Float64}
    draws_matrix(post::DataFrame, name; nchains = 4) -> Matrix{Float64}
    draws_matrix(x::AbstractMatrix) / draws_matrix(x::AbstractVector)

The draws of variable element `name` (e.g. `"beta"` or `"theta.1"`, as in
`posterior_df`) as an iterations × chains matrix, for the diagnostics below
(`rhat`, `ess_bulk`, …): of a CmdStan.jl result (needs `using CmdStan`), or of a
table of draws with `nchains` chains stacked (as `posterior_df` returns it). A
matrix is taken as iterations × chains, a vector as one chain. The DynamicHMC and
Turing extensions add methods for a `DHMCResult` and for `Chains`.
"""
function draws_matrix end

draws_matrix(x::AbstractMatrix) = Float64.(x)
draws_matrix(x::AbstractVector) = reshape(Float64.(x), :, 1)

function draws_matrix(post::DataFrame, name; nchains::Integer = 4)
    v = Float64.(post[!, string(name)])
    reshape(v, length(v) ÷ nchains, nchains)
end

function _split_chains(x::AbstractMatrix)
    n = size(x, 1)
    n < 4 && return x
    h = n ÷ 2
    hcat(x[1:h, :], x[(n - h + 1):n, :])
end

"""
    rank_normalize(x::AbstractMatrix)

Rank-normalized draws, ``z = Φ^{-1}((r - 3/8)/(S + 1/4))`` with average ranks
over all chains.
"""
function rank_normalize(x::AbstractMatrix)
    r = tiedrank(vec(x))
    S = length(r)
    reshape(quantile.(Normal(), (r .- 0.375) ./ (S + 0.25)), size(x))
end

"Potential scale reduction of a matrix of draws, without splitting."
function _rhat_basic(x::AbstractMatrix)
    n, m = size(x)
    (any(!isfinite, x) || n < 2) && return NaN
    B = n * var(vec(mean(x; dims = 1)))
    W = mean(vec(var(x; dims = 1)))
    W == 0 && return NaN
    sqrt(((n - 1) / n * W + B / n) / W)
end

"""
    rhat_basic(x; split = true)

The classic (split-) ``\\hat{R}`` of Gelman et al. (BDA3).
"""
rhat_basic(x; split = true) = _rhat_basic(split ? _split_chains(draws_matrix(x)) : draws_matrix(x))

"""
    rhat(x)

Rank-normalized split-``\\hat{R}``: the maximum of the bulk ``\\hat{R}`` (of the
rank-normalized draws) and the tail ``\\hat{R}`` (of the rank-normalized
absolute deviations from the median).
"""
function rhat(x)
    s = _split_chains(draws_matrix(x))
    bulk = _rhat_basic(rank_normalize(s))
    tail = _rhat_basic(rank_normalize(abs.(s .- median(s))))
    max(bulk, tail)
end

"""
    rhat_nested(x, superchain_ids)

Nested ``\\hat{R}`` of Margossian, Hoffman, Sountsov, Riou-Durand, Vehtari and
Gelman (2024), "Nested R-hat: Assessing the convergence of Markov chain Monte
Carlo when running many short chains", as `posterior::rhat_nested` computes it.

`superchain_ids` gives the superchain of each chain (column of `x`), e.g.
`[1, 1, 2, 2]`. The superchains need the same number of chains, and the chains of
a superchain are assumed to start from the same point. With ``B`` the variance of
the superchain means and ``W`` the average over the superchains of the variance
between plus the mean variance within their chains, the result is
``\\sqrt{1 + B/W}``, so never below 1.

The draws are not split or rank-normalized; use `rank_normalize(x)` for that. One
draw per chain is enough if the superchains have several chains. The result is
`NaN` for fewer than two superchains, non-finite draws or ``W = 0``.
"""
function rhat_nested(x, superchain_ids)
    s = draws_matrix(x)
    n, m = size(s)
    length(superchain_ids) == m || throw(ArgumentError(
        "superchain_ids has length $(length(superchain_ids)), but there are $m chains"))
    groups = [findall(==(k), superchain_ids) for k in unique(superchain_ids)]
    allequal(length.(groups)) || throw(ArgumentError(
        "the superchains need the same number of chains"))
    (any(!isfinite, s) || length(groups) < 2) && return NaN
    chain_mean = vec(mean(s; dims = 1))
    chain_var = n > 1 ? vec(var(s; dims = 1)) : zeros(m)
    B = var([mean(chain_mean[g]) for g in groups])
    W = mean(mean(chain_var[g]) + (length(g) > 1 ? var(chain_mean[g]) : 0.0) for g in groups)
    W == 0 && return NaN
    sqrt(1 + B / W)
end

"""
    _boosted_probs(X, y, K, train; ntrees, nsplits, shrinkage, minobs, nbins)

Class probabilities (rows of `X` × `K` classes) of gradient boosted regression
trees with the multinomial deviance (Friedman 2001), fitted to the rows `train`
of the draws × variables matrix `X` with classes `y`. Each tree is grown best
split first. The candidate splits are quantiles of the training rows, so a
variable is replaced by its bin. All rows are passed down the trees while they
grow, so the trees themselves are not kept.
"""
function _boosted_probs(X::AbstractMatrix, y::AbstractVector{<:Integer}, K::Integer,
        train::AbstractVector{<:Integer};
        ntrees = 50, nsplits = 3, shrinkage = 0.1, minobs = 10, nbins = 64)
    N, p = size(X)
    bins = Matrix{Int}(undef, N, p)
    for v in 1:p
        edges = unique(quantile(X[train, v], (1:(nbins - 1)) ./ nbins))
        bins[:, v] = searchsortedfirst.(Ref(edges), X[:, v])
    end
    # The best split of the training rows of a node: reduction of the squared error, variable, bin
    function best_split(rows, r)
        best = (0.0, 0, 0)
        total, n = sum(r[i] for i in rows; init = 0.0), length(rows)
        n < 2minobs && return best
        sums, counts = zeros(nbins), zeros(Int, nbins)
        for v in 1:p
            fill!(sums, 0.0)
            fill!(counts, 0)
            for i in rows
                b = bins[i, v]
                sums[b] += r[i]
                counts[b] += 1
            end
            left, nleft = 0.0, 0
            for b in 1:(nbins - 1)
                left += sums[b]
                nleft += counts[b]
                nleft < minobs && continue
                n - nleft < minobs && break
                gain = nleft * (n - nleft) / n * (left / nleft - (total - left) / (n - nleft))^2
                gain > best[1] && (best = (gain, v, b))
            end
        end
        best
    end
    istrain = falses(N)
    istrain[train] .= true
    F = zeros(N, K)
    P = fill(1 / K, N, K)
    for _ in 1:ntrees
        for k in 1:K
            r = (y .== k) .- P[:, k]
            leaves = [collect(1:N)]
            splits = [best_split(train, r)]
            for _ in 1:nsplits
                gain, l = findmax(first, splits)
                gain > 0 || break
                _, v, b = splits[l]
                goes_left = bins[leaves[l], v] .<= b
                push!(leaves, leaves[l][.!goes_left])
                leaves[l] = leaves[l][goes_left]
                splits[l] = best_split(filter(i -> istrain[i], leaves[l]), r)
                push!(splits, best_split(filter(i -> istrain[i], leaves[end]), r))
            end
            for rows in leaves
                inleaf = filter(i -> istrain[i], rows)
                h = sum(abs(r[i]) * (1 - abs(r[i])) for i in inleaf)
                h > 0 || continue
                F[rows, k] .+= shrinkage * (K - 1) / K * sum(r[i] for i in inleaf) / h
            end
        end
        P = exp.(F .- maximum(F; dims = 2))
        P ./= sum(P; dims = 2)
    end
    P
end

"""
    rstar(x; split = true, uncertainty = false, nsimulations = 1000,
          training_proportion = 0.7, rng = Random.default_rng(), kwargs...)

``R^*`` of Lambert and Vehtari (2022), "R*: A robust MCMC convergence diagnostic
with uncertainty using decision tree classifiers": how well a classifier tells
from which chain a held-out draw comes, over all variables together. It is the
accuracy on the held-out draws times the number of chains, so about 1 when the
chains cannot be told apart and at most the number of chains.

`x` is an iterations × chains × variables array, a vector with one
iterations × chains matrix per variable, or such a matrix for one variable:

```julia
rstar([draws_matrix(post, name) for name in ("alpha", "beta", "sigma")])
```

By default each chain is split in two, as the paper recommends, which doubles the
number of chains. A proportion `training_proportion` of the draws of each chain,
taken at random, trains the classifier, so ``R^*`` varies between calls; pass
`rng` for a reproducible value. With `uncertainty = true` the result is a vector
of `nsimulations` values, with the predicted chains drawn from the classifier's
probabilities (algorithm 2 of the paper). It is `NaN` for non-finite draws or
fewer than two draws per (split) chain.

The classifier is a small built-in version of the paper's gradient boosted trees,
with the paper's settings as defaults of the other keywords: `ntrees = 50`,
`nsplits = 3` (splits per tree), `shrinkage = 0.1` and `minobs = 10` (draws per
leaf). Each variable is split at one of its `nbins = 64` quantiles.
The R package `posterior` uses a random forest by default, so its values differ.
"""
rstar(x::AbstractArray{<:Real, 3}; kwargs...) =
    _rstar(Matrix{Float64}[x[:, :, v] for v in axes(x, 3)]; kwargs...)
rstar(x::AbstractVector{<:AbstractMatrix}; kwargs...) =
    _rstar(Matrix{Float64}[draws_matrix(d) for d in x]; kwargs...)
rstar(x; kwargs...) = _rstar(Matrix{Float64}[draws_matrix(x)]; kwargs...)

"`rstar` of a vector with one iterations × chains matrix per variable."
function _rstar(draws::Vector{Matrix{Float64}}; split = true, uncertainty = false,
        nsimulations::Integer = 1000, training_proportion = 0.7,
        rng::AbstractRNG = Random.default_rng(), kwargs...)
    0 < training_proportion < 1 || throw(ArgumentError(
        "training_proportion must be between 0 and 1"))
    nsimulations >= 1 || throw(ArgumentError("nsimulations must be at least 1"))
    isempty(draws) && throw(ArgumentError("rstar needs at least one variable"))
    allequal(size.(draws)) || throw(DimensionMismatch(
        "the variables need the same numbers of iterations and chains"))
    split && (draws = _split_chains.(draws))
    n, m = size(draws[1])
    (n < 2 || any(d -> any(!isfinite, d), draws)) && return uncertainty ? fill(NaN, nsimulations) : NaN
    X = reduce(hcat, vec.(draws))
    chain = repeat(1:m; inner = n)
    ntrain = clamp(round(Int, training_proportion * n), 1, n - 1)
    train = reduce(vcat, [(j - 1) * n .+ randperm(rng, n)[1:ntrain] for j in 1:m])
    test = setdiff(1:(n * m), train)
    P = _boosted_probs(X, chain, m, train; kwargs...)
    if uncertainty
        # A chain drawn from the probabilities is the right one with that chain's probability
        p = [P[i, chain[i]] for i in test]
        return [m * mean(rand(rng) < q for q in p) for _ in 1:nsimulations]
    end
    m * mean(argmax(view(P, i, :)) == chain[i] for i in test)
end

"Effective sample size of a matrix of draws (no splitting), as `posterior::ess_basic` computes it."
function _ess(x::AbstractMatrix)
    n, m = size(x)
    (any(!isfinite, x) || n < 3) && return NaN
    acov = reduce(hcat, [autocov(x[:, j], 0:(n - 1); demean = true) for j in 1:m])
    chain_var = acov[1, :] .* n ./ (n - 1)
    mean_var = mean(chain_var)
    var_plus = mean_var * (n - 1) / n + (m > 1 ? var(vec(mean(x; dims = 1))) : 0.0)
    var_plus == 0 && return NaN
    r(t) = 1 - (mean_var - mean(acov[t + 1, :])) / var_plus   # lag t
    rho = zeros(n)
    t = 0
    even, odd = 1.0, r(1)
    rho[1], rho[2] = even, odd
    while t < n - 5 && !isnan(even + odd) && even + odd > 0
        t += 2
        even, odd = r(t), r(t + 1)
        if even + odd >= 0
            rho[t + 1], rho[t + 2] = even, odd
        end
    end
    max_t = t
    even > 0 && (rho[max_t + 1] = even)
    t = 0
    while t <= max_t - 4
        t += 2
        if rho[t + 1] + rho[t + 2] > rho[t - 1] + rho[t]
            rho[t + 1] = (rho[t - 1] + rho[t]) / 2
            rho[t + 2] = rho[t + 1]
        end
    end
    S = n * m
    tau = -1 + 2 * sum(rho[1:max_t]) + rho[max_t + 1]
    S / max(tau, 1 / log10(S))
end

"""
    ess_bulk(x)

Bulk effective sample size: the ESS of the rank-normalized split chains.
"""
ess_bulk(x) = _ess(rank_normalize(_split_chains(draws_matrix(x))))

"""
    ess_basic(x) / ess_mean(x)

Effective sample size for the mean (split chains, no rank normalization).
"""
ess_basic(x) = _ess(_split_chains(draws_matrix(x)))
const ess_mean = ess_basic

"""
    ess_quantile(x, p)

Effective sample size for the `p` quantile: the ESS of the indicator
``I(θ ≤ \\hat{q}_p)``.
"""
function ess_quantile(x, p)
    s = _split_chains(draws_matrix(x))
    q = quantile(vec(s), p)
    _ess(Float64.(s .<= q))
end

"""
    ess_tail(x)

Tail effective sample size: the minimum of the ESS of the 5% and 95% quantiles.
"""
ess_tail(x) = min(ess_quantile(x, 0.05), ess_quantile(x, 0.95))

"""
    mcse_mean(x)

Monte Carlo standard error of the posterior mean, ``sd/\\sqrt{ESS}``.
"""
mcse_mean(x) = std(vec(draws_matrix(x))) / sqrt(ess_mean(x))

"""
    mcse_quantile(x, p)

Monte Carlo standard error of the `p` quantile, from the ESS of the indicator
and the beta distribution of the cumulative probability (as in `posterior`).
"""
function mcse_quantile(x, p)
    s = draws_matrix(x)
    v = sort(vec(s))
    S = length(v)
    ess = ess_quantile(s, p)
    a, b = p * ess + 1, (1 - p) * ess + 1   # Beta for the cdf value
    lo, hi = quantile(Beta(a, b), 0.1586553), quantile(Beta(a, b), 0.8413447)
    th1 = v[clamp(floor(Int, lo * S), 1, S)]
    th2 = v[clamp(ceil(Int, hi * S), 1, S)]
    (th2 - th1) / 2
end

"""
    draws_summary(x; probs = (0.05, 0.95))

A named tuple with the mean, sd, quantiles, ``\\hat{R}``, bulk and tail ESS and
the MCSE of the mean and quantiles of a set of draws (iterations × chains).
"""
function draws_summary(x; probs = (0.05, 0.95))
    s = draws_matrix(x)
    v = vec(s)
    (mean = mean(v), sd = std(v), q_lo = quantile(v, probs[1]), q_hi = quantile(v, probs[2]),
     rhat = rhat(s), ess_bulk = ess_bulk(s), ess_tail = ess_tail(s),
     mcse_mean = mcse_mean(s), mcse_q_lo = mcse_quantile(s, probs[1]),
     mcse_q_hi = mcse_quantile(s, probs[2]))
end

export draws_matrix, rank_normalize, rhat, rhat_basic, rhat_nested, rstar, ess_bulk,
    ess_tail, ess_basic, ess_mean, ess_quantile, mcse_mean, mcse_quantile, draws_summary
