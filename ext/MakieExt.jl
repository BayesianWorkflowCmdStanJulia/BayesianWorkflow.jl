# The plots that only this suite has, loaded with `using Makie` or `using CairoMakie`.

module MakieExt

using BayesianWorkflow
import BayesianWorkflow: sbc_plot, pit_ecdf!, rootogram!, reliability_diagram!, powerscale_dens
using BayesianWorkflow.Statistics: mean
using Makie

function sbc_plot(sbc::DataFrame; M::Integer=100, kind::Symbol=:ecdf_diff, prob::Real=0.95,
        bins::Integer=20, ncols::Integer=3, size=nothing, title="")
    vars = unique(sbc.variable)
    nr = cld(length(vars), ncols)
    f = Figure(; size=something(size, (330 * min(ncols, length(vars)), 260 * nr + (title == "" ? 0 : 30))))
    title == "" || Label(f[0, 1:min(ncols, length(vars))], title; fontsize=16)
    for (i, v) in enumerate(vars)
        r = sbc.rank[sbc.variable .== v]
        S = length(r)
        ax = Axis(f[cld(i, ncols), mod1(i, ncols)]; title=string(v),
            xlabel=kind == :hist ? "rank" : "fractional rank", ylabel=kind == :hist ? "count" : "ECDF − uniform")
        if kind == :hist
            edges = range(-0.5, M + 0.5; length=bins + 1)
            p = (edges[2] - edges[1]) / (M + 1)
            d = Binomial(S, p)
            band!(ax, [edges[1], edges[end]], fill(quantile(d, 0.025), 2), fill(quantile(d, 0.975), 2);
                color=(:steelblue, 0.25))
            hlines!(ax, S * p; color=(:steelblue, 0.8))
            hist!(ax, r; bins=collect(edges), color=(:grey30, 0.8), strokewidth=0.5, strokecolor=:white)
        else
            z, lo, hi = sbc_ecdf_band(S, M; prob)
            sr = sort(r)
            ecdf = [searchsortedfirst(sr, i) - 1 for i in 1:M] ./ S
            band!(ax, z, lo .- z, hi .- z; color=(:steelblue, 0.25))
            hlines!(ax, 0; color=(:grey, 0.6))
            lines!(ax, z, ecdf .- z; color=:black, linewidth=1.5)
        end
    end
    f
end


function pit_ecdf!(ax, pit; difference::Bool = false, prob::Real = 0.95)
    z, lo, hi = pit_ecdf_band(length(pit); prob)
    F = [mean(pit .<= zi) for zi in z]
    off = difference ? z : zero(z)
    band!(ax, z, lo .- off, hi .- off; color = (:grey, 0.3))
    difference ? hlines!(ax, [0]; color = :black, linestyle = :dash) :
        lines!(ax, [0, 1], [0, 1]; color = :black, linestyle = :dash)
    inside = all(lo .<= F .<= hi)
    lines!(ax, z, F .- off; color = inside ? :blue : :red, linewidth = 2)
    inside
end

function rootogram!(ax, yrep, y; maxy::Integer = 400)
    vals = 0:maxy
    F = zeros(size(yrep, 1), length(vals))
    for s in axes(yrep, 1), v in yrep[s, :]
        v <= maxy && (F[s, v + 1] += 1)
    end
    obs = [count(==(v), y) for v in vals]
    lo = [quantile(c, 0.025) for c in eachcol(F)]
    hi = [quantile(c, 0.975) for c in eachcol(F)]
    inside = lo .<= obs .<= hi
    rangebars!(ax, vals, lo, hi; color = (:steelblue, 0.5))
    scatter!(ax, vals, vec(mean(F; dims = 1)); color = :steelblue, markersize = 4)
    keep = obs .> 0
    scatter!(ax, vals[keep], obs[keep]; color = ifelse.(inside[keep], :black, :red), markersize = 6)
    ax
end

function reliability_diagram!(ax, p, y; nsim::Integer = 1000, rng = BayesianWorkflow.Random.Xoshiro(1))
    o = sortperm(p)
    ps, ys = p[o], y[o]
    cal = pav(ys)
    sims = reduce(hcat, [pav(rand(rng, length(ps)) .< ps) for _ in 1:nsim])
    band!(ax, ps, [quantile(r, 0.05) for r in eachrow(sims)], [quantile(r, 0.95) for r in eachrow(sims)]; color = (:steelblue, 0.4))
    lines!(ax, [0, 1], [0, 1]; color = :grey)
    stairs!(ax, ps, cal; color = :red, step = :post)
    hist!(ax, ps; bins = 0:0.02:1, normalization = :probability, scale_to = 0.15, offset = -0.2, color = :grey)
    limits!(ax, -0.02, 1.02, -0.22, 1.02)
    ax
end

function powerscale_dens(post, vars; alphas = (0.5, 1.0, 2.0), xlims = nothing)
    f = Figure(; size = (1000, 480))
    for (r, (comp, lr)) in enumerate([("Prior power-scaling", post.lprior), ("Likelihood power-scaling", post.log_lik)])
        Label(f[r, 0], comp; rotation = π / 2, tellheight = false)
        for (c, v) in enumerate(vars)
            ax = Axis(f[r, c]; title = r == 1 ? v : "")
            hideydecorations!(ax)
            for (α, color) in zip(alphas, (:blue, :black, :red))
                w, k = importance_weights((α - 1) .* lr)
                d = kde(post[:, v]; weights = Weights(w))
                lines!(ax, d.x, d.density; color, label = "α = $α" * (α == 1 ? "" : ", k = $(round(k; digits = 2))"))
            end
            xlims === nothing || xlims!(ax, xlims[c]...)
            r == 1 && c == 1 && axislegend(ax; position = :rt, labelsize = 10)
        end
    end
    f
end

end
