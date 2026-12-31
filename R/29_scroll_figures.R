# Draw the maps and the charts for the sperm whale page and the comparison page.
# On these pages, the map or the chart changes when the reader scrolls.
# Input:  data/processed/ (all clean datasets, blue_comparison_whales.csv, humpback_comparison_whales.csv)
# Output: website/story/sperm_*.png, website/story/species_*.png
# Run from the project folder: source("R/29_scroll_figures.R")

library(tidyr)
source("R/page_figures.R")

# ---- Sperm whales ----

color <- species_colors[["Sperm"]]
sperm <- read_clean("sperm_whales")
measures <- left_join(measure_all(sperm), distinct(sperm, whale_id, region), by = "whale_id")
farthest <- slice_max(measures, farthest_km, n = 1)
smallest <- measures |> filter(measured_days >= min_days) |> slice_min(km_each_day, n = 1)
cat("Example whales\n")
examples <- bind_rows(farthest, smallest)
examples$from <- sapply(examples$whale_id, function(i) format(min(sperm$time[sperm$whale_id == i]), "%d %b %Y"))
examples$to <- sapply(examples$whale_id, function(i) format(max(sperm$time[sperm$whale_id == i]), "%d %b %Y"))
print(as.data.frame(examples), digits = 3)
print(measures |> group_by(region) |> summarise(whales = n(), measured = sum(measured_days >= min_days),
                                               km = mean(km_each_day[measured_days >= min_days]), days = median(track_days)))

land <- st_make_valid(st_geometry(ne_countries(scale = 10, returnclass = "sf")))
sperm_points <- st_as_sf(sperm, coords = c("lon", "lat"), crs = 4326)
as_tracks <- function(p, crs) {
  p |> group_by(whale_id) |> summarise(do_union = FALSE) |> st_cast("LINESTRING") |> st_transform(crs)
}

# Overview of both gulfs
crs <- "+proj=laea +lat_0=27 +lon_0=-100 +datum=WGS84 +units=km"
overview_land <- st_transform(st_crop(land, c(xmin = -130, xmax = -70, ymin = 5, ymax = 50)), crs)
place <- function(d) st_transform(st_as_sf(d, coords = c("lon", "lat"), crs = 4326), crs)
names_of_places <- place(data.frame(lon = c(-100, -102, -90, -107.4), lat = c(35, 24, 25.2, 29.6),
                                    name = c("United States", "Mexico", "Gulf of\nMexico", "Gulf of\nCalifornia")))
pointer <- st_cast(summarise(place(data.frame(lon = c(-111.0, -109.6), lat = c(28.1, 29.1))), do_union = FALSE), "LINESTRING")
overview <- ggplot() +
  geom_sf(data = overview_land, fill = land_fill, colour = land_line, linewidth = 0.2) +
  geom_sf(data = as_tracks(sperm_points, crs), colour = color, alpha = 0.6, linewidth = 0.35) +
  geom_sf_text(data = names_of_places, aes(label = name), family = "Lexend Deca Light", size = 4.6, lineheight = 1,
               colour = c(land_text, land_text, gray_text, land_text)) +
  geom_sf(data = pointer, colour = land_text, linewidth = 0.4) +
  coord_sf(crs = crs, xlim = c(-2000, 2000), ylim = c(-1500, 1500), expand = FALSE) +
  map_theme + labs(title = "43 sperm whales", subtitle = "2007 to 2013")
save_figure(overview, "sperm_all", 8, 6.7)

