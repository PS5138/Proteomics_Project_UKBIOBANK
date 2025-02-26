#PBS -l walltime=5:00:00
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

# load path constants
source config/hpc_paths.sh 

# activate virtual environment
module load anaconda3/personal
source activate tdsgrp12

# define input file paths
finalise_dataset_dir="04-finalise_dataset"

# clean output directory 
rscript_output_dir="$OUTPUT_DIR/$finalise_dataset_dir"
rm -rf $rscript_output_dir
mkdir -p $rscript_output_dir

# run script
extracted_path="$OUTPUT_DIR/03-extraction_and_recoding/ukb_extracted.rds"
recoded_path="$OUTPUT_DIR/03-extraction_and_recoding/ukb_recoded.rds"
def_dir="$PWD/scripts/02-outcome_definition/definitions"
hes_outcomes_dir="$OUTPUT_DIR/02-outcome_definition"

cd scripts/$finalise_dataset_dir
Rscript 02-comorbidity_status.R $DATA_DIR $rscript_output_dir $extracted_path $def_dir $hes_outcomes_dir

source ../utils/mod_folder_permissions.sh

# log completion time
echo -e "\n=========="
echo "Completed: $(date +%F_%T)"
secs=$SECONDS
printf "Time taken: %02dh:%02dm:%02ds\n" $((secs/3600)) $((secs%3600/60)) $((secs%60))

