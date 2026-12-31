# Pareto-smoothed importance weights and the LOO-PIT. `psisloo` and `waic` are in
# StatBookSuiteTools.jl.

"""
    psis_weights(log_lik; reff=1)

Pareto-smoothed importance weights for leave-one-out cross-validation.
`log_lik` is a matrix of log likelihoods (draws × observations).

Returns `(weights, ks)`: a matrix of weights (draws × observations), each
column normalized to sum to 1, and the Pareto k value of each observation.
"""
function psis_weights(log_lik::AbstractMatrix{<:Real}; reff=1)
    ndraws, nobs = size(log_lik)
    res = PSIS.psis(reshape(-log_lik, ndraws, 1, nobs), reff; warn=false)
    logw = reshape(res.log_weights, ndraws, nobs)
    w = exp.(logw .- logsumexp(logw; dims=1))
    (w, vec(collect(res.pareto_shape)))
end

"""
    loo_pit(y_rep, y, log_lik; reff=1)

Leave-one-out probability integral transform: for each observation, the
PSIS-weighted share of the replicated values `y_rep` (draws × observations)
that are at most `y[i]`. Meant for continuous outcomes.
"""
function loo_pit(y_rep::AbstractMatrix{<:Real}, y::AbstractVector{<:Real},
        log_lik::AbstractMatrix{<:Real}; reff=1)
    w, _ = psis_weights(log_lik; reff)
    [sum(view(w, :, i) .* (view(y_rep, :, i) .<= y[i])) for i in eachindex(y)]
end

"""
    importance_weights(log_ratios)

Pareto-smoothed importance weights for one vector of log importance ratios,
for example `(α - 1) .* log_prior` to power-scale a prior by `α`.

Returns `(weights, k)`: the weights normalized to sum to 1, and the Pareto k
value (k < 0.7 means the reweighting can be trusted).
"""
function importance_weights(log_ratios::AbstractVector{<:Real})
    res = PSIS.psis(reshape(collect(float.(log_ratios)), :, 1, 1); warn=false)
    logw = vec(res.log_weights)
    (exp.(logw .- logsumexp(logw)), only(res.pareto_shape))
end

export
    importance_weights,
    psis_weights,
    loo_pit
