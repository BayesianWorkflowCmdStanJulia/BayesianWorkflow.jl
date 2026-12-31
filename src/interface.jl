# Generic functions that the notebooks of all three projects call and only this suite has.
# Their methods are in the extension of each sampler: CmdStanExt (`using CmdStan`),
# DynamicHMCExt (`using DynamicHMC`) and TuringExt (`using Turing; using MCMCChains: Chains`).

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
    stanc_warnings(source::AbstractString; pedantic = true) -> String
    stanc_warnings(m::StanModel; pedantic = true) -> String

The warnings stanc gives for a Stan program, with `--warn-pedantic` when
`pedantic = true` (as cmdstanr's `cmdstan_model(file, pedantic = TRUE)`).
Returns an empty string when there are none. Throws an `ErrorException` with
stanc's message if the program does not compile.

Implemented in the CmdStan extension: needs `using CmdStan` and a CmdStan installation.
"""
function stanc_warnings end

# The functions of this package whose methods are in an extension, with the packages that load
# it. StatBookSuiteTools.jl has the same table for its functions.
const EXTENSION_FUNCTIONS = (
    CmdStanExt = ("CmdStan.jl", "using CmdStan",
        (:draws_matrix, :stanc_warnings, :sbc_run)),
    DynamicHMCExt = ("DynamicHMC.jl", "using DynamicHMC",
        (:draws_matrix, :divergences, :divergent_draws, :diagnostics, :post_means, :lp_draws,
         :stan_init, :dhmc_sample_inits, :dhmc_sample_stan_inits, :dhmc_sample_gradient,
         :manual_logdensity_and_gradient, :unconstrained_logdensity, :draws_df, :optim_runs,
         :optim_init, :dhmc_laplace, :laplace_pareto_k, :advi, :pathfinder, :dhmc_sbc_run,
         :draws_nt)),
    TuringExt = ("Turing.jl", "using Turing; using MCMCChains: Chains",
        (:draws_matrix, :divergences, :divergent_draws, :diagnostics, :treedepth_hits,
         :turing_sbc_run, :draws_nt)),
)

# A MethodError for a function of an extension that isn't loaded says how to load it.
function extension_error_hint(io, exc, argtypes, kwargs)
    f = exc.f
    f isa Function || return
    if parentmodule(f) === (@__MODULE__)
        for (ext, (package, load, functions)) in pairs(EXTENSION_FUNCTIONS)
            nameof(f) in functions && Base.get_extension((@__MODULE__), ext) === nothing || continue
            print(io, "\n$(nameof(f)) has methods for $package once it is loaded: run `$load` first.")
        end
    elseif parentmodule(f) === StatBookSuiteTools &&
            nameof(f) in last(StatBookSuiteTools.EXTENSION_FUNCTIONS.TuringExt) &&
            Base.get_extension((@__MODULE__), :TuringExt) === nothing
        # StatBookSuiteTools.jl's own hint says `using Turing, MCMCChains`
        print(io, "\nNext to BayesianWorkflow.jl, load only `Chains` from MCMCChains, which has an " *
            "`rhat` of its own: `using Turing; using MCMCChains: Chains`.")
    end
end
