# Comparing two posteriors, e.g. a translation with the Stan program.

"""
    compare_posteriors(post, post_ref, params = nothing; labels) -> DataFrame

Mean and standard deviation of each parameter column in two posterior
`DataFrame`s (e.g. `posterior_df` of a DynamicHMC result and of a CmdStan.jl
fit), and `z`: the difference of the means in units of the reference's
standard deviation. `params` (Strings or Symbols) defaults to the columns the
two have in common. A name also selects the elements of a container: `:a`
selects `"a.1"`, `"a.2"`, ….

`labels`, e.g. `("dhmc", "stan")`, names the two posteriors in the column
names (`mean_dhmc`, `mean_stan`, …); each sampler's `compare_with_stan`
passes its own.
"""
function compare_posteriors(post::DataFrame, post_ref::DataFrame, params = nothing;
        labels)
    common = filter(in(names(post_ref)), names(post))
    cols = isnothing(params) ? common :
        filter(n -> any(p -> n == p || startswith(n, p * "."), string.(params)), common)
    m1, m2 = [mean(post[!, c]) for c in cols], [mean(post_ref[!, c]) for c in cols]
    s1, s2 = [std(post[!, c]) for c in cols], [std(post_ref[!, c]) for c in cols]
    l1, l2 = labels
    DataFrame("parameters" => cols, "mean_$l1" => m1, "mean_$l2" => m2,
        "sd_$l1" => s1, "sd_$l2" => s2, "z" => (m1 .- m2) ./ s2)
end

"""
    compare_transformed(res, post, g; labels, name = "u", from = "theta")

For a parameter without a mean (e.g. Cauchy): compare `g` of the draws of column
`from` of both posteriors, the draws `post` and the Stan fit of `res`, a result
of `compare_with_stan` (needs `using CmdStan`). `labels` as for
`compare_posteriors`. Returns `res` with its `comparison` replaced.
"""
function compare_transformed(res, post::DataFrame, g; labels, name = "u", from = "theta")
    p1 = DataFrame(name => g.(post[!, from]))
    p2 = DataFrame(name => g.(posterior_df(res.fit)[!, from]))
    merge(res, (comparison = insertcols!(compare_posteriors(p1, p2; labels), 1, :model => res.timing.model),))
end
