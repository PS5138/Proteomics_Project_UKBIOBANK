#PBS -l walltime=10:00:00
#PBS -l select=1:ncpus=1:mem=50gb
#PBS -N comorbidities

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
extraction_recoding_dir="03-extraction_and_recoding"

# clean output directory 
rscript_output_dir="$OUTPUT_DIR/$extraction_recoding_dir"

# run script
def_dir="$PWD/scripts/02-outcome_definition/definitions"
hes_outcomes_dir="$OUTPUT_DIR/02-outcome_definition"

cd scripts/$extraction_recoding_dir
Rscript scripts/04-comorbidity_status.R $DATA_DIR $rscript_output_dir $def_dir $hes_outcomes_dir

source ../utils/mod_folder_permissions.sh

# log completion time
echo -e "\n=========="
echo "Completed: $(date +%F_%T)"
secs=$SECONDS
printf "Time taken: %02dh:%02dm:%02ds\n" $((secs/3600)) $((secs%3600/60)) $((secs%60))

