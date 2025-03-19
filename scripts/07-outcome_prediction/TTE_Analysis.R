rm(list = ls())

args <- commandArgs(trailingOnly = TRUE)
imputed_covars_path <- args[1]
split_dir <- args[2]
output_dir <- args[3]

source("calculate_eGFR.R")
source("censored_dates.R")
setwd(output_dir)

library(dplyr)
library(ggplot2)
library(survival)
library(survminer)
library(caret)

### Load the imputed covariates data
covariates <- readRDS(imputed_covars_path)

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

train_df <- cbind(train_clusters, covariates[train_clusters$ID,])

### Create dataframe for testing
test_clusters <- readRDS(file.path(split_dir, "test.rds"))
test_clusters$ID <- as.character(test_clusters$ID)
rownames(test_clusters) <- test_clusters$ID

test_df <- cbind(test_clusters, covariates[test_clusters$ID,])

get_surv_cols <- function(df, start_date, end_date, censored_date) {
  df$event <- ifelse(!is.na(df[[end_date]]), 1, 0)
  df$stime <- as.Date(ifelse(!is.na(df[[end_date]]), df[[end_date]], censored_date)) - df[[start_date]]
  
  print(paste("censored_date:", censored_date))
  print(paste("end_date max:", max(df[[end_date]], na.rm = TRUE)))
  print(paste("stime max:", max(df$stime)))
  print(paste("event #:", sum(df$event)))
  print(paste("final # at risk:", sum(df$stime == max(df$stime) & df$event == 0)))

  return(df)
}

cluster_km_curves <- function(data, filename_prefix) {
  surv_fit <- survfit(Surv(time = data$stime, event = data$event, type = "right") ~ cluster, data = data) 
  p <- ggsurvplot(surv_fit, data = data, pval = TRUE, conf.int = FALSE,
            risk.table = TRUE,
            ggtheme = theme_light(),
            #facet.by = "cluster",
            palette = c("#F05E24", "#1CA2F0", "#FFA400"), # TODO set to same colour as cluster plot
            title = "Survival Curves by Cluster",
            xlab = "Time (days)",
            ylab = "Survival Probability",
            legend.title = " ",
            legend.labs = c("Cluster 0", "Cluster 1", "Cluster 2"),
            title.position = "top",
            title.hjust = 1)
  ggexport(filename = paste0(filename_prefix, "km_curves.pdf"), plot = p, device = "pdf")
}

save_cox_model <- function(model, filename_prefix, model_name, num_plots) {
  filename <- paste0(filename_prefix, model_name)
  sink(paste0(filename, ".txt"))
  cat(paste("Cox regression", filename_prefix, model_name))
  cat("\n\n========\n")
  # training concordance
  conc <- concordance(model)
  print(conc) # TODO
  cat("\n\n========\n")
  # save model summary - HRs
  print(summary(model))
  cat("\n\n========\n")
  # HRs and 95% CIs
  cat("Hazard ratios and 95% CIs:\n")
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
  cat("\n\n========\n")
  cat("Proportional hazards assumptions test:\n")
  # check assumptions
  print(cox.zph(model))
  sink(NULL)

  # schoenfeld plots
  png(paste0(filename, "_scaled_schoenfeld_residuals.png"), width = 1000, height = 400)
  par(oma = c(1, 1, 5, 1), mfrow=c(1, num_plots), pty="s")
  plot(cox.zph(model, terms = TRUE))
  mtext(paste("Scaled Schoenfeld Residual plots for", model_name), side = 3, line = 1, outer = TRUE, cex = 2)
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
  test_data <- get_surv_cols(test_data, start_date, end_date, censored_date)
  
  cluster_km_curves(train_data, paste0(end_date, "_"))

  # Model 0: demographic covariates
  train_surv <- Surv(time = train_data$stime, event = train_data$event, type = "right")
  model_0 <- coxph(train_surv ~ ., data = train_data[,covars_list])
  save_cox_model(model_0, filename_prefix, "model_0", length(covars_list))

  # Model 1: demographic covariates + clusters
  model_1 <- coxph(train_surv ~ ., data = train_data[,c(covars_list, "cluster")])
  save_cox_model(model_1, filename_prefix, "model_1", length(covars_list)+1)

  # Comparing Fits
  sink(paste0(filename_prefix, "test_comparison.txt"))
  cat("Likelihood ratio test:\n")
  print(anova(model_0, model_1, test = "LRT"))
  cat("\n\n========\n")

  # Evaluate prediction on test data
  test_surv <- Surv(time = test_data$stime, event = test_data$event, type = "right")

  concordance_model_0 <- evaluate_test_preds(model_0, test_surv, test_data, covars_list)
  concordance_model_1 <- evaluate_test_preds(model_1, test_surv, test_data, c(covars_list, "cluster"))

  cat("Concordance model 0:\n") 
  print(concordance_model_0)
  cat("\n========\n")
  cat("Concordance model 1:\n") 
  print(concordance_model_1)

  sink(NULL)
}

# model 0 with creatinine
compare_cox_reg(
  train_df, test_df,
  start_date = "ckd_date", 
  end_date = "esrd_date", 
  censored_date = as.Date(HES_CENSORING_DATE, format = "%Y-%m-%d"), 
  covars_list = c("age_recruit", "sex", "creatinine_mg.dl"), 
  filename_prefix = "esrd_creatinine_"
)
compare_cox_reg(
  train_df, test_df,
  start_date = "ckd_date", 
  end_date = "death_date",
  censored_date = as.Date(HES_CENSORING_DATE, format = "%Y-%m-%d"), 
  covars_list = c("age_recruit", "sex", "creatinine_mg.dl"), 
  filename_prefix = "death_creatinine_"
)

# model 0 with eGFR
compare_cox_reg(
  train_df, test_df,
  start_date = "ckd_date", 
  end_date = "esrd_date", 
  censored_date = as.Date(HES_CENSORING_DATE, format = "%Y-%m-%d"), 
  covars_list = c("age_recruit", "sex", "eGFR"), 
  filename_prefix = "esrd_eGFR_"
)
compare_cox_reg(
  train_df, test_df,
  start_date = "ckd_date", 
  end_date = "death_date",
  censored_date = as.Date(HES_CENSORING_DATE, format = "%Y-%m-%d"), 
  covars_list = c("age_recruit", "sex", "eGFR"), 
  filename_prefix = "death_eGFR_"
)

