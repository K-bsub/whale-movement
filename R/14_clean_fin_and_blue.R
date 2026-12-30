# Clean the fin whale tracks (Gulf of California 2001), the blue and fin whale tracks
# from California (2014-2015) and the Antarctic blue whale tracks (2013).
# Then count the new California blue whales that have both feeding and migration in one track.
# Input:  data/raw/fin_gulf_california/, california_2014_gps/, california_2014_argos/, blue_antarctic/
# Output: data/processed/fin_and_blue_whales.csv
# Run from the project folder: source("R/14_clean_fin_and_blue.R")

source("R/clean_functions.R")
source("R/area_functions.R")

# Speed limits. Each species has its own limit (docs/fin_and_blue_whales.md).
max_speed_blue <- 15  # Irvine et al. (2025)
max_speed_fin <- 25   # the highest measured speed is 23 km/h (Clark et al. 2019)

raw <- bind_rows(
  read_dataset("fin_gulf_california", "Gulf of California", "argos"),
  read_dataset("california_2014_gps", "California", "gps"),
  read_dataset("california_2014_argos", "California", "argos"),
  read_dataset("blue_antarctic", "Antarctic", "argos")
)
# The fin whales of the Gulf of California did not leave the Gulf (Jimenez-Lopez et al. 2019).
# A location to the west of the middle of Baja California is wrong, because a whale cannot cross the land.
west <- raw$region == "Gulf of California" & !in_gulf(raw$lon, raw$lat)
cat("Fin whale locations west of the Gulf of California:", sum(west), "\n")
raw <- raw[!west, ]

tagging <- bind_rows(
  read_tagging("fin_gulf_california", "Gulf of California"),
  read_tagging("california_2014_gps", "California"),
  read_tagging("california_2014_argos", "California"),
  read_tagging("blue_antarctic", "Antarctic")
)

# Clean one species with several speed limits, and return the data of the chosen limit
clean_species <- function(name, max_speed_kmh, limits = c(10, 15, 20, 25, 28)) {
  results <- lapply(limits, function(limit) {
    clean_tracks(filter(raw, species == name), filter(tagging, species == name), limit)
  })
  cat("\n", name, "- locations left for each speed limit (km/h):\n")
  last_step <- lapply(results, function(r) r$steps[nrow(r$steps), , drop = FALSE])
  print(cbind(limit = limits, do.call(rbind, last_step)), row.names = FALSE)
  result <- results[[which(limits == max_speed_kmh)]]
  print(result$steps)
  result$data
}
clean <- bind_rows(
  clean_species("Balaenoptera physalus", max_speed_fin),
  clean_species("Balaenoptera musculus", max_speed_blue)
)
write_csv(clean, "data/processed/fin_and_blue_whales.csv")
summarise_tracks(clean)

# The area rule is the same as for the other blue whales (docs/area_rule.md)
cat("\nDays in each area, California blue whales 2014-2015\n")
clean |>
  filter(region == "California", species == "Balaenoptera musculus") |>
  mutate(month = as.integer(format(time, "%m"))) |>
  add_area(rule) |>
  group_by(whale_id) |>
  summarise(feeding_days = n_distinct(as.Date(time)[area == "Feeding"]),
            migration_days = n_distinct(as.Date(time)[area == "Migration"]),
            furthest_south = round(min(lat), 1), last_day = as.Date(max(time))) |>
  as.data.frame() |>
  print()
