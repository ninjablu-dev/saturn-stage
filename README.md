# Saturn score

## Title
Validation and translation of the Saturn coefficient for UMAP dimensionality reduction evaluation from Python to Julia.

## Description
This repository contains Julia and Python scripts that execute experiments to assess the quality of Uniform Manifold Approximation and Projection (UMAP) dimensionality reductions using the **Saturn coefficient**.
For six synthetic geometric datasets and clinical Electronic Health Record (EHR) datasets, the scripts generate two-dimensional UMAP projections and compare the Saturn coefficient values obtained in Python (`saturnscore`) and Julia (`Saturn.jl`) to verify exact algebraic and numerical correspondence.

## Project structure
Organized according to computational biology project guidelines (Noble, 2023), keeping only `README.md`, `LICENSE`, benchmark runners, and top-level project directories in the repository root:
- `bin/`: Bash orchestration and setup scripts:
  - `setup.sh`: Automated setup script for Python, Julia, and required dependencies.
  - `run_benchmark.sh`: Runs alternating Python and Julia Saturn evaluations sequentially across a list of CSV datasets.
  - `time_benchmark.sh`: Tracks and logs execution times across benchmark datasets.
- `bin_Python/`: Python executable scripts and environment configuration (`requirements.txt`, `pyproject.toml`, `.python-version`):
  - `generate_datasets.py`: Generates the six 100-dimensional synthetic geometric datasets.
  - `geometric_data_to_UMAP.py`: Computes 2D UMAP projections for the geometric datasets.
  - `impute_ehr_datasets.py`: Performs column-mean imputation on raw EHR datasets.
  - `ehr_data_to_UMAP.py`: Computes 2D UMAP projections for the imputed EHR datasets.
  - `data_to_UMAP.py`: Generates on-the-fly 2D UMAP projections directly inside `data/` for any list of CSV files passed via CLI.
  - `compute_saturn.py`: Automatically checks/installs required Python dependencies and computes the Saturn coefficient (`saturnscore`) for one or more CSV datasets passed as command-line arguments.
- `bin_Julia/`: Julia module, executable script, and project environment (`Project.toml`, `Manifest.toml`):
  - `Saturn.jl`: Core Julia module implementing z-score standardization (`ddof=0` and `ddof=1`), pairwise Euclidean distances (`Distances.jl`), the Adjusted RV coefficient (`'Maye'` and `'Ghaziri'`), and the Saturn coefficient.
  - `compute_saturn.jl`: Automatically checks/installs required Julia dependencies (`Pkg.instantiate()`) and computes the Saturn coefficient (`Saturn.jl`) for one or more CSV datasets passed as command-line arguments.
- `data/`: Input datasets (`geometric_datasets/`, `ehr_datasets/`, `ehr_datasets_imputed/`) and corresponding 2D UMAP projections (`geometric_umap/`, `ehr_umap_imputed/`).

## Datasets availability
The geometric datasets employed in this study are generated deterministically using `scikit-learn` and saved in `data/geometric_datasets/`. Each dataset consists of 2,000 samples ($N=2000$) and 100 features ($M=100$):

- **Concentric Circles** (`dataset_circles.csv`): 2,000 samples across 100 features, featuring 2D concentric circular manifolds (`factor=0.5`, `noise=0.05`) extended to 100D with Gaussian noise (`random_state=42`).
- **Two Moons** (`dataset_moons.csv`): 2,000 samples across 100 features, forming two interleaving non-linear half-circles (`noise=0.05`) extended to 100D with Gaussian noise (`random_state=42`).
- **Anisotropic Blobs** (`dataset_anisotropic.csv`): 2,000 samples across 100 features, generated with 3 clusters (`cluster_std=1.0`) and elongated using an affine transformation matrix (`random_state=170`).
- **Varied Variance Blobs** (`dataset_varied_variance.csv`): 2,000 samples across 100 features, distributed across 3 Gaussian clusters with unequal variances (`cluster_std=[1.0, 2.5, 0.5]`, `random_state=170`).
- **Isotropic / Neat Blobs** (`dataset_blobs.csv`): 2,000 samples across 100 features, distributed across 3 well-separated isotropic Gaussian clusters (`cluster_std=1.0`, `random_state=8`).
- **Uniform / No Structure** (`dataset_no_structure.csv`): 2,000 samples across 100 features, generated from a uniform random distribution without any underlying cluster or manifold structure (`random_state=42`).

