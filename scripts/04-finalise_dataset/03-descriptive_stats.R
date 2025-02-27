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

setwd(data_dir)
ckd_status <- readRDS("ckd_status_10years.rds")
recoded_subset <- readRDS("recoded_10years.rds")
ukb_recoded <- readRDS(file.path(output_dir, "03-extraction_and_recoding/ukb_recoded.rds"))

library(table1)
ckd_status$final_sample <- rownames(ckd_status) %in% rownames(recoded_subset) 
ckd_status <- ckd_status %>% mutate(subset = case_when(
  inclusion_flg == FALSE ~ "Excluded",
  inclusion_flg == TRUE & final_sample == FALSE ~ "Eligible but no proteins",
  inclusion_flg == TRUE & final_sample == TRUE ~ "Included in final sample",
))
ckd_status$subset <- factor(ckd_status$subset, levels = c("Excluded", "Eligible but no proteins", "Included in final sample"))
table1::table1(~ recr_year + ckd_year + esrd_year + esrd_source + death_year | subset, ckd_status) # entire ukbb pop

ukb_recoded$subset <- ckd_status$subset
table1::table1(~ sex.0.0 + yob.0.0 + ethnicity.0.0 + household_income.0.0 + smoking_status.0.0 + alcohol_freq.0.0 + diabetes.0.0 | subset, ukb_recoded)

library(ggplot2)
# sample <- ckd_status[ckd_status$inclusion_flg == TRUE,]
# ggplot(sample, aes(x=recr_year)) + geom_bar()
# ggplot(sample, aes(x=death_year)) + geom_bar()
# ggplot(sample, aes(x=ckd_year)) + geom_bar()
# ggplot(sample, aes(x=esrd_year, fill=esrd_source)) + geom_bar() 
 
ggplot(ckd_status, aes(x=recr_year, fill = inclusion_flg)) + geom_bar()
ggplot(ckd_status, aes(x=death_year, fill = inclusion_flg)) + geom_bar()
ggplot(ckd_status, aes(x=ckd_year, fill = inclusion_flg)) + geom_bar()
ggplot(ckd_status, aes(x=esrd_year, fill= inclusion_flg)) + geom_bar() 
ggplot(ckd_status[!is.na(ckd_status$esrd_source),], aes(x=esrd_source, fill= inclusion_flg)) + geom_bar() 
# self-reported ESRD pt excluded bc mostly self-reported at recruitment
ggplot(ckd_status, aes(x=esrd_year, fill= esrd_source)) + geom_bar() 

# TODO save plots