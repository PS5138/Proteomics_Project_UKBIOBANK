rm(list = ls())

args <- commandArgs(trailingOnly = TRUE)
final_dataset_dir <- args[1]
split_dir <- args[2]
output_dir <- args[3]
imputed_covars_path <- args[4]

setwd(output_dir)

library(dplyr)
library(ggplot2)
library(survival)
library(survminer)
library(caret)

# Load the necessary data
# TODO ?? imputed covars where
covariates <- read.csv(imputed_covars_path, row.names = "X")
covariates$esrd_date <- as.Date(covariates$esrd_date)
covariates$ckd_date <- as.Date(covariates$ckd_date)
covariates$death_date <- as.Date(covariates$death_date)

train_clusters <- rbind(
  readRDS(file.path(split_dir, "train_select.rds")),
  readRDS(file.path(split_dir, "train_refit.rds"))
)
train_clusters$ID <- as.character(train_clusters$ID)
rownames(train_clusters) <- train_clusters$ID

train_df <- merge(train_clusters, covariates, by = 0)

#covariates$stime <- covariates$death_date - covariates$ckd_date
#covariates$death <- ifelse(is.na(covariates$death_date), 0, 1)
train_df$stime <- train_df$esrd_date - train_df$ckd_date
train_df$death <- ifelse(is.na(train_df$esrd_date), 0, 1)

filtered <- train_df[, c("Cluster", "age_recruit", "sex", "creatinine")]
train_df$stime <- ifelse(is.na(train_df$stime), max(train_df$stime, na.rm = TRUE), train_df$stime)
#covariates$stime <- ifelse(is.na(covariates$stime), max(covariates$stime, na.rm = TRUE), covariates$stime)

surv_object <- Surv(time = train_df$stime, event = train_df$death, type = "right")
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
surv_object <- Surv(time = train_df$stime, event = train_df$death)
cluster_0_model <- coxph(surv_object ~ age_recruit + sex + creatinine, data = filtered)
summary(cluster_0_model)

# Model 2: Clusters + Demographics
surv_object <- Surv(time = train_df$stime, event = train_df$death)
cluster_1_model <- coxph(surv_object ~ Cluster + age_recruit + sex + creatinine, data = filtered)
summary(cluster_1_model)

# Comparing Fits
anova(cluster_0_model, cluster_1_model, test = "LRT")

plot(cox.zph(cluster_1_model, terms = TRUE))
cox.zph(cluster_1_model)

test_clusters <- readRDS(file.path(split_dir, "test.rds"))
train_clusters$ID <- as.character(train_clusters$ID)
rownames(train_clusters) <- train_clusters$ID

test_df <- merge(train_clusters, covariates, by = 0)

test_df$death_date <- as.Date(test_df$death_date)
test_df$esrd_date <- as.Date(test_df$esrd_date)
test_df$ckd_date <- as.Date(test_df$ckd_date)
#test_df$stime <- test_df$death_date - test_df$ckd_date
test_df$stime <- test_df$esrd_date - test_df$ckd_date
test_df$death <- ifelse(is.na(test_df$esrd_date), 0, 1)
#test_df$death <- ifelse(is.na(test_df$death_date), 0, 1)
test_df$stime <- ifelse(is.na(test_df$stime), max(test_df$stime, na.rm = TRUE), test_df$stime)

(concordance_result <- concordance(Surv(test_df$stime, test_df$death) ~ predict(cluster_0_model, newdata = test_df, type = "risk"), data = test_df))


####



# Convert serum creatinine from micromol/L to mg/dl and update column name
colnames(train_df)[colnames(train_df) == "creatinine"] <- "creatinine_mg.dl"
train_df$creatinine_mg.dl <- train_df$creatinine_mg.dl/88.42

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

train_df <- train_df %>% mutate(eGFR = mapply(calculate_eGFR, creatinine_mg.dl, age_recruit, sex))

