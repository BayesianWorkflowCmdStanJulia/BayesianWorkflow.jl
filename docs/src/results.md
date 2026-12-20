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
| A first pass through the workflow | 1, 0.02 | 1, 0.02 | 0.1 | 1.6 | 0.4 |
| 1. Bayesian theory and Bayesian practice | 2, 0.10 | 2, 0.06 | 0.1 | 1.8 | 0.1 |
| 2. Statistical modeling and workflow | 5, 0.07 | 5, 0.04 | 1.0 | 4.4 | 3.1 |
| 3. Computational tools | 4, 0.04 | 4, 0.05 | 0.1 | 3.0 | 0.2 |
| 4. Introduction to workflow | 14, 0.56 | 14, 4.20 | 72.7 | 87.0 | 115 |
| 5. Building and checking models | 27, 0.07 | 27, 0.09 | 4.4 | 19.9 | 7.2 |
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
| **Total** | 415 | 53 | 6286 | 118 | 22462 |
<!-- chapters.jl table: end -->

All translated notebooks ran without an error with the Stan comparison on (`BWP_STAN=true`). The models with |z| above 0.1 are mostly those with a posterior that no sampler explores well, often on purpose, and short runs.

**Turing** (chapters 1 to 5; the models above 0.1 are all in chapter 4):

* The item-response model on the simulated exams (|z| 4.20, 1.20, 0.55 and 0.21): its posterior has a second mode, in which an item discriminates negatively, and in which mode a chain ends up depends on its warmup. Both Turing and Stan have chains in either mode; chains in the same mode agree. On the real exam |z| is 0.10.
* The deliberately broken model with nearly flat priors (0.27), whose chains do not mix, and one element of the Cholesky factor of the bivariate model (0.13), Monte Carlo error.

**DynamicHMC**:

* **4** the item-response model on the simulated exams (up to 0.56), as above, and on the real exam (0.19).
* **8** the binomial model of 08.03 (0.23), with effective sample sizes of about 100 in both samplers.
* **12** models chosen to fail: a Poisson regression whose chains get stuck at distant initial values (296), an improper posterior, separated modes, funnels, and the sums of exponentials and measurement-error models of the exercises (up to 1.13).
* **13** the centered hierarchical models (0.53, 0.25), funnels as well.
* **27** the birthdays models: short runs with few effective draws in both samplers, and horseshoe scales with very heavy tails (79.78).
* **29** short runs of models the book shows to mix badly (0.26), and **31** the bimodal first version of the mixture model (0.22).
* Just above the line: chapters 18 (0.14), 19 (0.12) and 28 (0.11).
