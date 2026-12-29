# Find the tracks that are suitable for the model, and count the whales that have
# both feeding and migration in one track.
# The areas use only place and month. They do not use the movement of the whale.
# Input:  data/processed/blue_ne_pacific.csv
# Output: data/processed/blue_track_parts.csv, figures/blue_areas.png, tables in the console
# Run from the project folder: source("R/04_tracks_and_areas.R")

library(dplyr)
library(readr)
library(sf)
library(ggplot2)
library(rnaturalearth)

max_gap_days  <- 3   # split a track where the gap is longer than this (Irvine et al. 2025)
min_part_days <- 6   # keep the parts that are longer than this (Irvine et al. 2025)
min_locations <- 10  # keep the parts with this number of locations or more (our rule)
min_area_days <- 5   # a whale needs this number of days in each area (our rule)

# Two rules for the areas. Both use the Pacific side only.
rules <- list(
  "Rule A" = list(feed_south = 22, feed_months = 8:11,
                  mig_south = -90, mig_north = 90, mig_months = c(12, 1, 2)),
  "Rule B" = list(feed_south = 32, feed_months = 7:10,
                  mig_south = 23, mig_north = 32, mig_months = 10:12)
)

# ---- Track parts ----

locations <- read_csv("data/processed/blue_ne_pacific.csv", show_col_types = FALSE) |>
  arrange(whale_id, time) |>
  group_by(whale_id) |>
  mutate(
    gap_days = as.numeric(difftime(time, lag(time), units = "days")),
    part = cumsum(coalesce(gap_days > max_gap_days, FALSE)) + 1
  ) |>
  group_by(whale_id, part) |>
  mutate(
    part_days = as.numeric(difftime(max(time), min(time), units = "days")),
    part_locations = n(),
    suitable = part_days > min_part_days & part_locations >= min_locations
  ) |>
  ungroup() |>
  mutate(month = as.integer(format(time, "%m")), day = as.Date(time))

parts <- locations |>
  group_by(whale_id, part) |>
  summarise(start = min(time), end = max(time), days = round(first(part_days), 1),
            locations = n(), suitable = first(suitable), .groups = "drop")
write_csv(parts, "data/processed/blue_track_parts.csv")

whales <- locations |>
  group_by(whale_id) |>
  summarise(days = as.numeric(difftime(max(time), min(time), units = "days")),
            longest_gap = max(c(0, gap_days), na.rm = TRUE))

cat("Whales:", nrow(whales),
    "\nMedian track length (days):", round(median(whales$days), 1),
    "\nWhales with a gap longer than", max_gap_days, "days:", sum(whales$longest_gap > max_gap_days),
    "\nTrack parts after the split:", nrow(parts),
    "\nSuitable parts:", sum(parts$suitable),
    "\nWhales with a suitable part:", n_distinct(parts$whale_id[parts$suitable]),
    "\nLocations in suitable parts:", sum(locations$suitable), "of", nrow(locations), "\n")

# ---- Areas ----

# The Gulf of California is east of a line along the middle of the Baja California peninsula
peninsula <- data.frame(
  lat = c(22.9, 24.2, 25.5, 27, 28.5, 30, 31.5, 32.5),
  lon = c(-109.9, -110.9, -111.6, -112.7, -113.5, -114.6, -115.2, -115.5)
)
in_gulf <- function(lon, lat) {
  lat > 22.9 & lat < 32.5 & lon > approx(peninsula$lat, peninsula$lon, lat, rule = 2)$y
}
# The Costa Rica Dome and the water near it
in_dome <- function(lon, lat) lat < 15 & lon > -105

# Move the months of a rule. Example: month 12 plus 1 is month 1.
move_months <- function(months, by) (months + by - 1) %% 12 + 1

add_area <- function(d, rule, move_lat = 0, move_month = 0) {
  pacific <- !in_gulf(d$lon, d$lat) & !in_dome(d$lon, d$lat)
  feeding <- pacific & d$lat >= rule$feed_south + move_lat &
    d$month %in% move_months(rule$feed_months, move_month)
  # The north limit of migration moves with the south limit of feeding
  migration <- pacific & d$lat >= rule$mig_south & d$lat < rule$mig_north + move_lat &
    d$month %in% move_months(rule$mig_months, move_month)
  mutate(d, area = case_when(feeding ~ "Feeding", migration ~ "Migration", TRUE ~ "Not used"))
}

