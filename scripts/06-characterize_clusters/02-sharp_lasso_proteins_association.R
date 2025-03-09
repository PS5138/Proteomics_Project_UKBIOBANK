rm(list=ls())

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
train_select <- readRDS("/rds/general/project/hda_24-25/live/TDS/Group12/Data/final_dataset/train_select.rds")
train_refit <- readRDS("/rds/general/project/hda_24-25/live/TDS/Group12/Data/final_dataset/train_refit.rds")
test <- readRDS("/rds/general/project/hda_24-25/live/TDS/Group12/Data/final_dataset/test.rds")
proteins <- readRDS("/rds/general/project/hda_24-25/live/TDS/Group12/Data/final_dataset/proteins_scaled_10years.rds")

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
  print(t1 - t0)
  
  # Visualise using clibration plot in sharp
  sharp_stability_calibration_plot_filename <- paste0("/rds/general/user/jc7524/home/TDSII/sharp_stability_calibration_cluster_",clusterID,".png")
  png(filename = sharp_stability_calibration_plot_filename, width = 1000, height = 800)
  par(mar = c(8, 8, 10, 8) + 0.1)  # Bottom, Left, Top, Right margins
  CalibrationPlot(lasso_selection)
  mtext(paste("Sharp Stability Calibration - cluster", clusterID), side = 3, line = 6.5, cex = 2)
  dev.off()
  
  
  # Calibrated selection proportions
  selprop <- SelectionProportions(lasso_selection)
  print(selprop)
  
  # Calibrated parameters
  hat_params <- Argmax(lasso_selection)
  print(hat_params)
  
  
  # Visualisation of selection proportions
  sharp_selection_prop_plot_filename <- paste0("/rds/general/user/jc7524/home/TDSII/sharp_selection_prop_cluster_",clusterID,".png")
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
  print(selprop_stable)
  protein_stable <- names(selprop_stable)
  X_refit_cluster <- as.matrix(X_refit[,protein_stable])
  Y_refit_cluster <- as.numeric(ifelse(train_refit$cluster == 0, 1, 0))
  protein_assoc_cluster <- glm(Y_refit_cluster ~.,family=binomial(link = 'logit'), data = as.data.frame(cbind(X_refit_cluster, Y_refit_cluster)))
  summary(protein_assoc_cluster)
  
  
  
  # Predict goodness of model using test dataset
  predicted_test <- predict(protein_assoc_cluster, newdata = as.data.frame(X_test), type = "response")
  confusionMatrix(data =as.factor(ifelse(predicted_test>0.5, 1, 0)), reference = Y_test)
  
  roc_cluster_plot_filename <- paste0("/rds/general/user/jc7524/home/TDSII/roc_cluster_",clusterID,".png")
  png(filename = roc_cluster_plot_filename, width = 800, height = 800)
  par(pty="s", oma = c(1, 1, 8, 1))
  roc_cluster <- roc(Y_test~predicted_test, auc = TRUE)
  plot(roc_cluster, asp = 1)
  mtext(paste("ROC for Proteins Predicting Cluster", clusterID, "Membership"), side = 3, line = 2, cex = 2, outer = TRUE)
  mtext(sprintf("AUC = %.3f", auc(roc_cluster)), side = 3, line = 0.5, cex = 1.5, outer = TRUE)
  dev.off()
}



# Initialize a list to store selected proteins per cluster
selected_proteins_list <- list()

for (clusterID in unique(test$cluster)) {
  cat("Extracting LASSO-selected proteins for Cluster", clusterID, "...\n")
  
  # Get selection proportions from LASSO
  selprop <- SelectionProportions(lasso_selection)
  
  # Get stability threshold from sharp
  hat_params <- Argmax(lasso_selection)
  
  # Select proteins above the stability threshold
  selected_proteins <- names(selprop[selprop >= hat_params[2]])  # Proteins with stability above the threshold
  
  # Store the selected proteins in a list
  selected_proteins_list[[paste("Cluster", clusterID)]] <- selected_proteins
  
  cat("Selected Proteins for Cluster", clusterID, ":\n")
  print(selected_proteins)
}



###################### Pathway Analysis 
library(clusterProfiler)
library(org.Hs.eg.db)
library(enrichplot)
library(DOSE)

# Function to perform pathway analysis
perform_pathway_analysis <- function(selected_proteins) {
  # Convert gene symbols to Entrez IDs
  deg_entrez_ids <- bitr(selected_proteins, fromType = "SYMBOL", toType = "ENTREZID", OrgDb = org.Hs.eg.db)
  
  # Print genes that couldn't be mapped
  failed_genes <- setdiff(selected_proteins, deg_entrez_ids$SYMBOL)
  print(paste("Genes not mapped to Entrez IDs:", paste(failed_genes, collapse = ", ")))
  
  # Perform KEGG pathway enrichment analysis
  enrich_result <- enrichKEGG(deg_entrez_ids$ENTREZID, organism = 'hsa', pvalueCutoff = 0.05)
  
  return(enrich_result)
}

# Initialize a list to store pathway results
pathway_results_list <- list()

# Perform pathway analysis for each cluster
for (cluster_num in unique(test$cluster)) {
  cat("Performing pathway analysis for Cluster", cluster_num, "...\n")
  
  # Get selected proteins for this cluster
  selected_proteins <- selected_proteins_list[[paste("Cluster", cluster_num)]]
  
  # Perform pathway enrichment analysis
  enrich_result <- perform_pathway_analysis(selected_proteins)
  
  # Store results
  pathway_results_list[[paste("Cluster", cluster_num)]] <- enrich_result
}


dotplot(pathway_results_list[["Cluster 0"]], title = 'Cluster 0')
dotplot(pathway_results_list[["Cluster 1"]], title = 'Cluster 1')
dotplot(pathway_results_list[["Cluster 2"]], title = 'Cluster 2')
dotplot(pathway_results_list[["Cluster 3"]], title = 'Cluster 3')


