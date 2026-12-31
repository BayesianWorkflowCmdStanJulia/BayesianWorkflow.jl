using BayesianWorkflow, Documenter
using BayesianWorkflow: StatBookSuiteTools

# Load the packages that activate the extensions, so the
# docstrings of the extension methods are included as well.
using CmdStan, DynamicHMC, Turing, CairoMakie
using MCMCChains: Chains

makedocs(
    sitename = "BayesianWorkflow.jl",
    authors = "Rob Goedman and contributors.",
    modules = [BayesianWorkflow; StatBookSuiteTools; [Base.get_extension(m, e)
        for m in (BayesianWorkflow, StatBookSuiteTools)
        for e in (:CmdStanExt, :DynamicHMCExt, :TuringExt, :MakieExt)]],
    # The functions of StatBookSuiteTools.jl that the notebooks don't use are not listed
    checkdocs_ignored_modules = [StatBookSuiteTools],
    doctest = false,   # StatBookSuiteTools.jl runs the doctests of its functions
    checkdocs = :exports,
    repo = Remotes.GitHub("BayesianWorkflowCmdStanJulia", "BayesianWorkflow.jl"),
    format = Documenter.HTML(prettyurls = haskey(ENV, "GITHUB_ACTIONS"), edit_link = "main"),
    pages = [
        "Home" => "index.md",
        "Using a sampler" => "samplers.md",
        "Results per chapter" => "results.md",
        "Open items per chapter" => "open_items.md",
        "Testing the notebooks" => "testing.md",
        "Suite notes" => "suite_notes.md",
        "Acknowledgements" => "acknowledgements.md",
        "References" => "references.md",
        "Functions" => "functions.md",
    ],
)

deploydocs(
    repo = "github.com/BayesianWorkflowCmdStanJulia/BayesianWorkflow.jl.git",
    devbranch = "main",
    push_preview = true,
)
