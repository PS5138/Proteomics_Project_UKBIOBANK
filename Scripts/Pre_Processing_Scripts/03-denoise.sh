#PBS -l walltime=5:00:00
#PBS -l select=1:ncpus=1:mem=5gb
#PBS -N denoise

cd /rds/general/project/hda_24-25/live/TDS/Group12/Scripts

module load anaconda3/personal
source activate r413

Rscript /rds/general/project/hda_24-25/live/TDS/Group12/Scripts/03-denoise.R

