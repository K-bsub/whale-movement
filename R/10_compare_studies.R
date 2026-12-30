# Calculate numbers from our data that we can compare with published blue whale studies.
# Explanation: docs/published_studies.md
# Input:  data/processed/blue_move_persistence.csv, data/raw/blue_ne_pacific/reference.csv
# Output: tables in the console
# Run from the project folder: source("R/10_compare_studies.R")

library(dplyr)
library(readr)
library(sf)
source("R/area_functions.R")

e <- read_csv("data/processed/blue_move_persistence.csv", show_col_types = FALSE) |>
  filter(locations >= 20) |>
  mutate(month = as.integer(format(date, "%m"))) |>
  add_area(rule)
km <- st_as_sf(e, coords = c("lon", "lat"), crs = 4326) |>
  st_transform("+proj=laea +lat_0=30 +lon_0=-120 +datum=WGS84 +units=km") |>
  st_coordinates()
e$x <- km[, 1]
e$y <- km[, 2]

# Distance for each day from one location for each day, as in the published studies
e <- e |>
  arrange(whale_id, id, date) |>
  group_by(id) |>
  mutate(km_day = sqrt((x - lag(x, 2))^2 + (y - lag(y, 2))^2)) |>
  ungroup()
compared <- read_csv("data/processed/blue_comparison_whales.csv", show_col_types = FALSE)$whale_id |> unique()

cat("\n1. Whales in our comparison, by tagging year\n")
year <- as.integer(substr(compared, 1, 4))
print(table(year))
cat("Tagged 1994 to 2007 (years of Bailey et al. 2009):", sum(year <= 2007),
    "\nTagged 1998 to 2008 (years that Irvine et al. 2025 also used):", sum(year >= 1998), "\n")

cat("\n2. Distance for each day (km), all whales\n")
e |>
  filter(!is.na(km_day)) |>
  group_by(area) |>
  summarise(whales = n_distinct(whale_id), mean = round(mean(km_day), 1), middle = round(median(km_day), 1)) |>
  as.data.frame() |>
  print()
# The study area and months of Palacios et al. (2019): west coast of the USA, July to November, 1998 to 2008
usa <- filter(e, lat >= 32, lat <= 49, month %in% 7:11, as.integer(format(date, "%Y")) >= 1998, !is.na(km_day))
cat("North of 32 degrees, July to November, from 1998:", n_distinct(usa$whale_id), "whales, mean",
    round(mean(usa$km_day), 1), "km, middle", round(median(usa$km_day), 1), "km\n")

cat("\n3. Distance for each day (km) when move persistence is low or high\n")
e |>
  filter(!is.na(km_day)) |>
  mutate(third = cut(g, quantile(g, 0:3 / 3), labels = c("lowest third", "middle third", "highest third"), include.lowest = TRUE)) |>
  group_by(third) |>
  summarise(mean = round(mean(km_day), 1), middle = round(median(km_day), 1)) |>
  as.data.frame() |>
  print()

cat("\n4. Move persistence by latitude on the Pacific side, 22 to 49 degrees north (one mean for each whale)\n")
bands <- e |>
  filter(!in_gulf(lon, lat), lat >= 22, lat < 49) |>
  mutate(band = cut(lat, c(22, 25, 28, 32, 35, 40, 49), right = FALSE))
bands |>
  group_by(band, whale_id) |>
  summarise(g = mean(g), n = n(), .groups = "drop") |>
  filter(n >= 6) |>
  group_by(band) |>
  summarise(whales = n(), g = round(mean(g), 2)) |>
  as.data.frame() |>
  print()

cat("\n5. The same for October to December only (southward migration)\n")
bands |>
  filter(month %in% 10:12) |>
  group_by(band, whale_id) |>
  summarise(g = mean(g), n = n(), .groups = "drop") |>
  filter(n >= 6) |>
  group_by(band) |>
  summarise(whales = n(), g = round(mean(g), 2)) |>
  as.data.frame() |>
  print()
