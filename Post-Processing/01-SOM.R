rm(list=ls())
library(dplyr)
library(factoextra)
library(NbClust)
library(kohonen)
library(cluster)

# Load the data
data <- read.csv("/rds/general/project/hda_24-25/live/TDS/Group12/Data/final_dataset.csv")
ids <- data$X
data <- t(data[, -1])
data.sc <- read.csv("/rds/general/project/hda_24-25/live/TDS/Group12/Data/final_dataset_scaled.csv")
data.sc <- as.matrix(data.sc)

## Assess data clustering tendency
res.dist <- get_dist(data.sc, stand = TRUE, method = "spearman")

## SOM Model
set.seed(0710001)
som.model <- som(data.sc, grid=somgrid(xdim=11, ydim=11, topo="hexagonal"), rlen=100, alpha=c(0.05,0.01), keep.data = TRUE)

## Identify optimal number of clusters to cut
fviz_nbclust(as.data.frame(som.model$codes), kmeans, method = "wss") + 
  geom_vline(xintercept = 4, linetype = 2) + 
  labs(subtitle = "Elbow method")

## Cut clusters
codes <- as.data.frame(som.model$codes)
hc <- cutree(hclust(dist(codes), method="ward.D2"), 4)

## Plot
plot(som.model, type="mapping", shape="straight", cex=1.5, bgcol=c("plum4","darkolivegreen4", "cornflowerblue","gold3")[hc], border="white")
add.cluster.boundaries(som.model, hc)

# Silhouette Scores
dist_matrix <- dist(data.sc, method = "euclidean")
sil <- silhouette(cluster_assignments, dist_matrix)
fviz_silhouette(sil)

## Define the color mapping for clusters
cluster_colors <- c("plum4", "darkolivegreen4", "cornflowerblue", "gold3")

## Save the SOM model to an RDS file
saveRDS(som.model, "/rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/Results/som_model_100.rds")

# Print number of samples x cluster + Save Stratified Clusters
cluster_samples_list <- list()
for (i in 1:4) {
  cluster_nodes <- which(hc == i)
  cluster_samples <- which(som.model$unit.classif %in% cluster_nodes)
  cluster_samples_list[[paste("Cluster", i)]] <- cluster_samples
  cat("Number of samples in Cluster", i, ":", length(cluster_samples), "\n")
  
  # Extract data for each cluster
  cluster_data <- data[, cluster_samples]
  cluster_data <- t(cluster_data)
  
  # Get the IDs for the samples in the cluster
  cluster_ids <- ids[cluster_samples]
  
  # Create a data frame with IDs and the cluster data
  cluster_data_with_ids <- data.frame(ID = cluster_ids, cluster_data)
  
  # Set row names and remove the ID column from the data frame
  rownames(cluster_data_with_ids) <- cluster_data_with_ids$ID
  cluster_data_with_ids <- cluster_data_with_ids[, -1]
  
  # Write the data for the cluster to a CSV file
  cluster_filename <- paste0("/rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/Results/cluster_", i, "_data.csv")
  write.csv(cluster_data_with_ids, cluster_filename, row.names = TRUE)
}

# Save cluster assignments
cluster_assignments <- som.model$unit.classif
cluster_numbers <- as.factor(cluster_assignments)
cluster_data <- data.frame(ID = ids, Cluster = cluster_numbers)
write.csv(cluster_data, "/rds/general/user/amr24/projects/hda_24-25/live/TDS/Group12/Results/cluster_assignments.csv", row.names = FALSE)
