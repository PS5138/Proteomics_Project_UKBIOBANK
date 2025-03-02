#PBS -l walltime=5:00:00
#PBS -l select=1:ncpus=1:mem=50gb
#PBS -N definition

if [ -z "$outcome" ]; then
    echo "No outcome specified, defaulting to CKD"
    outcome="CKD"
else 
    echo "Extracting outcome: $outcome"
fi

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

outcome_def_dir="02-outcome_definition" 
cd scripts/$outcome_def_dir

# clean output directory 
rscript_output_dir="$OUTPUT_DIR/$outcome_def_dir/$outcome"
echo "Create directory at $rscript_output_dir"
rm -rf $rscript_output_dir
mkdir -p $rscript_output_dir

# define paths to input files
def_path="$PWD/definitions/$outcome/"
app_data_path=$UKB_PATH
hes_main_path="$UKB_DATA_DIR/hesin.txt"
hes_diag_path="$UKB_DATA_DIR/hesin_diag.txt"
hes_oper_path="$UKB_DATA_DIR/hesin_oper.txt"
death_main_path="$UKB_DATA_DIR/death.txt"
death_cause_path="$UKB_DATA_DIR/death_cause.txt"

# run scripts
echo -e "\n===== Running extract_hes ====="
Rscript scripts/extract_hes.R $def_path $app_data_path $hes_main_path $hes_diag_path $hes_oper_path $rscript_output_dir

echo -e "\n===== Running extract_death ====="
Rscript scripts/extract_death.R $def_path $app_data_path $death_main_path $death_cause_path $rscript_output_dir

echo -e "\n===== Running extract_baseline ====="
Rscript scripts/extract_baseline.R $def_path $app_data_path $rscript_output_dir

# update permissions to data/outputs folders
source ../utils/mod_folder_permissions.sh

# log completion time
echo -e "\n=========="
echo "Completed: $(date +%F_%T)"
secs=$SECONDS
printf "Time taken: %02dh:%02dm:%02ds\n" $((secs/3600)) $((secs%3600/60)) $((secs%60))

