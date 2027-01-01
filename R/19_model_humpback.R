# Run the model on the humpback whales and check that it fits.
# This script does not compare feeding with migration.
# The version, the time step and the minimum of 20 locations are the same as for the blue whales (docs/model_choice.md).
# The humpback tags sent many more locations each day than the blue whale tags. For this reason, the model also runs
# on "thin" tracks, which have a similar number of locations each day as the blue whale tracks.
# The main result uses the thin tracks (docs/humpback_result.md).
# Input:  data/processed/humpback_suitable_locations.csv, blue_suitable_locations.csv
# Output: data/processed/humpback_model_checks.csv, data/processed/humpback_model_estimates.csv
# Run from the project folder: source("R/19_model_humpback.R")

library(readr)
source("R/model_functions.R")

source("R/model_version.R")
read_locations <- function(file) {
  read_csv(file, show_col_types = FALSE, col_types = cols(whale_id = "c", argos_class = "c"))
}
humpback <- read_locations("data/processed/humpback_suitable_locations.csv")
blue <- read_locations("data/processed/blue_suitable_locations.csv")

per_day <- function(d) {
  d |>
    group_by(whale_id, part) |>
    summarise(rate = n() / as.numeric(difftime(max(time), min(time), units = "days")), .groups = "drop") |>
    pull(rate) |>
    median()
}
thin_hours <- round(24 / per_day(blue))
humpback_thin <- thin(humpback, thin_hours) |>
  group_by(whale_id, part) |>
  filter(n() >= 20) |>
  ungroup()
cat("Middle number of locations each day. Blue whales:", round(per_day(blue), 1),
    " humpback whales:", round(per_day(humpback), 1),
    " thin humpback tracks:", round(per_day(humpback_thin), 1), "(one location every", thin_hours, "hours)\n")

parts <- function(d) {
  d <- to_model_data(d)
  split(d, d$id)
}
jobs <- list()
for (version in versions) for (d in parts(humpback)) jobs[[length(jobs) + 1]] <- list(d = d, version = version)
results <- fit_many(jobs)
thin_jobs <- list()
for (version in versions) for (d in parts(humpback_thin)) thin_jobs[[length(thin_jobs) + 1]] <- list(d = d, version = version)
thin_results <- fit_many(thin_jobs)

collect <- function(item) {
  bind_rows(
    mutate(bind_rows(lapply(results, `[[`, item)), tracks = "all locations"),
    mutate(bind_rows(lapply(thin_results, `[[`, item)), tracks = "thin")
  )
}
checks <- collect("checks")
write_csv(select(checks, -starts_with("residual")), "data/processed/humpback_model_checks.csv")
write_csv(collect("estimates"), "data/processed/humpback_model_estimates.csv")

cat("\nUsable track parts\n")
checks |>
  group_by(tracks, version) |>
  summarise(parts = n(), usable = sum(usable), usable_percent = round(100 * usable / parts),
            middle_error = round(median(error, na.rm = TRUE), 2), .groups = "drop") |>
  as.data.frame() |>
  print()
cat("\nParts with no usable result\n")
print(as.data.frame(select(filter(checks, !usable), tracks, id, version, locations, error)))

cat("\nHow often each version has the lowest AICc\n")
checks |>
  filter(tracks == "all locations", !is.na(aicc)) |>
  group_by(id) |>
  filter(n() == length(versions)) |>
  slice_min(aicc, n = 1, with_ties = FALSE) |>
  ungroup() |>
  count(version) |>
  as.data.frame() |>
  print()
