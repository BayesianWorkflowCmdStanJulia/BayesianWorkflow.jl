# Plan: BayesianWorkflow.jl as the shared package, and the three support packages

> **Superseded by version 0.2.0:** the code of the three support packages is now in BayesianWorkflow.jl, as package extensions. This plan describes the design of version 0.1.

Status: 15 December 2026. Decisions D1–D6 taken as recommended (section 5).
Step 1 (BayesianWorkflow.jl v0.1.0, branch `pkg`) is done; the other steps are
open. This plan follows `docs/v6_plan.md` of StatisticalRethinking.jl, which
does the same for the StatisticalRethinking projects.

## Goal

BayesianWorkflow.jl becomes the shared base of the three notebook projects. The
three support packages keep only the code that belongs to their own sampler.

* **BayesianWorkflow.jl** holds all the datasets, `bw_datadir`, and the
  functions that the notebook projects share.
* **BayesianWorkflowCmdStanPlutoSupport**,
  **BayesianWorkflowDHMCPlutoSupport** and
  **BayesianWorkflowTuringPlutoSupport** keep only code that is unique to
  CmdStan, DynamicHMC or Turing. A support package may also add a method to a
  function that BayesianWorkflow.jl declares, for example
  `posterior_df(::DHMCResult)` or `draws_matrix(::Chains, name)`.
* Every function that a package keeps is used by its notebooks.
* BayesianWorkflow.jl does not depend on StatisticalRethinking.jl (decided
  15 December 2026). About 230 lines of general helpers (`hpdi`, `link`,
  `simulate`, `model_summary`, `lppd`, the `*_lpmf` functions,
  `compare_posteriors`, …) stay as a separate copy in each, so neither
  package's releases depend on the other.

**The rule for "shared" differs from the StatisticalRethinking plan.** There,
all three projects were complete, so shared meant "used in all three". Here
the CmdStan and DynamicHMC projects have all 110 notebooks, but the Turing
project has only `00-Getting started`. Since the Turing notebooks will
translate the same CmdStan notebooks as the DynamicHMC ones, shared here means
**used by the CmdStan and the DynamicHMC notebooks, or sampler-independent and
used by the DynamicHMC notebooks** (so that the Turing translation will need it
too).

## 1. Where things stand

These are the versions surveyed:

* BayesianWorkflow.jl, commit `5aac941`: README and `results/` only
* CmdStan support v0.2.0, commit `4c7151d`
* DHMC support v0.1.0, commit `965ed22` (the helpers moved out of the
  notebooks today), plus the uncommitted `complete_chains` change in
  `ext/CmdStanExt.jl`
* Turing support v0.1.0, commit `7d2e347`

None of the four is registered in General yet. (Later that day CmdStan support
v0.1.0 was registered, from commit `15c2411`; v0.2.0 at `ca1c495` never was. See
section 7.) The registration of the DHMC
and Turing support packages is on hold.

### 1.1 BayesianWorkflow.jl

* It is not a package: there is no `Project.toml` and no `src/`.
* The README says that it "is not a package and will not be registered". This
  plan reverses that (decision D1).
* `results/` holds the pipeline that compares the projects' results with the
  book (`collect.jl`, `chapters.jl`, `fill_readme.sh`, `runall.sh`) and the
  `*_cmp.csv`, `*_time.csv` and `*_nb.txt` files it writes. This stays.
* Some of the README is out of date: it says the DynamicHMC project has only
  the getting-started notebook (it has all 110 now). This is fixed in step 6.

### 1.2 The three support packages are largely copies of each other

The files were compared using checksums, with the package name normalized.
"Code only" means that the code is identical once docstrings and comments are
removed.

