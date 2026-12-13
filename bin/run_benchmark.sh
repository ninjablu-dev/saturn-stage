#!/usr/bin/env bash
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

for dataset in "${DATASETS[@]}"; do
    echo "----------------------------------------------------------------------------------------------------------------------------------"
    printf '\033[95m'
    julia --startup-file=no --project=bin_Julia -t auto bin_Julia/compute_saturn.jl "$dataset"
    printf '\033[0m'

    printf '\033[96m'
    python3 bin_Python/compute_saturn.py "$dataset"
    printf '\033[0m'
done

echo "=================================================="
echo "Esecuzione completata su ${#DATASETS[@]} dataset."
echo "=================================================="
