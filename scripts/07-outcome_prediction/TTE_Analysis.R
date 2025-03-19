rm(list = ls())

args <- commandArgs(trailingOnly = TRUE)
final_dataset_dir <- args[1]
split_dir <- args[2]
output_dir <- args[3]
imputed_covars_path <- args[4]

source("calculate_eGFR.R")
source("censored_dates.R")
setwd(output_dir)

library(dplyr)
library(ggplot2)
library(survival)
library(survminer)
library(caret)

### Load the imputed covariates data
# TODO ?? imputed covars where
covariates <- read.csv(imputed_covars_path, row.names = "X")

# convert date types
covariates$esrd_date <- as.Date(covariates$esrd_date)
covariates$ckd_date <- as.Date(covariates$ckd_date)
covariates$death_date <- as.Date(covariates$death_date)

# convert serum creatinine from micromol/L to mg/dl and update column name
colnames(covariates)[colnames(covariates) == "creatinine"] <- "creatinine_mg.dl"
covariates$creatinine_mg.dl <- covariates$creatinine_mg.dl/88.42
# calculate eGFR
covariates <- covariates %>% mutate(eGFR = mapply(calculate_eGFR, creatinine_mg.dl, age_recruit, sex))

### Create dataframe for training
train_clusters <- rbind(
  readRDS(file.path(split_dir, "train_select.rds")), # TODO check 
  readRDS(file.path(split_dir, "train_refit.rds"))
)
train_clusters$ID <- as.character(train_clusters$ID)
rownames(train_clusters) <- train_clusters$ID

train_df <- merge(train_clusters, covariates, by = 0)

### Create dataframe for testing
test_clusters <- readRDS(file.path(split_dir, "test.rds"))
train_clusters$ID <- as.character(train_clusters$ID)
rownames(train_clusters) <- train_clusters$ID

test_df <- merge(train_clusters, covariates, by = 0) # TODO read test covars imputed + type check + eGFR

get_surv_cols <- function(df, start_date, end_date, censored_date) {
  df$event <- ifelse(!is.na(df[[end_date]]), 1, 0)
  df$stime <- ifelse(!is.na(df[[end_date]]), df[[end_date]], censored_date) - df[[start_date]]

  return(df)
}

cluster_km_curves <- function(surv_object, data, filename_prefix) {
  png(filename = paste0(filename_prefix, "km_curves_by_cluster.png"), width = 1000, height = 800)
  surv_fit <- survfit(surv_object ~ Cluster, data = data) # TODO [,c(covars_list, "Cluster")] ?
  ggsurvplot(surv_fit, data = data, pval = TRUE, conf.int = FALSE, 
            risk.table = TRUE,
            ggtheme = theme_light(),
            #facet.by = "Cluster",
            palette = c("#F05E24", "#1CA2F0", "#FFA400"), # TODO set to same colour as cluster plot 
            title = "Survival Curves by Cluster",
            xlab = "Time (days)",
            ylab = "Survival Probability",
            font.main = c(14, "bold", "black"),
            font.x = c(12, "bold", "black"),
            font.y = c(12, "bold", "black"),
            font.legend = c(12, "bold", "black"),
            legend.title = " ",
            legend.labs = c("Cluster 0", "Cluster 1", "Cluster 2"),
            title.position = "top",
            title.hjust = 1)
  dev.off()
}

save_cox_model <- function(model, filename_prefix, model_name) {
  filename <- paste0(filename_prefix, model_name)
  sink(paste0(filename, ".txt"))
  print(paste("Cox regression", filename_prefix, model_name))
  print("========")
  # training concordance
  conc <- concordance(model)
  print(conc) # TODO
  print("========")
  # save model summary - HRs
  print(summary(model))
  print("========")
  # HRs and 95% CIs
  print("Hazard ratios and 95% CIs:")
  haz_ratios <- tryCatch(exp(coef(model)), error = function(e) {
    cat("Error getting HRs:", conditionMessage(e), "\n")
    NA
  })
  conf_ints <- tryCatch(exp(confint(model)), error = function(e) {
    cat("Error getting CIs:", conditionMessage(e), "\n")
    NA
  })
  tryCatch(print(cbind(haz_ratios, conf_ints)), error = function(e) {
    cat("Error combining HR and CIs:", conditionMessage(e), "\n")
    print(haz_ratios)
    print(conf_ints)
  })
  print("========")
  # check assumptions
  cox.zph(model)
  sink(NULL)

  # plot KM curves
  pdf(filename = paste0(filename, "_scaled_schoenfeld_residuals.pdf"), width = 1000, height = 800)
  plot(cox.zph(cluster, terms = TRUE)) # TODO multiple?
  dev.off()
}