| Part | CmdStan | DHMC | Turing | State |
|---|:-:|:-:|:-:|---|
| `data/` (34 files, 13 MB) | ✓ | ✓ | ✓ | byte-identical in all three |
| `data/README.md` | ✓ | ✓ | ✓ | differs only in its first sentence (the project names) |
| `general/` PI, estimparam, hpdi, lin, link, logprob, meanlowerupper, model_summary, scale | ✓ | ✓ | ✓ | identical |
| `general/simulate.jl` | ✓ | ✓ | ✓ | DHMC = Turing; the CmdStan copy is older (no argument check, shorter docstring) |
| LOO: lppd, psis (`psisloo`, `waic`, `pk_qualify`, `psis_weights`, `importance_weights`), pit, `loo_compare`, `stacking_weights`, sample_dataframe | `loo/` | `comparison/` | `comparison/` | identical; only the folder name differs |
| `compare_models` | – | comparison/ | general/ | the same function; the docstrings differ |
| `diagnostics/posterior.jl` (`rhat`, `ess_*`, `mcse_*`, `draws_summary`, `draws_matrix`) | ✓ | ✓ | ✓ | code identical in CmdStan and DHMC; Turing adds `draws_matrix(::DataFrame, name; nchains)` |
| `diagnostics/sbc.jl` (`sbc_rank`, `sbc_gamma`, `sbc_gamma_threshold`, `sbc_ecdf_band`) | ✓ | ✓ | ✓ | identical; CmdStan also exports `sbc_run` |
| `notebook/layout.jl`, `utilities/` bin_vector, rank_vector | ✓ | ✓ | ✓ | identical |
| `plotting/stubs.jl` | ✓ | ✓ | ✓ | CmdStan lacks the `labels` keyword of `plot_model_coef`; DHMC adds `pit_ecdf!`, `rootogram!`, `reliability_diagram!` and `powerscale_dens` |
| `ext/MakieExt.jl` | ✓ | ✓ | ✓ | the same base (`plot_chains`, `trankplot`, `pairplot`, `plot_model_coef`, `sbc_plot`); CmdStan lacks `labels`; DHMC adds the four plots above |
| `summary_value` | stan/results.jl | general/summary_value.jl | stan/stubs.jl | the same function in three different files |
| `posterior_df`, `fit_summary`, `distr`, `draws_matrix`, `plot_model_coef`, `stanc_warnings` for a `StanResult` | src/stan/results.jl + ext | ext/CmdStanExt.jl | ext/CmdStanExt.jl | the same code three times; only DHMC drops incomplete Stan chains (`complete_chains`, 15 December) |
| `loglik` for a `StanResult` | – | ext | ext | identical |
| `sbc_run` (CmdStan) / `dhmc_sbc_run` | ext | src/dhmc/sbc.jl | – | sampler-specific |
| `*_lpmf` (binomial_logit, poisson_log, categorical_logit, neg_binomial_2_log, ordered_logistic) | – | dhmc/lpmf.jl | turing/lpmf.jl | code identical in DHMC and Turing |
| `compare_posteriors` | – | dhmc/results.jl | turing/compare.jl | the same function, with default labels `("dhmc", "stan")` or `("turing", "stan")` |
| `compare_with_stan` | – | ext | ext | differs in the timing column (`dhmc_s` / `turing_s`), and DHMC now returns `dropped_chains` |
| `Regression` | – | dhmc/regression.jl | turing/regression.jl | a different implementation for each sampler |

So roughly 1700 lines of source code and 13 MB of data are kept three times
over.

### 1.3 What the notebooks call

The calls to every exported name were counted in the notebooks (Julia code
only: markdown cells and `"""` strings, which hold the Stan programs, were left
out). The tables show the number of calls, with the number of notebooks in
brackets. Turing has one notebook, so its column says little.

**Used by the CmdStan and DHMC notebooks** (these go to BayesianWorkflow.jl):

| Function | CmdStan | DHMC | Turing |
|---|---|---|---|
| `notebook_layout` | 110 (110) | 110 (110) | 1 (1) |
| `posterior_df` | 219 (79) | 278 (99) | 1 (1) |
| `bw_datadir` | 87 (68) | 84 (68) | – |
| `logistic` (re-exported) | 126 (37) | 204 (50) | – |
| `loo_compare` | 42 (18) | 42 (18) | – |
| `draws_matrix` | 37 (14) | 41 (19) | – |
| `psisloo`, `psis_weights`, `importance_weights`, `pk_qualify`, `waic`, `loo_pit`, `pit_ecdf_band`, `stacking_weights` | ✓ | ✓ | `psisloo`, `pk_qualify`, `waic` |
| `rhat`, `rhat_basic`, `ess_bulk`, `ess_tail`, `ess_mean`, `ess_quantile`, `mcse_mean`, `mcse_quantile`, `draws_summary` | ✓ | ✓ | – |
| `sbc_rank`, `sbc_gamma`, `sbc_gamma_threshold`, `sbc_ecdf_band`, `sbc_plot` | ✓ | ✓ | – |
| `simulate`, `link`, `hpdi`, `model_summary`, `default_figure_resolution` | ✓ | ✓ | `simulate`, `model_summary` |
| `plot_chains`, `trankplot` | 1 (1) | 1 (1) | 1 (1) |
| `stanc_warnings` | 14 (4) | 16 (4) | – |
| `fit_summary` | 76 (44) | 1 (1) | – |

