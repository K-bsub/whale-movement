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

# Three datasets are on the website of the Australian Antarctic Data Centre.
# The download page asks for an email address, so these files are downloaded by hand.
by_hand <- read_csv("data/datasets_by_hand.csv", show_col_types = FALSE)

for (i in seq_len(nrow(by_hand))) {
  path <- file.path("data/raw", by_hand$dataset[i], by_hand$file[i])
  if (!file.exists(path)) {
    message("Download this file by hand: ", by_hand$page[i],
            "\n  Unzip it and save ", by_hand$original_name[i], " as ", path)
  } else if (unname(tools::md5sum(path)) != by_hand$md5[i]) {
    stop("Checksum is not correct: ", path)
  } else {
    message("Already correct: ", path)
  }
}
