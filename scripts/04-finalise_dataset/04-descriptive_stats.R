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

setwd(data_dir)
ckd_status <- readRDS("ckd_status_5years.rds")
recoded <- readRDS("recoded_5years.rds")

library(table1)
table1::table1(~ ., ckd_status)
table1::table1(~ sex.0.0 + yob.0.0 + ethnicity.0.0 + household_income.0.0 + smoking_status.0.0 + alcohol_freq.0.0 + diabetes.0.0, recoded)

library(ggplot2)
ggplot(sample, aes(x=recr_year)) + geom_bar()
ggplot(sample, aes(x=death_year)) + geom_bar()
ggplot(sample, aes(x=esrd_year, fill=esrd_source)) + geom_bar() 
ggplot(sample, aes(x=ckd_year, fill=ckd_source)) + geom_bar() + xlim(c(2006,2015))
ggplot(sample, aes(x=ckd_self_reported_year)) + geom_bar(fill = "cornflowerblue") + xlim(c(2006, 2022)) + theme(legend.position="none") 
ggplot(sample, aes(x=ckd_hes_year)) + geom_bar(fill = "tomato") + xlim(c(2006, 2022)) + theme(legend.position="none")


# TODO save plots