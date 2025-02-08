rm(list=ls())
traits <- readRDS("/rds/general/project/hda_24-25/live/TDS/General/extraction_and_recoding/outputs/ukb_extracted.rds")
green <- read.csv('/rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/Results/green_cluster_data.csv')

filtered_t <- t[rownames(t) %in% rownames(green), c("Sex.0.0", "bmi.1.0")]
print(nrow(filtered_t))