# One gulf. If a whale is given, its track is in the species color and the other tracks are gray.
gulf <- function(name, years, lon, lat, whale = NULL, title = name) {
  crs <- sprintf("+proj=laea +lat_0=%s +lon_0=%s +datum=WGS84 +units=km", lat, lon)
  p <- filter(sperm_points, region == name)
  tracks <- as_tracks(p, crs)
  tags <- filter(p, source == "tagging position")
  if (!is.null(whale)) tags <- slice_head(filter(p, whale_id == whale), n = 1)
  plot <- ggplot() +
    geom_sf(data = st_transform(st_crop(land, c(xmin = lon - 10, xmax = lon + 10, ymin = lat - 8, ymax = lat + 8)), crs),
            fill = land_fill, colour = land_line, linewidth = 0.2) +
    geom_sf(data = tracks, colour = if (is.null(whale)) color else other_tracks, alpha = 0.6, linewidth = 0.4)
  if (!is.null(whale)) plot <- plot + geom_sf(data = filter(tracks, whale_id == whale), colour = color, linewidth = 0.9)
  plot +
    geom_sf(data = st_transform(tags, crs), shape = 21, colour = background, fill = ink, size = 2.6, stroke = 0.5) +
    annotate("rect", xmin = 158, xmax = 282, ymin = -252, ymax = -212, fill = background) +
    annotate("segment", x = 170, xend = 270, y = -240, yend = -240, colour = ink, linewidth = 0.8) +
    annotate("text", x = 220, y = -226, label = "100 km", family = "Lexend Deca Light", size = 4.2, colour = ink) +
    coord_sf(crs = crs, xlim = c(-310, 310), ylim = c(-260, 260), expand = FALSE) +
    map_theme + labs(title = title, subtitle = years)
}
places <- list("Gulf of California" = c(-111.8, 28.1), "Gulf of Mexico" = c(-89.4, 28.1))
save_gulf <- function(file, name, ...) save_figure(gulf(name, lon = places[[name]][1], lat = places[[name]][2], ...), file, 8, 7.4)
save_gulf("sperm_california", "Gulf of California", years = "26 whales, 2007 and 2008")
save_gulf("sperm_mexico", "Gulf of Mexico", years = "17 whales, 2011 to 2013")
for (i in 1:2) {
  e <- examples[i, ]
  save_gulf(c("sperm_far", "sperm_near")[i], e$region, whale = e$whale_id,
            title = c("The farthest distance", "The lowest distance each day")[i],
            years = paste0("One whale in the ", e$region, ", ", round(e$track_days), " days"))
}

save_figure(day_chart(measures, color, 55), "sperm_distance", 6.6, 6.2)

# ---- All species: maps ----

species_names <- c("Balaenoptera musculus" = "Blue", "Balaenoptera musculus brevicauda" = "Pygmy blue",
                   "Megaptera novaeangliae" = "Humpback", "Balaenoptera physalus" = "Fin",
                   "Physeter macrocephalus" = "Sperm", "Eubalaena australis" = "Southern right")
all <- bind_rows(
  mutate(read_clean("blue_ne_pacific"), species = "Balaenoptera musculus", region = "Northeast Pacific"),
  bind_rows(lapply(c("fin_and_blue_whales", "humpback_whales", "pygmy_blue_whales", "sperm_whales", "southern_right_whales"), read_clean))
) |>
  mutate(species = species_names[species], main = region == "Northeast Pacific" | species == "Humpback")
stopifnot(!anyNA(all$species), n_distinct(all$species, all$whale_id) == 289)
crs <- "+proj=eqearth +lon_0=180 +datum=WGS84"
world <- ne_countries(scale = 110, returnclass = "sf") |>
  st_geometry() |> st_make_valid() |> st_break_antimeridian(lon_0 = 180) |> st_transform(crs)
to_map <- function(d) st_transform(st_as_sf(d, coords = c("lon", "lat"), crs = 4326), crs)
daily <- all |>
  group_by(species, whale_id, day = as.Date(time)) |> slice(1) |> ungroup() |>
  add_count(species, name = "locations") |> arrange(species == "Sperm", desc(locations)) |> to_map()
