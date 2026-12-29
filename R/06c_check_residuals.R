# Check the residuals of the three versions of the model.
# A residual is the difference between a real location and the location that the model expects.
# In a good model, residuals that follow each other are not similar.
# This check is slow for long tracks. So we use a random sample of 60 track parts with 20 to 100 locations.
# Output: data/processed/blue_residual_checks.csv
# Run from the project folder: source("R/06c_check_residuals.R")   (about 2 minutes)

library(readr)
source("R/model_functions.R")
set.seed(2027)

model_data <- to_model_data(read_csv("data/processed/blue_suitable_locations.csv", show_col_types = FALSE))
track_parts <- Filter(function(d) nrow(d) >= 20 && nrow(d) <= 100, split(model_data, model_data$id))
cat("Track parts with 20 to 100 locations:", length(track_parts), "\n")
track_parts <- sample(track_parts, min(60, length(track_parts)))

jobs <- list()
for (version in versions) {
  for (d in track_parts) jobs[[length(jobs) + 1]] <- list(d = d, version = version, residuals = TRUE)
}
checks <- bind_rows(lapply(fit_many(jobs), `[[`, "checks"))
write_csv(checks, "data/processed/blue_residual_checks.csv")

checks |>
  filter(usable, !is.na(residual_x), !is.na(residual_y)) |>
  mutate(ok = abs(residual_x) < residual_limit & abs(residual_y) < residual_limit) |>
  group_by(version = factor(version, versions)) |>
  summarise(parts = n(), residuals_ok = sum(ok), percent = round(100 * mean(ok)),
            middle_x = round(median(residual_x), 2), middle_y = round(median(residual_y), 2)) |>
  as.data.frame() |>
  print()