**Defined in the CmdStan notebooks, and now in the DHMC package.** The
CmdStan notebooks carry their own copies of helpers that the DHMC notebooks now
take from their support package. All are sampler-independent:

| Helper | CmdStan notebooks that define it |
|---|---|
| `pit_ecdf!` | 9 |
| `pav`, `reliability_diagram!` | 6 each |
| `diagnostics` | 4 |
| `pathfinder`, `spin`, `pit_discrete`, `rootogram!`, `loglik` | 3 each |
| `powerscale_dens`, `poisson_log_lpmf` | 2 each |

The copies have not yet been compared with the package versions; the DHMC ones
were taken from the DHMC notebooks, which were ported from these.

**Used by DHMC only, and sampler-independent** (plain Julia functions of
numbers or draws; the Turing translation will need them too):

* log densities: the five `*_lpmf` above, `bernoulli_logit_sum`,
  `bernoulli_log_sum`, `guessing_lpmf`, `normal_lpdf_sum`, `student_t_lpdf`,
  `normal_interval_lpdf`;
* `compare_posteriors`, `compare_transformed`;
* transforms and quadrature: `sum_to_zero`, `sum_to_zero_adjoint`,
  `gauss_hermite`, `gauss_legendre`, the HSGP basis `PHI`, `PHI_periodic`,
  `diagSPD_EQ`;
* summaries of a draws table: `post_summary`, `add_affine!`, `spin`, `pav`,
  `pit_discrete`.
* `diagnostics`, `divergences` and `divergent_draws` take a DynamicHMC result,
  and `post_means`, `draws_nt` and `lp_draws` need its transformation, so they
  stay in the DHMC package; BayesianWorkflow.jl declares the first three as
  generic functions, so that the Turing package (and a CmdStan method) can add
  their own.

**Used by one project only, and sampler-specific:**

| Project | Functions |
|---|---|
| CmdStan | `sbc_run`, `fit_summary` (the CmdStan notebooks are its main users) |
| DHMC | `dhmc_sample` (278 calls), `dhmc_summary`, `tree_summary`, `transformation`, `dhmc_quap`, `dhmc_laplace`, `dhmc_sample_inits`, `dhmc_sample_stan_inits`, `dhmc_sample_gradient`, `dhmc_sbc_run`, `dhmc_elapsed`, `DHMCResult`, `ManualGradient`, `OrderedVector`, `pointwise_loglik`, `stan_init`, `optim_runs`, `optim_init`, `laplace_pareto_k`, `advi`, `pathfinder`, `lp_draws`, `draws_array` |
| Turing | `turing_sample`, `turing_summary`, `sampler_summary`, `turing_quap`, `turing_model`, `turing_elapsed`, `pointwise_loglik` |

**Exported but never called in any notebook:**

* `PI`, `estimparam`, `lin`, `logprob`, `meanlowerupper`, `scale!`,
  `scale_df_cols!`, `summary_value`, `getellipsepoints`, `pairplot`,
  `plot_model_coef`, `compare_models`, `lppd`, `ess_basic`, `rank_normalize`,
  `var2`, `softmax`, `categorical_logit_lpmf`, `ordered_logistic_lpmf`,
  `quap_summary`, `Regression`, `DHMCQuap`, `draws_df`,
  `unconstrained_logdensity`, `manual_logdensity_and_gradient`.
* Some of these are called inside the packages: `estimparam` by
  `plot_model_coef`; `lppd` and `var2` by `psisloo` and `waic`;
  `rank_normalize` and `ess_basic` in `posterior.jl`; `draws_df` and
  `unconstrained_logdensity` by the approximations. Those stay, but need not
  be exported.
* Most of the rest came over from the StatisticalRethinking support packages.

### 1.4 Data files

