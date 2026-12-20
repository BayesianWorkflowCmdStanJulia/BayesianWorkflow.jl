# Results per chapter

The CmdStan notebooks were compared with the book's numbers and figures, chapter by chapter. The table lists each chapter's notebooks and the main differences from the book; the project's [docs/Todo.md](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowCmdStanPluto.jl/blob/main/docs/Todo.md) gives every item, with the book's values.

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

How the translated notebooks compare with the book, and where they deviate, is in each project's `docs/Todo.md`. The results of every model, and the scripts that produced them, are in [results/](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflow.jl/blob/main/results/README.md).

<!-- chapters.jl table: start -->
| Chapter | DHMC vs Stan: models, max \|z\| | Turing vs Stan: models, max \|z\| | DHMC (s) | Turing (s) | Stan chains (s) |
|:--|:-:|:-:|--:|--:|--:|
| A first pass through the workflow | 1, 0.02 | 1, 0.02 | 0.1 | 1.5 | 0.4 |
| 1. Bayesian theory and Bayesian practice | 2, 0.10 | 2, 0.06 | 0.1 | 1.8 | 0.1 |
| 2. Statistical modeling and workflow | 5, 0.07 | 5, 0.04 | 1.0 | 4.5 | 3.1 |
| 3. Computational tools | 4, 0.04 | 4, 0.06 | 0.1 | 3.0 | 0.2 |
| 4. Introduction to workflow | 14, 0.56 | 14, 4.20 | 72.7 | 88.0 | 115 |
| 5. Building and checking models | 27, 0.07 | 27, 0.09 | 4.4 | 19.6 | 7.2 |
| 6. Using simulation | 15, 0.09 | 15, 0.09 | 17.7 | 24.2 | 20.2 |
| 7. Prediction, generalization, and causal inference | 12, 0.08 | 12, 0.12 | 284 | 172 | 56.1 |
| 8. Visualizing and checking fitted models | 21, 0.23 | 21, 0.09 | 136 | 117 | 45.0 |
| 9. Comparing and improving models | 32, 0.10 | 32, 0.10 | 383 | 379 | 165 |
| 10. Statistical inference and scientific inference | 2, 0.10 | 2, 0.06 | 0.1 | 1.8 | 0.1 |
| 11. Fitting statistical models | 10, 0.08 | 10, 0.14 | 251 | 529 | 407 |
| 12. Diagnosing and fixing problems with fitting | 73, 296.01 | 73, 57.02 | 599 | 1226 | 2896 |
| 13. Approximate algorithms and approximate models | 19, 0.53 | 19, 0.70 | 336 | 310 | 446 |
| 14. Simulation-based calibration checking | 8, 0.09 | 8, 0.12 | 6.6 | 17.1 | 24.0 |
| 15. Statistical modeling as software development | 15, 0.07 | 15, 0.05 | 2.0 | 10.7 | 2.3 |
| 16. Coding a series of models: movie ratings | 5, 0.07 | 5, 0.07 | 35.2 | 165 | 42.9 |
| 17. Prior specification for regression models: sleep study | 16, 0.07 | 16, 0.11 | 60.3 | 225 | 84.1 |
| 18. Predictive model checking and comparison: clinical trial | 14, 0.14 | 14, 0.20 | 112 | 136 | 168 |
| 19. Building up to a hierarchical model: coronavirus testing | 7, 0.12 | 7, 0.09 | 107 | 118 | 242 |
| 20. Using a fitted model for decision analysis | 1, 0.04 | 1, 0.04 | 4.4 | 12.4 | 13.2 |
| 21. Posterior predictive checking: dogs | 14, 0.10 | 14, 0.07 | 191 | 339 | 324 |
| 22. Incremental development and testing: cat adoptions | 12, 0.07 | 12, 0.07 | 392 | 330 | 1208 |
| 23. Debugging a model: World Cup football | 20, 0.09 | 20, 0.09 | 159 | 127 | 429 |
| 24. LOO model checking and comparison: roaches | 11, 0.09 | 11, 0.08 | 57.8 | 80.8 | 127 |
| 25. Model building and expansion: golf putting | 11, 0.09 | 11, 0.09 | 184 | 170 | 67.0 |
| 26. Markov models for animal movement | 8, 0.07 | 8, 0.09 | 1086 | 2342 | 8553 |
| 27. Time-series decomposition for birthdays | 15, 79.78 | 15, 211.30 | 1192 | 2226 | 3517 |
| 28. Variable selection: student grades | 8, 0.11 | 8, 0.68 | 94.6 | 165 | 25.7 |
| 29. No vehicles in the park | 4, 0.26 | 4, 0.13 | 497 | 1090 | 3052 |
| 30. Planetary motion | 2, 0.04 | 2, 0.06 | 17.4 | 28.3 | 416 |
| 31. SBC in model development | 7, 0.22 | 7, 0.31 | 1.6 | 9.5 | 4.4 |
| **Total** | 415 | 415 | 6286 | 10469 | 22462 |
<!-- chapters.jl table: end -->

