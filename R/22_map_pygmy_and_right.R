# Count the pygmy blue whales that have both areas of the proposed rule, and draw a map of the
# pygmy blue whales and the southern right whales. The areas use only place and month.
# Input:  data/processed/pygmy_blue_whales.csv, data/processed/southern_right_whales.csv
# Output: figures/pygmy_and_right_tracks.png, tables in the console
# Run from the project folder: source("R/22_map_pygmy_and_right.R")

library(ggplot2)
library(patchwork)
library(rnaturalearth)
source("R/font.R")
source("R/clean_functions.R")
source("R/area_functions.R")

read_clean <- function(name) {
  read_csv(file.path("data/processed", paste0(name, ".csv")), show_col_types = FALSE,
           col_types = cols(whale_id = "c", argos_class = "c")) |>
    mutate(month = as.integer(format(time, "%m")), day = as.Date(time)) |>
    arrange(whale_id, time)
}
pygmy <- read_clean("pygmy_blue_whales")
right <- read_clean("southern_right_whales")

# ---- Days in each area (pygmy blue whales) ----

# Use the track parts that are long enough for the model
suitable <- suitable_parts(pygmy)
count_days <- function(...) {
  add_pygmy_area(suitable, ...) |>
    group_by(region, whale_id) |>
    summarise(feeding = n_distinct(day[area == "Feeding"]), migration = n_distinct(day[area == "Migration"]), .groups = "drop")
}
cat("Days in each area\n")
print(as.data.frame(count_days()))
tests <- list("Proposed rule" = list(),
              "Perth limit 1 degree north" = list(move_perth = -1), "Perth limit 1 degree south" = list(move_perth = 1),
              "South Australia limit 5 degrees west" = list(move_east = -5), "South Australia limit 5 degrees east" = list(move_east = 5),
              "Months 1 month earlier" = list(move_month = -1), "Months 1 month later" = list(move_month = 1))
cat("\nWhales with 5 or more days in both areas\n")
print(sapply(tests, function(t) with(do.call(count_days, t), sum(feeding >= 5 & migration >= 5))))

# ---- Map ----

sf_use_s2(FALSE)
land <- ne_countries(scale = 50, returnclass = "sf") |>
  st_geometry() |>
  st_make_valid() |>
  st_crop(xmin = 60, xmax = 180, ymin = -85, ymax = 25)

panel <- function(d, groups, colours, title, subtitle, lon, lat, width, height) {
  crs <- sprintf("+proj=laea +lat_0=%s +lon_0=%s +datum=WGS84 +units=km", lat, lon)
  # A line connects two locations only if the gap is 3 days or less
  tracks <- d |>
    group_by(whale_id) |>
    mutate(part = cumsum(coalesce(as.numeric(difftime(time, lag(time), units = "days")) > 3, FALSE))) |>
    group_by(whale_id, part) |>
    filter(n() > 1) |>
    ungroup() |>
    st_as_sf(coords = c("lon", "lat"), crs = 4326) |>
    group_by(whale_id, part) |>
    summarise(do_union = FALSE, .groups = "drop") |>
    st_cast("LINESTRING") |>
    st_transform(crs)
  points <- d |>
    mutate(group = factor(.data[[groups]], levels = names(colours))) |>
    arrange(desc(group)) |>
    st_as_sf(coords = c("lon", "lat"), crs = 4326) |>
    st_transform(crs)
  ggplot() +
    geom_sf(data = st_transform(land, crs), fill = "#e4e3df", colour = "#c9c8c2", linewidth = 0.2) +
    geom_sf(data = tracks, colour = "#898781", linewidth = 0.25) +
    geom_sf(data = points, aes(colour = group), size = 0.6) +
    scale_colour_manual(values = colours, name = NULL) +
    guides(colour = guide_legend(override.aes = list(size = 3))) +
    coord_sf(crs = crs, xlim = c(-width, width) / 2, ylim = c(-height, height) / 2, expand = FALSE) +
    labs(title = title, subtitle = subtitle, x = NULL, y = NULL) +
    theme_minimal(base_size = 11, base_family = "Lexend Deca Light") +
    theme(panel.grid = element_line(colour = "#e9e8e4", linewidth = 0.25),
          plot.background = element_rect(fill = "#fcfcfb", colour = NA),
          legend.position = "top", legend.justification = "left",
          plot.title = element_text(family = "Lexend Deca Medium", colour = "#191919"),
          plot.subtitle = element_text(colour = "#52514e"))
}
figure <- panel(add_pygmy_area(pygmy), "area", c("Feeding" = "#257de0", "Migration" = "#f47230", "Not used" = "#b9b8b2"),
                "Pygmy blue whales", "24 whales, 2009-2016\nColors: proposed areas", 125, -21, 5000, 5600) +
  panel(right, "region", c("Auckland Islands" = "#257de0", "Head of Bight" = "#f47230", "Tasmania" = "#1a8a6a"),
        "Southern right whales", "6 whales, 2009-2014\nColors: places where the tags were attached", 137, -50, 5000, 5600) +
  plot_annotation(
    caption = paste("Gray lines: approximate paths. A gap of more than 3 days has no line. Both maps have the same scale.",
                    "Data: Andrews-Goff et al. (2018, 2019, 2020), Australian Antarctic Data Centre (CC BY 4.0). Land: Natural Earth.", sep = "\n"),
    theme = theme(plot.caption = element_text(family = "Lexend Deca Light", colour = "#52514e", size = 8, hjust = 0),
                  plot.background = element_rect(fill = "#fcfcfb", colour = NA)))
ggsave("figures/pygmy_and_right_tracks.png", figure, width = 10, height = 7.2, dpi = 200, device = ragg::agg_png)
