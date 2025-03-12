#!/usr/bin/env bash

cd "$(dirname "$0")" # change directory to 06-characterize_clusters
source ../../config/hpc_paths.sh

# list of clustering results to test
# format = "descriptive_name:path_to_clustering_results"
declare -a cluster_results_list=(
    "umap_gmm_4clust_euclidean:$GROUP12_DIR/Results/umap_gmm_clusterlabels_1stbest.csv"
    "umap_gmm_3clust_cosine:$GROUP12_DIR/Results/Clusters/UMAP_GMM/input_with_clusters_3.csv"
    "umap_gmm_4clust_cosine:$GROUP12_DIR/Results/Clusters/UMAP_GMM/input_with_clusters_4.csv"
#    "som_ahc_4clust_grid17_rlen100:$GROUP12_DIR/Results/Clusters/SOM_AHC/som_gridsize_rlen_adjustments/som17x17_rlen100_ahc_cluster_assignments.csv"
#    "som_ahc_4clust_grid14_rlen500:$GROUP12_DIR/Results/Clusters/SOM_AHC/som_gridsize_rlen_adjustments/som14x14_rlen500_ahc_cluster_assignments.csv"
#    "som_ahc_4clust_grid15_rlen500:$GROUP12_DIR/Results/Clusters/SOM_AHC/som_gridsize_rlen_adjustments/som15x15_rlen500_ahc_cluster_assignments.csv"
#    "som_ahc_4clust_grid16_rlen500:$GROUP12_DIR/Results/Clusters/SOM_AHC/som_gridsize_rlen_adjustments/som16x16_rlen500_ahc_cluster_assignments.csv"
#    "som_ahc_4clust_grid17_rlen500:$GROUP12_DIR/Results/Clusters/SOM_AHC/som_gridsize_rlen_adjustments/som17x17_rlen500_ahc_cluster_assignments.csv"
)

SPLIT_DIR="$DATA_DIR/final_dataset/data_split"

for cluster_res in "${cluster_results_list[@]}"
do 
    res_arr=(${cluster_res//:/ })
    res_name=${res_arr[0]}
    res_path=${res_arr[1]}
    
    # create directory for splits
    res_split_dir="$SPLIT_DIR/$res_name"
    mkdir -p $res_split_dir

    # split sample into 50-30-20
    split_qsub_resp="$(qsub -N split_$res_name -v cluster_labels_path=$res_path,split_dir=$res_split_dir 01-split_sample.sh)"
    split_job_id=${split_qsub_resp%".pbs"}

    res_output_dir="$OUTPUT_DIR/06-characterize_clusters/$res_name"
    mkdir -p $res_output_dir

    # proteins lasso 
    qsub -N proteins_lasso_$res_name -W depend=afterok:$split_job_id -v split_dir=$res_split_dir,lasso_output_dir=$res_output_dir/proteins_lasso 02-proteins_lasso.sh

    # TODO covars lasso
    # TODO pway analysis 
    # TODO proteins enet

done

echo "=========="
qstat # display current queue status
