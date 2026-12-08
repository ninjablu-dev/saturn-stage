#!/usr/bin/env bash
set -euo pipefail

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
    name="$(basename "$dataset")"
    echo "--------------------------------------------------"
    echo "Dataset: $name"

    julia --startup-file=no --project=bin_Julia -t auto bin_Julia/compute_saturn.jl "$dataset"
    python3.14 bin_Python/compute_saturn.py "$dataset"
done

echo "=================================================="
echo "Esecuzione completata su ${#DATASETS[@]} dataset."
echo "=================================================="
