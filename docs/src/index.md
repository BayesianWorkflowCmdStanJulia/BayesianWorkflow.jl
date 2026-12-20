# BayesianWorkflow.jl

*Bayesian Workflow* by Andrew Gelman, Aki Vehtari, Richard McElreath and others (CRC Press, 2026) describes the whole process of applied Bayesian statistics: building a model, checking priors by simulation, fitting, checking the computation, checking the model against the data, and comparing and expanding models. Its R and Stan code and data are in the book's [GitHub repository](https://github.com/avehtari/Bayesian-Workflow). The [BayesianWorkflowCmdStanJulia](https://github.com/BayesianWorkflowCmdStanJulia) organization offers Julia projects that work through the book, chapter by chapter, in [Pluto](https://plutojl.org) notebooks.

BayesianWorkflow.jl is the shared base of these projects. It holds the book's datasets (`bw_datadir`) and the functions that do not depend on how a model is sampled: summaries, PSIS-LOO, convergence diagnostics, simulation-based calibration and the plots. Each project has a support package that re-exports BayesianWorkflow.jl and adds its sampler. It plays the same role as [StatisticalRethinking.jl](https://github.com/StatisticalRethinkingJulia/StatisticalRethinking.jl) v6.

## The projects

| Project | Sampler | Support package |
|:--|:--|:--|
| [BayesianWorkflowCmdStanPluto.jl](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowCmdStanPluto.jl) | [CmdStan.jl](https://github.com/StanJulia/CmdStan.jl) | [BayesianWorkflowCmdStanPlutoSupport.jl](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowCmdStanPlutoSupport.jl) |
| [BayesianWorkflowDHMCPluto.jl](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowDHMCPluto.jl) | [DynamicHMC.jl](https://github.com/tpapp/DynamicHMC.jl) | [BayesianWorkflowDHMCPlutoSupport.jl](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowDHMCPlutoSupport.jl) |
| [BayesianWorkflowTuringPluto.jl](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowTuringPluto.jl) | [Turing.jl](https://github.com/TuringLang/Turing.jl) | [BayesianWorkflowTuringPlutoSupport.jl](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowTuringPlutoSupport.jl) |

**BayesianWorkflowCmdStanPluto** is the reference project. Its models are the book's Stan programs, and Stan versions of the book's `brms` and `rstanarm` models with their default priors. Its 110 notebooks cover all 31 chapters: one notebook per chapter for Part 1, one per section with code for Parts 2 and 3, and one per main part of each case study in Part 4, plus a first pass through the workflow and a selection of exercises. They were checked against the book's numbers and figures; the project's [docs/Todo.md](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowCmdStanPluto.jl/blob/main/docs/Todo.md) lists, per chapter, what is not covered and what differs.

**BayesianWorkflowDHMCPluto** translates the Stan models of all 110 CmdStan notebooks into plain Julia log densities, sampled with DynamicHMC.jl's NUTS.

**BayesianWorkflowTuringPluto** translates the same models into Turing.jl: all 31 chapters and `00-Getting started.jl`, the linear regression of the first pass through the workflow. Every model is compared with Stan.

Each project's `docs/Todo.md` lists the translation status of every CmdStan notebook.

As in the StatisticalRethinking and RegressionAndOtherStories projects, the DynamicHMC and Turing notebooks end with the Stan version of their models. With `BWP_STAN=true` (and a CmdStan installation) they run both, show the posteriors side by side (`compare_with_stan`) and time both runs (`stan_timing`). Without it, they need neither CmdStan.jl nor CmdStan.

How the CmdStan notebooks compare with the book, and the DynamicHMC and Turing translations with Stan, chapter by chapter, is in [Results per chapter](@ref); where the CmdStan notebooks still differ from the book is in [Open items per chapter](@ref).

## Which project to use

* To follow the book with the models it runs (the book's code uses Stan, directly or through `brms` and `rstanarm`), use the **CmdStan** project. It needs a CmdStan installation (≥ 2.40).
* To see the models written out in Julia, without a modelling language, use the **DynamicHMC** project.
* To use a probabilistic programming language in Julia, use the **Turing** project.

## The package

BayesianWorkflow.jl re-exports CSV.jl, DataFrames.jl, Distributions.jl, StatsBase.jl, Statistics, Random, LinearAlgebra, NamedArrays.jl, KernelDensity.jl and LaTeXStrings.jl, and adds (see [Functions](@ref)):

* **Data**: the datasets of the book's repository that the notebooks use, in `data/` (`bw_datadir("golf", "golf_data.txt")`; [data/README.md](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflow.jl/blob/main/data/README.md) lists them).
* **Summaries**: `model_summary`, `post_summary`, `hpdi`, `link`, `simulate`, `add_affine!`, `spin` (shortest posterior interval).
* **Convergence diagnostics** as in the posterior R package, on an iterations × chains matrix (`draws_matrix`): rank-normalized `rhat`, `ess_bulk`, `ess_tail`, `ess_mean`, `ess_quantile`, `mcse_mean`, `mcse_quantile`, `draws_summary`.
* **Model checking and comparison**: `lppd`, `psisloo`, `waic`, `importance_weights`, `loo_pit`, `pit_ecdf_band`, `pit_discrete`, `pav`, `loo_compare`, `stacking_weights`, `loglik`.
* **Simulation-based calibration**: `sbc_rank`, `sbc_gamma`, `sbc_gamma_threshold`, `sbc_ecdf_band`.
* **Comparing two posteriors**: `compare_posteriors`, `compare_transformed`.
* **Stan-style log densities** for models written in Julia: `binomial_logit_lpmf`, `poisson_log_lpmf`, `neg_binomial_2_log_lpmf`, `bernoulli_logit_sum`, `bernoulli_log_sum`, `guessing_lpmf`, `normal_lpdf_sum`, `student_t_lpdf`, `normal_interval_lpdf`, and `logistic`, `logsumexp`, `log1pexp`, `logaddexp`, `log1mexp`.
* **Transforms and quadrature**: `sum_to_zero`, `sum_to_zero_adjoint`, `gauss_hermite`, `gauss_legendre`, and the Hilbert-space GP basis `PHI`, `PHI_periodic`, `diagSPD_EQ`.
* **Generic functions** that the support packages add methods to: `posterior_df`, `distr`, `pointwise_loglik`, `divergences`, `divergent_draws`, `diagnostics`, `compare_with_stan`.

Two package extensions load with the package they need:

* **CmdStan.jl** (`using CmdStan`): `posterior_df`, `fit_summary`, `distr`, `draws_matrix`, `loglik` and `stanc_warnings` for CmdStan.jl results. Stan chains that stopped early are left out, with a warning.
* **Makie.jl** (`using CairoMakie`, or another Makie backend): `trankplot`, `plot_chains`, `sbc_plot`, `pit_ecdf!`, `rootogram!`, `reliability_diagram!`, `powerscale_dens`.

## The support packages

Each project's notebooks load one support package, which re-exports BayesianWorkflow.jl, so a notebook needs one `using` line, and adds what depends on the sampler:

* **BayesianWorkflowCmdStanPlutoSupport** ([documentation](https://bayesianworkflowcmdstanjulia.github.io/BayesianWorkflowCmdStanPlutoSupport.jl/dev/)) re-exports CmdStan.jl as well, so the Stan methods above are always there, and adds `sbc_run` (simulation-based calibration of a `StanModel`).
* **BayesianWorkflowDHMCPlutoSupport** ([documentation](https://bayesianworkflowcmdstanjulia.github.io/BayesianWorkflowDHMCPlutoSupport.jl/dev/)): `dhmc_sample`, `dhmc_summary`, `tree_summary`, `dhmc_quap`, `dhmc_laplace`, `advi`, `pathfinder`, `dhmc_sbc_run`, `Regression`, `OrderedVector`, and the DynamicHMC methods of `posterior_df`, `pointwise_loglik`, `draws_matrix` and `diagnostics`. With `using CmdStan` it adds `compare_with_stan`.
* **BayesianWorkflowTuringPlutoSupport** ([documentation](https://bayesianworkflowcmdstanjulia.github.io/BayesianWorkflowTuringPlutoSupport.jl/dev/)): `turing_sample`, `turing_quap`, and the Turing methods of `posterior_df`, `pointwise_loglik` and `draws_matrix`. With `using CmdStan` it adds `compare_with_stan`.

So the organization has three layers: BayesianWorkflow.jl (datasets, shared functions, extensions), the three support packages (one per sampler), and the notebook projects. The design is described in [docs/package_plan.md](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflow.jl/blob/main/docs/package_plan.md).

## Running the notebooks

Each project is a Julia environment with chapter-by-chapter Pluto notebooks. The projects run on Julia 1.11 or later. The example uses the CmdStan project; for the others, replace `CmdStan` by `DHMC` or `Turing`.

1. Clone the project into `~/.julia/dev` (the notebooks activate the environment at that path) and install its dependencies, which include BayesianWorkflow.jl and the support package, from the registry; you do not add them yourself.

   ```
   $ cd ~/.julia/dev
   $ git clone https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowCmdStanPluto.jl.git BayesianWorkflowCmdStanPluto
   $ cd BayesianWorkflowCmdStanPluto
   $ julia --project=. -e 'using Pkg; Pkg.instantiate()'
   ```

   Until the DHMC and Turing support packages are registered (expected in December 2026), those two projects find their support package next to themselves: clone it into `~/.julia/dev` as well, before the last command.

2. Start Pluto from an environment that includes it, e.g. Julia's default environment (add it once with `julia -e 'using Pkg; Pkg.add("Pluto")'`):

   ```
   $ cd notebooks
   $ julia -e 'using Pluto; Pluto.run()'
   ```

3. Pluto opens in your browser. Type `./` in the `open a file` box and pick a notebook collection and a notebook.

The CmdStan project also needs a [CmdStan](https://mc-stan.org/docs/cmdstan-guide/installation.html) installation (≥ 2.40), with the environment variable `CMDSTAN` set to its folder. Each project's README has more details, and [Testing the notebooks](@ref) describes the projects' test script. For maintainers, [Suite notes](@ref) relates the BW repositories to the guidelines shared by the three book suites.

## Using BayesianWorkflow.jl on its own

The datasets and shared functions can be used without the notebooks, e.g. for updating the functions:

```julia
] add BayesianWorkflow
```

or, to change the package itself, `] dev BayesianWorkflow`. To use it with a sampler, add that sampler's support package instead; it re-exports BayesianWorkflow.jl.

The functions work on draws from any source. This example needs no sampler: it draws from the exact posterior of a linear regression, summarizes it, and compares two models with PSIS-LOO.

```@example standalone
using BayesianWorkflow
Random.seed!(1)

# Summer temperatures at Kilpisjärvi, Finland, 1952-2013
df = CSV.read(bw_datadir("kilpisjarvi", "kilpisjarvi-summer-temp.csv"), DataFrame)
y = df[:, "temp.summer"]
decade = (df.year .- mean(df.year)) ./ 10

# Exact posterior draws of a linear regression with flat priors
function draws(X, y; S = 4000)
    n, k = size(X)
    b = X \ y
    s2 = sum(abs2, y - X * b) / (n - k)
    sigma = sqrt.(s2 * (n - k) ./ rand(Chisq(n - k), S))
    beta = b .+ cholesky(Symmetric(inv(X'X))).L * randn(k, S) .* sigma'
    log_lik = logpdf.(Normal.((X * beta)', sigma), y')     # draws × observations
    (; beta, sigma, log_lik)
end

constant = draws(ones(length(y), 1), y)
trend = draws([ones(length(y)) decade], y)
nothing # hide
```

```@example standalone
post = DataFrame(a = trend.beta[1, :], b = trend.beta[2, :], sigma = trend.sigma)
model_summary(post, [:a, :b, :sigma])     # b: change in °C per decade
```

```@example standalone
elpd(m) = psisloo(m.log_lik)[2]     # pointwise PSIS-LOO
loo_compare(["constant" => elpd(constant), "trend" => elpd(trend)])
```

## License

The code in this package is released under the [MIT License](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflow.jl/blob/main/LICENSE.md). It does not cover the datasets in `data/`, which remain under the terms of their original sources; [data/README.md](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflow.jl/blob/main/data/README.md) names the source of each.
