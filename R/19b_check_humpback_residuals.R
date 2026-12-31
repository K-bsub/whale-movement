# Check the residuals of the three versions of the model on the humpback whales, as in R/06c_check_residuals.R.
# In a good model, residuals that follow each other are not similar.
# The check is slow for long tracks. For this reason, only track parts with 20 to 200 locations are used.
# Input:  data/processed/humpback_suitable_locations.csv
# Output: data/processed/humpback_residual_checks.csv
# Run from the project folder: source("R/19b_check_humpback_residuals.R")

library(readr)
source("R/model_functions.R")

locations <- read_csv("data/processed/humpback_suitable_locations.csv", show_col_types = FALSE,
                      col_types = cols(whale_id = "c", argos_class = "c"))
# The thin tracks have a similar number of locations each day as the blue whale tracks (R/19_model_humpback.R)
tracks <- list("all locations" = to_model_data(locations), "thin" = to_model_data(thin(locations, 16)))

checks <- bind_rows(lapply(names(tracks), function(name) {
  track_parts <- Filter(function(d) nrow(d) >= 20 && nrow(d) <= 200, split(tracks[[name]], tracks[[name]]$id))
  jobs <- list()
  for (version in versions) {
    for (d in track_parts) jobs[[length(jobs) + 1]] <- list(d = d, version = version, residuals = TRUE)
  }
  bind_rows(lapply(fit_many(jobs), `[[`, "checks")) |> mutate(tracks = name)
}))
write_csv(checks, "data/processed/humpback_residual_checks.csv")

checks |>
  filter(usable, !is.na(residual_x), !is.na(residual_y)) |>
  mutate(ok = abs(residual_x) < residual_limit & abs(residual_y) < residual_limit) |>
  group_by(tracks, version = factor(version, versions)) |>
  summarise(parts = n(), residuals_ok = sum(ok), percent = round(100 * mean(ok)),
            middle_x = round(median(residual_x), 2), middle_y = round(median(residual_y), 2), .groups = "drop") |>
  as.data.frame() |>
  print()
