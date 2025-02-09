args <- commandArgs(trailingOnly = TRUE)
path <- args[1]
print(path)
setwd(path)

library(renv)

### first use 
renv::init()
# renv/library: project library containing packages currently used 
# renv.lock: lockfile of package metadata for reinstalling on new machines
# .Rprofile: run automatically every time you start R in this project, used by renv to configure R session to use project library
# must commit renv.lock, .Rprofile, renv/settings.json and renv/activate.R 

install.packages("lme4", )

renv::snapshot()
# updates lockfile with metadata about the currently-used packages in the project library

library(lme4)
print(packageVersion("lme4"))
print(packageDescription("lme4"))

library(tidyverse)
print(packageVersion("tidyverse"))
print(packageDescription("tidyverse"))

library(Matrix)
print(packageVersion("Matrix"))
print(packageDescription("Matrix"))

renv::deactivate()
# deactivate renv, remove the renv auto-loader from the project .Rprofile
# renv::deactivate(clean = TRUE) # to completely remove renv from project, need to start from renv::init() in the future




# ### subsequent uses
# renv::activate() # re-activate renv

# renv::restore()
# # reproduce environment (install same package versions) from lockfile metadata
