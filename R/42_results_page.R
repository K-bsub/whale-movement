# Make the data file of the interactive map on the More Results page.
# Input:  data/processed/stops.csv (script 38) and the clean tracks in data/processed/
# Output: website/map/stops.json, a table in the console
# Run from the project folder: source("R/42_results_page.R")

library(dplyr)
library(readr)
library(jsonlite)
source("R/colors.R")
source("R/measure_functions.R")

files <- c("Blue" = "blue_ne_pacific", "Humpback" = "humpback_whales", "Pygmy blue" = "pygmy_blue_whales")
land <- c("Blue" = "blue", "Humpback" = "humpback", "Pygmy blue" = "pygmy")
all_stops <- read_csv("data/processed/stops.csv", show_col_types = FALSE, col_types = cols(whale_id = "c"))

# The whales have the same numbers as on the other maps of the website
make_species <- function(name) {
  tracks <- read_csv(file.path("data/processed", paste0(files[[name]], ".csv")), show_col_types = FALSE,
                     col_types = cols(whale_id = "c", argos_class = "c")) |>
    arrange(whale_id, time)
  stops <- filter(all_stops, group == name) |>
    left_join(number_whales(tracks), by = "whale_id") |>
    arrange(desc(days), start)
  stopifnot(nrow(stops) > 0, !anyNA(stops$number), stops$days >= 3)
  list(name = name, land = land[[name]], color = species_colors[[name]],
       stops = transmute(stops, whale = number, start = format(start), end = format(end), days,
                         # Longitudes go from 0 to 360, as in the land files
                         lat = round(lat, 2), lon = round(ifelse(lon < 0, lon + 360, lon), 2)))
}
species <- lapply(names(files), make_species)
write_json(species, "website/map/stops.json", auto_unbox = TRUE, digits = NA)
for (s in species) cat(s$name, "- stops:", nrow(s$stops), " whales:", n_distinct(s$stops$whale), " longest (days):", max(s$stops$days),
                       " latitude:", range(s$stops$lat), "\n")
