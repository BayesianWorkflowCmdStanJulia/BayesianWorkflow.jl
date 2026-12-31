# DynamicHMC.jl: the result type and the functions of the DynamicHMCExt extension, which
# `using DynamicHMC` loads. Their methods are in ext/DynamicHMCExt.

"""
The result of [`dhmc_sample`](@ref): the transformation, the parameter names
in Stan's column order, one DynamicHMC result per chain and the elapsed time
of each chain in seconds (warmup included).
"""
struct DHMCResult{T,R}
    transformation::T
    names::Vector{String}
    chains::Vector{R}
    elapsed::Vector{Float64}
end

"""
    dhmc_sample(model, t; ndraws = 1000, nchains = 4, rng = default_rng(),
                ad = :ForwardDiff, reporter = NoProgressReport(),
                warmup_stages = default_warmup_stages(), init = nothing) -> DHMCResult

Sample `model` (a callable returning the log density for a NamedTuple of
parameters) with DynamicHMC's NUTS, using transformation `t` for the
constraints. The Jacobian of `t` is added by `TransformedLogDensity`, so the
model itself is written on the constrained scale, as in Stan.

Chains run one after another; `ndraws` is per chain, after warmup. The
elapsed time of each chain is kept in `elapsed` (see [`dhmc_elapsed`](@ref));
the first chain of a model also includes Julia's compilation of its code.

`init` is a NamedTuple of starting values for the parameters, as Stan's
`init`; every chain starts there. By default DynamicHMC draws a random starting
point on the unconstrained scale for each chain.

`ad` is the automatic differentiation backend. The default, ForwardDiff, is
fastest for models with up to a few dozen parameters. `ad = :ReverseDiff` uses
ReverseDiff with a compiled tape, which is much faster for models with
hundreds of parameters; a compiled tape is only valid when the log density has
no `if`s or loops whose path depends on the parameter values.

Needs `using DynamicHMC`.
"""
function dhmc_sample end

"""
    draws_array(r::DHMCResult) -> Array{Float64,3}
    draws_array(chn::Chains) -> Array{Float64,3}

The draws of the parameters (on the constrained scale) as a `draws × chains × parameters`
array, parameters in the order of `posterior_df`.

Needs `using DynamicHMC` for a `DHMCResult`, and `using Turing; using MCMCChains: Chains` for `Chains`.
"""
function draws_array end

"""
    tree_summary(r::DHMCResult)

DynamicHMC's summary of the NUTS tree statistics (acceptance rate, tree
depth, divergences), over all chains.

Needs `using DynamicHMC`.
"""
function tree_summary end

"""
    OrderedVector(n)

Transform `n` real numbers to an increasing vector of length `n`, as Stan's
`ordered[n]`: `y[1] = x[1]`, `y[i] = y[i-1] + exp(x[i])`. Use it in `as`, e.g.
`as((cutpoints = OrderedVector(6),))`.

Needs `using DynamicHMC`.
"""
function OrderedVector end

"""
    dhmc_summary(r::DHMCResult, pars = nothing) -> DataFrame
    dhmc_summary(post::DataFrame, pars = nothing; nchains = 4) -> DataFrame

Mean, standard deviation, bulk ESS and R̂ per parameter element. The second method does the
same for a table of draws with the chains stacked, as `posterior_df(r)` returns it, so
columns computed from the draws (transformed parameters, generated quantities) can be
summarized too.

`pars` (Symbols or Strings) selects parameters. A name selects the scalar of that name and
every element of a container (`:b` selects `"b.1"`, `"b.2"`, …), in the order of `pars`.
"""
function dhmc_summary end

function dhmc_summary(post::DataFrame, pars = nothing; nchains::Integer = 4)
    A = reshape(Matrix{Float64}(post), nrow(post) ÷ nchains, nchains, ncol(post))
    summary_df(A, names(post), pars)
end

"""
    dhmc_elapsed(r::DHMCResult) -> Float64
    dhmc_elapsed(post::DataFrame) -> Union{Float64, Missing}

The elapsed time in seconds of all chains of a DynamicHMC run (they run one
after another). `posterior_df(r)` keeps it as the metadata `"dhmc_elapsed"`
of the DataFrame, so it can be found from the draws; `missing` for a DataFrame
without it, e.g. draws from a prior or a quadratic approximation.
"""
dhmc_elapsed(r::DHMCResult) = sum(r.elapsed)
dhmc_elapsed(post::DataFrame) = metadata(post, "dhmc_elapsed", missing)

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
    DHMCResult,
    dhmc_sample,
    draws_array,
    dhmc_summary,
    tree_summary,
    dhmc_elapsed,
    OrderedVector,
    post_means,
    lp_draws,
    stan_init,
    dhmc_sample_inits,
    dhmc_sample_stan_inits,
    dhmc_sample_gradient,
    ManualGradient,
    manual_logdensity_and_gradient