filtered <- train_df[, c("Cluster", "age_recruit", "sex", "eGFR")]
train_df$stime <- ifelse(is.na(train_df$stime), max(train_df$stime, na.rm = TRUE), train_df$stime)

# Model 1: Just Clusters
surv_object <- Surv(time = train_df$stime, event = train_df$death, type = "right")
cluster_0_model <- coxph(surv_object ~ age_recruit + sex + eGFR, data = filtered)
summary(cluster_0_model)

# Model 2: Clusters + Demographics
surv_object <- Surv(time = train_df$stime, event = train_df$death, type = "right")
cluster_1_model <- coxph(surv_object ~ Cluster + age_recruit + sex + eGFR, data = filtered)
summary(cluster_1_model)

# Comparing Fits
anova(cluster_0_model, cluster_1_model, test = "LRT")

colnames(test_df)[colnames(test_df) == "creatinine"] <- "creatinine_mg.dl"
test_df$creatinine_mg.dl <- test_df$creatinine_mg.dl/88.42
test_df <- test_df %>% mutate(eGFR = mapply(calculate_eGFR, creatinine_mg.dl, age_recruit, sex))

filtered_test <- test_df[, c("Cluster", "age_recruit", "sex", "eGFR")]

test_df$death_date <- as.Date(test_df$death_date)
test_df$esrd_date <- as.Date(test_df$esrd_date)
test_df$ckd_date <- as.Date(test_df$ckd_date)
#test_df$stime <- test_df$death_date - test_df$ckd_date
test_df$stime <- test_df$esrd_date - test_df$ckd_date
test_df$death <- ifelse(is.na(test_df$esrd_date), 0, 1)
#test_df$death <- ifelse(is.na(test_df$death_date), 0, 1)
#test_df$stime <- ifelse(is.na(test_df$stime), 3044, test_df$stime)
#test_df$stime <- ifelse(is.na(test_df$stime), max(test_df$stime, na.rm = TRUE), test_df$stime)

(concordance_result <- concordance(Surv(test_df$stime, test_df$death, type = "right") ~ predict(cluster_1_model, newdata = test_df, type = "risk"), data = test_df)[1]$"concordance")

filtered_train <- train_df[, c("Cluster", "age_recruit", "sex", "creatinine_mg.dl")]

train_df$death_date <- as.Date(train_df$death_date)
train_df$esrd_date <- as.Date(train_df$esrd_date)
train_df$ckd_date <- as.Date(train_df$ckd_date)

# ESRD
train_df$stime <- train_df$esrd_date - train_df$ckd_date
train_df$death <- ifelse(is.na(train_df$esrd_date), 0, 1)

# Death
train_df$stime <- train_df$death_date - train_df$ckd_date
train_df$death <- ifelse(is.na(train_df$death_date), 0, 1)

model_data <- data.frame(
  time = train_df$stime,
  status = train_df$death,
  age_recruit = train_df$age_recruit,
  sex = train_df$sex,
  eGFR = train_df$eGFR,
  Cluster = train_df$Cluster
)

set.seed(123)
cv_folds <- createFolds(model_data$status, k = 10, list = TRUE, returnTrain = TRUE)

cindex_values <- sapply(cv_folds, function(train_index) {
  set.seed(123)
  train_data <- model_data[train_index, ]
  test_df <- model_data[-train_index, ]
  
  train_data$time <- as.numeric(train_data$time)
  test_df$time <- as.numeric(test_df$time)
  test_df$death <- as.numeric(test_df$status)
  
  test_df$time <- ifelse(is.na(test_df$time), max(test_df$time, na.rm = TRUE), test_df$time)
  
  # Fit the Cox model
  cox_model <- coxph(Surv(train_data$time, event = train_data$status) ~ age_recruit + sex + eGFR, data = train_data)
  
  concordance_index <- concordance(Surv(test_df$time, event = test_df$status) ~ predict(cox_model, newdata = test_df, type = "risk"), data = test_df)[1]$"concordance"
  return(concordance_index)
})

mean(cindex_values)
