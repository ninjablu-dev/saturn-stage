#!/usr/bin/env python3.14
import argparse
import os
import subprocess
import sys

REQUIRED_PACKAGES = {
    "numpy": "numpy",
    "pandas": "pandas",
    "umap-learn": "umap",
}

for package, import_name in REQUIRED_PACKAGES.items():
    try:
        __import__(import_name)
    except ImportError:
        print(f"[PYTHON] Pacchetto '{package}' non installato. Inizio installazione...")
        subprocess.check_call([sys.executable, "-m", "pip", "install", "--user", package])

import numpy as np
import pandas as pd
import umap


def find_input_file(target: str, data_dir: str) -> str | None:
    if os.path.isfile(target):
        return os.path.abspath(target)

    candidate = os.path.join(data_dir, os.path.basename(target))
    if os.path.isfile(candidate):
        return candidate

    return None


def main():
    parser = argparse.ArgumentParser(
        description="Genera umap_<file>.csv direttamente in data/ per i CSV passati da riga di comando."
    )
    parser.add_argument("files", nargs="+", help="Uno o più file CSV (es. dataset.csv o data/dataset.csv).")
    parser.add_argument(
        "-f", "--force", action="store_true",
        help="Ricalcola e sovrascrive umap_<file>.csv anche se esiste già."
    )
    args = parser.parse_args()

    bin_dir = os.path.dirname(os.path.abspath(__file__))
    project_root = os.path.abspath(os.path.join(bin_dir, ".."))
    data_dir = os.path.join(project_root, "data")
    os.makedirs(data_dir, exist_ok=True)

    print("=== GENERAZIONE UMAP AL VOLO IN data/ ===")
    for target in args.files:
        orig_path = find_input_file(target, data_dir)
        if not orig_path:
            print(f"[ATTENZIONE] File non trovato: {target}")
            continue

        fname = os.path.basename(orig_path)
        out_name = f"umap_{fname}"
        out_path = os.path.join(data_dir, out_name)

        if os.path.isfile(out_path) and not args.force:
            print(f"[=] {fname} -> 'data/{out_name}' esiste già, salto.")
            continue

        df = pd.read_csv(orig_path).select_dtypes(include=[np.number])
        X = df.to_numpy(dtype=np.float64)

        reducer = umap.UMAP(
            n_neighbors=15,
            min_dist=0.1,
            n_components=2,
            random_state=42,
            n_jobs=1,
        )
        Y = reducer.fit_transform(X)

        pd.DataFrame(Y, columns=["u1", "u2"]).to_csv(out_path, index=False)
        print(f"[+] {fname} (shape={X.shape}) -> Salvato in 'data/{out_name}'")


if __name__ == "__main__":
    main()
