# Clean the humpback whale tracks from east Australia (2008-2011).
# Input:  data/raw/humpback_east_australia/
# Output: data/processed/humpback_whales.csv
# Run from the project folder: source("R/17_clean_humpback.R")

source("R/clean_functions.R")

max_speed_kmh <- 12  # Garrigue et al. (2015) used this limit for humpback whales of the South Pacific

# read_dataset() removes the 13,311 locations that the authors estimated with a model
raw <- read_dataset("humpback_east_australia", "East Australia", "argos")

# The highest speed between two good locations (class 2 or 3) that are 1 to 12 hours apart.
# The errors of these locations are small, so the speed is near the real speed.
good <- raw |>
  filter(visible, argos_class %in% c("2", "3")) |>
  arrange(whale_id, time) |>
  group_by(whale_id) |>
  mutate(hours = as.numeric(difftime(time, lag(time), units = "hours")),
         km = as.numeric(st_distance(
           st_as_sf(pick(lon, lat), coords = c("lon", "lat"), crs = 4326),
           st_as_sf(data.frame(lon = lag(lon, default = lon[1]), lat = lag(lat, default = lat[1])), coords = c("lon", "lat"), crs = 4326),
           by_element = TRUE)) / 1000) |>
  ungroup() |>
  filter(hours >= 1, hours <= 12)
cat("Steps between good locations:", nrow(good), " highest speed:", round(max(good$km / good$hours), 1), "km/h\n")

# The file gives only the date of the tagging and no time, so the tagging positions are not used
limits <- c(8, 10, 12, 15, 18, 20, 36)
results <- lapply(limits, function(limit) clean_tracks(raw, tagging = NULL, limit))
cat("Locations left for each speed limit (km/h):\n")
print(cbind(limit = limits, left = sapply(results, function(r) nrow(r$data))))

result <- results[[which(limits == max_speed_kmh)]]
print(result$steps)
write_csv(result$data, "data/processed/humpback_whales.csv")
summarise_tracks(result$data)
