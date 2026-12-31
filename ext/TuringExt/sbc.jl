# Simulation-based calibration checking with Turing.jl. The docstring is in src/samplers/sbc.jl.

function turing_sbc_run(model, generate, S::Integer; vars, M::Integer = 100,
        ndraws::Integer = 1000, nchains::Integer = 4, seed::Integer = 1,
        derived = identity, fit = nothing, kwargs...)
    rng = Xoshiro(seed)
    sims = [generate(rng) for _ in 1:S]
    rows = map(1:S) do s
        truth, data = sims[s]
        m = model(data)
        frng = Xoshiro(seed + s)
        # without the log messages of every fit: the divergences are in the table
        res = try Base.CoreLogging.with_logger(Base.CoreLogging.NullLogger()) do
            if isnothing(fit)
                chn = turing_sample(m; ndraws, nchains, rng = frng, kwargs...)
                (post = derived(posterior_df(chn)), div = divergences(chn), nch = nchains)
            else
                (post = derived(fit(m, frng)), div = 0, nch = 0)
            end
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
    DataFrame(reduce(vcat, rows; init = NamedTuple[]))
end
