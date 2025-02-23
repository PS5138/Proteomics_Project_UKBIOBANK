rm(list=ls())

args <- commandArgs(trailingOnly = TRUE)
if (length(args) == 2) {
  data_dir <- args[1]
  print(paste("Data directory:", data_dir))
  output_dir <- args[2]
  print(paste("Output directory:", output_dir))
} else {
  stop(paste0("Invalid number of arguments provided (", length(args),
              ", expected 2). Please specify input and output directories."))
}

source("combine_diag_data.R") # check path 

setwd(output_dir) # Outputs/03-extraction_and_recoding
extracted <- readRDS("ukb_extracted.rds")
recoded <- readRDS("ukb_recoded.rds")
n18_outcomes <- readRDS("../02-outcome_definition/output_final.rds")

# check valid merge: matching eids per row
print(paste("VALID MERGE? - check matching EIDs per row:", all(rownames(extracted) == n18_outcomes$eid) && all(rownames(recoded) == n18_outcomes$eid)))

library(tidyverse)

ckd_status_df <- data.frame(
  recr_year = year(n18_outcomes$date_recr),
  death_year = year(n18_outcomes$date_death), 
  esrd_year = year(extracted$esrd_date.0.0),
  esrd_source = if_else(is.na(recoded$esrd_source.0.0), NA, paste0("UKBB_", recoded$esrd_source.0.0))
) 
rownames(ckd_status_df) <- n18_outcomes$eid

### define CKD case status
# get self-reported CKD diagnosis dates
ckd_self_reported_year <- min_self_rep_year(extracted, code=1194) 
print(paste("Extracted", sum(!is.na(ckd_self_reported_year)), "self-reported diagnoses")) # 439

# get HES ICD10 diagnosis dates
ckd_hes_year <- year(n18_outcomes$date_diagnosis) 
print(paste("Extracted", sum(!is.na(ckd_hes_year)), "HES ICD10 diagnoses")) # 24986

# get earliest diagnosis date (btw self-reported and HES dates)
ckd_diag <- diag_year_and_source(ckd_self_reported_year, ckd_hes_year, "ckd") # 25137 values
print(paste("Combined total of", sum(!is.na(ckd_diag$ckd_year)), "diagnoses")) # 24986


### fix column types
ckd_status_df <- cbind(ckd_status_df, ckd_diag, ckd_self_reported_year, ckd_hes_year)
ckd_status_df <- ckd_status_df %>% mutate(
  esrd_source = as.factor(esrd_source),
  ckd_source = as.factor(ckd_source),
  ckd_year = as.numeric(ckd_year),
  ckd_self_reported_year = as.numeric(ckd_self_reported_year),
  ckd_hes_year = as.numeric(ckd_hes_year),
)

### inclusion/exclusion criteria for defining CKD cases
INCIDENCE_YEAR_THRESHOLD <- 5
ckd_status_df <- ckd_status_df %>% mutate(
  inclusion_flg = case_when(
    is.na(ckd_year) ~ FALSE, # exclude healthy controls
    ckd_year <= recr_year ~ FALSE, # exclude prevalent cases at recruitment
    ckd_year - recr_year > INCIDENCE_YEAR_THRESHOLD ~ FALSE, # exclude incident cases >5 years after recruitment
    !is.na(esrd_year) & esrd_year < recr_year ~ FALSE, # exclude prevalent ESRD cases at recruitment, and also ESRD cases with invalid date "1900-01-01"
    !is.na(esrd_year) & esrd_year - recr_year <= INCIDENCE_YEAR_THRESHOLD ~ FALSE, # exclude ESRD cases incident within 5 years after recruitment ? TODO
    .default = TRUE
  )
)
print(paste("Identified", sum(ckd_status_df$inclusion_flg == TRUE), "CKD cases based on inclusion criteria")) # 3516
# save recr/death/ckd year and sample inclusion status
saveRDS(ckd_status_df, file.path(data_dir, paste0("ckd_status_", INCIDENCE_YEAR_THRESHOLD, "years.rds")))

### restrict sample based on proteomics availability 
proteomics <- readRDS(file.path(data_dir, "Proteins_nd_imputed.rds"))
sample_eids <- intersect(rownames(ckd_status_df[ckd_status_df$inclusion_flg == TRUE,]), rownames(proteomics))
print(paste("Final sample with available proteomics data:", length(sample_eids))) # 621
# save subset of protein data for included sample
saveRDS(proteomics[sample_eids,], file.path(data_dir, paste0("proteins_", INCIDENCE_YEAR_THRESHOLD, "years.rds")))
# save subset of recoded covars data for included sample
saveRDS(recoded[sample_eids,], file.path(data_dir, paste0("recoded_", INCIDENCE_YEAR_THRESHOLD, "years.rds")))

