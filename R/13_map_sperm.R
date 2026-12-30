# Draw a map of the cleaned sperm whale tracks.
# Input:  data/processed/sperm_whales.csv
# Output: figures/sperm_tracks.png
# Run from the project folder: source("R/13_map_sperm.R")

library(dplyr)
library(readr)
library(sf)
library(ggplot2)
library(patchwork)
library(rnaturalearth)
source("R/font.R")

d <- read_csv("data/processed/sperm_whales.csv", show_col_types = FALSE,
              col_types = cols(argos_class = "c", whale_id = "c")) |>
  arrange(whale_id, time)
sf_use_s2(FALSE)
land <- ne_countries(scale = 10, returnclass = "sf") |>
  st_geometry() |>
  st_crop(xmin = -125, xmax = -75, ymin = 15, ymax = 40)

points <- st_as_sf(d, coords = c("lon", "lat"), crs = 4326, remove = FALSE)
on_land <- lengths(st_intersects(points, land)) > 0
cat("Locations on land:", sum(on_land), "\n")
print(as.data.frame(count(d[on_land, ], region, whale_id, source)))

# Both panels use an equal-area projection and have the same width in km
panel <- function(name, lon, lat, width = 640, height = 560) {
  crs <- sprintf("+proj=laea +lat_0=%s +lon_0=%s +datum=WGS84 +units=km", lat, lon)
  p <- filter(points, region == name)
  tracks <- group_by(p, whale_id) |>
    summarise(do_union = FALSE) |>
    st_cast("LINESTRING") |>
    st_transform(crs)
  ggplot() +
    geom_sf(data = st_transform(land, crs), fill = "#e4e3df", colour = "#c9c8c2", linewidth = 0.2) +
    geom_sf(data = tracks, colour = "#2a78d6", alpha = 0.55, linewidth = 0.35) +
    geom_sf(data = st_transform(filter(p, source == "tagging position"), crs), shape = 21,
            colour = "#fcfcfb", fill = "#0b0b0b", size = 1.8, stroke = 0.4) +
    coord_sf(crs = crs, xlim = c(-width, width) / 2, ylim = c(-height, height) / 2, expand = FALSE) +
    labs(title = name, subtitle = paste(n_distinct(p$whale_id), "whales,", if (grepl("California", name)) "2007-2008" else "2011-2013"),
         x = NULL, y = NULL) +
    theme_minimal(base_size = 11, base_family = "Lexend Deca Light") +
    theme(panel.grid = element_line(colour = "#e9e8e4", linewidth = 0.25),
          plot.title = element_text(family = "Lexend Deca Medium", colour = "#191919"),
          plot.subtitle = element_text(colour = "#52514e"))
}
figure <- panel("Gulf of California", -111.8, 28.1) + panel("Gulf of Mexico", -89.4, 28.1) +
  plot_annotation(
    caption = paste("Blue lines: approximate paths. Black dots: tagging positions. Both maps have the same scale.",
                    "Data: Irvine et al. (2019, 2020), Movebank Data Repository (CC0). Land: Natural Earth.", sep = "\n"),
    theme = theme(plot.caption = element_text(family = "Lexend Deca Light", colour = "#52514e", size = 8, hjust = 0),
                  plot.background = element_rect(fill = "#fcfcfb", colour = NA))) &
  theme(plot.background = element_rect(fill = "#fcfcfb", colour = NA))
ggsave("figures/sperm_tracks.png", figure, width = 10, height = 5.2, dpi = 200, device = ragg::agg_png)