* All 34 data files are byte-identical in the three packages.
* Only `data/README.md` differs, in its first sentence.
* So BayesianWorkflow.jl simply takes one copy; no file changes, and the
  notebook results cannot change because of the data.

## 2. Target layout

### 2.1 BayesianWorkflow.jl v0.1.0

```
BayesianWorkflow.jl/
  README.md              the overview, as now, plus the package API
  results/               as now
  data/                  all datasets, with data/README.md
  src/
    BayesianWorkflow.jl
    interface.jl         generic functions the support packages add methods to
    general/             hpdi, link, simulate, model_summary, ...
    loo/                 lppd, psis, pit, loo_compare, stacking_weights,
                         sample_dataframe
    diagnostics/         posterior.jl (rhat, ess_*, mcse_*, draws_summary),
                         sbc.jl, summaries.jl (post_summary, add_affine!)
    checks/              spin, pav, pit_discrete, compare_posteriors,
                         compare_transformed
    lpdf/                the *_lpmf and *_lpdf functions
    transforms/          sum_to_zero, gauss_hermite, gauss_legendre, HSGP basis
    notebook/layout.jl   notebook_layout, default_figure_resolution
    plotting/stubs.jl    plot_chains, trankplot, pairplot, plot_model_coef
                         (with labels), sbc_plot, pit_ecdf!, rootogram!,
                         reliability_diagram!, powerscale_dens
    utilities/           bin_vector, rank_vector
  ext/
    MakieExt.jl          (weakdep Makie)
    CmdStanExt.jl        (weakdep CmdStan): posterior_df, fit_summary, distr,
                         draws_matrix, loglik, plot_model_coef, stanc_warnings
                         for a StanResult or QuapResult; complete_chains
  test/                  the shared tests of the support packages
```

**`interface.jl`.** It declares the generic functions that every project calls
and that the support packages add methods to:

* `posterior_df`
* `draws_matrix`
* `loglik`
* `pointwise_loglik`
* `distr`
* `fit_summary`
* `compare_with_stan` (each sampler package implements it in its CmdStan
  extension)

These are empty `function f end` declarations with their docstrings. They
replace the stubs and error hints that each support package carries now.

**Why CmdStan becomes an extension of BayesianWorkflow.jl.**

* `posterior_df`, `draws_matrix`, `fit_summary`, `distr` and `loglik` for Stan
  results are used in all three projects: the CmdStan notebooks use them
  throughout, the DHMC and Turing notebooks in their `compare_stan` cells.
* It removes the three copies, and gives the CmdStan notebooks the handling of
  incomplete Stan chains (`complete_chains`) that the DHMC package got today.

**Exports.** Everything listed in section 1.3 as shared or sampler-independent.
The package re-exports CSV, DataFrames, Distributions, StatsBase, Statistics,
Random, LinearAlgebra, NamedArrays, KernelDensity, LaTeXStrings and the
StatsFuns functions the notebooks use (`logistic`, `logsumexp`, `log1pexp`,
`logaddexp`, `log1mexp`), as the support packages do now.

**Dependencies.**

* CSV, DataFrames, Distributions, StatsBase, Statistics, Random,
  LinearAlgebra, NamedArrays, KernelDensity, LaTeXStrings, PSIS, StatsFuns,
  SpecialFunctions, CategoricalArrays, DocStringExtensions, Reexport.
* Weak dependencies: Makie, CmdStan.
* `MCMCDiagnosticTools` only if a shared function needs it (now a dependency of
  the DHMC and Turing packages; the shared diagnostics are written out in
  `posterior.jl`).
* Julia compat: `1.11`, as the notebook projects.

### 2.2 BayesianWorkflowCmdStanPlutoSupport (next version 0.2.0)

* Depends on `BayesianWorkflow = "0.1"` and CmdStan, and does
  `@reexport using BayesianWorkflow, CmdStan`.
* Its own code becomes small: it loads CmdStan, so BayesianWorkflow.jl's
  CmdStanExt is always active.
* It keeps `sbc_run`, which drives CmdStan.
* It is the "environment" package of the CmdStan notebooks: one `using` that
  brings in BayesianWorkflow.jl, CmdStan and the right compat bounds, so the
  notebooks' `using` cells stay unchanged (decision D4).
* Its `data/`, `general/`, `loo/`, `diagnostics/`, `notebook/`, `plotting/`,
  `utilities/`, `stan/` and `ext/` all go.
