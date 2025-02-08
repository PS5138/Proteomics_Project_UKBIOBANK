#PBS -l walltime=1:00:00
#PBS -l select=1:ncpus=1:mem=5gb
#PBS -N TEST_CONFIGS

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

# run script
Rscript scripts/test_configs.R $DATA_DIR $OUTPUT_DIR

# log time taken
echo "Completion time: $SECONDS"