evaluate_test_preds <- function(model, test_surv, test_data, cols) {
  conc <- concordance(test_surv ~ predict(model, newdata = test_data[,cols], type = "risk"), data = test_data[,cols])
  return(conc)
  
  # TODO bootstrap test and repeat 

  # set.seed(123)
  # cv_folds <- createFolds(model_data$status, k = 10, list = TRUE, returnTrain = TRUE)

  # cindex_values <- sapply(cv_folds, function(train_index) {
  #   set.seed(123)
  #   train_data <- model_data[train_index, ]
  #   test_df <- model_data[-train_index, ]
    
  #   train_data$time <- as.numeric(train_data$time)
  #   test_df$time <- as.numeric(test_df$time)
  #   test_df$death <- as.numeric(test_df$status)
    
  #   test_df$time <- ifelse(is.na(test_df$time), max(test_df$time, na.rm = TRUE), test_df$time)
    
  #   # Fit the Cox model
  #   cox_model <- coxph(Surv(train_data$time, event = train_data$status) ~ age_recruit + sex + eGFR, data = train_data)
    
  #   concordance_index <- concordance(Surv(test_df$time, event = test_df$status) ~ predict(cox_model, newdata = test_df, type = "risk"), data = test_df)[1]$"concordance"
  #   return(concordance_index)
  # })

  # mean(cindex_values)

}

compare_cox_reg <- function(train_data, test_data, start_date, end_date, censored_date, covars_list, filename_prefix) {
  train_data <- get_surv_cols(train_data, start_date, end_date, censored_date)
  train_surv <- Surv(time = train_data$stime, event = train_data$event, type = "right")

  cluster_km_curves(train_surv, train_data, paste0(end_date, "_"))

  # Model 0: demographic covariates
  model_0 <- coxph(train_surv ~ ., data = train_data[,covars_list])
  save_cox_model(model_0, filename_prefix, "model_0")

  # Model 1: demographic covariates + clusters
  model_1 <- coxph(train_surv ~ ., data = train_data[,c(covars_list, "Cluster")])
  save_cox_model(model_1, filename_prefix, "model_1")

  # Comparing Fits
  sink(paste0(filename_prefix, "test_comparison.txt"))
  print(anova(model_0, model_1, test = "LRT"))

  # Evaluate prediction on test data
  test_data <- get_surv_cols(test_data, start_date, end_date, censored_date)
  test_surv <- Surv(time = test_data$stime, event = test_data$event, type = "right")

  concordance_model_0 <- evaluate_test_preds(model_0, test_surv, test_data, covars_list)
  concordance_model_1 <- evaluate_test_preds(model_1, test_surv, test_data, c(covars_list, "Cluster"))
  
  print(paste("Concordance model 0:", concordance_model_0))
  print(paste("Concordance model 1:", concordance_model_1))

  sink(NULL)
}

# model 0 with creatinine
compare_cox_reg(
  train_df, test_df,
  start_date = "ckd_date", 
  end_date = "esrd_date", 
  censored_date = as.Date(censored_date, format = "%Y-%m-%d"), 
  covars_list = c("age_recruit", "sex", "creatinine_mg.dl"), 
  filename_prefix = "esrd_creatinine_"
)
compare_cox_reg(
  train_df, test_df,
  start_date = "ckd_date", 
  end_date = "death_date",
  censored_date = as.Date(censored_date, format = "%Y-%m-%d"), 
  covars_list = c("age_recruit", "sex", "creatinine_mg.dl"), 
  filename_prefix = "death_creatinine_"
)

# model 0 with eGFR
compare_cox_reg(
  train_df, test_df,
  start_date = "ckd_date", 
  end_date = "esrd_date", 
  censored_date = as.Date(censored_date, format = "%Y-%m-%d"), 
  covars_list = c("age_recruit", "sex", "eGFR"), 
  filename_prefix = "esrd_eGFR_"
)
compare_cox_reg(
  train_df, test_df,
  start_date = "ckd_date", 
  end_date = "death_date",
  censored_date = as.Date(censored_date, format = "%Y-%m-%d"), 
  covars_list = c("age_recruit", "sex", "eGFR"), 
  filename_prefix = "death_eGFR_"
)

