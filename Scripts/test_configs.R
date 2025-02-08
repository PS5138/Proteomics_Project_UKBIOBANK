rm(list=ls())

args <- commandArgs(trailingOnly = TRUE)
if (length(args) == 2) {
  data_dir <- args[1]
  print(paste("Data directory:", data_dir))
  output_dir <- args[2]
  print(paste("Output directory:", output_dir))
} else {
  stop(paste0("Invalid number of arguments provided (", length(args),
              ", expected 2). Please specify input and output directories."))
}

# load data
setwd(data_dir)
ukb_extracted <- readRDS("ukb_extracted.rds")

# process data
print(paste("ukb_extracted:", dim(ukb_extracted)))

# save outputs
output_filepath <- file.path(output_dir, "test_output.txt")
file_connector <- file(output_filepath)
writeLines(c("testing output dir!", "Hello", "World"), file_connector)
close(file_connector)
