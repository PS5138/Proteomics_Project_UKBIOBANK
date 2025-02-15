#!/bin/bash
#PBS -l walltime=5:00:00
#PBS -l select=1:ncpus=1:mem=10gb
#PBS -N 2_pipeline

# Set paths for the data and definitions
def_path=/rds/general/project/hda_24-25/live/TDS/amr24/outcome_definition/Definitions/CKD/
app_data_path=/rds/general/project/hda_24-25/live/TDS/General/Data/ukb677583.csv
hes_main_path=/rds/general/project/hda_24-25/live/TDS/General/Data/hesin.txt
hes_diag_path=/rds/general/project/hda_24-25/live/TDS/General/Data/hesin_diag.txt
hes_oper_path=/rds/general/project/hda_24-25/live/TDS/General/Data/hesin_oper.txt
death_main_path=/rds/general/project/hda_24-25/live/TDS/General/Data/death.txt
death_cause_path=/rds/general/project/hda_24-25/live/TDS/General/Data/death_cause.txt

# Navigate to the scripts directory
cd /rds/general/project/hda_24-25/live/TDS/amr24/outcome_definition/

# Load Anaconda and activate the environment
module load anaconda3/personal
source activate r413

# Job 1: Submit a job to extract health outcome definitions (HES, death, baseline)  -> CKD
echo "Submitting job for health outcome extraction..."
job1_id=$(qsub -N extract_health_outcome -v def_path,$def_path,app_data_path,$app_data_path,hes_main_path,$hes_main_path,hes_diag_path,$hes_diag_path,hes_oper_path,$hes_oper_path,death_main_path,$death_main_path,death_cause_path,$death_cause_path submit_extract_health_outcome.sh)


cd /rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/Scripts/Custom_Scripts/

# Job 2: Submit a job to filter, process, and scale the data (final dataset preparation), dependent on Job 1
echo "Submitting job for data filtering and processing..."
job2_id=$(qsub -N process_data -v def_path,$def_path,app_data_path,$app_data_path -W depend=afterok:$job1_id submit_process_data.sh)

# Job 3: Submit a job to scale the data, dependent on Job 2
##echo "Submitting job for data scaling..."
##job3_id=$(qsub -N scale_data -W depend=afterok:$job2_id submit_scale_data.sh)

# Print job completion message
echo "Pipeline submitted successfully with dependencies!"