All translated notebooks ran without an error with the Stan comparison on (`BWP_STAN=true`). The models with |z| above 0.1 are mostly those with a posterior that no sampler explores well, often on purpose, and short runs.

**Turing**:

* **4** the item-response model on the simulated exams (|z| 4.20, 1.19, 0.55 and 0.21): its posterior has a second mode, in which an item discriminates negatively, and in which mode a chain ends up depends on its warmup. Both Turing and Stan have chains in either mode; chains in the same mode agree. On the real exam |z| is 0.10. Also the deliberately broken model with nearly flat priors (0.27), whose chains do not mix, and one element of the Cholesky factor of the bivariate model (0.13), Monte Carlo error.
* **12** models chosen to fail: a Poisson regression whose chains get stuck at distant initial values (57), an improper posterior and Cauchy priors for separated data (0.73, 0.71, 0.21), separated modes (1.0), funnels (0.27, 0.21, 0.12), measurement-error models with a latent value per observation (up to 7.19; the marginalized versions agree), and sums of exponentials (up to 0.94). For two of these sums, with decay rates close together, some of Turing's chains run off to an infinite rate and Stan's do not; those infinite means are left out of the table.
* **13** the centered hierarchical model (0.70, and 0.14 and 0.10 in its variants), a funnel as well.
* **18** the binomial model of 18.01 and 18.02 (0.20), with few effective draws in both samplers.
* **27** the birthdays models: horseshoe scales with very heavy tails (211 and 51), and short runs with few effective draws in both samplers (up to 1.96; 0.1 to 0.2 in 27.02).
* **28** one local scale of the horseshoe model (0.68), with a heavy tail as well; the other models are below 0.1.
* **31** the first two versions of the mixture model (0.31, 0.18), which are multimodal; the ordered version agrees.
* Just above the line, mostly Monte Carlo error: chapters 7 (0.12), 11 (0.14, 0.13), 13 (0.11 in 13.08 and 13.09), 14 (0.12), 17 (0.11) and 29 (0.13).

**DynamicHMC**:

* **4** the item-response model on the simulated exams (up to 0.56), as above, and on the real exam (0.19).
* **8** the binomial model of 08.03 (0.23), with effective sample sizes of about 100 in both samplers.
* **12** models chosen to fail: a Poisson regression whose chains get stuck at distant initial values (296), an improper posterior, separated modes, funnels, and the sums of exponentials and measurement-error models of the exercises (up to 1.13).
* **13** the centered hierarchical models (0.53, 0.25), funnels as well.
* **27** the birthdays models: short runs with few effective draws in both samplers, and horseshoe scales with very heavy tails (79.78).
* **29** short runs of models the book shows to mix badly (0.26), and **31** the bimodal first version of the mixture model (0.22).
* Just above the line: chapters 18 (0.14), 19 (0.12) and 28 (0.11).
