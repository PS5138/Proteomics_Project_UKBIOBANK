#PBS -l walltime=1:00:00
#PBS -l select=1:ncpus=1:mem=50gb
#PBS -N split_sample

# change directory to repo folder
cd $PBS_O_WORKDIR 
while [[ $PWD != '/' && ${PWD##*/} != 'translational-data-science-2024-2025-Group12' ]]
do 
    cd ..
done

# print job info 
echo "Running $PBS_JOBNAME from $PWD"
echo "Current branch: $(git branch --show-current)"
echo "Latest commit: $(git rev-parse --short HEAD)"
(git diff-index --quiet HEAD -- && echo "No untracked changes") || echo "UNTRACKED CHANGES"

# load path constants
source config/hpc_paths.sh 

# activate virtual environment
module load anaconda3/personal
source activate tdsgrp12

# define input file paths
charac_clusters_dir="06-characterize_clusters"
final_dataset_dir="$DATA_DIR/final_dataset"
cluster_labels_path="$GROUP12_DIR/Results/umap_gmm_clusterlabels_1stbest.csv"

# run script
cd scripts/$charac_clusters_dir
Rscript 01-splitting_50-30-20.R $final_dataset_dir $cluster_labels_path

source ../utils/mod_folder_permissions.sh

# log completion time
echo -e "\n=========="
echo "Completed: $(date +%F_%T)"
secs=$SECONDS
printf "Time taken: %02dh:%02dm:%02ds\n" $((secs/3600)) $((secs%3600/60)) $((secs%60))

