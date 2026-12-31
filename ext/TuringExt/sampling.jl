# Sampling a Turing.jl model. The docstring is in src/samplers/turing.jl.

function turing_sample(model::DynamicPPL.Model; sampler = NUTS(1000, 0.8), ndraws::Integer = 1000,
        nchains::Integer = 4, rng::AbstractRNG = Random.default_rng(), ensemble = MCMCSerial(),
        init = nothing, progress::Bool = false, kwargs...)
    kw = isnothing(init) ? (; kwargs...) :
        (; initial_params = init isa AbstractVector ? init_strategy.(init) : fill(init_strategy(init), nchains), kwargs...)
    # The first draw Turing keeps is the last warmup transition: discard one more.
    if sampler isa Union{NUTS,HMCDA} && sampler.n_adapts > 0 && !haskey(kw, :discard_adapt) && !haskey(kw, :discard_initial)
        kw = (; kw..., discard_initial = sampler.n_adapts + 1)
    end
    sample(rng, model, sampler, ensemble, ndraws, nchains; chain_type = Chains, progress, kw...)
end

init_strategy(init::NamedTuple) = InitFromParams(init)
init_strategy(init) = init      # e.g. InitFromUniform(-2, 2)
