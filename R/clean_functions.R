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

# Speed filter for one whale. It keeps the largest set of locations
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

# Speed filter for all whales
filter_path_all <- function(locations, max_speed_kmh, tolerance_km = 5) {
  if (nrow(locations) == 0) return(locations)
  locations |>
    arrange(whale_id, time) |>
    group_split(whale_id) |>
    lapply(filter_path, max_speed_kmh = max_speed_kmh, tolerance_km = tolerance_km) |>
    bind_rows()
}

# ---- Datasets with GPS or Argos locations from other studies ----

# Read the locations of one dataset. "region" is the name of the place.
# Some files also have locations that the authors estimated with a model. They are not used.
read_dataset <- function(folder, region, source) {
  read_csv(file.path("data/raw", folder, "locations.csv"), show_col_types = FALSE, guess_max = 1e5) |>
    filter(if ("modelled" %in% names(pick(everything()))) is.na(modelled) else TRUE) |>
    transmute(
      region = region, species = `individual-taxon-canonical-name`,
      whale_id = as.character(`individual-local-identifier`),
      time = timestamp, lon = `location-long`, lat = `location-lat`,
      argos_class = if ("argos:lc" %in% names(pick(everything()))) `argos:lc` else NA_character_,
      source = source, visible
    )
}

# Read the places where the tags of one dataset were attached
read_tagging <- function(folder, region) {
  read_csv(file.path("data/raw", folder, "reference.csv"), show_col_types = FALSE) |>
    transmute(region = region, species = `animal-taxon`, whale_id = as.character(`animal-id`),
              time = `deploy-on-date`, lon = `deploy-on-longitude`, lat = `deploy-on-latitude`,
              argos_class = NA_character_, source = "tagging position", visible = TRUE) |>
    filter(!is.na(lon), !is.na(lat))
}

# Clean the locations and put GPS and Argos together in one track for each whale.
# The result has the clean data and the number of locations of each region after each step.
clean_tracks <- function(raw, tagging, max_speed_kmh, argos_gap_hours = 3) {
  regions <- unique(raw$region)
  count <- function(d) c(table(factor(d$region[d$source != "tagging position"], regions)))
  steps <- list("All locations" = count(raw))
  d <- filter(raw, visible, !is.na(lon), !is.na(lat))
  steps[["Owner outliers and empty rows removed"]] <- count(d)
  d <- filter(d, is.na(argos_class) | argos_class != "Z")
  steps[["Class Z removed"]] <- count(d)

  # At the same time, GPS comes before Argos, and a better Argos class comes first.
  # A whale without locations gets no tagging position.
  if (!is.null(tagging)) tagging <- filter(tagging, whale_id %in% raw$whale_id)
  d <- bind_rows(tagging, d) |>
    arrange(whale_id, time, match(source, c("tagging position", "gps", "argos")),
            match(argos_class, c("3", "2", "1", "0", "A", "B"))) |>
    distinct(whale_id, time, .keep_all = TRUE)
  steps[["Duplicate times removed"]] <- count(d)

  # Clean the GPS locations first. GPS errors are small, so only GPS steps shorter than 1 km are always possible.
  gps <- filter_path_all(filter(d, source != "argos"), max_speed_kmh, tolerance_km = 1)
  argos <- filter(d, source == "argos")
  steps[["GPS speed filter"]] <- count(gps) + count(argos)

  # Use an Argos location only if no GPS location is near in time
  gps_times <- split(as.numeric(gps$time[gps$source == "gps"]), gps$whale_id[gps$source == "gps"])
  near_gps <- mapply(function(whale, t) any(abs(gps_times[[whale]] - t) < argos_gap_hours * 3600),
                     argos$whale_id, as.numeric(argos$time))
  d <- bind_rows(gps, argos[!as.logical(near_gps), ])
  steps[["Argos near GPS removed"]] <- count(d)

  d <- filter_path_all(d, max_speed_kmh)
  steps[["Speed filter for all locations"]] <- count(d)
  list(data = select(d, -visible), steps = do.call(rbind, steps))
}

# Show the number of whales, locations and days
summarise_tracks <- function(d) {
  tracks <- d |>
    group_by(region, species, whale_id) |>
    summarise(locations = sum(source != "tagging position"), argos = sum(source == "argos"),
              start = as.Date(min(time)), end = as.Date(max(time)),
              days = as.numeric(difftime(max(time), min(time), units = "days")),
              longest_gap = max(as.numeric(diff(time), units = "days")), .groups = "drop")
  print(as.data.frame(mutate(tracks, across(c(days, longest_gap), \(x) round(x, 1)))))
  tracks |>
    group_by(region, species) |>
    summarise(whales = n(), locations = sum(locations), median_days = round(median(days), 1),
              longest_days = round(max(days), 1), over_6_days = sum(days > 6), .groups = "drop") |>
    as.data.frame() |>
    print()
}

# Split each track where a gap is longer than max_gap_days, and keep the parts that are long enough for the model
suitable_parts <- function(d, max_gap_days = 3, min_part_days = 6, min_locations = 20) {
  d |>
    arrange(whale_id, time) |>
    group_by(whale_id) |>
    mutate(part = cumsum(coalesce(as.numeric(difftime(time, lag(time), units = "days")) > max_gap_days, FALSE)) + 1) |>
    group_by(whale_id, part) |>
    filter(n() >= min_locations, as.numeric(difftime(max(time), min(time), units = "days")) > min_part_days) |>
    ungroup()
}
