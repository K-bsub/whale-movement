# Clean the tracks of the pygmy blue whales (2009-2016) and the southern right whales (2009-2014) near Australia.
# Input:  data/raw/pygmy_blue_australia/, data/raw/pygmy_blue_south_australia/, data/raw/southern_right_australia/
# Output: data/processed/pygmy_blue_whales.csv, data/processed/southern_right_whales.csv
# Run from the project folder: source("R/21_clean_pygmy_and_right.R")

source("R/clean_functions.R")

# Speed limits in km/h (docs/pygmy_and_right_whales.md)
max_speed_kmh <- c(pygmy = 15, right = 10)

# The authors marked some locations with their own filter ("filt"). All locations are read,
# so that the same cleaning rules are used for all datasets.
pygmy <- read_csv("data/raw/pygmy_blue_australia/locations.csv", show_col_types = FALSE) |>
  transmute(region = "West Australia", species = "Balaenoptera musculus brevicauda", whale_id = as.character(ptt),
            time = as.POSIXct(gmt, format = "%d/%m/%Y %H:%M", tz = "UTC"),
            lon = longitude, lat = latitude, argos_class = class, source = "argos", visible = TRUE)

# This file is the result of a model. It also has the measured locations in the table "data", and only these are used.
# The authors split tracks with long gaps into parts (for example 123227A and 123227B). The parts are put together again.
pygmy_south <- readRDS("data/raw/pygmy_blue_south_australia/bw_3h_ssm.RDS")$data |>
  transmute(region = "South Australia", species = "Balaenoptera musculus brevicauda", whale_id = sub("[A-Z]+$", "", id),
            time = date, lon, lat, argos_class = lc, source = "argos", visible = TRUE)
pygmy <- bind_rows(pygmy, pygmy_south)

# This file has two date formats
places <- c(NZ = "Auckland Islands", SA = "Head of Bight", TAS = "Tasmania")
right <- read_tsv("data/raw/southern_right_australia/locations.txt", show_col_types = FALSE,
                  col_types = cols(PTT = "c", Datetime = "c", Longitude = "d", Latitude = "d", Quality = "c", Location = "c")) |>
  transmute(region = unname(places[Location]), species = "Eubalaena australis", whale_id = PTT,
            time = coalesce(as.POSIXct(Datetime, format = "%Y-%m-%d %H:%M:%S", tz = "UTC"),
                            as.POSIXct(Datetime, format = "%d/%m/%Y %H:%M", tz = "UTC")),
            lon = Longitude, lat = Latitude, argos_class = Quality, source = "argos", visible = TRUE)
stopifnot(!anyNA(pygmy$time), !anyNA(right$time), !anyNA(right$region))

# The highest speed between two good locations (class 2 or 3) that are 1 to 12 hours apart
highest_speed <- function(raw) {
  good <- raw |>
    filter(argos_class %in% c("2", "3")) |>
    distinct(whale_id, time, .keep_all = TRUE) |>
    arrange(whale_id, time) |>
    group_by(whale_id) |>
    mutate(hours = as.numeric(difftime(time, lag(time), units = "hours")),
           h = sin((lat - lag(lat)) * pi / 360)^2 +
             cos(lat * pi / 180) * cos(lag(lat) * pi / 180) * sin((lon - lag(lon)) * pi / 360)^2,
           speed = 2 * 6371 * asin(sqrt(h)) / hours) |>
    ungroup() |>
    filter(hours >= 1, hours <= 12)
  cat("Steps between good locations:", nrow(good), " highest speed:", round(max(good$speed), 1), "km/h\n")
}

clean_species <- function(raw, limits, chosen, file) {
  highest_speed(raw)
  results <- lapply(limits, function(limit) clean_tracks(raw, tagging = NULL, limit))
  cat("Locations left for each speed limit (km/h):\n")
  print(cbind(limit = limits, left = sapply(results, function(r) nrow(r$data))))
  result <- results[[which(limits == chosen)]]
  print(result$steps)
  write_csv(result$data, file)
  summarise_tracks(result$data)
  cat("Whales with a track part that is long enough for the model:", n_distinct(suitable_parts(result$data)$whale_id), "\n")
}

cat("\n---- Pygmy blue whales ----\n")
clean_species(pygmy, c(7.2, 10, 12, 15, 20), max_speed_kmh[["pygmy"]], "data/processed/pygmy_blue_whales.csv")
cat("\n---- Southern right whales ----\n")
clean_species(right, c(5.5, 8, 10, 12, 15), max_speed_kmh[["right"]], "data/processed/southern_right_whales.csv")
