# Stan's log densities that the notebooks use, written in Julia. `binomial_logit_lpmf`,
# `poisson_log_lpmf` and `neg_binomial_2_log_lpmf` are in StatBookSuiteTools.jl.

"""
    bernoulli_logit_sum(y, eta)

The sum of Stan's `bernoulli_logit_lpmf(y[i] | eta[i])`: the log probability of
the 0/1 outcomes `y` with success probabilities `logistic.(eta)`.
"""
bernoulli_logit_sum(y, eta) = sum(y .* eta .- log1pexp.(eta))

"""
    bernoulli_log_sum(y, lp)

The sum of Bernoulli log probabilities of the 0/1 outcomes `y` with success
probabilities `exp.(lp)` (given on the log scale, `lp < 0`), as Stan's
`bernoulli_lpmf(y | exp(lp))` written with `log1m_exp(lp)` for the failures.
"""
bernoulli_log_sum(y, lp) = sum(y .* lp .+ (1 .- y) .* log1mexp.(lp))

"""
    guessing_lpmf(y, eta)

Stan's `bernoulli_lpmf(y | 0.25 + 0.75 * inv_logit(eta))` (a multiple-choice
item with four options and guessing), written on the scale of `eta` so that it
stays finite where `logistic(eta)` rounds to 0 or 1.
"""
guessing_lpmf(y::Integer, η) = y == 1 ? log(0.25 + 0.75 * logistic(η)) : log(0.75) - log1pexp(η)

"""
    normal_lpdf_sum(y, mu, sigma::Real)

The normal log density of the vector `y` with means `mu` and scale `sigma`,
without its constant term (as Stan's `y ~ normal(mu, sigma)`). Written with
`dot(r, r)`, which keeps automatic differentiation cheap.
"""
normal_lpdf_sum(y, mu, sigma::Real) = (r = y .- mu; -dot(r, r) / (2 * sigma^2) - length(y) * log(sigma))

"""
    student_t_lpdf(x, nu, mu, s)

Stan's `student_t_lpdf(x | nu, mu, s)` without the terms that depend on `nu`
only (as Stan's `x ~ student_t(nu, mu, s)` with a fixed `nu`).
"""
student_t_lpdf(x, nu, mu, s) = -(nu + 1) / 2 * log1p(((x - mu) / s)^2 / nu) - log(s)

"""
    normal_interval_lpdf(lo, hi, mu, sigma)

The log probability that a normal(mu, sigma) value lies in `(lo, hi)`, computed
in the tail that keeps it accurate (an interval-censored observation; Stan's
`log_diff_exp(normal_lcdf(hi | mu, sigma), normal_lcdf(lo | mu, sigma))`).
"""
function normal_interval_lpdf(lo, hi, mu, sigma)
    x1, x2 = (lo - mu) / sigma, (hi - mu) / sigma
    l1, l2 = x1 > 0 ? (logccdf(Normal(), x1), logccdf(Normal(), x2)) : (logcdf(Normal(), x2), logcdf(Normal(), x1))
    l1 + log1mexp(l2 - l1)
end
