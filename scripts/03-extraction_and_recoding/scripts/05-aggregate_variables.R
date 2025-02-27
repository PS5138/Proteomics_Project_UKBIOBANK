args <- commandArgs(trailingOnly = TRUE)
data_dir <- args[1]
output_dir <- args[2]

source("scripts/aggr_functions.R")

setwd(output_dir)

library(tidyverse)

recoded <- readRDS("ukb_recoded.rds")
aggregated <- data.frame(row.names = rownames(recoded))

keep_col_mask <- rep(TRUE, ncol(recoded))
names(keep_col_mask) <- colnames(recoded)

### handle columns of 100% NA values
# error in recoding process - recover data from ukb_extracted
print("Checking for empty columns (fully NA) in ukb_recoded")
all_na_mask_recoded <- apply(recoded, 2, function(x) sum(!is.na(x)) == 0)
print("Checking ukb_extracted for potential recovery")
extracted <- readRDS("ukb_extracted.rds")
all_na_mask_extracted <- apply(extracted, 2, function(x) sum(!is.na(x)) == 0)

for (col in colnames(recoded)[all_na_mask_recoded & !all_na_mask_extracted]) {
  # data wiped from ukb_recoded but still available in ukb_extracted
  print(paste("Recovering", col, "from ukb_extracted"))
  recoded[,col] <- extracted[,col]
  # TODO may need to manually add factor labels
  # self-report illness/cancer years, IMT, esrd_date
  # moderate_activity.0.0
  # vigorous_activity.0.0
  # sleep_dur.0.0
  # smoking_home.0.0
  # smoking_outside.0.0
  # num_live_births.0.0
  # num_stillbirths.0.0
  # num_miscarriages.0.0
}

# QC drop columns with no valid data extracted (100% NAs)
for (col in colnames(recoded)[all_na_mask_extracted]) {
  print(paste("Removing", col, "- no valid data found"))
  keep_col_mask[col] <- FALSE
}


### self-reported conditions -- drop these cols, alr processed in comorbidity_status.R
# self_reported_cancer	Cancer code, self-reported		0,1,2,3	Cancer code, self-reported	0,1,2,3,4,5	0
# self_reported_illness	Non-cancer illness code, self-reported		0,1,2,3	Non-cancer illness code, self-reported	0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33	0
# self_reported_cancer_year	Interpolated Year when cancer first diagnosed	years	0,1,2,3	Interpolated Year when cancer first diagnosed (years)	0,1,2,3,4,5	0
# self_reported_illness_year	Interpolated Year when non-cancer illness first diagnosed	years	0,1,2,3	Interpolated Year when non-cancer illness first diagnosed (years)	0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33	0
keep_col_mask <- drop_col(keep_col_mask, "self_reported_")
print("Removing self_reported_* columns (already aggregated in comorbidities.R)")

### causes of death
# death_cause_primary	Underlying (primary) cause of death: ICD10		0,1	Underlying (primary) cause of death: ICD10	0	0
# death_cause_secondary	Contributory (secondary) causes of death: ICD10		0,1	Contributory (secondary) causes of death: ICD10	0,1,2,3,4,5,6,7,8,9,10,11,12,13,14	0
# ICD10 codes recoded for data coding 19
print("Aggregating causes of death")
death_pri <- t(apply( 
    recoded %>% select(starts_with("death_cause_primary.")), 
    1, as.array
  )) # row = array of ICD10 codes for each participant
death_sec <- t(apply( 
    recoded %>% select(starts_with("death_cause_secondary.")), 
    1, as.array
  )) # row = array of ICD10 codes for each participant
# flag if cause of death is N18
aggregated <- aggregated %>% mutate(
  death_ckd_pri = apply(death_pri, 1, function(pt) any(startsWith(pt, "N18"), na.rm = TRUE)),
  death_ckd_sec = apply(death_sec, 1, function(pt) any(startsWith(pt, "N18"), na.rm = TRUE)),
  death_ckd_any = (death_ckd_pri | death_ckd_sec)
)
keep_col_mask <- drop_col(keep_col_mask, "death_cause_")


### measured at baseline, but list of answers/measurements provided
# pulse_rate	Pulse rate, automated reading	bpm	0	Pulse rate, automated reading (bpm)	0,1	
print("Aggregating pulse_rate")
aggregated$pulse_rate <- get_mean(recoded, "pulse_rate.")
keep_col_mask <- drop_col(keep_col_mask, "pulse_rate.")

