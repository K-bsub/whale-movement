# Clean the 143 blue whale tracks (NE Pacific, 1993-2008).
# Input:  data/raw/blue_ne_pacific/locations.csv
# Output: data/processed/blue_ne_pacific.csv
# Run from the project folder: source("R/02_clean_blue.R")

library(dplyr)
library(readr)
library(sf)

max_speed_kmh <- 20  # a location is removed if it needs a higher speed than this

raw <- read_csv("data/raw/blue_ne_pacific/locations.csv", show_col_types = FALSE)

locations <- raw |>
  transmute(
    whale_id = `individual-local-identifier`,
    time = timestamp,
    lon = `location-long`,
    lat = `location-lat`,
    argos_class = `argos:lc`,
    # Each whale has one "gps" row: the place where the tag was attached
    source = if_else(`sensor-type` == "gps", "tagging position", "argos"),
    visible
  )

steps <- c("All rows" = nrow(locations))

# 1. Remove the locations that the data owners marked as outliers
locations <- filter(locations, visible) |> select(-visible)
steps["Owner outliers removed"] <- nrow(locations)

# 2. Remove Argos class Z (the location calculation failed)
locations <- filter(locations, is.na(argos_class) | argos_class != "Z")
steps["Class Z removed"] <- nrow(locations)

# 3. Keep one location for each whale and time
locations <- locations |>
  arrange(whale_id, time) |>
  distinct(whale_id, time, .keep_all = TRUE)
steps["Duplicate times removed"] <- nrow(locations)

# 4. Speed filter: remove the worst location, calculate again, and repeat.
#    A location is bad if the speed to it AND from it are both too high.
#    The first and last locations have only one speed, so that one decides.
#    The tagging position is known, so it is never removed.
speed_kmh <- function(d) {
  p <- st_as_sf(d, coords = c("lon", "lat"), crs = 4326)
  n <- nrow(d)
  km <- as.numeric(st_distance(p[-n, ], p[-1, ], by_element = TRUE)) / 1000
  km / as.numeric(difftime(d$time[-1], d$time[-n], units = "hours"))
}

filter_speed <- function(d) {
  while (nrow(d) > 2) {
    v <- speed_kmh(d)
    lowest <- pmin(c(Inf, v), c(v, Inf))
    lowest[d$source == "tagging position"] <- 0
    worst <- which.max(lowest)
    if (lowest[worst] <= max_speed_kmh) break
    d <- d[-worst, ]
  }
  d
}

clean <- locations |>
  group_split(whale_id) |>
  lapply(filter_speed) |>
  bind_rows()
steps["Speed filter"] <- nrow(clean)

dir.create("data/processed", recursive = TRUE, showWarnings = FALSE)
write_csv(clean, "data/processed/blue_ne_pacific.csv")

tracks <- clean |>
  group_by(whale_id) |>
  summarise(n = n(), days = as.numeric(difftime(max(time), min(time), units = "days")))

print(data.frame(rows_left = steps))
cat("Whales:", nrow(tracks),
    "\nMedian locations per whale:", median(tracks$n),
    "\nMedian track length (days):", round(median(tracks$days), 1),
    "\nTracks longer than 90 days:", sum(tracks$days > 90),
    "\nWhales with fewer than 10 locations:", sum(tracks$n < 10), "\n")
