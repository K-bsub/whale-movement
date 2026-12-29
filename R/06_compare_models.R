# Compare three versions of the movement model on all suitable blue whale track parts.
# This script does not compare feeding with migration. We choose the version before that step.
# How we choose:
#   1. The version gives a usable result for most track parts.
#   2. The residuals (the errors that remain) are not similar to each other in most track parts (R/06c_check_residuals.R).
#   3. The version finds the correct behavior in simulated tracks (R/06b_simulate_tracks.R).
# Input:  data/processed/blue_suitable_locations.csv
# Output: data/processed/blue_model_checks.csv, data/processed/blue_model_estimates.csv
# Run from the project folder: source("R/06_compare_models.R")   (about 2 minutes)

library(readr)
source("R/model_functions.R")

model_data <- to_model_data(read_csv("data/processed/blue_suitable_locations.csv", show_col_types = FALSE))
track_parts <- split(model_data, model_data$id)

jobs <- list()
for (version in versions) {
  for (d in track_parts) jobs[[length(jobs) + 1]] <- list(d = d, version = version)
}
results <- fit_many(jobs)

checks <- bind_rows(lapply(results, `[[`, "checks"))
estimates <- bind_rows(lapply(results, `[[`, "estimates"))
write_csv(checks, "data/processed/blue_model_checks.csv")
write_csv(estimates, "data/processed/blue_model_estimates.csv")

for (minimum in c(10, 20, 30)) {
  cat("\nTrack parts with", minimum, "or more locations\n")
  checks |>
    filter(locations >= minimum) |>
    group_by(version = factor(version, versions)) |>
    summarise(parts = n(), usable = sum(usable), usable_percent = round(100 * usable / parts)) |>
    as.data.frame() |>
    print()
}

# AICc: a lower value is a better fit. Use only parts that have a value for all three versions.
cat("\nHow often each version has the lowest AICc (20 or more locations)\n")
checks |>
  filter(locations >= 20, !is.na(aicc)) |>
  group_by(id) |>
  filter(n() == length(versions)) |>
  slice_min(aicc, n = 1, with_ties = FALSE) |>
  ungroup() |>
  count(version) |>
  as.data.frame() |>
  print()