edges <- st_coordinates(to_map(data.frame(lon = c(75, 290, 180, 180), lat = c(-10, -10, -76, 58))))
species_map <- function(shown, labels, title) {
  p <- ggplot() + geom_sf(data = world, fill = land_fill, colour = land_line, linewidth = 0.2)
  if (!all(shown)) p <- p + geom_sf(data = daily[!shown, ], colour = other_tracks, size = 0.4)
  p +
    geom_sf(data = daily[shown, ], aes(colour = species), size = 0.6, alpha = 0.7) +
    geom_sf_label(data = to_map(labels), aes(label = label, colour = species), family = "Lexend Deca Medium", size = 5,
                  fill = background, border.colour = NA, label.padding = unit(3, "pt")) +
    scale_colour_manual(values = species_colors, guide = "none") +
    coord_sf(crs = crs, xlim = edges[1:2, 1], ylim = edges[3:4, 2], expand = FALSE) +
    map_theme + labs(title = title)
}
labels <- tribble(
  ~lon, ~lat, ~label,
  206.5, 24, "Blue",
  272, 22.5, "Sperm",
  254, 32.5, "Fin",
  91, -22, "Pygmy blue",
  174, -26, "Humpback",
  97, -53, "Southern right",
  102, -70, "Antarctic blue",
  223, 29, "Other blue"
) |>
  mutate(species = ifelse(grepl(" blue", label) & label != "Pygmy blue", "Blue", label))
draw <- function(file, shown, names, title) {
  save_figure(species_map(shown, filter(labels, label %in% names), title), file, 8.4, 6.8)
}
draw("species_all", rep(TRUE, nrow(daily)), setdiff(labels$label, "Other blue"), "289 whales, 1993 to 2016")
draw("species_blue", daily$region == "Northeast Pacific", "Blue", "143 blue whales")
draw("species_humpback", daily$species == "Humpback", "Humpback", "50 humpback whales")
draw("species_other", !daily$main, setdiff(labels$label, c("Blue", "Humpback")), "96 other whales")

# ---- All species: charts of the change ----

read_whales <- function(file) read_csv(file, show_col_types = FALSE, col_types = cols(whale_id = "c"))
changes <- bind_rows(
  mutate(read_whales("data/processed/blue_comparison_whales.csv"), species = "Blue whales"),
  mutate(filter(read_whales("data/processed/humpback_comparison_whales.csv"), rule == "main"), species = "Humpback whales")
) |>
  select(species, whale_id, area, distance, g, straightness) |>
  pivot_longer(c(distance, g, straightness), names_to = "measure") |>
  pivot_wider(names_from = area, values_from = value) |>
  mutate(change = Migration - Feeding, species = factor(species, c("Humpback whales", "Blue whales")))
change_chart <- function(name, title, step, digits) {
  d <- filter(changes, measure == name)
  means <- d |>
    group_by(species) |>
    summarise(mean = mean(change), low = t.test(change)$conf.int[1], high = t.test(change)$conf.int[2])
  print(as.data.frame(means), digits = 2)
  plus <- function(x) ifelse(x > 0, paste0("+", x), x)
  ggplot(d, aes(change, species)) +
    geom_vline(xintercept = 0, colour = middle_line, linewidth = 0.6) +
    geom_point(aes(colour = species), size = 3.4, alpha = 0.45) +
    geom_segment(data = means, aes(x = low, xend = high, yend = species), colour = ink, linewidth = 1.2, position = position_nudge(y = 0.17)) +
    geom_point(data = means, aes(mean), colour = ink, size = 4.4, position = position_nudge(y = 0.17)) +
    geom_text(data = means, aes(mean, label = paste0("+", sprintf(paste0("%.", digits, "f"), mean))),
              family = "Lexend Deca Medium", size = 5.6, colour = ink, position = position_nudge(y = 0.3)) +
    geom_text(data = means, aes(-Inf, label = species, colour = species), hjust = 0, family = "Lexend Deca Medium", size = 5.4,
              position = position_nudge(y = 0.46)) +
    scale_colour_manual(values = c("Blue whales" = species_colors[["Blue"]], "Humpback whales" = species_colors[["Humpback"]]), guide = "none") +
    scale_x_continuous(breaks = scales::breaks_width(step), labels = plus) +
    scale_y_discrete(labels = NULL, expand = expansion(add = c(0.3, 0.6))) +
    labs(title = title, x = "Migration area minus feeding area", y = NULL) +
    chart_theme
}
save_figure(change_chart("distance", "Change of the distance each day (km)", 50, 0), "species_distance", 6.6, 5.8)
save_figure(change_chart("g", "Change of move persistence", 0.25, 2), "species_persistence", 6.6, 5.8)
save_figure(change_chart("straightness", "Change of straightness", 0.25, 2), "species_straightness", 6.6, 5.8)
