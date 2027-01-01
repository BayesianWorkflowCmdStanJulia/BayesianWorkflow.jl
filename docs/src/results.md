# Results per chapter

How the three projects compare, chapter by chapter:

* **Book vs CmdStan**: the main differences that remain after checking the CmdStan notebooks against the book's numbers and figures. "–" means that the notebooks reproduce the book's results, apart from simulated data. Every item, with the book's values, is in the project's [docs/Todo.md](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowCmdStanPluto.jl/blob/main/docs/Todo.md); a summary is in [Open items per chapter](@ref).
* **DHMC vs Stan** and **Turing vs Stan**: the number of models compared and the largest |z| over all their parameters, where z = (mean − mean_Stan) / sd_Stan. A translation counts as done when |z| stays below about 0.1.
* **Time**: elapsed seconds of the DynamicHMC and Turing runs (4 chains one after another, including Julia's compilation of each model's first run) and Stan's own time for its 4 chains, summed over the chapter's models. For times of the three samplers under the same conditions, see [Timings of the samplers](@ref).

| Chapter | Book vs CmdStan: main differences | DHMC vs Stan: models, max \|z\| | Turing vs Stan: models, max \|z\| | DHMC (s) | Turing (s) | Stan chains (s) |
|:--|:--|:-:|:-:|--:|--:|--:|
| 0. A first pass through the workflow | – (not in the book) | 1, 0.02 | 1, 0.02 | 0.1 | 1.5 | 0.4 |
| 1. Bayesian theory and Bayesian practice | the text's prior mean 48.8 used (the script has 45.8) | 2, 0.10 | 2, 0.06 | 0.1 | 1.8 | 0.1 |
| 2. Statistical modeling and workflow | no code or data in the book; simulated illustrations | 5, 0.07 | 5, 0.04 | 1.0 | 4.5 | 3.1 |
| 3. Computational tools | – | 4, 0.04 | 4, 0.06 | 0.1 | 3.0 | 0.2 |
| 4. Introduction to workflow | simulated exam; flat-prior fits of two items fail | 14, 0.56 | 14, 4.20 | 72.7 | 88.0 | 115 |
| 5. Building and checking models | Kilpisjärvi data to 2013; 8 schools interval for mu | 27, 0.07 | 27, 0.09 | 4.4 | 19.6 | 7.2 |
| 6. Using simulation | one simulated estimate (9.7 against 7.3) | 15, 0.09 | 15, 0.09 | 17.7 | 24.2 | 20.2 |
| 7. Prediction, generalization, and causal inference | school vouchers MRP (no data), simulated example | 12, 0.08 | 12, 0.12 | 284 | 172 | 56.1 |
| 8. Visualizing and checking fitted models | figures 8.1, 8.2, 8.12 (no data); POT test, `priorsense` | 21, 0.23 | 21, 0.09 | 136 | 117 | 45.0 |
| 9. Comparing and improving models | figure 9.2 (no data); exact refits for moment matching; spline | 32, 0.10 | 32, 0.10 | 383 | 379 | 165 |
| 10. Statistical inference and scientific inference | – (simulations added) | 2, 0.10 | 2, 0.06 | 0.1 | 1.8 | 0.1 |
| 11. Fitting statistical models | R* with own boosted trees | 10, 0.08 | 10, 0.14 | 251 | 529 | 407 |
| 12. Diagnosing and fixing problems with fitting | most section 12.3 data simulated | 73, 296.01 | 73, 57.02 | 599 | 1226 | 2896 |
| 13. Approximate algorithms and approximate models | no code in the book; illustrations | 19, 0.53 | 19, 0.70 | 336 | 310 | 446 |
| 14. Simulation-based calibration checking | R SBC example results simulated; 100 to 500 simulations | 8, 0.09 | 8, 0.12 | 6.6 | 17.1 | 24.0 |
| 15. Statistical modeling as software development | no code in the book; illustrations | 15, 0.07 | 15, 0.05 | 2.0 | 10.7 | 2.3 |
| 16. Coding a series of models: movie ratings | simulated ratings; group scales differ | 5, 0.07 | 5, 0.07 | 35.2 | 165 | 42.9 |
| 17. Prior specification for regression models: sleep study | book's narrow-prior results match only unfiltered data | 16, 0.07 | 16, 0.11 | 60.3 | 225 | 84.1 |
| 18. Predictive model checking and comparison: clinical trial | exact refits for moment matching; Bayes factor not done | 14, 0.14 | 14, 0.20 | 112 | 136 | 168 |
| 19. Building up to a hierarchical model: coronavirus testing | one interval with weak hyperpriors | 7, 0.12 | 7, 0.09 | 107 | 118 | 242 |
| 20. Using a fitted model for decision analysis | – | 1, 0.04 | 1, 0.04 | 4.4 | 12.4 | 13.2 |
| 21. Posterior predictive checking: dogs | – (a covariance fix in `dogs_5.stan`) | 14, 0.10 | 14, 0.07 | 191 | 339 | 324 |
| 22. Incremental development and testing: cat adoptions | – | 12, 0.07 | 12, 0.07 | 392 | 330 | 1208 |
| 23. Debugging a model: World Cup football | – | 20, 0.09 | 20, 0.09 | 159 | 127 | 429 |
| 24. LOO model checking and comparison: roaches | exact refits for moment matching | 11, 0.09 | 11, 0.08 | 57.8 | 80.8 | 127 |
| 25. Model building and expansion: golf putting | – | 11, 0.09 | 11, 0.09 | 184 | 170 | 67.0 |
| 26. Markov models for animal movement | wider interval for delta; chains started at the HMM means | 8, 0.07 | 8, 0.09 | 1086 | 2342 | 8553 |
| 27. Time-series decomposition for birthdays | regularized horseshoe short run not usable | 15, 79.78 | 15, 211.30 | 1192 | 2226 | 3517 |
| 28. Variable selection: student grades | data file for math; projection by own code | 8, 0.11 | 8, 0.68 | 94.6 | 165 | 25.7 |
| 29. No vehicles in the park | MixedModels.jl for lme4; one fit differs | 4, 0.26 | 4, 0.13 | 497 | 1090 | 3052 |
| 30. Planetary motion | – (within run-to-run variation) | 2, 0.04 | 2, 0.06 | 17.4 | 28.3 | 416 |
| 31. SBC in model development | simulators in Julia; fewer draws for the ranks | 7, 0.22 | 7, 0.31 | 1.6 | 9.5 | 4.4 |
| **Total** | | 415 | 415 | 6286 | 10469 | 22462 |

