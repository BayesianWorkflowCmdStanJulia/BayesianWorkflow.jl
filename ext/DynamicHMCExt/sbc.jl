# Simulation-based calibration checking with DynamicHMC.jl.

function dhmc_sbc_run(model, t, generate, S::Integer; vars, M::Integer = 100,
        ndraws::Integer = 1000, nchains::Integer = 4, seed::Integer = 1, ntasks::Integer = 1,
        derived = identity, fit = nothing, kwargs...)
    rng = Xoshiro(seed)
    sims = [generate(rng) for _ in 1:S]
    function one_sim(s)
        truth, data = sims[s]
        m = model(data)
        frng = Xoshiro(seed + s)
        res = try
            if isnothing(fit)
                r = dhmc_sample(m, t; ndraws, nchains, rng = frng, kwargs...)
                (post = derived(posterior_df(r)), div = divergences(r), nch = nchains)
            else
                (post = derived(fit(m, t, frng)), div = 0, nch = 0)
            end
        catch err
            err isa InterruptException && rethrow()
            nothing
        end
        isnothing(res) && return NamedTuple[]
        (; post, div, nch) = res
        max_rhat = nch > 1 ? maximum(v -> rhat(reshape(Float64.(post[!, string(v)]), :, nch)), vars) : NaN
        sbc_rows(s, truth, post, vars; M, seed, divergent = div, max_rhat)
    end
    results = Vector{Vector{NamedTuple}}(undef, S)
    # the first fit runs alone, so the code is compiled once
    S >= 1 && (results[1] = one_sim(1))
    next = Threads.Atomic{Int}(2)
    @sync for _ in 1:max(ntasks, 1)
        Threads.@spawn while true
            s = Threads.atomic_add!(next, 1)
            s > S && break
            results[s] = one_sim(s)
        end
    end
    DataFrame(reduce(vcat, results; init = NamedTuple[]))
end
