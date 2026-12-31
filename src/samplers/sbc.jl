# Simulation-based calibration checking (chapter 14): a run with each sampler, and the ranks
# that the three share. The methods are in the extensions.

"""
    sbc_run(model, generate, S; vars, M = 100, sampler = Sample(), seed = 1, ntasks = 1,
            cleanup = true, kwargs...) -> DataFrame

Run SBC for a `StanModel`. `generate(rng)` returns `(truth, data)`: a NamedTuple
(or Dict) of true values, keyed by the names in `vars`, and the data for Stan.
All `S` datasets are generated first; then the model is fit to each with `sampler`,
the draws of each variable are thinned to `M` nearly independent draws, and the
rank of the true value is computed. `vars` are column names of `DataFrame(fit)`
(e.g. `"beta.1"`). With `ntasks > 1` that many CmdStan runs go on at the same
time (each run's chains are separate processes as well). With `cleanup = true` the
files of each run (output CSVs, logs, data) are removed once its ranks are computed,
which keeps the model's directory small over thousands of runs.

Returns a DataFrame with columns `sim`, `variable`, `rank`, `truth`, `mean`,
`sd`, `divergent` and `max_rhat` (the largest rank-normalized R-hat of `vars`).
Simulations whose fit failed are left out. Further keyword arguments go to `stan`.

Needs `using CmdStan`.
"""
function sbc_run end

"""
    dhmc_sbc_run(model, t, generate, S; vars, M = 100, ndraws = 1000, nchains = 4,
                 seed = 1, ntasks = 1, derived = identity, fit = nothing, kwargs...) -> DataFrame

Simulation-based calibration checking with DynamicHMC.jl: the counterpart of [`sbc_run`](@ref)
(CmdStan.jl), with the same arguments where possible and the same result.

* `generate(rng)` returns `(truth, data)`: the true values of the test quantities (a
  NamedTuple) and a simulated dataset, as for `sbc_run`.
* `model(data)` builds the model (a callable log density) for a dataset; `t` is its
  transformation. These two take the place of `sbc_run`'s `StanModel`.
* Each dataset is fit with `dhmc_sample(model(data), t; ndraws, nchains, rng, kwargs...)`
  (`ndraws` per chain, Stan's `num_samples`); `kwargs` are passed on (`init`, `ad`,
  `warmup_stages`). `derived(post)` may add columns to the draws, e.g. the parameters
  Stan declares with `offset`/`multiplier`.
* `fit`, if given, replaces NUTS (`sbc_run`'s `sampler`): `fit(m, t, rng)` returns a
  DataFrame of draws, e.g. of an ADVI approximation; there are then no divergences and
  `max_rhat` is `NaN`.
* The draws are thinned to `M` equally spaced draws, and the rank of each true value among
  them, in `0:M`, is `sbc_rank(truth, draws)`.

The `S` datasets are drawn one after another from `Xoshiro(seed)`; dataset `s` is fit with
`Xoshiro(seed + s)` and ranked with `Xoshiro(seed + 100_000 + s)`, as in `sbc_run`. A fit that
throws an error is left out. With `ntasks > 1` the fits run in `ntasks` tasks on Julia's
threads (after the first fit, which runs alone); the result does not depend on `ntasks`.
(With Julia 1.13 on macOS, long multithreaded runs crashed Julia now and then, in the garbage
collector, so the notebooks use the default `ntasks = 1`.)

Returns a DataFrame with one row per simulation and variable: `sim`, `variable`, `rank`,
`truth`, `mean` and `sd` (of all draws), `divergent` (the number of divergent transitions
of the fit) and `max_rhat` (the largest R̂ over `vars`).

Needs `using DynamicHMC`.
"""
function dhmc_sbc_run end

"""
    turing_sbc_run(model, generate, S; vars, M = 100, ndraws = 1000, nchains = 4,
                   seed = 1, derived = identity, fit = nothing, kwargs...) -> DataFrame

Simulation-based calibration checking with Turing.jl: the counterpart of [`sbc_run`](@ref)
(CmdStan.jl), with the same arguments where possible and the same result.

* `generate(rng)` returns `(truth, data)`: the true values of the test quantities (a
  NamedTuple) and a simulated dataset, as for `sbc_run`.
* `model(data)` returns the Turing model for a dataset. It takes the place of
  `sbc_run`'s `StanModel`.
* Each dataset is fit with `turing_sample(model(data); ndraws, nchains, rng, kwargs...)`
  (`ndraws` per chain, Stan's `num_samples`); `kwargs` are passed on (`init`,
  `sampler`). `derived(post)` may add columns to the draws, e.g. transformed parameters.
* `fit`, if given, replaces NUTS (`sbc_run`'s `sampler`): `fit(m, rng)` returns a
  DataFrame of draws, e.g. of an ADVI approximation; there are then no divergences and
  `max_rhat` is `NaN`.
* The draws are thinned to `M` equally spaced draws, and the rank of each true value among
  them, in `0:M`, is `sbc_rank(truth, draws)`.

The `S` datasets are drawn one after another from `Xoshiro(seed)`; dataset `s` is fit with
`Xoshiro(seed + s)` and ranked with `Xoshiro(seed + 100_000 + s)`, as in `sbc_run`. A fit that
throws an error is left out.

Returns a DataFrame with one row per simulation and variable: `sim`, `variable`, `rank`,
`truth`, `mean` and `sd` (of all draws), `divergent` (the number of divergent transitions
of the fit) and `max_rhat` (the largest R̂ over `vars`).

Needs `using Turing; using MCMCChains: Chains`.
"""
function turing_sbc_run end

# The rows of simulation `s`: the rank of each true value among `M` equally spaced draws
function sbc_rows(s, truth, post, vars; M, seed, divergent, max_rhat)
    n = nrow(post)
    keep = round.(Int, range(1, n; length = min(M, n)))
    rng = Xoshiro(seed + 100_000 + s)
    map(vars) do v
        x = post[!, string(v)]
        t = truth[Symbol(v)]
        (sim = s, variable = string(v), rank = sbc_rank(t, x[keep]; rng), truth = t,
         mean = mean(x), sd = std(x), divergent, max_rhat)
    end
end

export
    sbc_run,
    dhmc_sbc_run,
    turing_sbc_run
