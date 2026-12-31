# Functions that calculate simple measures of a track. You do not run this file directly.

suppressPackageStartupMessages(library(dplyr))

min_days <- 5       # a whale needs this number of measured days
max_hours <- 3      # a location must be this near to the start of a day

distance_km <- function(lon1, lat1, lon2, lat2) {
  p <- pi / 180
  h <- sin((lat2 - lat1) * p / 2)^2 + cos(lat1 * p) * cos(lat2 * p) * sin((lon2 - lon1) * p / 2)^2
  2 * 6371 * asin(pmin(1, sqrt(h)))
}

# A day starts at the time of the first location. The distance of a day is the straight line
# between the locations nearest to its start and its end. It is scaled to exactly 24 hours.
measure_whale <- function(x) {
  t <- as.numeric(x$time) / 86400
  starts <- seq(t[1], max(t), by = 1)
  nearest <- sapply(starts, function(s) which.min(abs(t - s)))
  near <- abs(t[nearest] - starts) <= max_hours / 24
  a <- nearest[-length(nearest)]
  b <- nearest[-1]
  ok <- near[-length(near)] & near[-1]
  km <- distance_km(x$lon[a], x$lat[a], x$lon[b], x$lat[b]) / (t[b] - t[a])
  data.frame(whale_id = x$whale_id[1], track_days = max(t) - min(t), measured_days = sum(ok),
             km_each_day = mean(km[ok]), farthest_km = max(distance_km(x$lon[1], x$lat[1], x$lon, x$lat)))
}
measure_all <- function(d) {
  d <- arrange(d, whale_id, time)
  bind_rows(lapply(split(d, d$whale_id), measure_whale))
}

# Number the whales of one species in the order of their first day.
# The interactive maps and the chart of the pygmy blue whales use the same numbers.
number_whales <- function(d) {
  d |>
    group_by(whale_id) |>
    summarise(first_day = as.Date(min(time)), .groups = "drop") |>
    arrange(first_day, whale_id) |>
    mutate(number = row_number())
}
