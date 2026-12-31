# Compare the change of movement of the blue whales with the change of the humpback whales,
# and draw a map of all datasets.
# The change is the value in the migration area minus the value in the feeding area, for each whale.
# Input:  data/processed/ (all clean datasets, blue_comparison_whales.csv, humpback_comparison_whales.csv)
# Output: data/processed/species_comparison.csv, figures/all_datasets.png, figures/species_comparison.png
# Run from the project folder: source("R/27_compare_species.R")

library(dplyr)
library(readr)
library(sf)
library(ggplot2)
library(patchwork)
library(rnaturalearth)
source("R/font.R")

ink <- "#191919"
gray_text <- "#52514e"
background <- "#fcfcfb"

# ---- Comparison of the changes ----

read_whales <- function(file) read_csv(file, show_col_types = FALSE, col_types = cols(whale_id = "c"))
values <- bind_rows(
  mutate(read_whales("data/processed/blue_comparison_whales.csv"), species = "Blue whales"),
  mutate(filter(read_whales("data/processed/humpback_comparison_whales.csv"), rule == "main"), species = "Humpback whales")
)
measures <- c(distance = "Distance (km each day)", g = "Move persistence (0 to 1)", straightness = "Straightness (0 to 1)")
changes <- bind_rows(lapply(names(measures), function(m) {
  values |>
    group_by(species, whale_id) |>
    summarise(change = .data[[m]][area == "Migration"] - .data[[m]][area == "Feeding"], .groups = "drop") |>
    mutate(measure = measures[[m]])
}))
interval <- function(t) data.frame(low = t$conf.int[1], high = t$conf.int[2])
means <- changes |>
  group_by(measure, species) |>
  summarise(whales = n(), higher = sum(change > 0), mean = mean(change), interval(t.test(change)), .groups = "drop")
between <- changes |>
  group_by(measure) |>
  summarise(mean = mean(change[species == "Humpback whales"]) - mean(change[species == "Blue whales"]),
            interval(t.test(change[species == "Humpback whales"], change[species == "Blue whales"])), .groups = "drop") |>
  mutate(species = "Humpback minus blue")
write_csv(bind_rows(means, between), "data/processed/species_comparison.csv")
cat("\nMigration area minus feeding area\n")
print(as.data.frame(means), digits = 2)
cat("\nDifference between the species\n")
print(as.data.frame(between), digits = 2)

panel <- function(name, step) {
  d <- mutate(filter(changes, measure == name), species = factor(species, c("Humpback whales", "Blue whales")))
  m <- filter(means, measure == name)
  labels <- function(x) ifelse(as.numeric(x) > 0, paste0("+", x), x)
  ggplot(d, aes(change, species)) +
    geom_vline(xintercept = 0, colour = "#898781", linewidth = 0.5) +
    geom_point(aes(colour = species), size = 2.4, alpha = 0.45) +
    geom_segment(data = m, aes(x = low, xend = high, yend = species), colour = ink, linewidth = 1,
                 position = position_nudge(y = 0.22)) +
    geom_point(data = m, aes(mean), colour = ink, size = 3.4, position = position_nudge(y = 0.22)) +
    geom_text(data = m, aes(mean, label = labels(if (step > 1) round(mean) else sprintf("%.2f", mean))), family = "Lexend Deca Medium", size = 4.2,
              colour = ink, position = position_nudge(y = 0.4)) +
    scale_colour_manual(values = c("Blue whales" = "#257de0", "Humpback whales" = "#d9560f"), guide = "none") +
    scale_x_continuous(breaks = scales::breaks_width(step), labels = labels) +
    labs(title = name, x = NULL, y = NULL) +
    theme_minimal(base_size = 13, base_family = "Lexend Deca Light") +
    theme(plot.title = element_text(family = "Lexend Deca Medium", size = 13, colour = ink),
          axis.text = element_text(colour = gray_text),
          axis.text.y = element_text(size = 13, colour = ink),
          panel.grid.minor = element_blank(), panel.grid.major.y = element_blank(),
          panel.grid.major.x = element_line(colour = "#e1e0d9", linewidth = 0.3))
}
figure <- wrap_plots(panel(measures[["distance"]], 50), panel(measures[["g"]], 0.25),
                     panel(measures[["straightness"]], 0.25), ncol = 1) &
  theme(plot.background = element_rect(fill = background, colour = NA))
ggsave("figures/species_comparison.png", figure, width = 8, height = 7.6, dpi = 200, device = ragg::agg_png)

# ---- Map of all datasets ----

read_clean <- function(name) {
  read_csv(file.path("data/processed", paste0(name, ".csv")), show_col_types = FALSE,
           col_types = cols(whale_id = "c", argos_class = "c"))
}
names_of_species <- c("Balaenoptera musculus" = "Blue", "Balaenoptera musculus brevicauda" = "Pygmy blue",
                      "Megaptera novaeangliae" = "Humpback", "Balaenoptera physalus" = "Fin",
                      "Physeter macrocephalus" = "Sperm", "Eubalaena australis" = "Southern right")
all <- bind_rows(
  mutate(read_clean("blue_ne_pacific"), species = "Balaenoptera musculus", region = "Northeast Pacific"),
  bind_rows(lapply(c("fin_and_blue_whales", "humpback_whales", "pygmy_blue_whales", "sperm_whales", "southern_right_whales"), read_clean))
) |>
  mutate(species = names_of_species[species])
