# BayesianWorkflow.jl

[![CI](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflow.jl/actions/workflows/CI.yml/badge.svg)](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflow.jl/actions/workflows/CI.yml)
[![Coverage](https://codecov.io/gh/BayesianWorkflowCmdStanJulia/BayesianWorkflow.jl/branch/main/graph/badge.svg)](https://codecov.io/gh/BayesianWorkflowCmdStanJulia/BayesianWorkflow.jl)
[![Docs dev](https://img.shields.io/badge/docs-dev-blue.svg)](https://bayesianworkflowcmdstanjulia.github.io/BayesianWorkflow.jl/dev/)

## Purpose

*Bayesian Workflow* by Andrew Gelman, Aki Vehtari, Richard McElreath and others (CRC Press, 2026) describes the whole process of applied Bayesian statistics: building a model, checking priors by simulation, fitting, checking the computation, checking the model against the data, and comparing and expanding models. Its R and Stan code and data are in the book's [GitHub repository](https://github.com/avehtari/Bayesian-Workflow). The BayesianWorkflowCmdStanJulia organization offers three Julia projects that work through the book, chapter by chapter, in [Pluto](https://plutojl.org) notebooks.

BayesianWorkflow.jl is their shared base: the book's datasets (`bw_datadir`) and the functions that do not depend on how a model is sampled (summaries, PSIS-LOO, convergence diagnostics, simulation-based calibration, the plots). Each project's support package re-exports it and adds only the code for its own sampler.

## The projects

| Project | Sampler | Support package |
|:--|:--|:--|
| [BayesianWorkflowCmdStanPluto.jl](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowCmdStanPluto.jl) | [CmdStan.jl](https://github.com/StanJulia/CmdStan.jl) | [BayesianWorkflowCmdStanPlutoSupport.jl](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowCmdStanPlutoSupport.jl) |
| [BayesianWorkflowDHMCPluto.jl](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowDHMCPluto.jl) | [DynamicHMC.jl](https://github.com/tpapp/DynamicHMC.jl) | [BayesianWorkflowDHMCPlutoSupport.jl](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowDHMCPlutoSupport.jl) |
| [BayesianWorkflowTuringPluto.jl](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowTuringPluto.jl) | [Turing.jl](https://github.com/TuringLang/Turing.jl) | [BayesianWorkflowTuringPlutoSupport.jl](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowTuringPlutoSupport.jl) |

* To follow the book with the models it runs, use the **CmdStan** project: 110 notebooks covering all 31 chapters. It needs a CmdStan installation (≥ 2.40).
* To see the models written out in Julia, without a modelling language, use the **DynamicHMC** project: the same 110 notebooks.
* To use a probabilistic programming language in Julia, use the **Turing** project.

## Documentation

The [documentation](https://bayesianworkflowcmdstanjulia.github.io/BayesianWorkflow.jl/dev/) describes the projects, the package and the support packages in more detail, and has:

* [Results per chapter](https://bayesianworkflowcmdstanjulia.github.io/BayesianWorkflow.jl/dev/results/): the CmdStan notebooks against the book, and DynamicHMC and Turing against Stan, with run times;
* [Open items per chapter](https://bayesianworkflowcmdstanjulia.github.io/BayesianWorkflow.jl/dev/open_items/): where the CmdStan notebooks still differ from the book;
* [Testing the notebooks](https://bayesianworkflowcmdstanjulia.github.io/BayesianWorkflow.jl/dev/testing/): the test script of the notebook projects and its `BWP_...` variables, with examples;
* [Functions](https://bayesianworkflowcmdstanjulia.github.io/BayesianWorkflow.jl/dev/functions/): the reference of BayesianWorkflow.jl's functions.

The support packages have their own documentation, with an example and their functions: [CmdStan](https://bayesianworkflowcmdstanjulia.github.io/BayesianWorkflowCmdStanPlutoSupport.jl/dev/), [DHMC](https://bayesianworkflowcmdstanjulia.github.io/BayesianWorkflowDHMCPlutoSupport.jl/dev/) and [Turing](https://bayesianworkflowcmdstanjulia.github.io/BayesianWorkflowTuringPlutoSupport.jl/dev/).

How the packages and notebook projects of a book are put together is described, for maintainers, in the [Guidelines for a book suite](https://statisticalrethinkingjulia.github.io/StatisticalRethinking.jl/dev/guidelines/) of StatisticalRethinking.jl. [Suite notes](https://bayesianworkflowcmdstanjulia.github.io/BayesianWorkflow.jl/dev/suite_notes/) gives the BW names for them, and the places where BW deliberately differs.

## Running the notebooks

Each project is a Julia environment with chapter-by-chapter Pluto notebooks; the notebooks activate it at `~/.julia/dev/<project>`. Clone the project into `~/.julia/dev`, then run `Pkg.instantiate()` in it: that installs BayesianWorkflow.jl and the support package from the registry; you do not add them yourself. Until the DHMC and Turing support packages are registered (expected in December 2026), clone the support package of those two projects as well, next to the project. The [documentation](https://bayesianworkflowcmdstanjulia.github.io/BayesianWorkflow.jl/dev/#Running-the-notebooks) and each project's README show the commands.

## Using BayesianWorkflow.jl on its own

The datasets and shared functions can be used without the notebooks, e.g. for updating the functions (Julia 1.11 or later):

```julia
] add BayesianWorkflow
```

The functions work on draws from any source. This example needs no sampler: it draws from the exact posterior of a linear regression, summarizes it, and compares two models with PSIS-LOO:

```julia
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

post = DataFrame(a = trend.beta[1, :], b = trend.beta[2, :], sigma = trend.sigma)
model_summary(post, [:a, :b, :sigma])     # b: change in °C per decade

elpd(m) = psisloo(m.log_lik)[2]     # pointwise PSIS-LOO
loo_compare(["constant" => elpd(constant), "trend" => elpd(trend)])
```

To use them with a sampler, add that sampler's support package instead; it re-exports BayesianWorkflow.jl.

## License

The code in this package is released under the [MIT License](LICENSE.md). It does not cover the datasets in `data/`, which remain under the terms of their original sources; [data/README.md](data/README.md) names the source of each.

## Acknowledgements

Of course, without the book by Andrew Gelman, Aki Vehtari, Richard McElreath and their co-authors, and its code and data in the book's repository, these projects would not have been possible.

The projects follow the structure of the [StatisticalRethinkingJulia](https://github.com/StatisticalRethinkingJulia) and [RegressionAndOtherStoriesJulia](https://github.com/RegressionAndOtherStoriesJulia) projects.

## Questions and issues

Questions and contributions are very welcome, as are feature requests and suggestions. Please open an [issue](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflow.jl/issues) if you encounter any problems or have a question.

## References

Of course these projects are focused on:

0. Gelman, Vehtari, McElreath et al.: Bayesian Workflow (CRC Press, 2026), with its code and data in [avehtari/Bayesian-Workflow](https://github.com/avehtari/Bayesian-Workflow).

There is no shortage of other good books on Bayesian statistics. A few of my favorites are:

1. [Gelman, Hill, Vehtari: Regression and Other Stories](https://avehtari.github.io/ROS-Examples/)

2. [McElreath: Statistical Rethinking](http://xcelab.net/rm/statistical-rethinking/)

3. [Gelman, Carlin, and others: Bayesian Data Analysis](http://www.stat.columbia.edu/~gelman/book/)

4. [Gelman, Hill: Data Analysis Using Regression and Multilevel/Hierarchical Models](http://www.stat.columbia.edu/~gelman/arm/)

5. [Betancourt: A Conceptual Introduction to Hamiltonian Monte Carlo](https://arxiv.org/abs/1701.02434)

6. [Bolstad: Introduction to Bayesian statistics](http://www.wiley.com/WileyCDA/WileyTitle/productCd-1118593227.html)

7. [Bolstad: Understanding Computational Bayesian Statistics](http://www.wiley.com/WileyCDA/WileyTitle/productCd-0470046090.html)

8. [Kruschke: Doing Bayesian Data Analysis](https://sites.google.com/site/doingbayesiandataanalysis/what-s-new-in-2nd-ed)

9. [Lee, Wagenmakers: Bayesian Cognitive Modeling](https://www.cambridge.org/us/academic/subjects/psychology/psychology-research-methods-and-statistics/bayesian-cognitive-modeling-practical-course?format=PB&isbn=9781107603578)

A good book to understand most of the Julia constructs used in the notebooks is:

10. [Bogumił Kamiński: Julia for Data Analysis](https://www.manning.com/books/julia-for-data-analysis).
