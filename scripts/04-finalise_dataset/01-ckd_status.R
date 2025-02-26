rm(list=ls())

args <- commandArgs(trailingOnly = TRUE)
data_dir <- args[1]
output_dir <- args[2]
extracted_path <- args[3]
recoded_path <- args[4]
outcomes_path <- args[5]

setwd(output_dir)
extracted <- readRDS(extracted_path)
recoded <- readRDS(recoded_path)
n18_outcomes <- readRDS(outcomes_path)

# check valid merge: matching eids per row
print(paste("VALID MERGE? - check matching EIDs per row:", all(rownames(extracted) == n18_outcomes$eid) && all(rownames(recoded) == n18_outcomes$eid)))

library(tidyverse)

ckd_status_df <- data.frame(
  recr_year = year(n18_outcomes$date_recr),
  death_year = year(n18_outcomes$date_death), 
  ckd_year = year(n18_outcomes$date_diagnosis), 
  esrd_year = year(extracted$esrd_date.0.0),
  esrd_source = if_else(is.na(recoded$esrd_source.0.0), NA, paste0("UKBB_", recoded$esrd_source.0.0))
) 
rownames(ckd_status_df) <- n18_outcomes$eid

### fix column types
ckd_status_df <- ckd_status_df %>% mutate(
  recr_year = as.numeric(recr_year),
  death_year = as.numeric(death_year),
  ckd_year = as.numeric(ckd_year),
  esrd_year = as.numeric(esrd_year),
  esrd_source = as.factor(esrd_source),
)

# count valid HES ICD10 diagnosis dates
print(paste("Extracted", sum(!is.na(ckd_status_df$ckd_year)), "HES ICD10 diagnoses")) # 24986 

### inclusion/exclusion criteria for defining CKD cases
INCIDENCE_YEAR_THRESHOLD <- 10
ckd_status_df <- ckd_status_df %>% mutate(
  inclusion_flg = case_when(
    is.na(ckd_year) ~ FALSE, # exclude healthy controls
    ckd_year <= recr_year ~ FALSE, # exclude prevalent cases at recruitment
    ckd_year - recr_year > INCIDENCE_YEAR_THRESHOLD ~ FALSE, # exclude incident cases >10 years after recruitment
    !is.na(esrd_year) & esrd_year < recr_year ~ FALSE, # exclude prevalent ESRD cases at recruitment
    !is.na(esrd_year) & esrd_year < ckd_year ~ FALSE, # exclude ESRD cases diagnosed before CKD (error in data)
    .default = TRUE
  )
)
print(paste("Identified", sum(ckd_status_df$inclusion_flg == TRUE), "CKD cases based on inclusion criteria")) # 13989
# save recr/death/ckd year and sample inclusion status
saveRDS(ckd_status_df, file.path(data_dir, paste0("ckd_status_", INCIDENCE_YEAR_THRESHOLD, "years.rds")))

### restrict sample based on proteomics availability 
proteomics <- readRDS(file.path(data_dir, "Proteins_nd_imputed.rds"))
sample_eids <- intersect(rownames(ckd_status_df[ckd_status_df$inclusion_flg == TRUE,]), rownames(proteomics))
print(paste("Final sample with available proteomics data:", length(sample_eids))) # 2023
saveRDS(sample_eids, file.path(data_dir, paste0("sample_eids_", INCIDENCE_YEAR_THRESHOLD, "years.rds")))

# save subset of protein data for included sample
saveRDS(proteomics[sample_eids,], file.path(data_dir, paste0("proteins_", INCIDENCE_YEAR_THRESHOLD, "years.rds")))

# save subset of recoded covars data for included sample
saveRDS(recoded[sample_eids,], file.path(data_dir, paste0("recoded_", INCIDENCE_YEAR_THRESHOLD, "years.rds")))





### Comparing different incidence year threshold cutoffs
### inclusion/exclusion criteria for defining CKD cases
# test_thresholds <- sapply (0:20, function(INCIDENCE_YEAR_THRESHOLD) {
#   ckd_status_df <- ckd_status_df %>% mutate(
#     inclusion_flg = case_when(
#       is.na(ckd_year) ~ FALSE, # exclude healthy controls
#       ckd_year <= recr_year ~ FALSE, # exclude prevalent cases at recruitment
#       ckd_year - recr_year > INCIDENCE_YEAR_THRESHOLD ~ FALSE, # exclude incident cases >10 years after recruitment
#       !is.na(esrd_year) & esrd_year < recr_year ~ FALSE, # exclude prevalent ESRD cases at recruitment
#       !is.na(esrd_year) & esrd_year < ckd_year ~ FALSE, # exclude ESRD cases diagnosed before CKD (error in data)
#       .default = TRUE
#     )
#   )
#   incl_count <- sum(ckd_status_df$inclusion_flg == TRUE)
#   sample_eids <- intersect(rownames(ckd_status_df[ckd_status_df$inclusion_flg == TRUE,]), rownames(proteomics))
#   sample_size <- length(sample_eids)
#   return(c(INCIDENCE_YEAR_THRESHOLD, incl_count, sample_size))
# })
# test_thresholds <- data.frame(t(test_thresholds))
# colnames(test_thresholds) <- c("threshold", "incident_ckd", "sample_size")
# ggplot(test_thresholds, aes(x = threshold, y = sample_size, label = sample_size)) + geom_point() + geom_text(hjust = -0.3, vjust=0.1, angle = -40) + ggtitle("Incidence year threshold vs final sample size")
# ggplot(pivot_longer(test_thresholds, c("incident_ckd", "sample_size")), aes(x = threshold, colour = as.factor(name), y = value, label = value)) + geom_point() + geom_line() + geom_text(hjust = -0.3, vjust=0.1, angle = -40) + labs(colour = "# Participants") + ggtitle("Effects on eligible CKD incident cases\nand final sample size")
# ggplot(pivot_longer(test_thresholds, c("incident_ckd", "sample_size")), aes(x = threshold, fill = as.factor(name), y = value, label = value)) + geom_bar(stat = "identity") + labs(colour = "# Participants") + ggtitle("Effects on eligible CKD incident cases\nand final sample size")
