# Suite notes

The BW packages and notebook projects form one of three *book suites*, with Statistical Rethinking (SR) and Regression and Other Stories (ROS). The three follow the same [Guidelines for a book suite](https://statisticalrethinkingjulia.github.io/StatisticalRethinking.jl/dev/guidelines/), kept in StatisticalRethinking.jl's documentation. Those guidelines use SR's names in their examples. This page gives the BW names, and the places where BW deliberately differs.

## Names

| Guidelines | BW |
|:--|:--|
| `ORG` | [BayesianWorkflowCmdStanJulia](https://github.com/BayesianWorkflowCmdStanJulia) |
| `BASE` | [BayesianWorkflow.jl](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflow.jl) |
| `NB` | BayesianWorkflow**X**Pluto.jl: [CmdStan](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowCmdStanPluto.jl), [DHMC](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowDHMCPluto.jl), [Turing](https://github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflowTuringPluto.jl) |
| prefix of the test variables (`SRP_`) | `BWP_`: `BWP_NOTEBOOKS`, `BWP_NTASKS`, `BWP_TIMEOUT`, `BWP_STAN`, and `BWP_SLOW` (see below and [Testing the notebooks](testing.md)) |
| notebook folder (`notebooks/SR2/`) | `notebooks/BW/` |
| path of the datasets (`sr_datadir`) | `bw_datadir` |
| default branch | `main` in all four repositories |

The organization's name ends in `CmdStanJulia`, where SR and ROS end in `Julia`. Work is done on `main`; there are no version branches.

## Where BW differs

* **Checked against the book, not against R.** SR's CmdStan notebooks were compared with the book's R code, run box by box. BW's were compared with the numbers and figures printed in the book. The book's code fits most models with its own Stan programs, which the notebooks use, and some with `brms` and `rstanarm`, which the notebooks write out in Stan with the same default priors. So [Results per chapter](results.md) gives, per chapter, the main differences from the book that remain, without SR's count of fixed and open items.
* **Notebooks by section.** Part 1 has one notebook per chapter; Parts 2 and 3 have one per section with code, and Part 4 one per main part of each case study, numbered like `12.03-Failure modes and steps forward.jl`. `00-A first pass through the workflow.jl` is not in the book; it is a short tour of the workflow. A selection of the exercises of chapters 1 to 15 is worked: in the chapter's notebook in Part 1, and in notebooks of their own at the end of a chapter from chapter 5 on.
* **Not all results come from a posterior.** Some notebooks also compare approximations (Laplace, Pathfinder, ADVI) or run simulation-based calibration with hundreds of fits. Their DHMC and Turing versions compare each posterior they sample with Stan's, and report the approximations and the SBC results in the text, next to CmdStan's.
* **Slow notebooks.** The DHMC and Turing projects list their slowest notebooks, those that take more than about 12 minutes with the Stan comparisons, in `test/slow_notebooks.txt`. An extra variable, `BWP_SLOW`, decides whether a run includes them; the weekly run does, and a run started by hand does when its `slow` box is checked.
* **Downgrade workflow.** BayesianWorkflow.jl also has `Downgrade.yml`, which tests it with the lowest versions its compat entries allow.

* **`rhat` and `rstar`.** BayesianWorkflow.jl has its own versions of these, as in the posterior R package. MCMCChains.jl exports the same two names, so the Turing notebooks load only `Chains` from it (`using MCMCChains: Chains`), where SR and ROS have `using ..., Turing, MCMCChains`.
* **The first draw of a Turing chain.** `turing_sample` leaves out the last warmup transition, which Turing itself keeps as the first draw. The versions of SR and ROS keep it.

## Changing this page

When the guidelines change, check the BW repositories against them, and record here any place where BW keeps a different choice, with the reason. A difference without a reason is better removed than recorded.
