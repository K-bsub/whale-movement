# Functions that the cleaning scripts share. You do not run this file directly.

library(dplyr)
library(readr)
library(sf)

# Read the raw blue whale file, and remove owner outliers, class Z and duplicates.
# The result has the attribute "steps" with the number of rows after each step.
read_blue <- function(path = "data/raw/blue_ne_pacific/locations.csv") {
  locations <- read_csv(path, show_col_types = FALSE) |>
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

  # Remove the locations that the data owners marked as outliers
  locations <- filter(locations, visible) |> select(-visible)
  steps["Owner outliers removed"] <- nrow(locations)

  # Remove Argos class Z (the location calculation failed)
  locations <- filter(locations, is.na(argos_class) | argos_class != "Z")
  steps["Class Z removed"] <- nrow(locations)

  # Keep one location for each whale and time
  locations <- locations |>
    arrange(whale_id, time) |>
    distinct(whale_id, time, .keep_all = TRUE)
  steps["Duplicate times removed"] <- nrow(locations)

  attr(locations, "steps") <- steps
  locations
}

# Speed between each pair of locations that follow each other
speed_kmh <- function(d) {
  p <- st_as_sf(d, coords = c("lon", "lat"), crs = 4326)
  n <- nrow(d)
  km <- as.numeric(st_distance(p[-n, ], p[-1, ], by_element = TRUE)) / 1000
  km / as.numeric(difftime(d$time[-1], d$time[-n], units = "hours"))
}

# Speed filter for one whale: remove the worst location, calculate again, repeat.
# A location is bad if the speed to it AND from it are both too high.
# The first and last locations have only one speed, so that one decides.
# The tagging position is known, so it is never removed.
filter_speed <- function(d, max_speed_kmh) {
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

# Speed filter for all whales
filter_speed_all <- function(locations, max_speed_kmh) {
  locations |>
    group_split(whale_id) |>
    lapply(filter_speed, max_speed_kmh = max_speed_kmh) |>
    bind_rows()
}
