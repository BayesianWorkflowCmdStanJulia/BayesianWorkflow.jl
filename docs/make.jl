using BayesianWorkflow, Documenter

# Load the packages that activate BayesianWorkflow.jl's extensions, so the
# docstrings of the extension methods are included as well.
using CmdStan, DynamicHMC, Turing, CairoMakie
using MCMCChains: Chains

makedocs(
    sitename = "BayesianWorkflow.jl",
    authors = "Rob Goedman and contributors.",
    modules = [BayesianWorkflow; [Base.get_extension(BayesianWorkflow, e) for e in (:CmdStanExt, :DynamicHMCExt, :TuringExt, :MakieExt)]],
    checkdocs = :exports,
    repo = Remotes.GitHub("BayesianWorkflowCmdStanJulia", "BayesianWorkflow.jl"),
    format = Documenter.HTML(prettyurls = haskey(ENV, "GITHUB_ACTIONS"), edit_link = "main",
        size_threshold_ignore = ["timings.md"]),     # its table has a line for each of 415 models
    pages = [
        "Home" => "index.md",
        "Using a sampler" => "samplers.md",
        "Results per chapter" => "results.md",
        "Timings of the samplers" => "timings.md",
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
