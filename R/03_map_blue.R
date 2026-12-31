# Draw a first map of the cleaned blue whale tracks.
# Input:  data/processed/blue_ne_pacific.csv
# Output: figures/blue_ne_pacific_tracks.png
# Run from the project folder: source("R/03_map_blue.R")

library(dplyr)
library(readr)
library(ggplot2)
library(sf)
library(rnaturalearth)
source("R/font.R")
source("R/colors.R")

# Equal-area projection centered on the study area. It also draws tracks
# correctly when they cross the 180 degree meridian.
crs_map <- "+proj=laea +lat_0=30 +lon_0=-130 +datum=WGS84 +units=m"

d <- read_csv("data/processed/blue_ne_pacific.csv", show_col_types = FALSE) |>
  arrange(whale_id, time)

points <- st_as_sf(d, coords = c("lon", "lat"), crs = 4326)

tracks <- points |>
  group_by(whale_id) |>
  filter(n() > 1) |>
  summarise(do_union = FALSE) |>
  st_cast("LINESTRING") |>
  st_transform(crs_map)

starts <- points |>
  filter(source == "tagging position") |>
  st_transform(crs_map)

# Keep only the land near the study area before the projection
sf_use_s2(FALSE)
land <- ne_countries(scale = 50, returnclass = "sf") |>
  st_geometry() |>
  st_crop(xmin = -180, xmax = -60, ymin = -10, ymax = 75) |>
  st_transform(crs_map)

box <- st_bbox(tracks)
pad <- 300000

p <- ggplot() +
  geom_sf(data = land, fill = land_fill, colour = land_line, linewidth = 0.2) +
  geom_sf(data = tracks, colour = blue, alpha = 0.45, linewidth = 0.35) +
  geom_sf(data = starts, colour = background, fill = ink, shape = 21,
          size = 1.8, stroke = 0.4) +
  coord_sf(xlim = box[c("xmin", "xmax")] + c(-pad, pad),
           ylim = box[c("ymin", "ymax")] + c(-pad, pad), expand = FALSE) +
  labs(
    title = "Satellite tracking of 143 blue whales, 1993-2008",
    subtitle = paste("Blue lines: cleaned tracks. White dots: tagging positions.",
                     "The lines are approximate paths."),
    caption = paste("Data: Mate et al. (2019), Movebank Data Repository,",
                    "doi:10.5441/001/1.5ph88fk2 (CC0). Land: Natural Earth.")
  ) +
  theme_minimal(base_size = 11, base_family = "Lexend Deca Light") +
  theme(
    plot.background = element_rect(fill = background, colour = NA),
    axis.text = element_text(colour = gray_text),
    panel.grid = element_line(colour = grid_line, linewidth = 0.25),
    plot.title = element_text(family = "Lexend Deca Medium", colour = ink),
    plot.subtitle = element_text(colour = gray_text, size = 9),
    plot.caption = element_text(colour = gray_text, size = 7.5, hjust = 0)
  )

dir.create("figures", showWarnings = FALSE)
ggsave("figures/blue_ne_pacific_tracks.png", p, width = 8, height = 7.2, dpi = 200,
       device = ragg::agg_png)
