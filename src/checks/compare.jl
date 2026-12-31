# Comparing a function of the draws of two posteriors. `compare_posteriors` is in
# StatBookSuiteTools.jl.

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
