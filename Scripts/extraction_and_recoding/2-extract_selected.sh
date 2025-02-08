#PBS -l walltime=5:00:00
#PBS -l select=1:ncpus=1:mem=10gb
#PBS -N selection

cd /rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/extraction_and_recoding/scripts

module load anaconda3/personal
source activate r413

ukb_path=/rds/general/project/hda_24-25/live/TDS/General/Data/ukb677583.csv
Rscript 2-extract_selected.R $ukb_path 

