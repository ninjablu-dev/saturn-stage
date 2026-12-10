#!/usr/bin/env python3
import importlib
import importlib.metadata
import os
import site
import subprocess
import sys

REQUIRED_PACKAGES = {
    "numpy": "2.5.5",
    "pandas": "3.1.2",
    "scipy": "1.18.1",
    "scikit-learn": "1.10.0",
    "umap-learn": "0.6.0",
    "saturnscore": "1.2.5",
}


def ensure_exact_packages():
    to_install = []
    for pkg, req_ver in REQUIRED_PACKAGES.items():
        try:
            installed_ver = importlib.metadata.version(pkg)
            if installed_ver != req_ver:
                to_install.append(f"{pkg}=={req_ver}")
        except importlib.metadata.PackageNotFoundError:
            to_install.append(f"{pkg}=={req_ver}")

    if to_install:
        print(
            f"[PYTHON] Aligning required packages: {', '.join(to_install)}...",
            flush=True,
        )
        cmd = [sys.executable, "-m", "pip", "install", "--upgrade", *to_install]
        try:
            subprocess.check_call(cmd)
        except subprocess.CalledProcessError:
            # Fallback per distribuzioni Linux recenti (Ubuntu/Xubuntu/Fedora) con PEP 668 attivo
            subprocess.check_call([*cmd, "--break-system-packages"])
        importlib.invalidate_caches()
        user_site = site.getusersitepackages()
        if user_site not in sys.path:
            sys.path.append(user_site)
        site.addsitedir(user_site)


ensure_exact_packages()

import numpy as np
import pandas as pd
from saturnscore import Saturn_coefficient


def find_original_file(target: str, project_root: str) -> str | None:
    if os.path.isfile(target):
        return os.path.abspath(target)

    data_dir = os.path.join(project_root, "data")
    basename = os.path.basename(target)
    for root, dirs, files in os.walk(data_dir):
        dirs[:] = [d for d in dirs if not d.endswith("_umap")]
        if basename in files:
            return os.path.join(root, basename)
    return None


def find_umap_file(orig_path: str) -> str | None:
    fname = os.path.basename(orig_path)
    orig_dir = os.path.dirname(orig_path)
    data_root = os.path.dirname(orig_dir)
    folder = os.path.basename(orig_dir)

    candidates = [
        os.path.join(data_root, folder.replace("_datasets", "_umap"), f"umap_{fname}"),
        os.path.join(data_root, f"{folder}_umap", f"umap_{fname}"),
        os.path.join(orig_dir, f"umap_{fname}"),
    ]
    for path in candidates:
        if os.path.isfile(path):
            return path
    return None


def main():
    if len(sys.argv) < 2:
        print("Usage: ./compute_saturn.py <file1.csv> [file2.csv ...]")
        sys.exit(1)

    files = sys.argv[1:]
    bin_dir = os.path.dirname(os.path.abspath(__file__))
    project_root = os.path.abspath(os.path.join(bin_dir, ".."))

    col_width = max(28, max(len(os.path.basename(f)) for f in files))
    print("--- SATURN RESULTS (PYTHON VIA SATURNSCORE) ---")

    for target in files:
        orig_path = find_original_file(target, project_root)
        if not orig_path:
            print(f"[WARNING] Original file not found: {target}")
            continue

        fname = os.path.basename(orig_path)
        umap_path = find_umap_file(orig_path)
        if not umap_path:
            print(f"[WARNING] Missing UMAP file for: {fname}")
            continue

        df_orig = pd.read_csv(orig_path).select_dtypes(include=[np.number])
        df_umap = pd.read_csv(umap_path).select_dtypes(include=[np.number])

        X = df_orig.to_numpy(dtype=np.float64)
        Y = df_umap.to_numpy(dtype=np.float64)

        saturn_score = Saturn_coefficient.SaturnCoefficient(X, Y)
        print(f"Dataset: {fname:<{col_width}} | Saturn Coefficient: {saturn_score:.20f}")


if __name__ == "__main__":
    main()
