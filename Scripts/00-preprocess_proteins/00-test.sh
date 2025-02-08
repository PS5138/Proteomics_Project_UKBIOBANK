#PBS -l walltime=0:00:30
#PBS -l select=1:ncpus=1:mem=5gb
#PBS -N QC

cd "$(dirname "$0")" # set current directory to script directory
source ../../config/hpc_paths.sh # load path constants

# activate virtual environment
module load anaconda3/personal
source activate tdsgrp12

# print job info
echo "Running $PBS_JOBNAME from $PBS_O_WORKDIR"
echo "Current branch: $(git branch --show-current)"

# run script
Rscript 00-test.R $DATA_DIR $OUTPUT_DIR