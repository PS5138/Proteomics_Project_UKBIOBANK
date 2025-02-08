rm(list=ls())

args <- commandArgs(trailingOnly = TRUE)
if (length(args) == 2) {
  input_dir <- args[1]
  print(paste("Data directory:", input_dir))
  output_dir <- args[2]
  print(paste("Output directory:", output_dir))
} else {
  stop(paste0("Invalid number of arguments provided (", length(args),
              ", expected 2). Please specify input and output directories."))
}

# inputs
setwd(input_dir)

ukb_extracted <- readRDS("ukb_extracted.rds")
final_dataset <- read.csv("final_dataset.csv")

# process data
print(paste("ukb_extracted:", dim(ukb_extracted)))
#print(colnames(ukb_extracted))

print(paste("final_dataset:", dim(final_dataset)))
#print(colnames(final_dataset))

# outputs
file_connector <- file(file.path(output_dir, "test_output.txt"))
writeLines(c("testing output dir", "Hello", "World"), file_connector)
close(file_connector)

# exit
print("done")
