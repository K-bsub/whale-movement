# Draw the maps and the chart for the blue whale story page.
# Input:  data/processed/ (scripts 04, 07 and 09)
# Output: website/story/*.png
# Run from the project folder: source("R/11_story_figures.R")

library(dplyr)
library(readr)
library(sf)
library(ggplot2)
library(rnaturalearth)
source("R/font.R")
source("R/colors.R")
source("R/area_functions.R")

folder <- "website/story"
dir.create(folder, showWarnings = FALSE, recursive = TRUE)
colours <- c("Feeding" = blue, "Migration" = orange)

tracks <- read_csv("data/processed/blue_ne_pacific.csv", show_col_types = FALSE) |> arrange(whale_id, time)
located <- read_csv("data/processed/blue_suitable_locations.csv", show_col_types = FALSE)
persistence <- read_csv("data/processed/blue_move_persistence.csv", show_col_types = FALSE) |>
  filter(locations >= 20) |>
  mutate(month = as.integer(format(date, "%m"))) |>
  add_area(rule)
by_whale <- read_csv("data/processed/blue_comparison_whales.csv", show_col_types = FALSE)
compared <- unique(by_whale$whale_id)

# ---- Maps ----

# All maps have the same size and place, so that they change smoothly on the page
crs_map <- "+proj=laea +lat_0=28 +lon_0=-116 +datum=WGS84 +units=km"
to_map <- function(d) st_transform(st_as_sf(d, coords = c("lon", "lat"), crs = 4326), crs_map)
to_lines <- function(d, ...) {
  to_map(d) |>
    group_by(...) |>
    filter(n() > 1) |>
    summarise(do_union = FALSE, .groups = "drop") |>
    st_cast("LINESTRING")
}
sf_use_s2(FALSE)
land <- ne_countries(scale = 50, returnclass = "sf") |>
  st_geometry() |>
  st_crop(xmin = -170, xmax = -60, ymin = -10, ymax = 70) |>
  st_transform(crs_map)
places <- data.frame(
  name = c("United States", "Mexico", "California"),
  lon = c(-109, -102.5, -118.9), lat = c(41, 24.5, 37)
) |>
  to_map()

base_map <- function(...) {
  ggplot() +
    geom_sf(data = land, fill = land_fill, colour = land_line, linewidth = 0.25) +
    list(...) +
    geom_sf_text(data = places, aes(label = name), family = "Lexend Deca Light", size = 4, colour = land_text) +
    coord_sf(xlim = c(-1700, 1900), ylim = c(-2300, 2350), expand = FALSE) +
    theme_void(base_family = "Lexend Deca Light", base_size = 14) +
    theme(plot.background = element_rect(fill = background, colour = NA),
          legend.position = "inside", legend.position.inside = c(0.03, 0.04), legend.justification = c(0, 0),
          legend.title = element_text(size = 13, colour = ink), legend.text = element_text(size = 12, colour = ink))
}
save_map <- function(plot, name) {
  ggsave(file.path(folder, name), plot, width = 6.2, height = 8, dpi = 200, device = ragg::agg_png)
}

all_lines <- to_lines(tracks, whale_id)
light <- geom_sf(data = all_lines, colour = other_dots, alpha = 0.5, linewidth = 0.25)
save_map(base_map(geom_sf(data = all_lines, colour = blue, alpha = 0.45, linewidth = 0.35)), "map_all.png")

area_points <- function(name) {
  geom_sf(data = to_map(filter(located, area == name)), colour = colours[[name]], size = 0.7, alpha = 0.5)
}
save_map(base_map(light, area_points("Feeding")), "map_feeding.png")
save_map(base_map(light, area_points("Feeding"), area_points("Migration")), "map_migration.png")

# One whale, with move persistence as color
one_whale <- function(whale) {
  d <- filter(persistence, whale_id == whale) |>
    mutate(class = cut(g, c(0, 0.25, 0.5, 0.75, 1), include.lowest = TRUE,
                       labels = c("0 to 0.25 (turns often)", "0.25 to 0.5", "0.5 to 0.75", "0.75 to 1 (swims straight)")))
  base_map(
    light,
    geom_sf(data = to_lines(d, id), colour = gray_text, linewidth = 0.3),
    geom_sf(data = to_map(d), aes(fill = class), shape = 21, colour = background, stroke = 0.35, size = 2.7, show.legend = "point"),
    scale_fill_manual(values = c("#5a9be6", "#53b8c4", "#a8dfa6", "#fdf6b2"), name = "Move persistence", drop = FALSE),
    guides(fill = guide_legend(override.aes = list(size = 4)))
  )
}
# Example 1 has the most days in both areas. Example 2 has the largest decrease.
wide <- by_whale |>
  group_by(whale_id) |>
  summarise(days = min(days), feeding = g[area == "Feeding"], migration = g[area == "Migration"],
            km_feeding = distance[area == "Feeding"], km_migration = distance[area == "Migration"])
example_1 <- slice_max(wide, days, n = 1, with_ties = FALSE)
example_2 <- slice_min(wide, migration - feeding, n = 1, with_ties = FALSE)
print(as.data.frame(bind_rows(example_1, example_2)))
for (whale in c(example_1$whale_id, example_2$whale_id)) {
  d <- filter(persistence, whale_id == whale)
  cat(whale, format(min(d$date), "%d %b %Y"), "to", format(max(d$date), "%d %b %Y"), "\n")
}
save_map(one_whale(example_1$whale_id), "map_whale_1.png")
save_map(one_whale(example_2$whale_id), "map_whale_2.png")

# ---- Chart ----

panel <- function(column, title, limits, format) {
  d <- mutate(by_whale, value = .data[[column]])
  means <- summarise(group_by(d, area), value = mean(value))
  ggplot(d, aes(area, value)) +
    geom_line(aes(group = whale_id), colour = "#7ba3c6", linewidth = 0.5) +
    geom_point(colour = "#7ba3c6", size = 1.6) +
    geom_line(data = means, aes(group = 1), colour = blue, linewidth = 1.4) +
    geom_point(data = means, colour = blue, size = 4.5) +
    geom_text(data = means, aes(label = sprintf(format, value), hjust = ifelse(area == "Feeding", 1.45, -0.45)),
              family = "Lexend Deca Medium", size = 5, colour = ink) +
    scale_y_continuous(limits = limits) +
    scale_x_discrete(labels = c("Feeding area", "Migration area"), expand = expansion(add = 0.75)) +
    labs(title = title, x = NULL, y = NULL) +
    theme_minimal(base_family = "Lexend Deca Light", base_size = 14) +
    theme(plot.title = element_text(family = "Lexend Deca Medium", size = 14, colour = ink),
          plot.title.position = "plot", panel.grid.minor = element_blank(), panel.grid.major.x = element_blank(),
          panel.grid.major.y = element_line(colour = grid_line, linewidth = 0.3), axis.text = element_text(colour = gray_text),
          plot.background = element_rect(fill = background, colour = NA))
}
save_chart <- function(plot, name) ggsave(file.path(folder, name), plot, width = 5, height = 5, dpi = 200, device = ragg::agg_png)
save_chart(panel("g", "Move persistence (0 to 1)", c(0, 1), "%.2f"), "chart_persistence.png")
save_chart(panel("distance", "Distance for each day (km)", c(0, NA), "%.0f km"), "chart_distance.png")
