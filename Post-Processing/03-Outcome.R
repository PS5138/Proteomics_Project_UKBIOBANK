rm(list=ls())
library(dplyr)
library(factoextra)
library(NbClust)
library(kohonen)
library(cluster)

# Load the outcome CSV + Cluster Assignments
outcome <- readRDS("/rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/extraction_and_recoding/outputs/ukb_final.rds")
cluster_assignments <- read.csv("/rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/Results/cluster_assignments.csv")

outcome$ID <- rownames(outcome)
filtered_outcome <- outcome %>% filter(ID %in% cluster_assignments$ID)
filtered_outcome <- filtered_outcome %>% rename(sex = sex.0.0, age = age.0.0, age_c = age_continuous.0.0, bmi = bmi.0.0, ethnicity = ethnicity.0.0)

## Value Distribution ##
filtered_outcome$Cluster <- cluster_assignments$Cluster[match(filtered_outcome$ID, cluster_assignments$ID)]
sex_count <- filtered_outcome %>% count(sex)

overall_summary <- filtered_outcome %>%
  summarise(
    age_mean = mean(age_c, na.rm = TRUE),
    age_sd = sd(age_c, na.rm = TRUE),
    bmi_mean = mean(bmi, na.rm = TRUE),
    bmi_sd = sd(bmi, na.rm = TRUE)
  )

filtered_outcome$age_c <- as.numeric(filtered_outcome$age_c)
filtered_outcome$bmi <- as.numeric(filtered_outcome$bmi)

# For categorical variables (e.g., sex, ethnicity), count the occurrences per cluster
categorical_summary <- filtered_outcome %>%
  group_by(Cluster) %>%
  summarise(
    sex_count_male = sum(sex == "Male", na.rm = TRUE),
    sex_count_female = sum(sex == "Female", na.rm = TRUE)
  )

# For numerical variables (e.g., age, bmi), calculate summary statistics
numerical_summary <- filtered_outcome %>%
  group_by(Cluster) %>%
  summarise(
    age_mean = mean(age_c, na.rm = TRUE),
    age_sd = sd(age_c, na.rm = TRUE),
    bmi_mean = mean(bmi, na.rm = TRUE),
    bmi_sd = sd(bmi, na.rm = TRUE)
  )

print(categorical_summary)
print(numerical_summary)
print(overall_summary)

# Save outcomes individually as a CSV file
write.csv(filtered_outcome %>% select(ID, sex), "/rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/Results/sex.csv", row.names = FALSE)
write.csv(filtered_outcome %>% select(ID, bmi), "/rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/Results/bmi.csv", row.names = FALSE)
write.csv(filtered_outcome %>% select(ID, age, age_c), "/rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/Results/age.csv", row.names = FALSE)

combined_data <- filtered_outcome %>% select(ID, sex, bmi, age_c)
write.csv(combined_data, "/rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/Results/outcomes.csv", row.names = FALSE)
