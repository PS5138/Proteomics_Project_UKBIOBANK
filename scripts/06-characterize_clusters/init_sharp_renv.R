args <- commandArgs(trailingOnly = TRUE)
path <- args[1]
print(path)
setwd(path)

library(renv)

### first use - initialise renv
renv::init()
# renv/library: project library containing packages currently used 
# renv.lock: lockfile of package metadata for reinstalling on new machines
# .Rprofile: run automatically every time you start R in this project, used by renv to configure R session to use project library
# must commit renv.lock, .Rprofile, renv/settings.json and renv/activate.R 

#library(BiocManager)
#BiocManager::install("mixOmics")

install.packages(c("sharp"), repos = "https://cran.rstudio.com/") #, dependencies=TRUE)
install.packages(c("dplyr", "caret", "pROC"), repos = "https://cran.rstudio.com/", dependencies=TRUE)

renv::snapshot()
# updates lockfile with metadata about the currently-used packages in the project library

library(sharp)
print(packageVersion("sharp"))
print(packageDescription("sharp"))

renv::deactivate()
# deactivate renv, remove the renv auto-loader from the project .Rprofile

# renv::deactivate(clean = TRUE) # to completely remove renv from project, need to start from renv::init() in the future