All 110 notebooks of each project ran without an error, with the Stan comparison on (`BWP_STAN=true`). Of the 415 models, |z| stays below 0.1 for all parameters of 361 models with DynamicHMC and of 364 with Turing. The others are mostly the models the book uses to show sampling going wrong, and short runs:

* **4** the item-response model on the simulated exams (up to 0.56 DHMC, 4.20 Turing): its posterior has a second mode, in which an item discriminates negatively, and in which mode a chain ends up depends on its warmup. Turing and Stan both have chains in either mode; chains in the same mode agree. On the real exam |z| is 0.19 (DHMC) and 0.10 (Turing). The deliberately broken model with nearly flat priors does not mix (0.27 Turing).
* **8.3** the binomial model (0.23 DHMC), with effective sample sizes of about 100.
* **12** models chosen to fail: a Poisson regression whose chains get stuck at distant initial values (296 DHMC, 57 Turing), improper posteriors and Cauchy priors for separated data (0.22, 0.73), separated modes (1.00, 1.00), funnels (0.30, 0.27), measurement-error models with a latent value per observation (1.13, 7.19) and sums of exponentials (0.53, 0.94). In one of these sums (DHMC) or two (Turing), with decay rates close together, some chains run off to an infinite rate and Stan's do not; those infinite means are left out of the table.
* **13** the centered hierarchical models (0.53, 0.70), funnels as well.
* **18** the binomial model of 18.1 and 18.2 (0.14, 0.20), with few effective draws.
* **27** the birthdays models: horseshoe scales with very heavy tails (79.8, 211), and short runs with few effective draws in both samplers (up to 1.80, 1.96).
* **28** one local scale of the horseshoe model (0.11, 0.68), with a heavy tail as well.
* **29** short runs of models the book shows to mix badly (0.26, 0.13).
* **31** the first versions of the mixture model (0.22, 0.31), which are multimodal; the ordered version agrees.
* Just above the line, mostly Monte Carlo error: chapters 1, 9, 10 and 21 (0.10 DHMC), 7 (0.12 Turing), 11 (0.14 Turing), 14 (0.12 Turing), 17 (0.11 Turing) and 19 (0.12 DHMC).

Timings were measured on one Apple Silicon Mac, with Julia 1.13 and CmdStan 2.40, in December 2026 (Turing on the 20th). The DHMC and Turing columns are elapsed times of 4 chains run one after another, and include Julia's compilation of each model's first run, which dominates for the small models. The Stan column is Stan's own time for its 4 chains, summed, so it compares with the other two; compiling the Stan programs is not included. Chapter 26's hidden Markov models take the most time with Turing and Stan. The results of every model, and the scripts that produced them, are in [results/](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflow.jl/blob/main/results/README.md).
