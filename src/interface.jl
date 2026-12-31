# Generic functions that the notebooks of all three projects call. Their methods are in the
# extension of each sampler: CmdStanExt (`using CmdStan`), DynamicHMCExt (`using DynamicHMC`)
# and TuringExt (`using Turing; using MCMCChains: Chains`).

"""
    posterior_df(result) -> DataFrame

The draws of a fit as a `DataFrame` with one column per parameter element
(`"mu"`, `"b.1"`, …), chains stacked.

Methods:
* `StanResult`, `QuapResult`: the CmdStanExt extension (`using CmdStan`).
* `DHMCResult`: the DynamicHMCExt extension (`using DynamicHMC`).
* `Chains`: the TuringExt extension (`using Turing; using MCMCChains: Chains`).
* `DHMCQuap`, `TuringQuap`: draws from the quadratic approximation.
"""
function posterior_df end

"""
    distr(q)

A quadratic approximation as a distribution: `Normal` for one parameter,
otherwise `MvNormal`.

Methods:
* `QuapResult`: the CmdStanExt extension (`using CmdStan`).
* `DHMCQuap`, `TuringQuap`: the results of `dhmc_quap` and `turing_quap`.
"""
function distr end

"""
    pointwise_loglik(f, result) -> Matrix{Float64}

The pointwise log likelihood, draws × observations, for PSIS and WAIC: row `s`
is `f(θ)` for draw `s`. The methods are in the DynamicHMCExt extension
(`using DynamicHMC`) and the TuringExt extension (`using Turing; using MCMCChains: Chains`), where the
first argument is the Turing model.
"""
function pointwise_loglik end

"""
    divergences(result) -> Int
    divergent_draws(result) -> Vector{Bool}
    diagnostics(result, vars) -> DataFrame

The number of divergent transitions, whether each draw ended with one, and a
convergence summary (mean, sd, 5% and 95% quantiles, R-hat, bulk and tail ESS,
divergences, tree-depth hits) of the parameter elements `vars`. The methods are in the
DynamicHMCExt extension (`using DynamicHMC`) and the TuringExt extension
(`using Turing; using MCMCChains: Chains`); `diagnostics` also has one for a table of draws.
"""
function divergences end
@doc (@doc divergences) function divergent_draws end
@doc (@doc divergences) function diagnostics end

"""
    incomplete_chains(fit::StanResult) -> Vector{Int}

The chains of a CmdStan.jl `Sample` run with fewer draws than asked for (a
chain that stopped early, or failed in a run with `throw_on_error = false`).
`posterior_df(fit)` and `draws_matrix(fit, name)` leave them out, with a
warning; `compare_with_stan` reports them as `dropped_chains`. Needs
`using CmdStan`.
"""
function incomplete_chains end

# Functions implemented in the CmdStan extension (ext/CmdStanExt.jl), loaded with
# `using CmdStan`. Without CmdStan.jl they have no methods; an error hint (see
# `extension_error_hint`, registered in `__init__`) says to load it.

"""
    fit_summary(fit::StanResult, pars = nothing; kwargs...) -> DataFrame

CmdStan's `stansummary` of `fit` as a `DataFrame`, restricted to `pars`
(Symbols or Strings) when given. A name selects the scalar of that name and
every element of a container (`:b` selects `"b[1]"`, `"b[2]"`, …). Names
that are not in the summary are ignored. Keywords go to `stan_summary`
(e.g. `percentiles = [5.5, 50, 94.5]`).

Replaces v10's `describe(m, [:a, :b])`.

Implemented in the CmdStan extension: needs `using CmdStan`.
"""
function fit_summary end

"""
    stanc_warnings(source::AbstractString; pedantic = true) -> String
    stanc_warnings(m::StanModel; pedantic = true) -> String

The warnings stanc gives for a Stan program, with `--warn-pedantic` when
`pedantic = true` (as cmdstanr's `cmdstan_model(file, pedantic = TRUE)`).
Returns an empty string when there are none. Throws an `ErrorException` with
stanc's message if the program does not compile.

Implemented in the CmdStan extension: needs `using CmdStan` and a CmdStan installation.
"""
function stanc_warnings end

# The functions whose methods are in an extension, with the packages that load it
const EXTENSION_FUNCTIONS = (
    CmdStanExt = ("CmdStan.jl", "using CmdStan",
        (:posterior_df, :fit_summary, :distr, :loglik, :draws_matrix, :compare_with_stan,
         :cmdstan_info, :stanc_warnings, :incomplete_chains, :sbc_run)),
    DynamicHMCExt = ("DynamicHMC.jl", "using DynamicHMC",
        (:posterior_df, :pointwise_loglik, :draws_matrix, :divergences, :divergent_draws,
         :diagnostics, :dhmc_sample, :draws_array, :dhmc_summary, :tree_summary, :dhmc_quap,
         :transformation, :OrderedVector, :post_means, :lp_draws, :stan_init,
         :dhmc_sample_inits, :dhmc_sample_stan_inits, :dhmc_sample_gradient,
         :manual_logdensity_and_gradient, :unconstrained_logdensity, :draws_df, :optim_runs,
         :optim_init, :dhmc_laplace, :laplace_pareto_k, :advi, :pathfinder, :dhmc_sbc_run,
         :draws_nt)),
    TuringExt = ("Turing.jl", "using Turing; using MCMCChains: Chains",
        (:posterior_df, :pointwise_loglik, :draws_matrix, :divergences, :divergent_draws,
         :diagnostics, :turing_sample, :draws_array, :turing_summary, :sampler_summary,
         :turing_elapsed, :treedepth_hits, :turing_quap, :turing_model, :turing_sbc_run,
         :draws_nt)),
)

# A MethodError for a function of an extension that isn't loaded says how to load it.
function extension_error_hint(io, exc, argtypes, kwargs)
    f = exc.f
    f isa Function && parentmodule(f) === (@__MODULE__) || return
    for (ext, (package, load, functions)) in pairs(EXTENSION_FUNCTIONS)
        nameof(f) in functions && Base.get_extension((@__MODULE__), ext) === nothing || continue
        print(io, "\n$(nameof(f)) has methods for $package once it is loaded: run `$load` first.")
    end
end
