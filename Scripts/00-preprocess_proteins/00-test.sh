#PBS -l walltime=0:00:30
#PBS -l select=1:ncpus=1:mem=5gb
#PBS -N TEST_CONFIGS

# change directory to repo folder
cd $PBS_O_WORKDIR 
while [[ $PWD != '/' && ${PWD##*/} != 'translational-data-science-2024-2025-Group12' ]]
do 
    cd ..
done

echo "Running $PBS_JOBNAME from $PWD"
echo "Current branch: $(git branch --show-current)"
source config/hpc_paths.sh # load path constants

# activate virtual environment
module load anaconda3/personal
source activate tdsgrp12


# run script
Rscript Scripts/00-preprocess_proteins/00-test.R $DATA_DIR $OUTPUT_DIR
