#!/usr/bin/env bash
export LC_NUMERIC=C
set -euo pipefail
trap 'printf "\033[0m"' EXIT

export PATH="$HOME/.juliaup/bin:$PATH"
if ! command -v julia >/dev/null 2>&1; then
    echo "[JULIA] Julia non trovato. Installazione automatica tramite juliaup..."
    curl -fsSL https://install.julialang.org | sh -s -- -y
    export PATH="$HOME/.juliaup/bin:$PATH"
fi

if ! python3 -m pip --version >/dev/null 2>&1; then
    echo "[PYTHON] pip non trovato. Installazione automatica di python3-pip..."
    sudo apt-get update && sudo apt-get install -y python3-pip python3-venv
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_ROOT"

# Raccoglie automaticamente tutti i CSV geometrici ed EHR in un unico array
# (escludendo eventuali file umap_* che vengono risolti internamente dagli script)
mapfile -t DATASETS < <(
    find data/geometric_datasets data/ehr_datasets_imputed -maxdepth 1 -type f -name "*.csv" ! -name "umap_*" | sort
)

if [ "${#DATASETS[@]}" -eq 0 ]; then
    echo "Nessun dataset trovato nelle cartelle data/geometric_datasets e data/ehr_datasets_imputed."
    exit 1
fi

total_jl=0
total_py=0
summary=""

for dataset in "${DATASETS[@]}"; do
    name="$(basename "$dataset")"
    echo "----------------------------------------------------------------------------------------------------------------------------------"

    # --- JULIA ---
    printf '\033[95m'
    t0=$(date +%s.%N)
    julia --startup-file=no --project=bin_Julia -t auto bin_Julia/compute_saturn.jl "$dataset"
    t1=$(date +%s.%N)
    dt_jl=$(awk "BEGIN {printf \"%.4f\", $t1 - $t0}")
    total_jl=$(awk "BEGIN {printf \"%.4f\", $total_jl + $dt_jl}")
    echo "-> Tempo iterazione Julia  ($name): ${dt_jl} s"
    printf '\033[0m'

    # --- PYTHON ---
    printf '\033[96m'
    t2=$(date +%s.%N)
    python3 bin_Python/compute_saturn.py "$dataset"
    t3=$(date +%s.%N)
    dt_py=$(awk "BEGIN {printf \"%.4f\", $t3 - $t2}")
    total_py=$(awk "BEGIN {printf \"%.4f\", $total_py + $dt_py}")
    echo "-> Tempo iterazione Python ($name): ${dt_py} s"
    printf '\033[0m'

    summary+=$(printf "  %-72s | Julia: %8.4f s | Python: %8.4f s\n" "$name" "$dt_jl" "$dt_py")$'\n'
done

echo "=================================================="
echo "RIEPILOGO TEMPI PER ITERAZIONE:"
printf "%s" "$summary"
echo "--------------------------------------------------"
printf "TEMPO TOTALE SOLO JULIA:  %.4f s\n" "$total_jl"
printf "TEMPO TOTALE SOLO PYTHON: %.4f s\n" "$total_py"
echo "=================================================="
