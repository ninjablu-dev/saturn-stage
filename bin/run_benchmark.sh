#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -eq 0 ]; then
    echo "Uso: ./bin/run_benchmark.sh <file1.csv> [file2.csv ...]"
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_ROOT"

for dataset in "$@"; do
    echo "--------------------------------------------------"
    echo "Dataset: $(basename "$dataset")"
    python3.14 bin_Python/compute_saturn.py "$dataset"
    julia --startup-file=no --project=bin_Julia -t auto bin_Julia/compute_saturn.jl "$dataset"
done
echo "--------------------------------------------------"
