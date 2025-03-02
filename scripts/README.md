1. `01-preprocess_proteins`: Preprocessing scripts for protein data from UKBB, originally from `/rds/general/project/hda_24-25/live/TDS/Proteins/Scripts/`
2. `02-outcome_definition`: Scripts for defining and extracting cases from UKBB, originally from `/rds/general/project/hda_24-25/live/TDS/secret_user/outcome_definition`
3. `03-extraction_and_recoding`: Scripts extracting and recoding other/confounding variables from UKBB
   - 01 to 03 were originally from `/rds/general/project/hda_24-25/live/TDS/secret_user/extraction_and_recoding`
   - `04-comorbidities.sh`: extracts year of diagnosis for comorbidities, from ICD10 codes in the HES registries and self-reported data
   - `05-aggregate_variables.sh`: is our custom script for aggregating variables 
     - recover and manually recode data lost during recoding with `03-recode_extracted.sh`
     - aggregate fields where participants provided multiple responses/measurements (original script `aggregate_arrays.sh` did not work for us)
4. `04-finalise_dataset`: prepare final dataset for analysis (`DATA_DIR/final_dataset`)
   - `⁠last_update.txt` - log dataset version ("Last updated: 2025-03-02_18:50:51")
   - ⁠`sample_eids_10years.rds` - eids of participants in the final sample (2022 people)
   - `proteins_scaled_10years.rds` - proteins data has been scaled for our final sample
   - ⁠`scaling_params.rds` - parameters used to scale the proteomics data (mean and sd), which should be used to scale any new proteomics data in future applications of our models
   - ⁠`comorbidities_10years.rds`: comorbidity data for our final sample
   - ⁠`covars_10years.rds` 
     - demographic/lifestyle data 
     - time to event data 
       - event dates: recr_date, ckd_date, death_date, esrd_date
       - flags indicating if N18 was a primary/secondary cause of death: death_ckd_pri, death_ckd_sec, death_ckd_any


The `utils` folder contains helpful scripts
- `rcs_cluster_scripts`: scripts from https://github.com/ImperialCollegeLondon/rcs_cluster_scripts, see [README](./utils/rcs_cluster_scripts/README.md) for details