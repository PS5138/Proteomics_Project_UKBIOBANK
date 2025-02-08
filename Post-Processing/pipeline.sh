#PBS -l walltime=5:00:00
#PBS -l select=1:ncpus=1:mem=10gb
#PBS -N som

cd /rds/general/project/hda_24-25/live/TDS/Group12/Scripts/Custom_Scripts

module load anaconda3/personal
source activate r413

Rscript /rds/general/project/hda_24-25/live/TDS/Group12/Scripts/Custom_Scripts/01-SOM.R

Rscript /rds/general/project/hda_24-25/live/TDS/Group12/Scripts/Custom_Scripts/02-Variable_Selection.R

bash /rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/extraction_and_recoding/2-extract_selected.sh

Rscript /rds/general/project/hda_24-25/live/TDS/Group12/Scripts/Custom_Scripts/03-Outcome.R
