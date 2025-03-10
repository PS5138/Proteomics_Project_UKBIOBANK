#PBS -l walltime=5:00:00
#PBS -l select=1:ncpus=1:mem=50gb
#PBS -N proteins_lasso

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
source activate r413

# define input file paths
charac_clusters_dir="06-characterize_clusters"

# clean output directory 
rscript_output_dir="$OUTPUT_DIR/$charac_clusters_dir/proteins_lasso"
rm -rf $rscript_output_dir
mkdir -p $rscript_output_dir

# run script
final_dataset_dir="$DATA_DIR/final_dataset"

cd scripts/$charac_clusters_dir
Rscript 02-sharp_lasso_proteins_association.R $final_dataset_dir $rscript_output_dir

source ../utils/mod_folder_permissions.sh

# log completion time
echo -e "\n=========="
echo "Completed: $(date +%F_%T)"
secs=$SECONDS
printf "Time taken: %02dh:%02dm:%02ds\n" $((secs/3600)) $((secs%3600/60)) $((secs%60))

