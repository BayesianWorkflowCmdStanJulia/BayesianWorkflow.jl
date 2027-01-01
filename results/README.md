# Results of the notebook runs

The per-chapter comparison and timing columns of the documentation's Results page (`../docs/src/results.md`) come from these files. The notebooks of BayesianWorkflowDHMCPluto (`dhmc/`) and BayesianWorkflowTuringPluto (`turing/`) are run with the Stan comparison on (`BWP_STAN=true`), on one Apple Silicon Mac with Julia 1.13 and CmdStan 2.40. CmdStan.jl is not a dependency of those projects, so it has to be in Julia's default environment for these runs.

Per notebook (named by its number, e.g. `05.01`):

* `<nb>_cmp.csv`: the comparison of every model with Stan (`compare_with_stan`): posterior mean and sd of each parameter with DynamicHMC or Turing and with Stan, and z = (mean − mean_Stan) / sd_Stan.
* `<nb>_time.csv`: `stan_timing`: elapsed seconds of the DynamicHMC or Turing run (`dhmc_s`, `turing_s`), of the CmdStan run (`stan_s`), Stan's own time for its 4 chains summed (`stan_chains_s`) and compiling the Stan program (`stan_compile_s`).
* `<nb>_nb.txt`: elapsed seconds of the whole notebook.

Notebooks without models have only `_nb.txt`. The comparison of the results with the book is in each project's `docs/Todo.md`.

To run them again, with the projects cloned in `~/.julia/dev`:

```
./runall.sh ~/.julia/dev/BayesianWorkflowDHMCPluto dhmc
./runall.sh ~/.julia/dev/BayesianWorkflowTuringPluto turing
```

`runall.sh` skips notebooks that already have results; delete the folder for a fresh run. `collect.jl` runs one notebook and writes its files:

```
julia --project=$HOME/.julia/dev/BayesianWorkflowDHMCPluto collect.jl "<notebook>.jl" dhmc/<nb>
```

`chapters.jl` prints the per-chapter table; run it with a project that has CSV.jl and DataFrames.jl, e.g. `julia --project=$HOME/.julia/dev/BayesianWorkflowDHMCPluto chapters.jl`.

`fill_readme.sh` puts that table into `../docs/src/results.md`; `BW_CHAPTERS=0,1,2` limits it to the chapters listed.

`timing.jl`, `timings.sh` and `timing_summary.jl` time the models with each of the three samplers; see [timings/README.md](timings/README.md).
