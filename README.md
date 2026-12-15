# BayesianWorkflow.jl

[![CI](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflow.jl/actions/workflows/CI.yml/badge.svg)](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflow.jl/actions/workflows/CI.yml)

## Purpose

*Bayesian Workflow* by Andrew Gelman, Aki Vehtari, Richard McElreath and others (CRC Press, 2026) describes the whole process of applied Bayesian statistics: building a model, checking priors by simulation, fitting, checking the computation, checking the model against the data, and comparing and expanding models. Its R and Stan code and data are in the book's [GitHub repository](https://github.com/avehtari/Bayesian-Workflow). The BayesianWorkflowCmdStanJulia organization offers Julia projects that work through the book, chapter by chapter, in [Pluto](https://plutojl.org) notebooks. Each project has a support package that its notebooks load.

BayesianWorkflow.jl is the entry point to these projects, and the package they share. This README describes the projects, compares their results with the book, and lists, per chapter, what still differs. The package holds the book's datasets and the functions that do not depend on how a model is sampled (summaries, PSIS-LOO, convergence diagnostics, simulation-based calibration, the plots); each project's support package adds its sampler on top (see [The package](#the-package)). It plays the same role as [StatisticalRethinking.jl](https://github.com/StatisticalRethinkingJulia/StatisticalRethinking.jl) v6.

## The projects

| Project | Models written in | Support package | Status |
|:--|:--|:--|:--|
| [BayesianWorkflowCmdStanPluto.jl](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowCmdStanPluto.jl) | Stan, run through [CmdStan.jl](https://github.com/StanJulia/CmdStan.jl) v7 | [BayesianWorkflowCmdStanPlutoSupport.jl](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowCmdStanPlutoSupport.jl) (registration in progress) | available: 110 notebooks, chapters 1 to 31 |
| [BayesianWorkflowDHMCPluto.jl](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowDHMCPluto.jl) | Julia, sampled with [DynamicHMC.jl](https://github.com/tpapp/DynamicHMC.jl) | [BayesianWorkflowDHMCPlutoSupport.jl](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowDHMCPlutoSupport.jl) (not registered) | available: 110 notebooks, chapters 1 to 31 |
| [BayesianWorkflowTuringPluto.jl](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowTuringPluto.jl) | [Turing.jl](https://github.com/TuringLang/Turing.jl) `@model`s | [BayesianWorkflowTuringPlutoSupport.jl](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowTuringPlutoSupport.jl) (not registered) | in progress: getting-started notebook only |

**BayesianWorkflowCmdStanPluto** is the reference project. Its models are the book's Stan programs, and Stan versions of the book's `brms` and `rstanarm` models with their default priors. Its 110 notebooks cover all 31 chapters: one notebook per chapter for Part 1, one per section with code for Parts 2 and 3, and one per main part of each case study in Part 4, plus a first pass through the workflow and a selection of exercises. They were checked against the book's numbers and figures; the project's [docs/Todo.md](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowCmdStanPluto.jl/blob/main/docs/Todo.md) lists, per chapter, what is not covered and what differs.

**BayesianWorkflowDHMCPluto** translates the Stan models of all 110 CmdStan notebooks into plain Julia log densities, sampled with DynamicHMC.jl's NUTS. How each model compares with Stan is in [Comparison with Stan and timing](#comparison-with-stan-and-timing).

**BayesianWorkflowTuringPluto** (in progress) will translate the same models into Turing.jl. So far it has one notebook, `00-Getting started.jl`: the linear regression of the first pass through the workflow, translated and compared with Stan.

Each project's `docs/Todo.md` lists the translation status of every CmdStan notebook.

As in the StatisticalRethinking and RegressionAndOtherStories projects, the DynamicHMC and Turing notebooks end with the Stan version of their models. With `BWP_STAN=true` (and a CmdStan installation) they run both, show the posteriors side by side (`compare_with_stan`) and time both runs (`stan_timing`). Without it, they need neither CmdStan.jl nor CmdStan.

## The package

BayesianWorkflow.jl re-exports CSV.jl, DataFrames.jl, Distributions.jl, StatsBase.jl, Statistics, Random, LinearAlgebra, NamedArrays.jl, KernelDensity.jl and LaTeXStrings.jl, and adds:

* **Data**: the datasets of the book's repository that the notebooks use, in `data/` (`bw_datadir("golf", "golf_data.txt")`; [data/README.md](data/README.md) lists them).
* **Summaries**: `model_summary`, `post_summary`, `hpdi`, `link`, `simulate`, `add_affine!`, `spin` (shortest posterior interval).
* **Convergence diagnostics** as in the posterior R package, on an iterations × chains matrix (`draws_matrix`): rank-normalized `rhat`, `ess_bulk`, `ess_tail`, `ess_mean`, `ess_quantile`, `mcse_mean`, `mcse_quantile`, `draws_summary`.
* **Model checking and comparison**: `lppd`, `psisloo`, `waic`, `importance_weights`, `loo_pit`, `pit_ecdf_band`, `pit_discrete`, `pav`, `loo_compare`, `stacking_weights`, `loglik`.
* **Simulation-based calibration**: `sbc_rank`, `sbc_gamma`, `sbc_gamma_threshold`, `sbc_ecdf_band`.
* **Comparing two posteriors**: `compare_posteriors`, `compare_transformed`.
* **Stan-style log densities** for models written in Julia: `binomial_logit_lpmf`, `poisson_log_lpmf`, `neg_binomial_2_log_lpmf`, `bernoulli_logit_sum`, `bernoulli_log_sum`, `guessing_lpmf`, `normal_lpdf_sum`, `student_t_lpdf`, `normal_interval_lpdf`, and `logistic`, `logsumexp`, `log1pexp`, `logaddexp`, `log1mexp`.
* **Transforms and quadrature**: `sum_to_zero`, `sum_to_zero_adjoint`, `gauss_hermite`, `gauss_legendre`, and the Hilbert-space GP basis `PHI`, `PHI_periodic`, `diagSPD_EQ`.
* **Generic functions** that the support packages add methods to: `posterior_df`, `distr`, `pointwise_loglik`, `divergences`, `divergent_draws`, `diagnostics`, `compare_with_stan`.

Two package extensions load with the package they need:

* **CmdStan.jl** (`using CmdStan`): `posterior_df`, `fit_summary`, `distr`, `draws_matrix`, `loglik` and `stanc_warnings` for CmdStan.jl results. Stan chains that stopped early are left out, with a warning (`incomplete_chains`).
* **Makie.jl** (`using CairoMakie`, or another Makie backend): `trankplot`, `plot_chains`, `sbc_plot`, `pit_ecdf!`, `rootogram!`, `reliability_diagram!`, `powerscale_dens`.

Every exported function has a docstring (`?psisloo` in the REPL).

### The support packages

Each project's notebooks load one support package, which re-exports BayesianWorkflow.jl and adds what depends on the sampler:

* **BayesianWorkflowCmdStanPlutoSupport** re-exports CmdStan.jl as well, so the Stan methods above are always there, and adds `sbc_run` (simulation-based calibration of a `StanModel`).
* **BayesianWorkflowDHMCPlutoSupport**: `dhmc_sample`, `dhmc_summary`, `tree_summary`, `dhmc_quap`, `dhmc_laplace`, `advi`, `pathfinder`, `dhmc_sbc_run`, `Regression`, `OrderedVector`, and the DynamicHMC methods of `posterior_df`, `pointwise_loglik`, `draws_matrix` and `diagnostics`. With `using CmdStan` it adds `compare_with_stan`.
* **BayesianWorkflowTuringPlutoSupport**: `turing_sample`, `turing_quap`, and the Turing methods of `posterior_df`, `pointwise_loglik` and `draws_matrix`. With `using CmdStan` it adds `compare_with_stan`. It still carries its own copies of the shared functions; it moves onto BayesianWorkflow.jl next.

## Which project to use

* To follow the book with the models it runs (the book's code uses Stan, directly or through `brms` and `rstanarm`), use the **CmdStan** project. It needs a CmdStan installation (≥ 2.40).
* To see the models written out in Julia, without a modelling language, use the **DynamicHMC** project.
* To use a probabilistic programming language in Julia, use the **Turing** project (in progress).

All three run on Julia 1.11 or later. The notebooks activate their project's environment (`~/.julia/dev/<project>`), so clone the project into `~/.julia/dev`, with its support package next to it: `Project.toml` finds the support package through `[sources]`. Each project's README shows how.

## Results per chapter

The CmdStan notebooks were compared with the book's numbers and figures, chapter by chapter. The table lists each chapter's notebooks and the main differences from the book; the project's `docs/Todo.md` gives every item, with the book's values.

| Chapter | CmdStan notebooks | Differences from the book |
|:--|:-:|:--|
| A first pass through the workflow | 1 | – (not in the book) |
| 1. Bayesian theory and Bayesian practice | 1 | the text's prior mean 48.8 used (the script has 45.8) |
| 2. Statistical modeling and workflow | 1 | no code or data in the book; simulated illustrations |
| 3. Computational tools | 1 | – |
| 4. Introduction to workflow | 1 | simulated exam; flat-prior fits of two items fail |
| 5. Building and checking models | 5 | Kilpisjärvi data to 2013; 8 schools interval for mu |
| 6. Using simulation | 5 | one simulated estimate (9.7 against 7.3) |
| 7. Prediction, generalization, and causal inference | 4 | school vouchers MRP (no data), simulated example |
| 8. Visualizing and checking fitted models | 6 | figures 8.1, 8.2, 8.12 (no data); POT test, `priorsense` |
| 9. Comparing and improving models | 5 | figure 9.2 (no data); exact refits for moment matching; spline |
| 10. Statistical inference and scientific inference | 3 | – (simulations added) |
| 11. Fitting statistical models | 5 | R* and nested R-hat not implemented |
| 12. Diagnosing and fixing problems with fitting | 5 | most section 12.3 data simulated |
| 13. Approximate algorithms and approximate models | 7 | no code in the book; illustrations |
| 14. Simulation-based calibration checking | 6 | R SBC example results simulated; 100 to 500 simulations |
| 15. Statistical modeling as software development | 6 | no code in the book; illustrations |
| 16. Coding a series of models: movie ratings | 3 | simulated ratings; group scales differ |
| 17. Prior specification for regression models: sleep study | 4 | book's narrow-prior results match only unfiltered data |
| 18. Predictive model checking and comparison: clinical trial | 4 | exact refits for moment matching; Bayes factor not done |
| 19. Building up to a hierarchical model: coronavirus testing | 4 | one interval with weak hyperpriors |
| 20. Using a fitted model for decision analysis | 1 | – |
| 21. Posterior predictive checking: dogs | 3 | – (a covariance fix in `dogs_5.stan`) |
| 22. Incremental development and testing: cat adoptions | 2 | – |
| 23. Debugging a model: World Cup football | 3 | – |
| 24. LOO model checking and comparison: roaches | 3 | exact refits for moment matching |
| 25. Model building and expansion: golf putting | 2 | – |
| 26. Markov models for animal movement | 4 | wider interval for delta; chains started at the HMM means |
| 27. Time-series decomposition for birthdays | 4 | regularized horseshoe short run not usable |
| 28. Variable selection: student grades | 3 | data file for math; projection by own code |
| 29. No vehicles in the park | 3 | MixedModels.jl for lme4; one fit differs |
| 30. Planetary motion | 2 | – (within run-to-run variation) |
| 31. SBC in model development | 3 | simulators in Julia; fewer draws for the ranks |
| **Total** | **110** | |

"–" in the differences column means the notebooks reproduce the book's results, apart from simulated data.

## Comparison with Stan and timing

How the DynamicHMC and Turing translations compare with Stan, chapter by chapter:

* **DHMC vs Stan** and **Turing vs Stan**: the number of models compared and the largest |z| over all their parameters, where z = (mean − mean_Stan) / sd_Stan. A translation counts as done when |z| stays below about 0.1. "–" means not yet translated; "0, –" means translated, without models to compare.
* **Time**: elapsed seconds of the DynamicHMC and Turing runs (4 chains one after another, including Julia's compilation of each model's first run) and Stan's own time for its 4 chains, summed over the chapter's models. Compiling the Stan programs is not included.

How the translated notebooks compare with the book, and where they deviate, is in each project's `docs/Todo.md`. The results of every model, and the scripts that produced them, are in [results/](results/README.md).

<!-- chapters.jl table: start -->
| Chapter | DHMC vs Stan: models, max \|z\| | Turing vs Stan: models, max \|z\| | DHMC (s) | Turing (s) | Stan chains (s) |
|:--|:-:|:-:|--:|--:|--:|
| A first pass through the workflow | 1, 0.02 | – | 0.1 | – | 0.4 |
| 1. Bayesian theory and Bayesian practice | 2, 0.10 | – | 0.1 | – | 0.1 |
| 2. Statistical modeling and workflow | 5, 0.07 | – | 1.0 | – | 3.1 |
| 3. Computational tools | 4, 0.04 | – | 0.1 | – | 0.2 |
| 4. Introduction to workflow | 14, 0.56 | – | 72.7 | – | 115 |
| 5. Building and checking models | 27, 0.07 | – | 4.4 | – | 7.2 |
| 6. Using simulation | 15, 0.09 | – | 17.7 | – | 20.2 |
| 7. Prediction, generalization, and causal inference | 12, 0.08 | – | 284 | – | 56.1 |
| 8. Visualizing and checking fitted models | 21, 0.23 | – | 136 | – | 45.0 |
| 9. Comparing and improving models | 32, 0.10 | – | 383 | – | 165 |
| 10. Statistical inference and scientific inference | 2, 0.10 | – | 0.1 | – | 0.1 |
| 11. Fitting statistical models | 10, 0.08 | – | 251 | – | 407 |
| 12. Diagnosing and fixing problems with fitting | 73, 296.01 | – | 599 | – | 2896 |
| 13. Approximate algorithms and approximate models | 19, 0.53 | – | 336 | – | 446 |
| 14. Simulation-based calibration checking | 8, 0.09 | – | 6.6 | – | 24.0 |
| 15. Statistical modeling as software development | 15, 0.07 | – | 2.0 | – | 2.3 |
| 16. Coding a series of models: movie ratings | 5, 0.07 | – | 35.2 | – | 42.9 |
| 17. Prior specification for regression models: sleep study | 16, 0.07 | – | 60.3 | – | 84.1 |
| 18. Predictive model checking and comparison: clinical trial | 14, 0.14 | – | 112 | – | 168 |
| 19. Building up to a hierarchical model: coronavirus testing | 7, 0.12 | – | 107 | – | 242 |
| 20. Using a fitted model for decision analysis | 1, 0.04 | – | 4.4 | – | 13.2 |
| 21. Posterior predictive checking: dogs | 14, 0.10 | – | 191 | – | 324 |
| 22. Incremental development and testing: cat adoptions | 12, 0.07 | – | 392 | – | 1208 |
| 23. Debugging a model: World Cup football | 20, 0.09 | – | 159 | – | 429 |
| 24. LOO model checking and comparison: roaches | 11, 0.09 | – | 57.8 | – | 127 |
| 25. Model building and expansion: golf putting | 11, 0.09 | – | 184 | – | 67.0 |
| 26. Markov models for animal movement | 8, 0.07 | – | 1086 | – | 8553 |
| 27. Time-series decomposition for birthdays | 15, 79.78 | – | 1192 | – | 3517 |
| 28. Variable selection: student grades | 8, 0.11 | – | 94.6 | – | 25.7 |
| 29. No vehicles in the park | 4, 0.26 | – | 497 | – | 3052 |
| 30. Planetary motion | 2, 0.04 | – | 17.4 | – | 416 |
| 31. SBC in model development | 7, 0.22 | – | 1.6 | – | 4.4 |
| **Total** | 415 | 0 | 6286 | 0 | 22462 |
<!-- chapters.jl table: end -->

## Open items per chapter

The comparison of the CmdStan notebooks with the book left these differences (the project's `docs/Todo.md` gives all items, with the book's values):

* **No data in the book's repository.** Figures 8.1, 8.2 and 8.12, the school vouchers MRP example (figures 7.2 to 7.6), the multiverse analysis of figure 9.2, and the data of most section 12.3 examples. Where possible the notebooks use simulated data of the same shape.
* **No code in the book.** Chapters 2, 13 and 15 have no code; their notebooks illustrate the sections with examples written for this project.
* **R packages without a Julia counterpart.** Moment matching for PSIS-LOO is replaced by exact refits (like `reloo`), `priorsense` by a simpler power-scaling measure, the POT uniformity test by a simultaneous ECDF band, `projpred` by a Gaussian projection, `reliabilitydiag` by own PAV code, and lme4 by MixedModels.jl. R* and nested R-hat are not implemented.
* **Simulated data.** Julia's random numbers are not R's, so simulated examples give different numbers than the book; only the conclusions carry over. The differences are listed where they change what the text says (chapters 4, 6, 7 and 16).
* **Chapter 17.** The book's results for the narrow normal and t slope priors and for the lognormal intercept are reproduced only when the models are fitted to all ten days instead of days 2 to 9; the notebooks use the filtered data.
* **Chapter 27.** The final model's `sigma_f4` and `nu_f4` mix poorly (R-hat 1.34 and 1.22), and the short run of the regularized horseshoe model is not usable.
* **Chapter 28.** The book's merged data file appears to hold the Portuguese course predictors for the math students as well, so the math variable selection differs (6 predictors, book 4).
* **Exercises.** Chapters 1 to 15 have a selection of the exercises; most exercises of chapters 16 to 31 are not done yet.
* **Appendices A and B** have no notebooks.

## Installation

To work through the book, install one of the projects as its README shows; its support package brings BayesianWorkflow.jl along.

To use the package on its own (Julia 1.11 or later):

```julia
using Pkg
Pkg.add("BayesianWorkflow")
using BayesianWorkflow
```

Until it is registered, install it from GitHub with `Pkg.add(url = "https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflow.jl")`.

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

## Acknowledgements

Of course, without the book by Andrew Gelman, Aki Vehtari, Richard McElreath and their co-authors, and its code and data in the book's repository, these projects would not have been possible.

The projects follow the structure of the [StatisticalRethinkingJulia](https://github.com/StatisticalRethinkingJulia) and [RegressionAndOtherStoriesJulia](https://github.com/RegressionAndOtherStoriesJulia) projects.

## Questions and issues

Questions and contributions are very welcome, as are feature requests and suggestions. Please open an [issue](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflow.jl/issues) if you encounter any problems or have a question.
