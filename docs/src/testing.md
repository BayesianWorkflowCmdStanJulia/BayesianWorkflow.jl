# Testing the notebooks

Each notebook project has a test script, `test/runtests.jl`, that runs its notebooks from top to bottom, each in its own Julia process, and records one test per notebook. It works the same way in the CmdStan, DHMC and Turing projects.

The cells run in the order in which they are saved in the file, so a cell must come after the cells it uses. The test checks that every cell runs without an error. It does not check plots or interactive behaviour, and it does not compare results; those comparisons are in [Results per chapter](@ref).

## Running the test

Run it from the project's folder. This example uses the CmdStan project; for the others, replace `CmdStan` by `DHMC` or `Turing`:

```
$ cd ~/.julia/dev/BayesianWorkflowCmdStanPluto
$ julia --project=. test/runtests.jl
```

This runs all notebooks of the project, which takes a few hours for the CmdStan and DHMC projects. The first line shows how many notebooks were selected and where their logs are; the results follow when all of them have finished:

```
Running 2 notebooks, 2 at a time (logs in /var/folders/.../jl_syzQZR).
ok           20s  BW/00-A first pass through the workflow.jl
ok           38s  BW/05.01-Initial models and assumptions.jl
Test Summary: | Pass  Total  Time
Notebooks     |    2      2  0.0s
```

A notebook that fails is marked `FAILED` or `TIMED OUT`, with the path of its log and, if there is one, the start of the error message.

## The BWP variables

Environment variables control the run:

| Variable | Meaning | Default |
|:--|:--|:--|
| `BWP_NOTEBOOKS` | which notebooks to run | all |
| `BWP_NTASKS` | number of notebooks run at the same time | 4 |
| `BWP_TIMEOUT` | seconds allowed per notebook | 1200 (CmdStan), 2400 (DHMC, Turing) |
| `BWP_SLOW` | `true`: also run the slow notebooks; `false`: skip them (DHMC and Turing only) | `true` if `BWP_NOTEBOOKS` is set, otherwise `false` |
| `BWP_STAN` | `true`: also run the Stan comparisons (DHMC and Turing only) | `false` |

Put them in front of the command to set them for that run only. The examples below are run from the project's folder.

### BWP\_NOTEBOOKS: select notebooks

A notebook runs if its path below `notebooks/` contains the given text. Upper and lower case matter. Several texts are separated by commas; a notebook then needs to match only one of them.

One notebook:

```
$ BWP_NOTEBOOKS="BW/09.04" julia --project=. test/runtests.jl
```

All notebooks of chapter 9:

```
$ BWP_NOTEBOOKS="BW/09" julia --project=. test/runtests.jl
```

Chapters 4, 5 and 11:

```
$ BWP_NOTEBOOKS="BW/04,BW/05,BW/11" julia --project=. test/runtests.jl
```

Include the folder, as in `BW/14`: the text `14` alone matches any path with 14 in it. If no notebook matches, the script stops with an error. A text in a list that matches nothing is not reported as long as another one does match, so check the number of notebooks on the first line.

### BWP\_NTASKS: notebooks at the same time

Each notebook is a separate Julia process, so running fewer at a time needs less memory. Turing notebooks need the most; on a computer with 16 GB, use 2:

```
$ BWP_NTASKS=2 julia --project=. test/runtests.jl
```

One at a time, e.g. when the timings matter:

```
$ BWP_NTASKS=1 BWP_NOTEBOOKS="BW/13" julia --project=. test/runtests.jl
```

### BWP\_TIMEOUT: time per notebook

A notebook that takes longer is stopped and counts as a failure. Chapters 26 and 27 have the slowest notebooks; on a slow computer they can need more than the default. This allows 90 minutes:

```
$ BWP_TIMEOUT=5400 BWP_NOTEBOOKS="BW/26" julia --project=. test/runtests.jl
```

### BWP\_SLOW: the slow notebooks

The DHMC and Turing projects list their slowest notebooks in `test/slow_notebooks.txt`. A run of all notebooks skips them, and shows them as `Broken` in the summary. To include them:

```
$ BWP_SLOW=true julia --project=. test/runtests.jl
```

When `BWP_NOTEBOOKS` is set, the slow notebooks it selects do run. `BWP_SLOW=false` leaves them out then as well:

```
$ BWP_SLOW=false BWP_NOTEBOOKS="BW/26,BW/27" julia --project=. test/runtests.jl
```

The CmdStan project has no such list, and ignores `BWP_SLOW`.

### BWP\_STAN: compare with Stan

The DHMC and Turing notebooks list the Stan version of their models, but do not run it unless `BWP_STAN` is `true`. That needs CmdStan.jl in Julia's default environment (add it once with `julia -e 'using Pkg; Pkg.add("CmdStan")'`) and a [CmdStan](https://mc-stan.org/docs/cmdstan-guide/installation.html) installation:

```
$ BWP_STAN=true BWP_NOTEBOOKS="BW/08" julia --project=. test/runtests.jl
```

`BWP_STAN` is read by the notebooks themselves, so it also works in Pluto, where you can see the comparison:

```
$ BWP_STAN=true julia -e 'using Pluto; Pluto.run()'
```

Or set `compare_stan` to `true` in a notebook's `compare_stan` cell. The notebooks of the CmdStan project always run Stan and ignore `BWP_STAN`.

To see one notebook's comparison with Stan printed, use `test/check_notebook.jl` (DHMC and Turing projects):

```
$ BWP_STAN=true julia --project=. test/check_notebook.jl "notebooks/BW/00-Getting started.jl"
```

### From the Julia REPL

Where the shell has no `NAME=value command` form, as on Windows, set the variables in Julia. Start it with `julia --project=.` in the project's folder:

```julia
withenv("BWP_NOTEBOOKS" => "BW/04,BW/05", "BWP_NTASKS" => "2") do
    include("test/runtests.jl")
end
```

## On GitHub

Each project's *Notebooks* workflow runs the same script every Monday, and can be started by hand from the project's Actions page. The CmdStan and DHMC workflows use `BWP_NOTEBOOKS` to split the notebooks over parallel jobs. In the DHMC and Turing projects, the weekly run includes the slow notebooks; a run started by hand includes them when its `slow` box is checked, and the comparisons with Stan when its `stan` box is checked.

## Tests of the packages

BayesianWorkflow.jl has its own tests, of its data, its own functions and the use of each sampler. The tests of the shared functions are in [StatBookSuiteTools.jl](https://github.com/StatisticalRethinkingJulia/StatBookSuiteTools.jl). Run them with Julia's package manager, e.g.:

```julia
using Pkg
Pkg.test("BayesianWorkflow")
```
