rm(list=ls())
library(dplyr)

## Filtering the ~3000 individuals and getting the cases within 5 years and incident ##

my_data <- readRDS("/Outputs/output_final.rds")
t <- readRDS("/Data/Proteins_nd_imputed.rds")
my_data <- as.data.frame(my_data)
t <- as.data.frame(t)
row_ids <- rownames(t)

# Filter the data within 5 years and incident.
filtered_my_data <- my_data %>% filter(time_to_diagnosis / 365.25 <= 5 & incident_case == 1)

# Match the protein dataset with the indicident within 5 year cases.
filtered_t <- t[row_ids %in% filtered_my_data$eid, ]

write.csv(filtered_t, "/Data/final_dataset.csv", row.names = TRUE)
