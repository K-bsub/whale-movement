# Draw a map of the cleaned fin whale and blue whale tracks of week 12.
# Input:  data/processed/fin_and_blue_whales.csv
# Output: figures/fin_and_blue_tracks.png
# Run from the project folder: source("R/15_map_fin_and_blue.R")

library(dplyr)
library(readr)
library(sf)
library(ggplot2)
library(patchwork)
library(rnaturalearth)
source("R/font.R")

d <- read_csv("data/processed/fin_and_blue_whales.csv", show_col_types = FALSE,
              col_types = cols(argos_class = "c", whale_id = "c")) |>
  mutate(species = if_else(species == "Balaenoptera physalus", "Fin whale", "Blue whale")) |>
  arrange(whale_id, time)
points <- st_as_sf(d, coords = c("lon", "lat"), crs = 4326)
sf_use_s2(FALSE)
world <- ne_countries(scale = 10, returnclass = "sf") |> st_geometry() |> st_make_valid()
america <- st_crop(world, xmin = -135, xmax = -95, ymin = 15, ymax = 50)

on_land <- lengths(st_intersects(points, world)) > 0
cat("Locations on land:\n")
print(as.data.frame(count(d[on_land, ], region, species, argos_class)))

colours <- c("Blue whale" = "#1c5cab", "Fin whale" = "#eb6834")
panel <- function(name, title, subtitle, crs, land, xlim, ylim, lat_breaks = waiver(), lon_breaks = waiver()) {
  p <- st_transform(filter(points, region == name), crs)
  # Make the lines after the change of the projection, so that they can cross 180 degrees
  # No line where the gap is longer than 3 days
  tracks <- group_by(p, whale_id) |>
    mutate(part = cumsum(coalesce(as.numeric(difftime(time, lag(time), units = "days")) > 3, FALSE))) |>
    group_by(species, whale_id, part) |>
    filter(n() > 1) |>
    summarise(do_union = FALSE, .groups = "drop") |>
    st_cast("LINESTRING")
  ggplot() +
    geom_sf(data = st_transform(land, crs), fill = "#e4e3df", colour = "#c9c8c2", linewidth = 0.2) +
    geom_sf(data = tracks, aes(colour = species), alpha = 0.65, linewidth = 0.4, show.legend = "line") +
    geom_sf(data = filter(p, source == "tagging position"), shape = 21,
            colour = "#fcfcfb", fill = "#0b0b0b", size = 1.8, stroke = 0.4) +
    scale_colour_manual(values = colours, limits = names(colours), drop = FALSE, name = NULL) +
    scale_x_continuous(breaks = lon_breaks) +
    scale_y_continuous(breaks = lat_breaks) +
    guides(colour = guide_legend(override.aes = list(linewidth = 1.5, alpha = 1))) +
    coord_sf(crs = crs, xlim = xlim, ylim = ylim, expand = FALSE) +
    labs(title = title, subtitle = subtitle, x = NULL, y = NULL) +
    theme_minimal(base_size = 11, base_family = "Lexend Deca Light") +
    theme(panel.grid = element_line(colour = "#e0dfd9", linewidth = 0.25),
          plot.title = element_text(family = "Lexend Deca Medium", colour = "#191919"),
          plot.subtitle = element_text(colour = "#52514e"))
}
laea <- function(lon, lat) sprintf("+proj=laea +lat_0=%s +lon_0=%s +datum=WGS84 +units=km", lat, lon)

gulf <- panel("Gulf of California", "Gulf of California", "8 fin whales, 2001", laea(-111, 27), america,
              c(-480, 480), c(-660, 660), seq(20, 34, 2), seq(-120, -100, 4))
california <- panel("California", "California", "8 blue and 5 fin whales, 2014-2015", laea(-120.5, 36), america,
                    c(-480, 480), c(-660, 660), seq(28, 42, 2), seq(-130, -110, 4))
antarctic <- panel("Antarctic", "Antarctic", "2 blue whales, 2013", laea(128, -66), st_make_valid(st_crop(world, xmin = 40, xmax = 180, ymin = -89, ymax = -40)),
                   c(-3000, 3000), c(-1500, 1500), seq(-80, -40, 10), seq(60, 180, 20))

figure <- (gulf + california) / antarctic +
  plot_layout(heights = c(1.45, 1), guides = "collect") +
  plot_annotation(
    caption = paste("Black dots: tagging positions. The tracks are approximate and are not shown for gaps of more than 3 days.",
                    "The Antarctic map has a different scale.",
                    "Data: Mate et al. (2019), Irvine et al. (2019, 2020), Andrews-Goff et al. (2022), Movebank Data Repository (CC0).",
                    "Land: Natural Earth.", sep = "\n"),
    theme = theme(plot.caption = element_text(family = "Lexend Deca Light", colour = "#52514e", size = 8, hjust = 0))
  ) &
  theme(plot.background = element_rect(fill = "#fcfcfb", colour = NA), legend.position = "bottom", legend.justification = "left")
ggsave("figures/fin_and_blue_tracks.png", figure, width = 9, height = 11, dpi = 200, device = ragg::agg_png)
