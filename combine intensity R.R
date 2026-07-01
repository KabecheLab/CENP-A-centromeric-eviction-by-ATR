library(dplyr)
library(tidyr)

parent_dir <- getwd()
folders <- list.dirs(path = parent_dir, recursive = FALSE)

extract_columns_craqplus <- function(file) {
  df <- read.csv(file)
  df$NucNumber <- as.numeric(sub(".*nucleus(\\d+):.*", "\\1", df$Label))
  df <- df |> arrange(NucNumber)
  df$Nuc <- with(rle(df$NucNumber != dplyr::lag(df$NucNumber, default = df$NucNumber[1])), 
                 rep(seq_along(lengths), lengths))
  df <- df |> select(IntDen)
  return(df)
}

data_list_craqplus <- list()

# Process all _craqplus.csv files
for (folder in folders) {
  folder_name <- basename(folder)
  craqplus_csv_files <- list.files(path = folder, pattern = "_craqplus\\.csv$", full.names = TRUE)
  
  if (length(craqplus_csv_files) > 0) {
    df_list <- lapply(craqplus_csv_files, extract_columns_craqplus)
    combined_df <- bind_rows(df_list, .id = NULL)
    data_list_craqplus[[folder_name]] <- combined_df
  }
}

# Find the max number of values among all conditions
max_len <- max(sapply(data_list_craqplus, nrow))

# Pad each data frame with NA to make all the same length
padded_list <- lapply(data_list_craqplus, function(df) {
  len <- nrow(df)
  if (len < max_len) {
    pad_rows <- data.frame(IntDen = rep(NA, max_len - len))
    df <- rbind(df, pad_rows)
  }
  return(df)
})

# Combine all into a single wide-format data frame
craqplus_wide <- bind_cols(padded_list)

# Rename columns to include folder names
names(craqplus_wide) <- paste0(names(padded_list), "_IntDen")

# Write to CSV
output_name_craqplus <- file.path(parent_dir, "craqplus.csv")
write_success_craqplus <- tryCatch({
  write.csv(craqplus_wide, output_name_craqplus, row.names = FALSE)
  TRUE
}, error = function(e) {
  message("Failed to write craqplus wide-format CSV: ", e$message)
  FALSE
})

# Ask to delete files if write succeeded
if (isTRUE(write_success_craqplus)) {
  delete_files <- utils::askYesNo("Wide-format craqplus combine successful. Delete individual _craqplus.csv files?")
  if (isTRUE(delete_files)) {
    all_csv_files <- unlist(lapply(folders, function(folder) {
      list.files(path = folder, pattern = "_craqplus\\.csv$", full.names = TRUE)
    }))
    lapply(all_csv_files, file.remove)
    message("Individual _craqplus.csv files have been deleted.")
  } else {
    message("Individual _craqplus.csv files have NOT been deleted.")
  }
} else {
  message("Craqplus data was not successfully written. Files were not deleted.")
}
