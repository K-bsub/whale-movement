# Download the open datasets listed in data/datasets.csv.
# No Movebank account is necessary. Files that are already correct are skipped.
# Run from the project folder: source("R/01_download.R")

library(readr)

base_url <- "https://datarepository.movebank.org/server/api/core/bitstreams"
files <- read_csv("data/datasets.csv", show_col_types = FALSE)

for (i in seq_len(nrow(files))) {
  folder <- file.path("data/raw", files$dataset[i])
  path <- file.path(folder, files$file[i])
  dir.create(folder, recursive = TRUE, showWarnings = FALSE)

  if (file.exists(path) && unname(tools::md5sum(path)) == files$md5[i]) {
    message("Already correct: ", path)
    next
  }

  download.file(paste(base_url, files$uuid[i], "content", sep = "/"),
                path, mode = "wb", quiet = TRUE)

  # The checksum shows that the file is complete and has not changed
  if (unname(tools::md5sum(path)) != files$md5[i]) {
    stop("Checksum is not correct: ", path)
  }
  message("Downloaded: ", path)
}
