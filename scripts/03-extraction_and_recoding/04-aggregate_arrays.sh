#PBS -l walltime=5:00:00
#PBS -l select=1:ncpus=1:mem=20gb
#PBS -N aggregate_arrays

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
extraction_recoding_dir="03-extraction_and_recoding"
rscript_filepath="$extraction_recoding_dir/scripts/scripts/04-aggregate_arrays.R" # specify script to run

# run script
cd scripts
if [ ! -f $rscript_filepath ]; then # check if file exists
    echo "File not found in $PWD - $rscript_filepath"
else 
    # create output directory 
    rscript_output_dir="$OUTPUT_DIR/$extraction_recoding_dir"
    mkdir -p $rscript_output_dir

    # run script 
    Rscript $rscript_filepath $extraction_recoding_dir $rscript_output_dir
fi

# creating zip file with parameters used for this project
echo "Creating zip of parameters in $rscript_output_dir"
cd $extraction_recoding_dir
zip_name="parameters_tdsgrp12_$(date +%F_%H-%M-%S)"
cp -r parameters $zip_name
zip -r $zip_name.zip $zip_name
rm -rf $zip_name
mv $zip_name.zip $rscript_output_dir

source ../utils/mod_folder_permissions.sh

# log completion time
echo -e "\n=========="
echo "Completed: $(date +%F_%T)"
secs=$SECONDS
printf "Time taken: %02dh:%02dm:%02ds\n" $((secs/3600)) $((secs%3600/60)) $((secs%60))


