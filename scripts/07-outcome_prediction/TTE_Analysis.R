rm(list = ls())
library(dplyr)
library(ggplot2)
library(survival)
library(survminer)

# Load the necessary data
ckd <- readRDS("/rds/general/project/hda_24-25/live/TDS/Group12/Data/ckd_status_10years.rds")
proteins <- readRDS("/rds/general/project/hda_24-25/live/TDS/Group12/Data/final_dataset/proteins_scaled_10years.rds")
#covariates <- readRDS("/rds/general/project/hda_24-25/live/TDS/Group12/Data/final_dataset/covars_10years.rds")#
covariates <- read.csv("/rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/Test/train_data_complete.csv", row.names = "X")
###cluster_assignments <- readRDS("/rds/general/project/hda_24-25/live/TDS/Group12/Data/final_dataset/train_select.rds")#read.csv("/rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/Results/umap_gmm_clusterlabels_1stbest.csv", row.names = "Unnamed..0")
cluster_assignments <- read.csv("/rds/general/user/ps1124/projects/hda_24-25/live/TDS/Group12/Results/Clusters/UMAP_GMM/input_with_clusters_3.csv", row.names = "index")
cluster_assignments <- data.frame(ID  = rownames(cluster_assignments), Cluster = cluster_assignments$Cluster)

covariates$Cluster <- cluster_assignments$Cluster[match(rownames(covariates), cluster_assignments$ID)]
covariates$esrd_date <- as.Date(covariates$esrd_date)
covariates$ckd_date <- as.Date(covariates$ckd_date)
covariates$death_date <- as.Date(covariates$death_date)

#covariates$stime <- covariates$death_date - covariates$ckd_date
#covariates$death <- ifelse(is.na(covariates$death_date), 0, 1)
covariates$stime <- covariates$esrd_date - covariates$ckd_date
covariates$death <- ifelse(is.na(covariates$esrd_date), 0, 1)

filtered <- covariates[, c("Cluster", "age_recruit", "sex", "creatinine")]
covariates$stime <- ifelse(is.na(covariates$stime), max(covariates$stime, na.rm = TRUE), covariates$stime)
#covariates$stime <- ifelse(is.na(covariates$stime), max(covariates$stime, na.rm = TRUE), covariates$stime)

surv_object <- Surv(time = covariates$stime, event = covariates$death, type = "right")
surv_fit <- survfit(surv_object ~ Cluster, data = filtered)
ggsurvplot(surv_fit, data = filtered, pval = TRUE, conf.int = FALSE, 
           risk.table = TRUE,
           ggtheme = theme_light(),
           #facet.by = "Cluster",
           palette = c("#E41A1C", "#377EB8", "#4DAF4A"),#, "#FF7F00"),
           title = "Survival Curves by Cluster",
           xlab = "Time (days)",
           ylab = "Survival Probability",
           font.main = c(14, "bold", "black"),
           font.x = c(12, "bold", "black"),
           font.y = c(12, "bold", "black"),
           font.legend = c(12, "bold", "black"),
           legend.title = " ",
           legend.labs = c("Cluster 0", "Cluster 1", "Cluster 2"),#, "Cluster 3"),
           title.position = "top",
           title.hjust = 1)

# Model 1: Just Clusters
surv_object <- Surv(time = covariates$stime, event = covariates$death)
cluster_0_model <- coxph(surv_object ~ age_recruit + sex + creatinine, data = filtered)
summary(cluster_0_model)

# Model 2: Clusters + Demographics
surv_object <- Surv(time = covariates$stime, event = covariates$death)
cluster_1_model <- coxph(surv_object ~ Cluster + age_recruit + sex + creatinine, data = filtered)
summary(cluster_1_model)

# Comparing Fits
anova(cluster_0_model, cluster_1_model, test = "LRT")

plot(cox.zph(cluster_1_model, terms = TRUE))
cox.zph(cluster_1_model)


test_data <- readRDS("/rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/Test/test_data_complete.rds")#, row.names = "X")
test_data$Cluster <- cluster_assignments$Cluster[match(rownames(test_data), cluster_assignments$ID)]

test_data$death_date <- as.Date(test_data$death_date)
test_data$esrd_date <- as.Date(test_data$esrd_date)
test_data$ckd_date <- as.Date(test_data$ckd_date)
#test_data$stime <- test_data$death_date - test_data$ckd_date
test_data$stime <- test_data$esrd_date - test_data$ckd_date
test_data$death <- ifelse(is.na(test_data$esrd_date), 0, 1)
#test_data$death <- ifelse(is.na(test_data$death_date), 0, 1)
test_data$stime <- ifelse(is.na(test_data$stime), max(test_data$stime, na.rm = TRUE), test_data$stime)

(concordance_result <- concordance(Surv(test_data$stime, test_data$death) ~ predict(cluster_0_model, newdata = test_data, type = "risk"), data = test_data))


####



# Convert serum creatinine from micromol/L to mg/dl and update column name
colnames(covariates)[colnames(covariates) == "creatinine"] <- "creatinine_mg.dl"
covariates$creatinine_mg.dl <- covariates$creatinine_mg.dl/88.42

