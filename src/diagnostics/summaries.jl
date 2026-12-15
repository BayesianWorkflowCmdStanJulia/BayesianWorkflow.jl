# Summaries of a table of draws (as `posterior_df` returns it), for any sampler.

"""
    post_summary(post::DataFrame, pars) -> DataFrame

Mean, sd and the 5%, 50% and 95% quantiles of the columns of `post` for `pars`
(a name also selects its elements: `:theta` selects `theta.1`, `theta.2`, …),
the columns of CmdStan.jl's `fit_summary`.
"""
function post_summary(post::DataFrame, pars)
    cols = filter(n -> any(p -> n == string(p) || startswith(n, string(p) * "."), pars), names(post))
    DataFrame(:name => cols,
        :Mean => [mean(post[!, c]) for c in cols], :StdDev => [std(post[!, c]) for c in cols],
        Symbol("5%") => [quantile(post[!, c], 0.05) for c in cols],
        Symbol("50%") => [quantile(post[!, c], 0.5) for c in cols],
        Symbol("95%") => [quantile(post[!, c], 0.95) for c in cols])
end

"""
    add_affine!(post, name, raw, n; offset = 0.0, multiplier = 1.0) -> post

Stan's `vector<offset = mu, multiplier = sigma>[n] x`: adds the columns `x.1`, …,
`x.n`, `x = offset + multiplier * x_raw`, to the draws `post`. `offset` and
`multiplier` are numbers or the names of columns of `post`.
"""
function add_affine!(post, name, raw, n; offset = 0.0, multiplier = 1.0)
    col(v) = v isa AbstractString ? post[!, v] : v
    for i in 1:n
        post[!, "$name.$i"] = col(offset) .+ col(multiplier) .* post[!, "$raw.$i"]
    end
    post
end
