#!/bin/zsh
# fill_readme.sh: put the chapters.jl table into ../docs/src/results.md (pass BW_CHAPTERS to limit the chapters)
D=${0:A:h}
julia --project=$HOME/.julia/dev/BayesianWorkflowDHMCPluto $D/chapters.jl > $D/.table.md || exit 1
python3 - "$D/../docs/src/results.md" "$D/.table.md" <<'PY'
import sys, re
p, tab = sys.argv[1], open(sys.argv[2]).read().strip()
t = open(p).read()
t = re.sub(r"(<!-- chapters.jl table: start -->\n).*?(<!-- chapters.jl table: end -->)", lambda m: m[1] + tab + "\n" + m[2], t, flags=re.S)
open(p, "w").write(t)
PY
rm $D/.table.md