# Calculcate eGFR using CKD-EPI 2021 equation, and add new column 'eGFR'
calculate_eGFR <- function(creatinine_mg.dl, age_recruit, sex) {
  
  # Set A and B values based on sex and creatinine level
  if (sex == "Female") {
    A <- 0.7
    B <- ifelse(creatinine_mg.dl <= 0.7, -0.241, -1.2)
    sex_multiplier <- 1.012
  } else if (sex == "Male") {
    A <- 0.9
    B <- ifelse(creatinine_mg.dl <= 0.9, -0.302, -1.2)
    sex_multiplier <- 1
  } 
  
  # Calculate eGFR
  eGFR <- 142 * ((creatinine_mg.dl / A) ^ B) * (0.9938 ^ age_recruit) * sex_multiplier
  
  return(eGFR)
}

covariates <- covariates %>% mutate(eGFR = mapply(calculate_eGFR, creatinine_mg.dl, age_recruit, sex))

filtered <- covariates[, c("Cluster", "age_recruit", "sex", "eGFR")]
covariates$stime <- ifelse(is.na(covariates$stime), max(covariates$stime, na.rm = TRUE), covariates$stime)

# Model 1: Just Clusters
surv_object <- Surv(time = covariates$stime, event = covariates$death, type = "right")
cluster_0_model <- coxph(surv_object ~ age_recruit + sex + eGFR, data = filtered)
summary(cluster_0_model)

# Model 2: Clusters + Demographics
surv_object <- Surv(time = covariates$stime, event = covariates$death, type = "right")
cluster_1_model <- coxph(surv_object ~ Cluster + age_recruit + sex + eGFR, data = filtered)
summary(cluster_1_model)

# Comparing Fits
anova(cluster_0_model, cluster_1_model, test = "LRT")

test_data <- readRDS("/rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/Test/test_data_complete.rds")#, row.names = "X")
test_data$Cluster <- cluster_assignments$Cluster[match(rownames(test_data), cluster_assignments$ID)]

colnames(test_data)[colnames(test_data) == "creatinine"] <- "creatinine_mg.dl"
test_data$creatinine_mg.dl <- test_data$creatinine_mg.dl/88.42
test_data <- test_data %>% mutate(eGFR = mapply(calculate_eGFR, creatinine_mg.dl, age_recruit, sex))

filtered_test <- test_data[, c("Cluster", "age_recruit", "sex", "eGFR")]

test_data$death_date <- as.Date(test_data$death_date)
test_data$esrd_date <- as.Date(test_data$esrd_date)
test_data$ckd_date <- as.Date(test_data$ckd_date)
#test_data$stime <- test_data$death_date - test_data$ckd_date
test_data$stime <- test_data$esrd_date - test_data$ckd_date
test_data$death <- ifelse(is.na(test_data$esrd_date), 0, 1)
#test_data$death <- ifelse(is.na(test_data$death_date), 0, 1)
#test_data$stime <- ifelse(is.na(test_data$stime), 3044, test_data$stime)
#test_data$stime <- ifelse(is.na(test_data$stime), max(test_data$stime, na.rm = TRUE), test_data$stime)

(concordance_result <- concordance(Surv(test_data$stime, test_data$death, type = "right") ~ predict(cluster_1_model, newdata = test_data, type = "risk"), data = test_data)[1]$"concordance")

library(caret)
library(survival)
library(survminer)

filtered_train <- covariates[, c("Cluster", "age_recruit", "sex", "creatinine_mg.dl")]

covariates$death_date <- as.Date(covariates$death_date)
covariates$esrd_date <- as.Date(covariates$esrd_date)
covariates$ckd_date <- as.Date(covariates$ckd_date)

# ESRD
covariates$stime <- covariates$esrd_date - covariates$ckd_date
covariates$death <- ifelse(is.na(covariates$esrd_date), 0, 1)

# Death
covariates$stime <- covariates$death_date - covariates$ckd_date
covariates$death <- ifelse(is.na(covariates$death_date), 0, 1)

model_data <- data.frame(
  time = covariates$stime,
  status = covariates$death,
  age_recruit = covariates$age_recruit,
  sex = covariates$sex,
  eGFR = covariates$eGFR,
  Cluster = covariates$Cluster
)

set.seed(123)
cv_folds <- createFolds(model_data$status, k = 10, list = TRUE, returnTrain = TRUE)

cindex_values <- sapply(cv_folds, function(train_index) {
  set.seed(123)
  train_data <- model_data[train_index, ]
  test_data <- model_data[-train_index, ]
  
  train_data$time <- as.numeric(train_data$time)
  test_data$time <- as.numeric(test_data$time)
  test_data$death <- as.numeric(test_data$status)
  
  test_data$time <- ifelse(is.na(test_data$time), max(test_data$time, na.rm = TRUE), test_data$time)
  
  # Fit the Cox model
  cox_model <- coxph(Surv(train_data$time, event = train_data$status) ~ age_recruit + sex + eGFR, data = train_data)
  
  concordance_index <- concordance(Surv(test_data$time, event = test_data$status) ~ predict(cox_model, newdata = test_data, type = "risk"), data = test_data)[1]$"concordance"
  return(concordance_index)
})

mean(cindex_values)
