rm(list=ls())

args <- commandArgs(trailingOnly = TRUE)
final_dataset_dir <- args[1]
output_dir <- args[2]

setwd(output_dir)

library(Matrix)
library(glmnet)
library(org.Hs.eg.db)
library(gridExtra)
library(ggplot2)
library(DOSE)
library(dplyr)
library(pheatmap)
library(fake)
library(sharp)
library(nnet)
library(caret)
library(pROC)

# Load train/test datasets, train_select refers to the 50% of training data used to select importnat proteins; 
# train_refit is the next 30% of training data used to finalise the model; and test dataset is the 20% used to validate model
train_select <- readRDS(file.path(final_dataset_dir, "train_select.rds"))
train_refit <- readRDS(file.path(final_dataset_dir, "train_refit.rds"))
test <- readRDS(file.path(final_dataset_dir, "test.rds"))
proteins <- readRDS(file.path(final_dataset_dir, "proteins_scaled_10years.rds"))


for (clusterID in unique(test$cluster)) {
  # Extract cluster labels from split dataset
  Y_train <- as.factor(ifelse(train_select$cluster == clusterID, 1, 0))
  Y_refit <- as.factor(ifelse(train_refit$cluster == clusterID, 1, 0))
  Y_test <- as.factor(ifelse(test$cluster == clusterID, 1, 0))
  
  rownames(proteins) <- as.character(rownames(proteins))  # Ensure row names are character
  train_select$ID <- as.character(train_select$ID)  # Ensure IDs are character
  train_refit$ID <- as.character(train_refit$ID)  # Ensure IDs are character
  test$ID <- as.character(test$ID)  # Ensure IDs are character
  
  
  # Remove ID and cluster columns from features
  X_train <- as.matrix(proteins[train_select$ID, ])
  X_refit <- as.matrix(proteins[train_refit$ID, ])
  X_test <- as.matrix(proteins[test$ID, ])
  
  # Lasso variable selection using pakcage sharp
  t0 <- Sys.time()
  lasso_selection <- VariableSelection(xdata = X_train, ydata = Y_train, verbose = FALSE,
                           penalty.factor = rep(1, ncol(X_train)),
                           family = "binomial", K = 100)
  t1 <- Sys.time()
  print(paste("Time taken for stability selection:", t1 - t0))
  
  # Visualise using calibration plot in sharp
  sharp_stability_calibration_plot_filename <- paste0("sharp_stability_calibration_cluster_",clusterID,".png")
  png(filename = sharp_stability_calibration_plot_filename, width = 1000, height = 800)
  par(mar = c(8, 8, 10, 8) + 0.1)  # Bottom, Left, Top, Right margins
  CalibrationPlot(lasso_selection)
  mtext(paste("Sharp Stability Calibration - cluster", clusterID), side = 3, line = 6.5, cex = 2)
  dev.off()
  
  
  # Calibrated selection proportions
  selprop <- SelectionProportions(lasso_selection)
  print("Selection proportions:")
  print(selprop)
  
  # Calibrated parameters
  hat_params <- Argmax(lasso_selection)
  print("Sharp-calibrated parameters:")
  print(hat_params)
  
  
  # Visualisation of selection proportions
  sharp_selection_prop_plot_filename <- paste0("sharp_selection_prop_cluster_",clusterID,".png")
  png(filename = sharp_selection_prop_plot_filename, width = 1000, height = 800)
  par(mar = c(10, 5, 1, 1), oma = c(0, 0, 4, 0))  # Increase the top outer margin
  
  selprop_nonzero <- selprop[selprop != 0]
  selprop_sorted <- sort(selprop_nonzero, decreasing = TRUE)  # Sorting in ascending order
  
  plot(selprop_sorted, type = "h", lwd = 3, las = 1, xlab = "",
       ylab = "Selection Proportion", xaxt = "n", col = ifelse(selprop_sorted >= hat_params[2], 
                                                               yes = "red", no = "grey"), cex.lab = 1.5)
  
  mtext(paste("Stability Lasso Selected Proteins Cluster", clusterID, "Membership"), 
        side = 3, line = 2, cex = 2, outer = TRUE)  # Now should be visible
  
  abline(h = hat_params[2], lty = 2, col = "darkred")
  
  for (i in 1:length(selprop_sorted)) {
    axis(side = 1, at = i, labels = names(selprop_sorted)[i],
         las = 2, col = ifelse(selprop_sorted[i] >= hat_params[2],
                               yes = "red", no = "grey"), col.axis = ifelse(selprop_sorted[i] >=
                                                                              hat_params[2], yes = "red", no = "grey"))
  }
  
  dev.off()
  
  
  # Use train_refit to assess how strongly associated the stably selected in lasso selection
  selprop_stable <- selprop[selprop >= hat_params[2]]
  protein_stable <- names(selprop_stable)
  
  sink(paste0("stable_proteins_cluster_", clusterID, ".txt"))
  print(paste(protein_stable, collapse = ", "))
  print()
  print(selprop_stable)
  sink(NULL)
  
  X_refit_cluster <- as.matrix(X_refit[,protein_stable])
  Y_refit_cluster <- as.numeric(ifelse(train_refit$cluster == 0, 1, 0))
  protein_assoc_cluster <- glm(Y_refit_cluster ~.,family=binomial(link = 'logit'), data = as.data.frame(cbind(X_refit_cluster, Y_refit_cluster)))
  summary(protein_assoc_cluster)
  

  # Predict goodness of model using test dataset
  predicted_test <- predict(protein_assoc_cluster, newdata = as.data.frame(X_test), type = "response")
  confusionMatrix(data =as.factor(ifelse(predicted_test>0.5, 1, 0)), reference = Y_test)
  
  roc_cluster_plot_filename <- paste0("roc_cluster_",clusterID,".png")
  png(filename = roc_cluster_plot_filename, width = 800, height = 800)
  par(pty="s", oma = c(1, 1, 8, 1))
  roc_cluster <- roc(Y_test~predicted_test, auc = TRUE)
  plot(roc_cluster, asp = 1)
  mtext(paste("ROC for Proteins Predicting Cluster", clusterID, "Membership"), side = 3, line = 2, cex = 2, outer = TRUE)
  mtext(sprintf("AUC = %.3f", auc(roc_cluster)), side = 3, line = 0.5, cex = 1.5, outer = TRUE)
  dev.off()
}