* The CmdStan notebooks drop their own copies of the helpers listed in section
  1.3 and use the package versions, as the DHMC notebooks did today.

### 2.3 BayesianWorkflowDHMCPlutoSupport (next version 0.2.0)

* Depends on `BayesianWorkflow = "0.1"` and does
  `@reexport using BayesianWorkflow`, plus DynamicHMC and friends, as now.
* Keeps the `dhmc/` sources that need DynamicHMC, TransformVariables,
  LogDensityProblems, Optim or the AD packages:
  * `DHMCResult`, `dhmc_sample`, `dhmc_summary`, `tree_summary`,
    `draws_array`, `dhmc_elapsed`;
  * `dhmc_sample_inits`, `dhmc_sample_stan_inits`, `dhmc_sample_gradient`,
    `stan_init`, `combine_results`, `ManualGradient`;
  * `diagnostics`, `divergences`, `divergent_draws` (methods for a
    `DHMCResult`), `post_means`, `draws_nt`, `lp_draws`;
  * `DHMCQuap`, `dhmc_quap`, `dhmc_laplace`, `optim_runs`, `optim_init`,
    `laplace_pareto_k`, `advi`, `pathfinder`;
  * `Regression` with `transformation`, `OrderedVector`, `dhmc_sbc_run`;
  * `posterior_df(::DHMCResult)`, `posterior_df(::DHMCQuap)`,
    `draws_matrix(::DHMCResult, name)`, `pointwise_loglik(f, ::DHMCResult)`.
* Keeps `compare_with_stan` in a slimmer `ext/CmdStanExt.jl`: it only times
  the DHMC run against Stan; the Stan-result methods come from
  BayesianWorkflow.jl.

### 2.4 BayesianWorkflowTuringPlutoSupport (next version 0.2.0)

This mirrors the DHMC package.

* Keeps the `turing/` sources: `turing_sample`, `turing_summary`,
  `sampler_summary`, `turing_elapsed`, `TuringQuap`, `turing_quap`,
  `Regression` with `turing_model`, `posterior_df(::Chains)`,
  `posterior_df(::TuringQuap)`, `draws_matrix(::Chains, name)`,
  `pointwise_loglik` for Turing.
* `draws_matrix(::DataFrame, name; nchains)` moves to BayesianWorkflow.jl: it
  is sampler-independent.
* Keeps its `compare_with_stan` extension.
* Re-exports Turing, `MCMCChains.Chains` and `replacenames`.

## 3. Data

1. Copy `data/` from the CmdStan support package to BayesianWorkflow.jl. The
   34 files are identical in all three packages, so nothing else changes.
2. Rewrite the first sentence of `data/README.md` to name all three projects.
3. `bw_datadir(parts...)` keeps its form,
   `normpath(joinpath(@__DIR__, "..", "data", parts...))`. Since the support
   packages re-export BayesianWorkflow.jl, the notebooks' existing
   `bw_datadir(...)` calls now resolve to BayesianWorkflow.jl's `data/`.

## 4. Order of work

Each step leaves all three notebook projects running.

1. **BayesianWorkflow.jl, branch `pkg`.**
   * Add `Project.toml` (version 0.1.0, a new UUID), `src/`, `ext/`, `test/`
     and `data/` (section 2.1). Take the shared code from the DHMC support
     package: it is the most recent copy (`simulate` with its argument check,
     `plot_model_coef` with `labels`, the four extra plots, the CmdStan
     extension with `complete_chains`).
   * Add `interface.jl` and Turing's `draws_matrix(::DataFrame, …)`.
   * Bring over the shared tests and make `Pkg.test("BayesianWorkflow")` pass,
     with and without CmdStan.
   * Add a CI workflow for the package tests.
2. **DHMC support package, branch `v0.2`.**
   * Depend on BayesianWorkflow.jl through `[sources]` (a path to
     `../BayesianWorkflow`) until it is registered.
   * Delete the moved code and run its tests.
   * Run all 110 DHMC notebooks with `BWP_STAN=true` and compare with
     `results/dhmc`: the `*_cmp.csv` z values should not change, since the
     models, data and seeds are the same.
   * The notebook CI also has to check out BayesianWorkflow.jl next to the
     project, as it does the support package now.
