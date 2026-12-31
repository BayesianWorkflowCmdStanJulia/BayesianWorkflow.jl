# `quap_summary` has no docstring in StatBookSuiteTools.jl, where only `show` uses it.
@doc """
    quap_summary(q::DHMCQuap) -> DataFrame
    quap_summary(q::TuringQuap) -> DataFrame

Mode, standard deviation and 89% interval of each parameter, as rethinking's
`precis()` of a `quap()` result: what `show(q)` prints.
""" quap_summary
