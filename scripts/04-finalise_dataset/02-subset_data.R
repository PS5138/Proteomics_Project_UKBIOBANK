# save subset of datas for included sample

sample_eids <- readRDS(file.path(data_dir, paste0("sample_eids_", INCIDENCE_YEAR_THRESHOLD, "years.rds")))

# TODO prepare final covars data frame for sample
# extracted <- readRDS(file.path(ext_rec_output_dir, "ukb_extracted.rds"))
# saveRDS(extracted[sample_eids,], file.path(data_dir, paste0("extracted_", INCIDENCE_YEAR_THRESHOLD, "years.rds")))
# recoded <- readRDS(file.path(ext_rec_output_dir, "ukb_recoded.rds"))
# saveRDS(recoded[sample_eids,], file.path(data_dir, paste0("recoded_", INCIDENCE_YEAR_THRESHOLD, "years.rds")))
# aggregated <- readRDS(file.path(ext_rec_output_dir, "ukb_aggregated.rds"))
# saveRDS(aggregated[sample_eids,], file.path(data_dir, paste0("aggregated_", INCIDENCE_YEAR_THRESHOLD, "years.rds")))
# comorbs <- readRDS(file.path(ext_rec_output_dir, "comorbidities_full_ukb.rds"))
# saveRDS(comorbs[sample_eids,], paste0("comorbidities_", INCIDENCE_YEAR_THRESHOLD, "years.rds"))

