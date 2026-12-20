#!/bin/zsh
# fill_readme.sh: put the chapters.jl table into ../docs/src/results.md (pass BW_CHAPTERS to limit the chapters)
D=${0:A:h}
julia --project=$HOME/.julia/dev/BayesianWorkflowDHMCPluto $D/chapters.jl > $D/.table.md || exit 1
python3 - "$D/../docs/src/results.md" "$D/.table.md" <<'PY'
import sys, re
p, tab = sys.argv[1], open(sys.argv[2]).read().strip()
t = open(p).read()
t, n = re.subn(r"^\| Chapter \|.*\n(?:\|.*\n)+", lambda m: tab + "\n", t, flags=re.M)
assert n == 1, "results.md should have one table that starts with | Chapter |"
open(p, "w").write(t)
PY
rm $D/.table.md
