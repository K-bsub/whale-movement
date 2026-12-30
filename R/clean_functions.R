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

# A stricter speed filter for one whale. Two wrong locations next to each other can pass filter_speed(),
# because the speed between them is low. This function keeps the largest set of locations
# in which no step is faster than the limit.
# Steps shorter than "tolerance_km" are always possible, because locations have errors of this size.
# Better locations have a higher weight, so the function keeps them if there is a choice.
filter_path <- function(d, max_speed_kmh, tolerance_km = 5) {
  n <- nrow(d)
  if (n < 2) return(d)
  weight <- case_when(d$source %in% c("gps", "tagging position") ~ 5, d$argos_class %in% c("1", "2", "3") ~ 1.2,
                      d$argos_class %in% c("0", "A") ~ 1.1, TRUE ~ 1)
  lon <- d$lon * pi / 180
  lat <- d$lat * pi / 180
  hours <- as.numeric(d$time) / 3600
  best <- weight      # the highest total weight of a path that ends at each location
  previous <- rep(NA_integer_, n)
  for (i in 2:n) {
    j <- seq_len(i - 1)
    h <- sin((lat[i] - lat[j]) / 2)^2 + cos(lat[i]) * cos(lat[j]) * sin((lon[i] - lon[j]) / 2)^2
    km <- 2 * 6371 * asin(pmin(1, sqrt(h)))
    possible <- which(km <= tolerance_km | km <= max_speed_kmh * (hours[i] - hours[j]))
    if (length(possible) > 0) {
      k <- possible[which.max(best[possible])]
      best[i] <- best[k] + weight[i]
      previous[i] <- k
    }
  }
  keep <- which.max(best)
  while (!is.na(previous[keep[1]])) keep <- c(previous[keep[1]], keep)
  d[keep, ]
}

filter_path_all <- function(locations, max_speed_kmh, tolerance_km = 5) {
  locations |>
    arrange(whale_id, time) |>
    group_split(whale_id) |>
    lapply(filter_path, max_speed_kmh = max_speed_kmh, tolerance_km = tolerance_km) |>
    bind_rows()
}
