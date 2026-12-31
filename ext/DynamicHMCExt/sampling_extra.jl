# Variants of `dhmc_sample`: Stan's default initial values, one chain per initial value,
# and log densities with a hand-written gradient.

# Combine single-chain results of the same model into one result
combine_results(rs) = DHMCResult(rs[1].transformation, rs[1].names, reduce(vcat, [r.chains for r in rs]),
    reduce(vcat, [r.elapsed for r in rs]))

stan_init(rng::AbstractRNG, t; fixed...) =
    merge(TransformVariables.transform(t, 4 .* rand(rng, TransformVariables.dimension(t)) .- 2), values(fixed))

dhmc_sample_inits(model, t, inits; rng::AbstractRNG = Random.default_rng(), kwargs...) =
    combine_results([dhmc_sample(model, t; nchains = 1, rng, init, kwargs...) for init in inits])

function dhmc_sample_stan_inits(model, t; rng::AbstractRNG = Random.default_rng(), nchains::Integer = 4,
        radius = 2.0, kwargs...)
    ℓ = TransformedLogDensity(t, model)
    n = TransformVariables.dimension(t)
    draw() = radius .* (2 .* rand(rng, n) .- 1)
    runs = map(1:nchains) do c
        q = draw()
        for _ in 1:100
            isfinite(LogDensityProblems.logdensity(ℓ, q)) && break
            q = draw()
        end
        try
            dhmc_sample(model, t; nchains = 1, rng, init = TransformVariables.transform(t, q), kwargs...)
        catch e
            c => first(split(sprint(showerror, e), "\n"))
        end
    end
    ok = filter(x -> !(x isa Pair), runs)
    isempty(ok) && error("all chains failed: $(runs)")
    (; r = combine_results(ok), failed = filter(x -> x isa Pair, runs))
end

function dhmc_sample_gradient(∇ℓ, t; ndraws::Integer = 1000, nchains::Integer = 4,
        rng::AbstractRNG = Random.default_rng(), warmup_stages = default_warmup_stages(), init = nothing)
    initialization = isnothing(init) ? () : (q = collect(Float64, TransformVariables.inverse(t, init)),)
    elapsed = Float64[]
    chains = map(1:nchains) do _
        t0 = time_ns()
        ch = mcmc_with_warmup(rng, ∇ℓ, ndraws; reporter = NoProgressReport(), warmup_stages, initialization)
        push!(elapsed, (time_ns() - t0) / 1e9)
        ch
    end
    names = flat_names(TransformVariables.transform(t, chains[1].posterior_matrix[:, 1]))
    DHMCResult(t, names, chains, elapsed)
end

function manual_logdensity_and_gradient(f, t, x)
    all(isfinite, x) || return -Inf, zeros(length(x))
    θ = TransformVariables.transform(t, x)
    lp, g = f(θ)
    G = Float64[]
    for k in keys(θ)
        tr = getfield(t, :inner)[k]
        if tr isa TransformVariables.TVExp || tr isa TransformVariables.ArrayTransformation{<:TransformVariables.TVExp}
            lp += sum(log, θ[k])                     # log Jacobian of exp
            append!(G, g[k] .* θ[k] .+ 1)
        else
            append!(G, g[k])
        end
    end
    isfinite(lp) || return -Inf, zeros(length(x))
    lp, G
end

LogDensityProblems.capabilities(::Type{<:ManualGradient}) = LogDensityProblems.LogDensityOrder{1}()
LogDensityProblems.dimension(g::ManualGradient) = LogDensityProblems.dimension(g.ℓ)
LogDensityProblems.logdensity(g::ManualGradient, x) = LogDensityProblems.logdensity(g.ℓ, x)
LogDensityProblems.logdensity_and_gradient(g::ManualGradient, x) =
    manual_logdensity_and_gradient(g.f, g.ℓ.transformation, x)
