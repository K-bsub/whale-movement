# Save the estimates of the version that we chose (docs/model_choice.md).
# Input:  data/processed/blue_model_checks.csv, data/processed/blue_model_estimates.csv
# Output: data/processed/blue_move_persistence.csv
# Run from the project folder: source("R/07_final_estimates.R")

library(dplyr)
library(readr)

chosen_version <- "rw, two steps"
minimum_locations <- 20  # our choice. We repeat the comparison of areas with 10 and 30.

usable_parts <- read_csv("data/processed/blue_model_checks.csv", show_col_types = FALSE) |>
  filter(version == chosen_version, usable)

# The file has all usable parts. The column "locations" lets us use a different minimum later.
estimates <- read_csv("data/processed/blue_model_estimates.csv", show_col_types = FALSE) |>
  inner_join(select(usable_parts, id, version, locations), by = c("id", "version")) |>
  mutate(whale_id = sub("_part.*", "", id)) |>
  select(whale_id, id, locations, date, lon, lat, x.se, y.se, g, g.se)
write_csv(estimates, "data/processed/blue_move_persistence.csv")

main <- filter(estimates, locations >= minimum_locations)
cat("Whales:", n_distinct(main$whale_id), "\n")
cat("Track parts:", n_distinct(main$id), "\n")
cat("Estimated locations:", nrow(main), "\n")
cat("Middle location error (km):", round(median(main$x.se, na.rm = TRUE), 1), "\n")
cat("Middle move persistence:", round(median(main$g), 2), "\n")
