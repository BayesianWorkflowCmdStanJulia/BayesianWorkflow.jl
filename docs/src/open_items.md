# Open items per chapter

The comparison of the CmdStan notebooks with the book left these differences (the CmdStan project's [docs/Todo.md](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowCmdStanPluto.jl/blob/main/docs/Todo.md) gives all items, with the book's values):

* **No data in the book's repository.** Figures 8.1, 8.2 and 8.12, the school vouchers MRP example (figures 7.2 to 7.6), the multiverse analysis of figure 9.2, and the data of most section 12.3 examples. Where possible the notebooks use simulated data of the same shape.
* **No code in the book.** Chapters 2, 13 and 15 have no code; their notebooks illustrate the sections with examples written for this project.
* **R packages without a Julia counterpart.** Moment matching for PSIS-LOO is replaced by exact refits (like `reloo`), `priorsense` by a simpler power-scaling measure, the POT uniformity test by a simultaneous ECDF band, `projpred` by a Gaussian projection, `reliabilitydiag` by own PAV code, and lme4 by MixedModels.jl. R* (`rstar`) uses small built-in gradient boosted trees instead of the R packages' classifiers.
* **Simulated data.** Julia's random numbers are not R's, so simulated examples give different numbers than the book; only the conclusions carry over. The differences are listed where they change what the text says (chapters 4, 6, 7 and 16).
* **Chapter 17.** The book's results for the narrow normal and t slope priors and for the lognormal intercept are reproduced only when the models are fitted to all ten days instead of days 2 to 9; the notebooks use the filtered data.
* **Chapter 27.** The final model's `sigma_f4` and `nu_f4` mix poorly (R-hat 1.34 and 1.22), and the short run of the regularized horseshoe model is not usable.
* **Chapter 28.** The book's merged data file appears to hold the Portuguese course predictors for the math students as well, so the math variable selection differs (6 predictors, book 4).
* **Exercises.** Chapters 1 to 15 have a selection of the exercises; most exercises of chapters 16 to 31 are not done yet.
* **Appendices A and B** have no notebooks.

