# Suite notes

The BW packages and notebook projects form one of three *book suites*, with Statistical Rethinking (SR) and Regression and Other Stories (ROS). The three follow the same [Guidelines for a book suite](https://statisticalrethinkingjulia.github.io/StatisticalRethinking.jl/dev/guidelines/), kept in StatisticalRethinking.jl's documentation. Those guidelines use SR's names in their examples. This page gives the BW names, and the places where BW deliberately differs.

## Names

| Guidelines | BW |
|:--|:--|
| `ORG` | [BayesianWorkflowCmdStanJulia](https://github.com/BayesianWorkflowCmdStanJulia) |
| `BASE` | [BayesianWorkflow.jl](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflow.jl) |
| `SUPPORT` | BayesianWorkflow**X**PlutoSupport.jl: [CmdStan](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowCmdStanPlutoSupport.jl), [DHMC](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowDHMCPlutoSupport.jl), [Turing](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowTuringPlutoSupport.jl) |
| `NB` | BayesianWorkflow**X**Pluto.jl: [CmdStan](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowCmdStanPluto.jl), [DHMC](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowDHMCPluto.jl), [Turing](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowTuringPluto.jl) |
| prefix of the test variables (`SRP_`) | `BWP_`: `BWP_NOTEBOOKS`, `BWP_NTASKS`, `BWP_TIMEOUT`, `BWP_STAN`, and `BWP_SLOW` (see below and [Testing the notebooks](testing.md)) |
| notebook folder (`notebooks/SR2/`) | `notebooks/BW/` |
| path of the datasets (`sr_datadir`) | `bw_datadir` |
| default branch | `main` in all seven repositories |

The organization's name ends in `CmdStanJulia`, where SR and ROS end in `Julia`. Work is done on `main`; there are no version branches.

## Where BW differs

* **Checked against the book, not against R.** SR's CmdStan notebooks were compared with the book's R code, run box by box. BW's were compared with the numbers and figures printed in the book. The book's code fits most models with its own Stan programs, which the notebooks use, and some with `brms` and `rstanarm`, which the notebooks write out in Stan with the same default priors. So [Results per chapter](results.md) gives, per chapter, the main differences from the book that remain, without SR's count of fixed and open items.
* **Notebooks by section.** Part 1 has one notebook per chapter; Parts 2 and 3 have one per section with code, and Part 4 one per main part of each case study, numbered like `12.03-Failure modes and steps forward.jl`. `00-A first pass through the workflow.jl` is not in the book; it is a short tour of the workflow. A selection of the exercises of chapters 1 to 15 is worked: in the chapter's notebook in Part 1, and in notebooks of their own at the end of a chapter from chapter 5 on.
* **Not all results come from a posterior.** Some notebooks also compare approximations (Laplace, Pathfinder, ADVI) or run simulation-based calibration with hundreds of fits. Their DHMC and Turing versions compare each posterior they sample with Stan's, and report the approximations and the SBC results in the text, next to CmdStan's.
* **Slow notebooks.** The DHMC and Turing projects list their slowest notebooks, those that take more than about 12 minutes with the Stan comparisons, in `test/slow_notebooks.txt`. An extra variable, `BWP_SLOW`, decides whether a run includes them; the weekly run does, and a run started by hand does when its `slow` box is checked.
* **Downgrade workflow.** All four packages also have `Downgrade.yml`, which tests them with the lowest versions their compat entries allow.
* **Registration in progress.** Until the DHMC and Turing support packages are registered, their notebook projects find the support package in a folder next to them (a `[sources]` entry in `Project.toml`), and their Notebooks workflow clones it. Both go when the packages are in the registry.

## Changing this page

When the guidelines change, check the BW repositories against them, and record here any place where BW keeps a different choice, with the reason. A difference without a reason is better removed than recorded.
