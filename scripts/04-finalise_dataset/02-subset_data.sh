#PBS -l walltime=1:00:00
#PBS -l select=1:ncpus=1:mem=50gb
#PBS -N subset_data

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

# create and clean final dataset directory 
final_dataset_dir="$DATA_DIR/final_dataset"
rm -rf $final_dataset_dir
mkdir -p $final_dataset_dir

# run script
ext_rec_output_dir="$OUTPUT_DIR/03-extraction_and_recoding"

cd scripts/04-finalise_dataset
Rscript 02-subset_data.R $DATA_DIR $final_dataset_dir $ext_rec_output_dir 

echo "Last updated: $(date +%F_%T)" > $ext_rec_output_dir/last_update.txt

source ../utils/mod_folder_permissions.sh

# log completion time
echo -e "\n=========="
echo "Completed: $(date +%F_%T)"
secs=$SECONDS
printf "Time taken: %02dh:%02dm:%02ds\n" $((secs/3600)) $((secs%3600/60)) $((secs%60))