count_whales <- function(d) {
  days <- d |>
    filter(suitable) |>
    group_by(whale_id) |>
    summarise(feeding = n_distinct(day[area == "Feeding"]),
              migration = n_distinct(day[area == "Migration"]))
  data.frame(feeding = sum(days$feeding >= min_area_days),
             migration = sum(days$migration >= min_area_days),
             both = sum(days$feeding >= min_area_days & days$migration >= min_area_days))
}

tests <- data.frame(
  test = c("Limits as given", "5 degrees north", "5 degrees south", "1 month earlier", "1 month later"),
  move_lat = c(0, 5, -5, 0, 0),
  move_month = c(0, 0, 0, -1, 1)
)

for (name in names(rules)) {
  counts <- lapply(seq_len(nrow(tests)), function(i) {
    count_whales(add_area(locations, rules[[name]], tests$move_lat[i], tests$move_month[i]))
  }) |>
    bind_rows()
  cat("\n", name, ": whales with ", min_area_days, " or more days in each area\n", sep = "")
  print(cbind(tests["test"], counts))
}

# Check: do the whales move south in the migration months?
# Median change in latitude (km per day, negative is south) on the Pacific side of Baja California
cat("\nMovement to the north or south, 23 to 32 degrees north (km per day)\n")
locations |>
  filter(suitable, lat >= 23, lat < 32, !in_gulf(lon, lat)) |>
  group_by(whale_id, part, day) |>
  summarise(lat = mean(lat), .groups = "drop_last") |>
  mutate(km_per_day = 111 * (lat - lag(lat)) / as.numeric(day - lag(day))) |>
  ungroup() |>
  filter(!is.na(km_per_day)) |>
  group_by(month = format(day, "%m")) |>
  summarise(median = round(median(km_per_day)), days = n(), whales = n_distinct(whale_id)) |>
  as.data.frame() |>
  print()

# ---- Map ----

rule_labels <- c(
  "Rule A" = "Rule A\nFeeding: north of 22°N, August to November\nMigration: December to February",
  "Rule B" = "Rule B\nFeeding: north of 32°N, July to October\nMigration: 23 to 32°N, October to December"
)

crs_map <- "+proj=laea +lat_0=30 +lon_0=-120 +datum=WGS84 +units=m"
points <- lapply(names(rules), function(name) {
  add_area(filter(locations, suitable), rules[[name]]) |> mutate(rule = name)
}) |>
  bind_rows() |>
  mutate(area = factor(area, levels = c("Not used", "Feeding", "Migration"))) |>
  arrange(area) |>
  st_as_sf(coords = c("lon", "lat"), crs = 4326) |>
  st_transform(crs_map)

sf_use_s2(FALSE)
land <- ne_countries(scale = 50, returnclass = "sf") |>
  st_geometry() |>
  st_crop(xmin = -180, xmax = -60, ymin = -10, ymax = 75) |>
  st_transform(crs_map)
box <- st_bbox(points)

p <- ggplot() +
  geom_sf(data = land, fill = "#e4e3df", colour = "#c9c8c2", linewidth = 0.2) +
  geom_sf(data = points, aes(colour = area), size = 0.35) +
  facet_wrap(~rule, labeller = as_labeller(rule_labels)) +
  scale_colour_manual(values = c("Not used" = "#b9b8b2", "Feeding" = "#257de0", "Migration" = "#f47230"),
                      breaks = c("Feeding", "Migration", "Not used"), name = NULL) +
  guides(colour = guide_legend(override.aes = list(size = 3))) +
  coord_sf(xlim = box[c("xmin", "xmax")], ylim = box[c("ymin", "ymax")]) +
  labs(
    title = "Feeding and migration areas of blue whales",
    subtitle = "Two rules that use only place and month",
    caption = "Data: Mate et al. (2019), doi:10.5441/001/1.5ph88fk2 (CC0). Land: Natural Earth."
  ) +
  theme_minimal(base_size = 11) +
  theme(
    plot.background = element_rect(fill = "#fcfcfb", colour = NA),
    panel.grid = element_line(colour = "#e9e8e4", linewidth = 0.25),
    axis.text = element_blank(),
    legend.position = "top", legend.justification = "left",
    strip.text = element_text(face = "bold", hjust = 0),
    plot.title = element_text(face = "bold"),
    plot.subtitle = element_text(colour = "#52514e"),
    plot.caption = element_text(colour = "#52514e", size = 7.5, hjust = 0)
  )

ggsave("figures/blue_areas.png", p, width = 9, height = 6.5, dpi = 200)
