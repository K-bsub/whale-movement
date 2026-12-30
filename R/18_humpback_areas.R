# Count the humpback whales that have both feeding and migration in one track.
# The areas use only place and month. They do not use the movement of the whale.
# Input:  data/processed/humpback_whales.csv
# Output: data/processed/humpback_suitable_locations.csv, figures/humpback_areas.png, tables in the console
# Run from the project folder: source("R/18_humpback_areas.R")

library(ggplot2)
library(rnaturalearth)
source("R/font.R")
source("R/clean_functions.R")
source("R/area_functions.R")

min_area_days <- 5  # a whale needs this number of days in each area, as for the blue whales

clean <- read_csv("data/processed/humpback_whales.csv", show_col_types = FALSE,
                  col_types = cols(whale_id = "c", argos_class = "c"))
locations <- suitable_parts(clean) |>
  mutate(month = as.integer(format(time, "%m")), day = as.Date(time))
cat("Whales:", n_distinct(clean$whale_id), " with a suitable track part:", n_distinct(locations$whale_id), "\n")

days_in_areas <- function(...) {
  add_humpback_area(locations, ...) |>
    group_by(whale_id) |>
    summarise(feeding = n_distinct(day[area == "Feeding"]), migration = n_distinct(day[area == "Migration"]))
}
all_migration <- modifyList(humpback_rule, list(mig_north = 25))
tests <- list(
  "Rule as given" = list(),
  "Migration from 25 degrees south" = list(rule = all_migration),
  "Limits 5 degrees north" = list(move_south = -5),
  "Limits 5 degrees south" = list(move_south = 5),
  "Months 1 month earlier" = list(move_month = -1),
  "Months 1 month later" = list(move_month = 1)
)
counts <- lapply(names(tests), function(name) {
  days <- do.call(days_in_areas, tests[[name]])
  data.frame(test = name, feeding = sum(days$feeding >= min_area_days), migration = sum(days$migration >= min_area_days),
             both = sum(days$feeding >= min_area_days & days$migration >= min_area_days))
})
cat("\nWhales with", min_area_days, "or more days in each area\n")
print(bind_rows(counts))
cat("\nDays of the whales with both areas\n")
print(as.data.frame(filter(days_in_areas(), feeding >= min_area_days, migration >= min_area_days)))

located <- add_humpback_area(locations)
write_csv(select(located, whale_id, part, time, lon, lat, argos_class, source, area),
          "data/processed/humpback_suitable_locations.csv")

# Check: how fast do the whales move to the south in each zone, October to December? (km for each day)
cat("\nMovement to the south, October to December\n")
locations |>
  filter(month %in% 10:12) |>
  group_by(whale_id, part, day) |>
  summarise(lat = mean(lat), .groups = "drop_last") |>
  mutate(south = -111 * (lat - lag(lat)) / as.numeric(day - lag(day))) |>
  ungroup() |>
  filter(!is.na(south)) |>
  mutate(zone = cut(-lat, c(0, 35, 45, 60, 90), c("north of 35 S", "35 to 45 S", "45 to 60 S", "south of 60 S"))) |>
  group_by(zone) |>
  summarise(median = round(median(south)), days = n(), whales = n_distinct(whale_id)) |>
  as.data.frame() |>
  print()

# ---- Map ----

crs_map <- "+proj=laea +lat_0=-47 +lon_0=155 +datum=WGS84 +units=km"
points <- located |>
  mutate(area = factor(area, levels = c("Not used", "Feeding", "Migration"))) |>
  arrange(area) |>
  st_as_sf(coords = c("lon", "lat"), crs = 4326) |>
  st_transform(crs_map)
sf_use_s2(FALSE)
land <- ne_countries(scale = 50, returnclass = "sf") |>
  st_geometry() |>
  st_make_valid() |>
  st_crop(xmin = 80, xmax = 180, ymin = -85, ymax = 0) |>
  st_transform(crs_map)
box <- st_bbox(points)
limits <- bind_rows(lapply(c(-25, -45, -60), function(lat) {
  st_sf(lat = lat, geometry = st_sfc(st_linestring(cbind(seq(90, 230, 1), lat)), crs = 4326))
})) |>
  st_transform(crs_map)
labels <- data.frame(lon = c(127, 122), lat = c(-45, -60), text = c("45\u00b0S", "60\u00b0S")) |>
  st_as_sf(coords = c("lon", "lat"), crs = 4326) |>
  st_transform(crs_map)

p <- ggplot() +
  geom_sf(data = land, fill = "#e4e3df", colour = "#c9c8c2", linewidth = 0.2) +
  geom_sf(data = filter(limits, lat != -25), colour = "#898781", linetype = "dashed", linewidth = 0.4) +
  geom_sf(data = points, aes(colour = area), size = 0.35) +
  geom_sf_text(data = labels, aes(label = text), family = "Lexend Deca Light", size = 3.4, colour = "#52514e", hjust = 0, vjust = -0.6) +
  scale_colour_manual(values = c("Not used" = "#b9b8b2", "Feeding" = "#257de0", "Migration" = "#f47230"),
                      breaks = c("Feeding", "Migration", "Not used"), name = NULL) +
  guides(colour = guide_legend(override.aes = list(size = 3))) +
  coord_sf(xlim = box[c("xmin", "xmax")], ylim = box[c("ymin", "ymax")]) +
  labs(
    title = "Feeding and migration areas of humpback whales",
    subtitle = "Feeding: south of 60\u00b0S, November to May\nMigration: 45 to 60\u00b0S, October to December",
    caption = "Data: Andrews-Goff et al. (2023), doi:10.5441/001/1.294 (CC0). Land: Natural Earth.", x = NULL, y = NULL
  ) +
  theme_minimal(base_size = 11, base_family = "Lexend Deca Light") +
  theme(
    plot.background = element_rect(fill = "#fcfcfb", colour = NA),
    panel.grid = element_line(colour = "#e9e8e4", linewidth = 0.25),
    axis.text = element_blank(),
    legend.position = "top", legend.justification = "left",
    plot.title = element_text(family = "Lexend Deca Medium"),
    plot.subtitle = element_text(colour = "#52514e"),
    plot.caption = element_text(colour = "#52514e", size = 7.5, hjust = 0)
  )
ggsave("figures/humpback_areas.png", p, width = 5.6, height = 8, dpi = 200, device = ragg::agg_png)
