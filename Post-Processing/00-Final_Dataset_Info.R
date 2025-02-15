# Load necessary libraries
library(dplyr)

# Load datasets
my_data <- readRDS("/rds/general/project/hda_24-25/live/TDS/Group12/outcome_definition/Outputs/output_final.rds")
t <- readRDS("/rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/Data/Proteins_nd_imputed.rds")
my_data <- as.data.frame(my_data)
t <- as.data.frame(t)

# Get row names of the protein dataset
row_ids <- rownames(t)

# Filter the data within 5 years and incident
filtered_my_data <- my_data %>%
  filter(time_to_diagnosis / 365.25 <= 5 & incident_case == 1)

# Match the protein dataset with the incident cases within 5 years
filtered_t <- t[row_ids %in% filtered_my_data$eid, ]

# Export filtered data to CSV
write.csv(filtered_t, "/rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/Data/final_dataset.csv", row.names = TRUE)

# Scaling the data
data <- read.csv("/rds/general/project/hda_24-25/live/TDS/Group12/Data/final_dataset.csv")
ids <- data$X
data <- t(data[, -1])

# Remove genes with low variability (Mad < 0.15)
mad.genes <- apply(data, 1, mad)
data.f <- data[!c(row.names(data) %in% names(which(mad.genes < 0.15))),]

# Scale the data
data.sc <- as.matrix(scale(t(data.f), center = TRUE, scale = TRUE))

# Combine the scaled data with the ids
data_with_ids <- cbind(ID = ids, data.sc)

# Remove the 'X' column (if exists)
data_with_ids <- data_with_ids[, !(colnames(data_with_ids) == "X")]

# Save the final scaled dataset to CSV
write.csv(data_with_ids, "/rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/Data/final_dataset_scaled.csv", row.names = TRUE)