To generate different dataset realizations, modify the `random_state` parameter in `bin_Python/generate_datasets.py`. Keeping the same seed guarantees full reproducibility across runs.

## Code information, installation, and requirements
To run the experiments in this repository, you need the following software and packages installed:
- **Python** (version `>= 3.10`, tested on `3.14`) with packages: `numpy`, `scipy`, `pandas`, `scikit-learn`, `umap-learn`, `saturnscore`
- **Julia** (version `>= 1.9`, tested on `1.13.3`) with packages defined in `bin_Julia/Project.toml`: `CSV`, `DataFrames`, `Distances`, `LinearAlgebra`, `Printf`, `Statistics`

### Automatic installation and package loading
Both `bin_Python/compute_saturn.py` and `bin_Julia/compute_saturn.jl` automatically detect and install any missing packages on first execution before loading them:
- **Python:** checks required modules via `__import__` and installs missing ones automatically using `pip`.
- **Julia:** activates the `bin_Julia/` project environment (`Pkg.activate`) and runs `Pkg.instantiate()` automatically if any dependency in `bin_Julia/Project.toml` is not yet installed.

### Manual installation (optional)
If you prefer to pre-install all dependencies manually before running the scripts:

    pip install numpy pandas scipy scikit-learn umap-learn saturnscore
    julia --project=bin_Julia -e 'using Pkg; Pkg.instantiate(); Pkg.precompile()'

## Methodology
Given an input data matrix $A$ ($n$ rows as samples and $m$ columns as features) and its low-dimensional UMAP projection $U$, the Saturn coefficient quantifies the preservation of both global and local data structures in an unsupervised manner:
1. Both $A$ and $U$ are standardized column-wise (zero mean and unit variance, $\text{ddof}=0$), obtaining $X = \text{standardize}(A)$ and $Y = \text{standardize}(U)$.
2. Pairwise Euclidean distance matrices $D_X$ and $D_Y$ are computed across all rows of $X$ and $Y$, respectively.
3. The similarity between $D_X$ and $D_Y$ is computed through the Adjusted RV coefficient (Mayer et al., 2011): $\text{Saturn} = \text{AdjustedRV}(D_X, D_Y)$, yielding a real value in $[0, 1]$, where $0$ indicates no structure preservation and $1$ indicates complete structure preservation.

## Usage instructions
### 1. Generate high-dimensional geometric datasets and 2D UMAP projections
    python3 bin_Python/generate_datasets.py
    python3 bin_Python/geometric_data_to_UMAP.py

### 2. Preprocess EHR datasets and generate 2D UMAP projections
    python3 bin_Python/impute_ehr_datasets.py
    python3 bin_Python/ehr_data_to_UMAP.py

### 3. Generate 2D UMAP projections on-the-fly for custom CSVs in `data/`
    python3 bin_Python/data_to_UMAP.py <file1.csv> [file2.csv ...]

### 4. Compute Saturn scores in Python and Julia
Run Python and Julia independently on a list of CSV datasets (missing dependencies are installed automatically on first run):

    python3 bin_Python/compute_saturn.py data/geometric_datasets/*.csv
    julia --project=bin_Julia bin_Julia/compute_saturn.jl data/geometric_datasets/*.csv

Or run the alternating Python-Julia benchmark across all specified datasets:

    bash run_benchmark.sh data/geometric_datasets/*.csv

## References
- **Saturn coefficient:** Davide Chicco, Simone Melzi, Francesca Gasparini, and Giuseppe Jurman, "The advantages of our proposed Saturn coefficient over continuity and trustworthiness for UMAP dimensionality reduction evaluation", *PeerJ Computer Science*, 12:e3424, 2026. DOI: [https://doi.org/10.7717/peerj-cs.3424](https://doi.org/10.7717/peerj-cs.3424)
- **Project organization:** William Stafford Noble, "Ten simple rules for defining a computational biology project", *PLoS Computational Biology*, 19(1):e1010786, 2023. DOI: [https://doi.org/10.1371/journal.pcbi.1010786](https://doi.org/10.1371/journal.pcbi.1010786)

## Contributions
This repository was developed by Francesco Mandunzio under the supervision of Prof. Davide Chicco at the Dipartimento di Informatica, Sistemistica e Comunicazione (DISCo), Università degli Studi di Milano-Bicocca (Milan, Italy).
Questions and possible contributions should be addressed to f.mandunzio(at)campus.unimib.it

## License
This software package is released under the MIT License.
