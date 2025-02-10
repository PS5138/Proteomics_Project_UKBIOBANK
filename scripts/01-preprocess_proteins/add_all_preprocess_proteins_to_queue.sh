#!/usr/bin/env bash

cd "$(dirname "$0")" # change directory to 01-preprocess_proteins

# list of scripts to add to queue, in sequence
declare -a job_scripts=("01-dictionaries.sh" "02-quality_control.sh" "03-denoise.sh" "04-impute_na.sh" "05-recode_nd.sh" "06-impute_nd.sh" "07-descriptive_summary.sh" "08-pca.sh")

job_id=""
for script in "${job_scripts[@]}"
do
   if [[ $job_id == "" ]]; then
       qsub_resp="$(qsub $script)" # add first job to queue
   else
       qsub_resp="$(qsub -W depend=afterok:$job_id $script)" # wait for prev jobs to complete
   fi

   job_id=${qsub_resp%".pbs"} # extract job id 

   echo "Running $script with $job_id"
done

echo "=========="
qstat # display current queue status
