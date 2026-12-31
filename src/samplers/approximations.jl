# Optimization and approximate inference with DynamicHMC models, in place of CmdStan's optimize,
# laplace, variational and pathfinder methods. The methods are in ext/DynamicHMCExt.

"""
    unconstrained_logdensity(model, t) -> Function

The log density of `model` on the unconstrained scale of transformation `t`,
the log Jacobian included (Stan's `lp__`), as a function of a vector.

Needs `using DynamicHMC`.
"""
function unconstrained_logdensity end

"""
    draws_df(t, X) -> DataFrame

The draws in the columns of `X` (on the unconstrained scale of `t`) as a
DataFrame of the parameters, with Stan's column names.

Needs `using DynamicHMC`.
"""
function draws_df end

"""
    optim_runs(model, t; starts = 40, rng = Xoshiro(1)) -> DataFrame

L-BFGS on the unconstrained scale, with the log Jacobian of `t` (the target of
Pathfinder and of Stan's `lp__`), from `starts` random starting points uniform
on (-2, 2), as Stan's default inits; in place of multi-path Pathfinder. One row
per run: the log density at the end (`lp`; -Inf: the run failed, e.g. it
started outside the support), whether L-BFGS converged, and the end point `θ`
on the scale of the parameters.

Needs `using DynamicHMC`.
"""
function optim_runs end

"""
    optim_init(model, t; starts = 10, init = nothing, rng = Xoshiro(1)) -> NamedTuple

As [`optim_runs`](@ref), from `starts` random starting points (or from `init`),
but returns only the optimum with the highest log density, on the scale of the
parameters: initial values in place of Stan's Pathfinder.

Needs `using DynamicHMC`.
"""
function optim_init end

"""
    dhmc_laplace(model, t; ad = :ForwardDiff, ndraws = 4000, rng = default_rng(), h = 1e-5)
        -> (; post, converged)

A Laplace approximation on the unconstrained scale of `t` (Stan's `laplace`
with `jacobian = true`): L-BFGS to the mode with the gradient of `ad`, the
Hessian by central differences of the gradient, and `ndraws` draws of the
normal approximation as a DataFrame `post`.

Needs `using DynamicHMC`.
"""
function dhmc_laplace end

"""
    laplace_pareto_k(model, t, θ̂; ndraws = 1000, rng = Xoshiro(1), h = 1e-5) -> Float64

A normal (Laplace) approximation on the unconstrained scale of `t` at the
optimum `θ̂` (a NamedTuple; Hessian as in [`dhmc_laplace`](@ref)), used as
importance sampling proposal for the posterior, as Pathfinder uses its normal
approximations. Returns the Pareto k of the importance ratios (k < 0.7: a
good approximation).

Needs `using DynamicHMC`.
"""
function laplace_pareto_k end

"""
    advi(model, t; family = :meanfield, draws = 4000, n_mc = 1000, rng = default_rng()) -> DataFrame

ADVI: the normal approximation (on the unconstrained scale of `t`) that maximizes
the ELBO, mean-field (`family = :meanfield`, diagonal covariance) or full-rank
(`:fullrank`). The ELBO is estimated with `n_mc` fixed standard normal draws and
maximized with L-BFGS. Returns `draws` draws of the parameters, with `log_p__`
(the log density) and `log_g__` (the approximation's log density), as CmdStan's
`Variational`, and the approximation itself as metadata `"q"`.

Needs `using DynamicHMC`.
"""
function advi end

"""
    pathfinder(model, t; init, draws = 1000, n_elbo = 200, rng = default_rng()) -> DataFrame

Single-path Pathfinder with exact Hessians: L-BFGS from the unconstrained point
`init` towards the mode; at each point of the path with a positive definite
negative Hessian the normal approximation there (inverse negative Hessian as
covariance) is formed and its ELBO estimated with `n_elbo` draws; the one with
the largest ELBO gives `draws` draws, with `lp__` and `lp_approx__` as
CmdStan's `Pathfinder`.

Needs `using DynamicHMC`.
"""
function pathfinder end

export
    unconstrained_logdensity,
    draws_df,
    optim_runs,
    optim_init,
    dhmc_laplace,
    laplace_pareto_k,
    advi,
    pathfinder
