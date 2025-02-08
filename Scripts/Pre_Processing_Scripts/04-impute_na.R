# OLINK: Impute missing values (no QC information)
#options(repos = c(CRAN = "https://cloud.r-project.org/"))
#
## Check if BiocManager is installed and install if not
#if (!require("BiocManager", quietly = TRUE)) {
#  install.packages("BiocManager")
#}
#
## Downgrade Bioconductor to version 3.13
#BiocManager::install(version = "3.13", ask = FALSE)
#
## After downgrading, ensure the Bioconductor repositories are set correctly
#options(repos = c(
#  CRAN = "https://cloud.r-project.org/",
#  Bioc = "https://bioconductor.org/packages/3.13/bioc"
#))
#
## Install the impute package from Bioconductor
#BiocManager::install("impute")
library(impute)
proteins = readRDS("../Data/Proteins_denoised.rds")

imp = impute.knn(as.matrix(proteins),k = 10, rowmax = 0.5, colmax = 0.5, maxp = 1500, rng.seed=362436069)
proteins_imp = imp$data

saveRDS(proteins_imp, "../Data/Proteins_na_imputed.rds")