#!/usr/bin/env bash

cd "$(dirname "$0")" # change directory to 02-outcome_definition

if (( $# > 0 )); then 
    condition_list=$@
    echo "Adding outcome_definition jobs to queue for $# specified conditions"
else
    # if no condition specified, by default queue all conditions in definitions folder
    condition_list=$(cd definitions; ls -d */)
    echo "Adding outcome_definition jobs to queue for all defined conditions"
fi

for condition in $condition_list;
do
    condition=$(echo "$condition" | sed 's:/*$::') # remove any trailing slash
    if [ ! -d definitions/$condition ]; then # check if definition exists for condition
        echo "ERROR: no definition found for $condition, skipping"
    else 
        qsub_resp="$(qsub -N definition_$condition -v outcome=$condition submit_health_outcome_definition.sh)" 
        
        job_id=${qsub_resp%".pbs"} # extract job id 

        echo "Added $condition to job queue with ID $job_id"
    fi
done

echo "=========="
qstat # display current queue status