3. **CmdStan support package, branch `v0.3`.**
   * The same way, then run the 110 CmdStan notebooks and compare with
     `results/cmdstan`.
   * Replace the notebook copies of the helpers in section 1.3 by the package
     versions, after comparing each copy with the package version.
4. **Turing support package**, the same way. Its one notebook is quick to
   check.
5. **Register, in this order, when the user says so:**
   1. BayesianWorkflow.jl v0.1.0.
   2. The three support packages, each with compat `BayesianWorkflow = "0.1"`.
   3. Remove the temporary `[sources]` entries before each support package is
      registered.
6. **Docs and READMEs.**
   * The BayesianWorkflow.jl README drops "is not a package and will not be
     registered", describes the package as "data and shared functions; the
     support packages add the sampler", and updates the project status (the
     DHMC project is complete).
   * Each support README shrinks to its sampler-specific functions.

## 5. Decisions (taken 15 December 2026, as recommended)

* **D1. Where the shared code goes.** **BayesianWorkflow.jl becomes a package
  (v0.1.0)**, as StatisticalRethinking.jl v6. This reverses the README's "will
  not be registered". The alternative, a new package (for example
  BayesianWorkflowBase.jl), would keep BayesianWorkflow.jl README-only but adds
  a fifth repository.
* **D2. What counts as shared.** **The rule in the Goal section: used by the
  CmdStan and DHMC notebooks, or sampler-independent and used by the DHMC
  notebooks.** This brings the DHMC-only log densities, transforms and
  summaries into the base, so that the Turing translation can use them
  without a third copy.
* **D3. The CmdStan notebooks' own helper copies** (`pit_ecdf!`, `pav`,
  `reliability_diagram!`, … in about 30 notebooks). **Replace them by the
  package versions in step 3**, after checking that the results do not change.
* **D4. BayesianWorkflowCmdStanPlutoSupport stays**, as a thin wrapper that
  re-exports BayesianWorkflow.jl and CmdStan and keeps `sbc_run`.
* **D5. Names that nothing uses** (section 1.3) **are removed**, except those
  called inside the packages, which stay unexported.
* **D6. Timing.** **Do this before any of the support packages is
  registered**: nothing is registered yet, so no breaking release is needed.
  The registration of the DHMC and Turing support packages stays on hold until
  the user says otherwise.

## 6. Notes from step 1

* `compare_posteriors` and `compare_transformed` now require `labels` (as in
  StatisticalRethinking.jl v6). In step 2 the DHMC `compare_with_stan` passes
  `labels = ("dhmc", "stan")`, and the six DHMC notebook calls of
  `compare_posteriors` and the one of `compare_transformed` get the keyword.
* `incomplete_chains(fit)` (CmdStan extension) gives the chains each
  `compare_with_stan` reports as `dropped_chains`.
* D5 removed `PI`, `lin`, `logprob`, `meanlowerupper`, `estimparam`, `scale!`,
  `scale_df_cols!`, `summary_value`, `compare_models`, `plot_model_coef`,
  `pairplot`, `getellipsepoints`, `categorical_logit_lpmf` and
  `ordered_logistic_lpmf` (a separate commit on branch `pkg`).
* The README still says BayesianWorkflow.jl is not a package; that changes in
  step 6.

## 7. Status, 22 December 2026

* BayesianWorkflow.jl v0.1.0 (commit `7a52b11`) is registered
  ([#180691](https://github.com/JuliaRegistries/General/pull/180691)), tagged and
  released.
* CmdStan support v0.2.0 is registered
  ([#181394](https://github.com/JuliaRegistries/General/pull/181394)), tagged and
  released. (v0.1.0 was registered from commit `15c2411`, so the branch `v0.3` was
  released as 0.2.0: AutoMerge wants no skipped versions.)
* DHMC support v0.2.0 and Turing support v0.2.1 are registered. (Their first
  registrations were [#181346](https://github.com/JuliaRegistries/General/pull/181346)
  and [#181347](https://github.com/JuliaRegistries/General/pull/181347), both v0.2.0.)
* The support packages take BayesianWorkflow.jl from the registry, and the three
  notebook projects their support packages.
* All four packages have a documentation site, built by CI.
* The seven repositories follow the
  [Guidelines for a book suite](https://statisticalrethinkingjulia.github.io/StatisticalRethinking.jl/dev/guidelines/)
  of StatisticalRethinking.jl.
