# OLINK: Impute values below LOD
BiocManager::install("pcaMethods")
install.packages("imputeLCMD", repos = "https://cran.rstudio.com/")

library(imputeLCMD)

proteins = readRDS("../Data/Proteins_nd_filtered.rds")

imp = impute.QRILC(proteins, tune.sigma = 1)
proteins_imp = imp[[1]]

saveRDS(proteins_imp, "../Data/Proteins_nd_imputed.rds")