#!/bin/bash
#PBS -l walltime=23:00:00
#PBS -l select=1:ncpus=1:mem=10gb
#PBS -N 1_pipeline

# Set the path to the directory with the pre-processing scripts
scripts_path="/rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/Scripts/Pre_Processing_Scripts"

# Navigate to the scripts directory
cd $scripts_path

# Job 1: Submit the dataset creation script
echo "Submitting job for dataset creation..."
job1_id=$(qsub -N dataset_creation $scripts_path/00-dataset_creation.sh)

# Job 2: Submit the dictionaries script, dependent on job 1 completion
echo "Submitting job for dictionaries..."
job2_id=$(qsub -N dictionaries -W depend=afterok:$job1_id $scripts_path/01-dictionaries.sh)

# Job 3: Submit the quality control script, dependent on job 2 completion
echo "Submitting job for quality control..."
job3_id=$(qsub -N quality_control -W depend=afterok:$job2_id $scripts_path/02-quality_control.sh)

# Job 4: Submit the denoise script, dependent on job 3 completion
echo "Submitting job for denoise..."
job4_id=$(qsub -N denoise -W depend=afterok:$job3_id $scripts_path/03-denoise.sh)

# Job 5: Submit the impute_na script, dependent on job 4 completion
echo "Submitting job for impute_na..."
job5_id=$(qsub -N impute_na -W depend=afterok:$job4_id $scripts_path/04-impute_na.sh)

# Job 6: Submit the recode_nd script, dependent on job 5 completion
echo "Submitting job for recode_nd..."
job6_id=$(qsub -N recode_nd -W depend=afterok:$job5_id $scripts_path/05-recode_nd.sh)

# Job 7: Submit the impute_nd script, dependent on job 6 completion
echo "Submitting job for impute_nd..."
job7_id=$(qsub -N impute_nd -W depend=afterok:$job6_id $scripts_path/06-impute_nd.sh)

# Job 8: Submit the descriptive summary script, dependent on job 7 completion
echo "Submitting job for descriptive summary..."
job8_id=$(qsub -N descriptive_summary -W depend=afterok:$job7_id $scripts_path/07-descriptive_summary.sh)

# Job 9: Submit the PCA script, dependent on job 8 completion
echo "Submitting job for PCA..."
qsub -N pca -W depend=afterok:$job8_id $scripts_path/08-pca.sh

# Print job completion message
echo "Pipeline 2 submitted successfully with dependencies!"