stopifnot(!anyNA(all$species))
cat("\nWhales in each dataset\n")
all |>
  group_by(species, region) |>
  summarise(whales = n_distinct(whale_id), from = format(min(time), "%Y"), to = format(max(time), "%Y"), .groups = "drop") |>
  as.data.frame() |>
  print()
counts <- summarise(group_by(all, species), whales = n_distinct(whale_id))
cat("All whales:", sum(counts$whales), "\n")

# One location for each whale and day
daily <- all |>
  group_by(species, whale_id, day = as.Date(time)) |>
  slice(1) |>
  ungroup()
crs <- "+proj=eqearth +lon_0=180 +datum=WGS84"
sf_use_s2(FALSE)
land <- ne_countries(scale = 110, returnclass = "sf") |>
  st_geometry() |>
  st_make_valid() |>
  st_break_antimeridian(lon_0 = 180) |>
  st_transform(crs)
to_map <- function(d) st_transform(st_as_sf(d, coords = c("lon", "lat"), crs = 4326), crs)

colours <- c("Blue" = "#257de0", "Pygmy blue" = "#0d2f57", "Humpback" = "#d9560f",
             "Fin" = "#c22f86", "Sperm" = "#1a8a6a", "Southern right" = "#8a6d00")
labels <- tribble(
  ~lon, ~lat, ~label,
  -154,   13, "Blue",
   -69,   29, "Sperm",
    84,  -22, "Pygmy blue",
   170,  -28, "Humpback",
    97,  -53, "Southern right",
   209,  -66, "Antarctic blue"
)
box <- st_bbox(st_transform(st_sfc(st_multipoint(cbind(c(60, 180, 310), c(-15, 60, -15))), crs = 4326), crs))
south <- st_bbox(to_map(data.frame(lon = 180, lat = -77)))
# The species with the fewest locations are drawn last, so that they stay visible
points <- daily |>
  add_count(species, name = "locations") |>
  arrange(desc(locations)) |>
  to_map()
species_colours <- scale_colour_manual(values = colours, name = NULL,
                                       labels = function(s) paste0(s, " (", counts$whales[match(s, counts$species)], ")"))
# The small map shows the coast of California and the Gulf of California
frame <- st_transform(st_as_sfc(st_bbox(c(xmin = -124, xmax = -105, ymin = 21, ymax = 39), crs = 4326)), crs)
near <- "+proj=laea +lat_0=30 +lon_0=-114.5 +datum=WGS84 +units=km"
land_near <- ne_countries(scale = 50, returnclass = "sf") |>
  st_geometry() |>
  st_make_valid() |>
  st_crop(xmin = -130, xmax = -98, ymin = 15, ymax = 45) |>
  st_transform(near)
near_labels <- tribble(
  ~lon, ~lat, ~label,
  -121.8, 27, "Blue",
  -109.4, 30.3, "Fin",
  -109.0, 28.9, "Sperm"
)
inset <- ggplot() +
  geom_sf(data = land_near, fill = "#e4e3df", colour = "#c9c8c2", linewidth = 0.2) +
  geom_sf(data = st_transform(points, near), aes(colour = species), size = 0.35, alpha = 0.7) +
  geom_sf_text(data = st_transform(to_map(near_labels), near), aes(label = label),
               family = "Lexend Deca Medium", size = 3.8, colour = ink) +
  scale_colour_manual(values = colours, guide = "none") +
  coord_sf(crs = near, xlim = c(-880, 760), ylim = c(-830, 900), expand = FALSE) +
  theme_void() +
  theme(panel.background = element_rect(fill = background, colour = NA),
        panel.border = element_rect(fill = NA, colour = ink, linewidth = 0.8))
map <- ggplot() +
  geom_sf(data = land, fill = "#e4e3df", colour = "#c9c8c2", linewidth = 0.2) +
  geom_sf(data = points, aes(colour = factor(species, names(colours))), size = 0.5, alpha = 0.6) +
  geom_sf_text(data = to_map(labels), aes(label = label), family = "Lexend Deca Medium", size = 4.2, colour = ink) +
  geom_sf(data = frame, fill = NA, colour = ink, linewidth = 0.4) +
  species_colours +
  guides(colour = guide_legend(nrow = 1, override.aes = list(size = 3.5, alpha = 1))) +
  coord_sf(crs = crs, xlim = c(box["xmin"], box["xmax"]), ylim = c(south["ymin"], box["ymax"]), expand = FALSE) +
  labs(x = NULL, y = NULL) +
  theme_minimal(base_size = 13, base_family = "Lexend Deca Light") +
  theme(panel.grid = element_line(colour = "#e9e8e4", linewidth = 0.25), axis.text = element_blank(),
        legend.position = "top", legend.text = element_text(size = 12, colour = ink),
        plot.background = element_rect(fill = background, colour = NA))
map <- map + inset_element(inset, left = 0.55, right = 0.83, bottom = 0.1, top = 0.56) &
  theme(plot.background = element_rect(fill = background, colour = NA))
ggsave("figures/all_datasets.png", map, width = 11, height = 6.6, dpi = 200, device = ragg::agg_png, bg = background)
