module Saturn

using Statistics
using LinearAlgebra
using Distances

export standard_scaler, standardize_ddof1, pairwise_euclidean, AdjustedRV, SaturnCoefficient

"""
Z-score standardization with ddof=0 using Statistics.
"""
function standard_scaler(mat::Matrix{Float64})
    μ = mean(mat, dims=1)
    σ = std(mat, dims=1, corrected=false)
    σ_safe = ifelse.(σ .== 0.0, 1.0, σ)
    return (mat .- μ) ./ σ_safe
end

"""
Sample standardization with ddof=1 using Statistics.
"""
function standardize_ddof1(mat::Matrix{Float64})
    μ = mean(mat, dims=1)
    σ = std(mat, dims=1, corrected=true)
    σ_safe = ifelse.(σ .== 0.0, 1.0, σ)
    return (mat .- μ) ./ σ_safe
end

"""
Compute the pairwise Euclidean distance matrix between rows using Distances.jl.
"""
function pairwise_euclidean(mat::Matrix{Float64})
    return pairwise(Euclidean(), mat, dims=1)
end

"""
Compute the Adjusted RV coefficient ('Maye' or 'Ghaziri').
"""
function AdjustedRV(X1::Matrix{Float64}, X2::Matrix{Float64}; version::AbstractString="Maye", center::Bool=true)
    # Center the matrices by subtracting the mean of each column, if specified
    X1_c = center ? X1 .- mean(X1, dims=1) : copy(X1)
    X2_c = center ? X2 .- mean(X2, dims=1) : copy(X2)

    # Get the number of rows and columns in X1 and the number of columns in X2
    n, p = size(X1_c)
    q = size(X2_c, 2)

    # Compute the cross-product matrices for X1 and X2
    AA = X1_c * X1_c'
    BB = X2_c * X2_c'

    if version == "Maye"
        # Calculate the products of the number of columns
        pq = Float64(p * q)
        pp = Float64(p * p)
        qq = Float64(q * q)

        # Standardize X1 and X2 with ddof=1
        X1s = standardize_ddof1(X1_c)
        X2s = standardize_ddof1(X2_c)

        AAs = X1s * X1s'
        BBs = X2s * X2s'

        factor = (n - 1.0) / (n - 2.0)
        denom_sq = (n - 1.0)^2

        tr_AAs_BBs = dot(AAs, BBs)
        tr_AAs_AAs = dot(AAs, AAs)
        tr_BBs_BBs = dot(BBs, BBs)

        # Calculate intermediate values for RV adjustment
        xy = tr_AAs_BBs / (pq - factor * (pq - tr_AAs_BBs / denom_sq))
        xx = tr_AAs_AAs / (pp - factor * (pp - tr_AAs_AAs / denom_sq))
        yy = tr_BBs_BBs / (qq - factor * (qq - tr_BBs_BBs / denom_sq))

        # Calculate the adjusted RV value
        RVadj_value = (dot(AA, BB) / xy) / sqrt((dot(AA, AA) / xx) * (dot(BB, BB) / yy))
        return RVadj_value

    elseif version == "Ghaziri"
        tr_AA_BB = dot(AA, BB)
        tr_AA_AA = dot(AA, AA)
        tr_BB_BB = dot(BB, BB)

        # Calculate the RV coefficient
        rv = tr_AA_BB / sqrt(tr_AA_AA * tr_BB_BB)
        # Calculate the mean RV under the null hypothesis
        mrvB = sqrt(tr(AA)^2 / tr_AA_AA) * sqrt(tr(BB)^2 / tr_BB_BB) / (n - 1.0)
        # Adjusted RV coefficient
        aRV = (rv - mrvB) / (1.0 - mrvB)
        return aRV

    else
        throw(ArgumentError("Unsupported or misspelled version of RV adjusted. Use 'Maye' or 'Ghaziri'."))
    end
end

"""
Compute the Saturn Coefficient between original_matrix and umap_output_layout.
"""
function SaturnCoefficient(original_matrix::Matrix{Float64}, umap_output_layout::Matrix{Float64})
    # Fit and transform the data
    original_matrix_norm = standard_scaler(original_matrix)
    umap_output_layout_norm = standard_scaler(umap_output_layout)

    # Compute pairwise Euclidean distance matrices
    original_matrix_norm_dist = pairwise_euclidean(original_matrix_norm)
    umap_output_layout_dist = pairwise_euclidean(umap_output_layout_norm)

    return AdjustedRV(original_matrix_norm_dist, umap_output_layout_dist; version="Maye", center=true)
end

end # module Saturn
