library(dplyr)
library(tidyr)

parent_dir <- getwd()
folders <- list.dirs(path = parent_dir, recursive = FALSE)

extract_columns_r <- function(file) {
  df <- read.csv(file)
  df$Rtotal <- suppressWarnings(as.numeric(df$Rtotal))
  return(df$Rtotal)
}

data_list_r <- list()

for (folder in folders) {
  folder_name <- basename(folder)
  
  r_csv_files <- list.files(path = folder, pattern = "_r\\.csv$", full.names = TRUE)
  if (length(r_csv_files) > 0) {
    r_values <- unlist(lapply(r_csv_files, extract_columns_r))
    data_list_r[[folder_name]] <- r_values
  }
}

max_len <- max(sapply(data_list_r, length))

data_padded <- lapply(data_list_r, function(x) {
  length(x) <- max_len
  return(x)
})

colocalization_r_wide <- as.data.frame(data_padded)

output_name_r <- file.path(parent_dir, "colocalization.csv")
write_success_r <- tryCatch({
  write.csv(colocalization_r_wide, output_name_r, row.names = FALSE)
  TRUE
}, error = function(e) {
  message("Failed to write colocalization CSV: ", e$message)
  FALSE
})

if (isTRUE(write_success_r)) {
  delete_files <- utils::askYesNo("Wide-format colocalization combine successful. Delete individual _r.csv files?")
  if (isTRUE(delete_files)) {
    all_csv_files <- unlist(lapply(folders, function(folder) {
      list.files(path = folder, pattern = "_r\\.csv$", full.names = TRUE)
    }))
    lapply(all_csv_files, file.remove)
    message("Individual _r.csv files have been deleted.")
  } else {
    message("Individual _r.csv files have NOT been deleted.")
  }
} else {
  message("Error: Colocalization data was not successfully written.")
}
