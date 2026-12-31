# The functions for DynamicHMC.jl that only this suite has. Their methods are in the
# DynamicHMCExt extension, which `using DynamicHMC` loads.

"""
    post_means(post::DataFrame, t) -> NamedTuple

The posterior means of the columns of `post` as a NamedTuple of the shape of
transformation `t` (scalars and vectors only), e.g. as `init` for `dhmc_sample`.

Needs `using DynamicHMC`.
"""
function post_means end

"""
    lp_draws(r::DHMCResult, model) -> Vector{Float64}

The log density of `model` with the log Jacobian of `r.transformation` (the
analogue of Stan's `lp__`, up to a constant) of each draw, chains stacked as in
`posterior_df(r)`.

Needs `using DynamicHMC`.
"""
function lp_draws end

# Variants of `dhmc_sample`: Stan's default initial values, one chain per initial value, and
# log densities with a hand-written gradient.

"""
    stan_init(rng, t; fixed...) -> NamedTuple

Stan's default initial values for transformation `t`: every parameter drawn
uniformly on (-2, 2) on the unconstrained scale. The values in `fixed` replace
the drawn ones.

Needs `using DynamicHMC`.
"""
function stan_init end

"""
    dhmc_sample_inits(model, t, inits; rng = default_rng(), kwargs...) -> DHMCResult

One chain from each initial value in `inits` (a vector of NamedTuples, as Stan's
`init` with one value per chain), combined in one result. `kwargs` are passed on
to `dhmc_sample`.

Needs `using DynamicHMC`.
"""
function dhmc_sample_inits end

"""
    dhmc_sample_stan_inits(model, t; rng = default_rng(), nchains = 4, radius = 2.0, kwargs...)
        -> (; r, failed)

Stan's default initialization for DynamicHMC: each chain starts at a point drawn
uniformly from (-radius, radius) on the unconstrained scale, redrawn (up to 100
times) while the log density is not finite there. (`dhmc_sample` itself does not
redraw: a starting point with zero density stops it with "Starting point has
non-finite density".)

One chain is run from each starting point; a chain that stops with an error is
left out of the result `r`, and its error message is kept in `failed`
(chain => message).

Needs `using DynamicHMC`.
"""
function dhmc_sample_stan_inits end

"""
    dhmc_sample_gradient(∇ℓ, t; ndraws = 1000, nchains = 4, rng = default_rng(),
                         warmup_stages = default_warmup_stages(), init = nothing) -> DHMCResult

`dhmc_sample` for a LogDensityProblems object `∇ℓ` that computes its own gradient
(e.g. a [`ManualGradient`](@ref)), with transformation `t` for the starting point
and the names of the draws.

Needs `using DynamicHMC`.
"""
function dhmc_sample_gradient end

"""
    manual_logdensity_and_gradient(f, t, x) -> (lp, gradient)

The log density and its gradient at the unconstrained point `x`, from a
hand-written `f(θ)` that returns the log density on the constrained scale and a
Dict (or NamedTuple) of its derivatives with respect to each component of `θ`.
`t` is a NamedTuple transformation of `asℝ`, `asℝ₊`, `as(Vector, n)` and
`as(Vector, asℝ₊, n)` components; the log Jacobian of the `exp` transforms is
added here.

Needs `using DynamicHMC`.
"""
function manual_logdensity_and_gradient end

"""
    ManualGradient(ℓ, f)

A log density `ℓ` (a `TransformedLogDensity`) with the hand-written gradient of
`f` (see [`manual_logdensity_and_gradient`](@ref)), for `dhmc_sample(...; ad = :manual)`.
A notebook loads LogDensityProblemsAD.jl and adds the method for its model, e.g.

```julia
using LogDensityProblemsAD, TransformedLogDensities
LogDensityProblemsAD.ADgradient(::Val{:manual}, ℓ::TransformedLogDensity{<:Any, MyModel}) =
    ManualGradient(ℓ, θ -> my_logpost_grad(ℓ.log_density_function, θ))
```
"""
struct ManualGradient{L, F}
    ℓ::L
    f::F
end

export
    post_means,
    lp_draws,
    stan_init,
    dhmc_sample_inits,
    dhmc_sample_stan_inits,
    dhmc_sample_gradient,
    ManualGradient,
    manual_logdensity_and_gradient
