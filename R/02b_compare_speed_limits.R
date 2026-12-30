# Compare speed limits for the cleaning step.
# This script changes no cleaned data. The limit is set in R/02_clean_blue.R.
# Input:  data/raw/blue_ne_pacific/locations.csv
# Output: figures/speed_limit_comparison.png and tables in the console
# Run from the project folder: source("R/02b_compare_speed_limits.R")

source("R/clean_functions.R")
library(ggplot2)
library(rnaturalearth)
source("R/font.R")

limits <- c(10, 15, 20, 25)

locations <- read_blue() |>
  mutate(row = row_number()) |>
  group_by(whale_id) |>
  mutate(hours_before = as.numeric(difftime(time, lag(time), units = "hours"))) |>
  ungroup()

results <- lapply(limits, function(limit) {
  kept <- filter_path_all(locations, limit)
  mutate(locations, limit = limit, removed = !(row %in% kept$row))
}) |>
  bind_rows()

# Table 1: the effect of each limit
summary_table <- results |>
  group_by(limit) |>
  summarise(
    whales_changed = n_distinct(whale_id[removed]),
    removed_percent = round(100 * mean(removed), 1),
    removed = sum(removed)
  ) |>
  select(limit, removed, removed_percent, whales_changed)

suitable <- results |>
  filter(!removed) |>
  count(limit, whale_id) |>
  group_by(limit) |>
  summarise(whales_30_or_more = sum(n >= 30))

cat("\nEffect of each speed limit (km/h)\n")
print(as.data.frame(left_join(summary_table, suitable, by = "limit")))

# Table 2: which Argos classes lose locations (class 3 is best, class B is worst)
cat("\nPercent of locations removed in each Argos class\n")
results |>
  filter(!is.na(argos_class)) |>
  group_by(argos_class, limit) |>
  summarise(percent = round(100 * mean(removed), 1), .groups = "drop") |>
  tidyr::pivot_wider(names_from = limit, values_from = percent) |>
  as.data.frame() |>
  print()

# Table 3: a short time between locations makes a location error look like speed
cat("\nPercent of removed locations less than 1 hour after the location before\n")
results |>
  filter(removed) |>
  group_by(limit) |>
  summarise(percent = round(100 * mean(hours_before < 1, na.rm = TRUE), 1)) |>
  as.data.frame() |>
  print()

# Map: the removed locations for each limit
crs_map <- "+proj=laea +lat_0=30 +lon_0=-120 +datum=WGS84 +units=m"
points <- results |>
  st_as_sf(coords = c("lon", "lat"), crs = 4326) |>
  st_transform(crs_map) |>
  mutate(panel = factor(paste(limit, "km/h"), levels = paste(limits, "km/h")))

sf_use_s2(FALSE)
land <- ne_countries(scale = 50, returnclass = "sf") |>
  st_geometry() |>
  st_crop(xmin = -180, xmax = -60, ymin = -10, ymax = 75) |>
  st_transform(crs_map)
box <- st_bbox(points)

p <- ggplot() +
  geom_sf(data = land, fill = "#e4e3df", colour = "#c9c8c2", linewidth = 0.2) +
  geom_sf(data = filter(points, !removed), colour = "#a9a8a2", size = 0.15) +
  geom_sf(data = filter(points, removed), colour = "#c2410c", size = 0.25) +
  facet_wrap(~panel, ncol = 2) +
  coord_sf(xlim = box[c("xmin", "xmax")], ylim = box[c("ymin", "ymax")]) +
  labs(
    title = "Locations removed by each speed limit",
    subtitle = "Orange: removed. Gray: kept.",
    caption = "Data: Mate et al. (2019), doi:10.5441/001/1.5ph88fk2 (CC0). Land: Natural Earth."
  ) +
  theme_minimal(base_size = 11, base_family = "Lexend Deca Light") +
  theme(
    plot.background = element_rect(fill = "#fcfcfb", colour = NA),
    panel.grid = element_line(colour = "#e9e8e4", linewidth = 0.25),
    axis.text = element_blank(),
    strip.text = element_text(family = "Lexend Deca Medium", hjust = 0),
    plot.title = element_text(family = "Lexend Deca Medium"),
    plot.subtitle = element_text(colour = "#52514e"),
    plot.caption = element_text(colour = "#52514e", size = 7.5, hjust = 0)
  )

ggsave("figures/speed_limit_comparison.png", p, width = 8, height = 8, dpi = 200, device = ragg::agg_png)
