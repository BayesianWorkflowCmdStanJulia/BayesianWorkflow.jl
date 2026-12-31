#!/bin/bash
# Time the notebooks with one sampler, one after another (see timings/README.md):
#
#   ./timings.sh stan|dhmc|turing [notebook ...]
#
# Without notebooks it runs all that have models. A notebook that was completed, with
# "===== done" in its log, is skipped; delete its log for a fresh run. Before each notebook the
# script waits 30 seconds, and then up to 10 minutes for a load below 3.
cd "$(dirname "$0")" || exit 1
sampler=$1; shift
projects=${BW_PROJECTS:-$HOME/.julia/dev}   # the folder with the two notebook projects
case $sampler in
  stan|dhmc) project=$projects/BayesianWorkflowDHMCPluto ;;
  turing) project=$projects/BayesianWorkflowTuringPluto ;;
  *) echo "usage: $0 stan|dhmc|turing [notebook ...]"; exit 1 ;;
esac
export JULIA_NUM_GC_THREADS=1   # parallel garbage collection can crash Julia 1.13 on macOS
out=${BW_TIMINGS:-timings}/$sampler
mkdir -p "$out"

load() { uptime | sed 's/.*load average[s]*: *//' | cut -d' ' -f1 | tr ',' ' '; }

if [ $# -eq 0 ]; then
  set -- $(cd "$project/notebooks/BW" && grep -l 'compare_with_stan(' *.jl | sed 's/-.*//')
fi
for nb in "$@"; do
  grep -qs '^===== done' "$out/$nb.log" && continue
  rm -f "$out/$nb"_{runs,builds,failures}.csv
  sleep "${BW_WAIT:-30}"
  for i in $(seq 40); do
    awk "BEGIN { exit !($(load) < 3) }" && break
    sleep 15
  done
  julia -t 4 --project="$project" timing.jl "$sampler" "$nb" > "$out/$nb.log" 2>&1
  code=$?
  echo "$(date '+%F %T') $nb exit=$code" | tee -a "$out/progress.log"
done
echo "$(date '+%F %T') done" | tee -a "$out/progress.log"
