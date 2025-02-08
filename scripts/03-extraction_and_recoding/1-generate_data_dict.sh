#PBS -l walltime=5:00:00
#PBS -l select=1:ncpus=1:mem=20gb
#PBS -N dict

cd /rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/extraction_and_recoding/scripts

module load anaconda3/personal
source activate r413

ukb_path=/rds/general/project/hda_24-25/live/TDS/General/Data/ukb677583.csv

Rscript 1-make_data_dict.R $ukb_path

