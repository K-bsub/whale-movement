# Run the model on the sperm whales. This only describes the movement. There is no comparison of areas.
# The version, the time step and the minimum of 20 locations are the same as for the other species (docs/model_choice.md).
# Input:  data/processed/sperm_whales.csv
# Output: data/processed/sperm_model_checks.csv, data/processed/sperm_model_estimates.csv
# Run from the project folder: source("R/26_model_sperm.R")

source("R/clean_functions.R")
source("R/model_functions.R")
source("R/model_version.R")

sperm <- read_csv("data/processed/sperm_whales.csv", show_col_types = FALSE,
                  col_types = cols(whale_id = "c", argos_class = "c"))
parts <- to_model_data(suitable_parts(sperm))
fits <- fit_many(lapply(split(parts, parts$id), function(d) list(d = d, version = chosen_version)))
checks <- bind_rows(lapply(fits, `[[`, "checks"))
estimates <- bind_rows(lapply(fits, `[[`, "estimates")) |>
  filter(id %in% checks$id[checks$usable]) |>
  mutate(whale_id = sub("_part.*", "", id))
write_csv(select(checks, -starts_with("residual")), "data/processed/sperm_model_checks.csv")
write_csv(estimates, "data/processed/sperm_model_estimates.csv")

cat("\nSperm whales:", n_distinct(sperm$whale_id), " track parts:", nrow(checks), " usable:", sum(checks$usable),
    " middle error:", round(median(checks$error, na.rm = TRUE), 2), "\n")
whales <- estimates |>
  left_join(distinct(sperm, whale_id, region), by = "whale_id") |>
  group_by(region, whale_id) |>
  summarise(g = mean(g), .groups = "drop")
cat("\nMove persistence of each whale\n")
print(as.data.frame(whales), digits = 2)
cat("\nAll whales: mean", round(mean(whales$g), 2), " from", round(min(whales$g), 2), "to", round(max(whales$g), 2), "\n")
print(as.data.frame(summarise(group_by(whales, region), whales = n(), g = mean(g))), digits = 2)
