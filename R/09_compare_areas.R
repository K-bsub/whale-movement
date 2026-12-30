# Main question for the blue whales: how much does their movement change
# between the feeding area and the migration area?
# Method: docs/method_choice.md. One value for each whale and area, then each whale is compared with itself.
# Input:  data/processed/blue_suitable_locations.csv, blue_model_checks.csv, blue_model_estimates.csv
# Output: data/processed/blue_comparison.csv, data/processed/blue_comparison_whales.csv,
#         figures/blue_comparison.png
# Run from the project folder: source("R/09_compare_areas.R")

library(dplyr)
library(readr)
library(sf)
library(ggplot2)
source("R/font.R")
source("R/area_functions.R")
source("R/comparison_functions.R")

min_area_days <- 5  # a whale needs this number of days in each area

locations <- read_csv("data/processed/blue_suitable_locations.csv", show_col_types = FALSE) |>
  mutate(id = paste(whale_id, part, sep = "_part"), day = as.Date(time), month = as.integer(format(time, "%m")))
checks <- read_csv("data/processed/blue_model_checks.csv", show_col_types = FALSE)
estimates <- read_csv("data/processed/blue_model_estimates.csv", show_col_types = FALSE) |>
  mutate(whale_id = sub("_part.*", "", id), month = as.integer(format(date, "%m")))
km <- st_as_sf(estimates, coords = c("lon", "lat"), crs = 4326) |>
  st_transform("+proj=laea +lat_0=30 +lon_0=-120 +datum=WGS84 +units=km") |>
  st_coordinates()
estimates$x <- km[, 1]
estimates$y <- km[, 2]

# Get the estimates of the whales with enough days in both areas
select_whales <- function(version = "rw, two steps", minimum = 20, move_lat = 0, move_month = 0) {
  usable <- checks$id[checks$version == version & checks$usable & checks$locations >= minimum]
  whales <- add_area(filter(locations, id %in% usable), rule, move_lat, move_month) |>
    group_by(whale_id) |>
    summarise(feeding = n_distinct(day[area == "Feeding"]), migration = n_distinct(day[area == "Migration"])) |>
    filter(feeding >= min_area_days, migration >= min_area_days)
  estimates[estimates$version == version & estimates$id %in% usable & estimates$whale_id %in% whales$whale_id, ] |>
    add_area(rule, move_lat, move_month) |>
    add_simple_measures(12)
}

main <- select_whales()
tests <- list(
  "Main result" = list(),
  "Minimum of 10 locations" = list(minimum = 10),
  "Minimum of 30 locations" = list(minimum = 30),
  "Correlated random walk" = list(version = "crw, two steps"),
  "One-step model" = list(version = "mp, one step"),
  "Limits 5 degrees north" = list(move_lat = 5),
  "Limits 5 degrees south" = list(move_lat = -5),
  "Months 1 month earlier" = list(move_month = -1),
  "Months 1 month later" = list(move_month = 1)
)
comparison <- bind_rows(lapply(names(tests), function(name) {
  e <- do.call(select_whales, tests[[name]])
  bind_rows(
    cbind(measure = "move persistence", paired(e, "g")),
    cbind(measure = "straightness", paired(e, "straightness")),
    cbind(measure = "distance (km for each day)", paired(e, "distance"))
  ) |>
    mutate(test = name)
})) |>
  select(test, measure, whales, difference, low, high, p)
write_csv(comparison, "data/processed/blue_comparison.csv")
cat("\nFeeding minus migration\n")
comparison |>
  mutate(across(c(difference, low, high), \(v) signif(v, 2)), p = signif(p, 2)) |>
  as.data.frame() |>
  print()

# One value for each whale and area
by_whale <- main |>
  filter(area != "Not used") |>
  group_by(whale_id, area) |>
  summarise(g = mean(g), straightness = mean(straightness, na.rm = TRUE), distance = mean(distance, na.rm = TRUE),
            days = n_distinct(as.Date(date)), .groups = "drop")
write_csv(by_whale, "data/processed/blue_comparison_whales.csv")
cat("\nMean of all whales\n")
by_whale |>
  group_by(area) |>
  summarise(whales = n(), g = mean(g), straightness = mean(straightness), distance = mean(distance)) |>
  as.data.frame() |>
  print(digits = 3)
wide <- by_whale |>
  group_by(whale_id) |>
  summarise(change = g[area == "Migration"] - g[area == "Feeding"])
cat("\nWhales with a higher move persistence in the migration area:", sum(wide$change > 0), "of", nrow(wide), "\n")