# bp_diastolic	Diastolic blood pressure, automated reading	mmhg	0	Diastolic blood pressure, automated reading (mmhg)	0,1	
print("Aggregating bp_diastolic")
aggregated$bp_diastolic <- get_mean(recoded, "bp_diastolic.")
keep_col_mask <- drop_col(keep_col_mask, "bp_diastolic.")

# bp_systolic	Systolic blood pressure, automated reading	mmhg	0	Systolic blood pressure, automated reading (mmhg)	0,1	
print("Aggregating bp_systolic")
aggregated$bp_systolic <- get_mean(recoded, "bp_systolic.")
keep_col_mask <- drop_col(keep_col_mask, "bp_systolic.")

# TODO ????
# education	Qualifications		0	Qualifications	0,1,2,3,4,5	0
# employment	Current employment status		0	Current employment status	0,1,2,3,4,5,6
# disability	Attendance/disability/mobility allowance		0	Attendance/disability/mobility allowance	0,1,2
# vascular_diagnosis	Vascular/heart problems diagnosed by doctor		0	Vascular/heart problems diagnosed by doctor	0,1,2,3
# med_pain	Medication for pain relief, constipation, heartburn		0	Medication for pain relief, constipation, heartburn	0,1,2,3,4,5
# vitamin_supp	Vitamin and mineral supplements		0	Vitamin and mineral supplements	0,1,2,3,4,5,6
# physactivity_type	Types of physical activity in last 4 weeks		0	Types of physical activity in last 4 weeks	0,1,2,3,4
# med_cvddm	Medication for cholesterol, blood pressure or diabetes		0	Medication for cholesterol, blood pressure or diabetes	0,1,2
# mineral_supp	Mineral and other dietary supplements		0	Mineral and other dietary supplements	0,1,2,3,4,5
# special_diet	Type of special diet followed		0	Type of special diet followed	0,1,2,3,4,5


### TODO ???? not measured at baseline, and only for subset of participants
# mean_IMT_120	Mean carotid IMT (intima-medial thickness) at 120 degrees 	micrometres	2,3	Mean carotid IMT (intima-medial thickness) at 120 degrees  (micrometres)	0
# max_IMT_120	Maximum carotid IMT (intima-medial thickness) at 120 degrees 	micrometres	2,3	Maximum carotid IMT (intima-medial thickness) at 120 degrees  (micrometres)	0
# mean_IMT_150	Mean carotid IMT (intima-medial thickness) at 150 degrees 	micrometres	2,3	Mean carotid IMT (intima-medial thickness) at 150 degrees  (micrometres)	0
# max_IMT_150	Maximum carotid IMT (intima-medial thickness) at 150 degrees 	micrometres	2,3	Maximum carotid IMT (intima-medial thickness) at 150 degrees  (micrometres)	0
# mean_IMT_210	Mean carotid IMT (intima-medial thickness) at 210 degrees 	micrometres	2,3	Mean carotid IMT (intima-medial thickness) at 210 degrees  (micrometres)	0
# max_IMT_210	Maximum carotid IMT (intima-medial thickness) at 210 degrees 	micrometres	2,3	Maximum carotid IMT (intima-medial thickness) at 210 degrees  (micrometres)	0
# mean_IMT_240	Mean carotid IMT (intima-medial thickness) at 240 degrees 	micrometres	2,3	Mean carotid IMT (intima-medial thickness) at 240 degrees  (micrometres)	0
# max_IMT_240	Maximum carotid IMT (intima-medial thickness) at 240 degrees 	micrometres	2,3	Maximum carotid IMT (intima-medial thickness) at 240 degrees  (micrometres)	0

### clean up 
print("Cleaning up and saving final dataset")
# drop columns that have been aggregated
unchanged_cols <- recoded[,keep_col_mask]
# combine all columns
final <- cbind(aggregated, unchanged_cols)
# remove instance/array indices from remaining column names
# colnames(df) <- gsub(".[0-9]+.[0-9]+$", "", colnames(df)) # TODO uncomment when all duplicates resolved

# save final covars dataset
saveRDS(final, "ukb_covars_final.rds")