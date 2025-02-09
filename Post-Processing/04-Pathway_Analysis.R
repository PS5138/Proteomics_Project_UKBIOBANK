rm(list=ls())

#if (!requireNamespace("BiocManager", quietly = TRUE))
#  install.packages("BiocManager")
#BiocManager::install("org.Hs.eg.db")
#BiocManager::install("clusterProfiler")

library('clusterProfiler')
library(org.Hs.eg.db)
library(enrichplot)

human <- search_kegg_organism('hsa', by='kegg_code')

# Load the data
data <- read.csv("Data/cluster_4_data.csv")
rownames(data) <- data$X
data <- data[, -1]
#data(geneList, package="DOSE")

## How many genes have we got before filtering?
gene_all <- names(data)
length(gene_all)

## Only keep the genes with |log2FC| > 2
gene <- names(data)[abs(data) > 2]   # Almost none of them have are >2.
length(gene)

gene_all <- gsub("HLA.DRA", "HLA-DRA", gene_all)
gene_all <- gsub("HLA.E", "HLA-E", gene_all)
gene_all <- gsub("NTproBNP", "NPPB", gene_all)
gene_all <- gsub("WARS", "WARS1", gene_all)
gene_all <- gsub("TDGF1", "CRIPTO3", gene_all)
gene_all <- gsub("CERT", "CERT1", gene_all)
gene_all <- gsub("DDX58", "RIGI", gene_all)

# Map to Entrez IDs
gene_entrez <- bitr(gene_all, fromType = "SYMBOL", toType = "ENTREZID", OrgDb = org.Hs.eg.db)
(failed_genes <- setdiff(gene_all, gene_entrez$SYMBOL)) # Genes that were unable to be mapped.
# -> "CKMT1A_CKMT1B"  "DEFA1_DEFA1B"   "DEFB4A_DEFB4B"  "EBI3_IL27"      "FUT3_FUT5"      "IL12A_IL12B"    "LGALS7_LGALS7B" "MICB_MICA"

# Note:
## HLA.DRA: Renamed to HLA-DRA
## HLA.E: Renamed to HLA-E
## NTproBNP: Renamed to NPPB

# Use Entrez IDs for pathway enrichment
pa_res_ora <- enrichKEGG(gene = gene_entrez$ENTREZID, organism = 'hsa', pvalueCutoff = 0.05)
head(pa_res_ora)

# Barplot for the pathways identified by ORA
barplot(pa_res_ora, showCategory=7) + ggtitle("Barplot for ORA")

# GSEA
pa_res_gsea <- gseKEGG(geneList = gene_all, organism = 'hsa', minGSSize = 20, pvalueCutoff = 0.05, verbose = FALSE) # Requires a decreasing list.
head(pa_res_gsea)

# Barplot for the pathways identified by GSEA
dotplot(pa_res_gsea, showCategory=30) + ggtitle("Dotplot for GSEA")
