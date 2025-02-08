#PBS -l walltime=10:00:00
#PBS -l select=1:ncpus=1:mem=10gb
#PBS -N recodeNd

cd /rds/general/project/hda_24-25/live/TDS/Group12/Scripts

module load anaconda3/personal
source activate r413

Rscript /rds/general/project/hda_24-25/live/TDS/Group12/Scripts/05-recode_nd.R

