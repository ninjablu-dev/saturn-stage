#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -eq 0 ]; then
    echo "Uso: ./bin/time_benchmark.sh <file1.csv> [file2.csv ...]"
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_ROOT"

total_py=0
total_jl=0
summary=""

for dataset in "$@"; do
    name="$(basename "$dataset")"
    echo "--------------------------------------------------"
    echo "Dataset: $name"

    # --- PYTHON ---
    t0=$(date +%s.%N)
    python3.14 bin_Python/compute_saturn.py "$dataset"
    t1=$(date +%s.%N)
    dt_py=$(awk "BEGIN {printf \"%.4f\", $t1 - $t0}")
    total_py=$(awk "BEGIN {printf \"%.4f\", $total_py + $dt_py}")
    echo "-> Tempo iterazione Python ($name): ${dt_py} s"

    # --- JULIA ---
    t2=$(date +%s.%N)
    julia --startup-file=no --project=bin_Julia -t auto bin_Julia/compute_saturn.jl "$dataset"
    t3=$(date +%s.%N)
    dt_jl=$(awk "BEGIN {printf \"%.4f\", $t3 - $t2}")
    total_jl=$(awk "BEGIN {printf \"%.4f\", $total_jl + $dt_jl}")
    echo "-> Tempo iterazione Julia  ($name): ${dt_jl} s"

    summary+=$(printf "  %-32s | Python: %8.4f s | Julia: %8.4f s\n" "$name" "$dt_py" "$dt_jl")$'\n'
done

echo "=================================================="
echo "RIEPILOGO TEMPI PER ITERAZIONE:"
printf "%s" "$summary"
echo "--------------------------------------------------"
printf "TEMPO TOTALE SOLO PYTHON: %.4f s\n" "$total_py"
printf "TEMPO TOTALE SOLO JULIA:  %.4f s\n" "$total_jl"
echo "=================================================="
