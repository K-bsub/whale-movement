# Clean the 143 blue whale tracks (NE Pacific, 1993-2008).
# Input:  data/raw/blue_ne_pacific/locations.csv
# Output: data/processed/blue_ne_pacific.csv
# Run from the project folder: source("R/02_clean_blue.R")

source("R/clean_functions.R")

max_speed_kmh <- 20  # a location is removed if it needs a higher speed than this

locations <- read_blue()
steps <- attr(locations, "steps")

clean <- filter_speed_all(locations, max_speed_kmh)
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
