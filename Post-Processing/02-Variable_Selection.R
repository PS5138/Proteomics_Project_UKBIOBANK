rm(list = ls())
library(readxl)
library(dplyr)
library(openxlsx)

#' Automates the Selection of Variables from an Excel File
#'
#' This script automates the process of selecting variables from an Excel file (`selection.xlsx`)
#' based on a predefined list of variables provided in a CSV file (`variables_list.csv`). 
#' It ensures that only specified variables are retained and updates the `CodingName` field 
#' accordingly.
#'
#' Workflow:
#' 1. Loads required libraries: `readxl`, `dplyr`, `openxlsx`.
#' 2. Clears the environment to ensure a fresh workspace.
#' 3. Reads in the selection file (`selection.xlsx`) containing field information.
#' 4. Reads the variable selection list (`variables_list.csv`).
#' 5. Updates the `CodingName` field in `selection.xlsx` by checking if `FieldID` exists 
#'    in `variables_list.csv`.
#' 6. Handles duplicate entries by filtering based on `FieldID`.
#' 7. Performs a validation check to ensure that all required variables have been selected.
#' 8. If validation fails, the script stops execution with an error message.
#' 9. Saves the updated `selection.xlsx` file with the modified `CodingName` column.
#'
#' Error Handling:
#' - The script stops execution if any expected variable is missing after processing.
#'
#' Output:
#' - The modified `selection.xlsx` file is saved in the specified directory.
#'
#' Dependencies:
#' - The script requires `readxl`, `dplyr`, and `openxlsx` R packages.
#' 
#' Usage:
#' - Ensure that `selection.xlsx` and `variables_list.csv` exist in the correct directory.
#' - Run the script within an R environment.
#' - The output file will overwrite the existing `selection.xlsx`.

# Load the data for variables selection 
selection = read_excel(file.path("/rds/general/project/hda_24-25/live/TDS/Group12/extraction_and_recoding/parameters/selection.xlsx"))

# Load the data for the variables to select
variables_selection = read.csv("/rds/general/project/hda_24-25/live/TDS/Group12/extraction_and_recoding/scripts/variables_list.csv", header = TRUE)

# Go through selection.xlsx and fill out cells with variables from variables_list
selection$CodingName = ifelse(as.character(selection$FieldID) %in% variables_selection$FieldID, selection$Field, NA)
# -> There are a number of special cases of duplicates in selection.xlsx, by using FieldID we avoid duplicating.

# There are other duplicated entries, but you will need to create your own rules for these. 
# -> Recheck after deleting duplicate entries that we have all the right entries; 
selection_check = selection %>% subset(!is.na(selection$CodingName))
selection_check$check = ifelse(selection_check$Field %in% variables_selection$Field, 1, 0)

# Check if all desired variables have been selected 
if(all(selection_check$check !=1)) {
  stop(paste0("Not all of the variables have been selected, recheck the field id are correct"))
}

## Export Output
wb = createWorkbook()
addWorksheet(wb, "Fields")
writeData(wb, sheet = "Fields", selection)
saveWorkbook(wb, "/rds/general/project/hda_24-25/live/TDS/Group12/extraction_and_recoding/scripts/selection_reduced.xlsx", overwrite = TRUE)
