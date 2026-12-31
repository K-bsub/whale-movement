# Draw the maps and the charts of four species pages: humpback, fin, pygmy blue and southern right whales.
# On these pages, the map or the chart changes when the reader scrolls.
# Input:  data/processed/ (clean datasets, humpback_suitable_locations.csv, humpback_comparison_whales.csv, pygmy_whales.csv)
# Output: website/story/humpback_*.png, fin_*.png, pygmy_*.png, right_*.png, tables in the console
# Run from the project folder: source("R/28_species_pages.R")

library(tidyr)
source("R/page_figures.R")
source("R/area_functions.R")

humpback <- read_clean("humpback_whales")
fin <- filter(read_clean("fin_and_blue_whales"), species == "Balaenoptera physalus")
pygmy <- read_clean("pygmy_blue_whales") |> mutate(month = as.integer(format(time, "%m")))
right <- read_clean("southern_right_whales")

# ---- Simple measures ----

summarise_whales <- function(m) {
  k <- filter(m, measured_days >= min_days)
  data.frame(whales = nrow(m), median_days = median(m$track_days), longest_days = max(m$track_days),
             median_farthest_km = median(m$farthest_km), highest_farthest_km = max(m$farthest_km),
             measured_whales = nrow(k), km_each_day = mean(k$km_each_day),
             lowest = if (nrow(k)) min(k$km_each_day) else NA, highest = if (nrow(k)) max(k$km_each_day) else NA)
}
measures <- lapply(list(Humpback = humpback, Fin = fin, "Pygmy blue" = pygmy, "Southern right" = right), function(d) {
  left_join(measure_all(d), distinct(d, whale_id, region), by = "whale_id")
})
for (name in names(measures)) {
  cat("\n", name, "\n", sep = "")
  print(summarise_whales(measures[[name]]), digits = 3)
  by_place <- split(measures[[name]], measures[[name]]$region)
  print(bind_rows(lapply(by_place, summarise_whales), .id = "place"), digits = 3)
}
north_whales <- unique(pygmy$whale_id[pygmy$lat > -10])
cat("\nPygmy blue whales with locations north of 10 degrees south:", length(north_whales), "\n")
print(as.data.frame(distinct(right, whale_id, region)))
print(right |> group_by(region) |> summarise(first = min(time), last = max(time)) |> as.data.frame())

# ---- Map functions ----

all_land <- st_make_valid(st_geometry(ne_countries(scale = 50, returnclass = "sf")))
# A view is the center of the map and its size in km
view <- function(lon, lat, width, height, land = all_land) {
  crs <- sprintf("+proj=laea +lat_0=%s +lon_0=%s +datum=WGS84 +units=km", lat, lon)
  box <- c(xmin = max(-180, lon - 75), xmax = min(180, lon + 75), ymin = max(-85, lat - 50), ymax = min(85, lat + 50))
  list(crs = crs, width = width, height = height, land = st_transform(st_crop(land, box), crs))
}
to_points <- function(d, v) st_transform(st_as_sf(d, coords = c("lon", "lat"), crs = 4326), v$crs)
# A line connects two locations only if the gap is 3 days or less
to_lines <- function(d, v) {
  d |>
    group_by(whale_id) |>
    mutate(part = cumsum(coalesce(as.numeric(difftime(time, lag(time), units = "days")) > 3, FALSE))) |>
    group_by(whale_id, part) |>
    filter(n() > 1) |>
    ungroup() |>
    to_points(v) |>
    group_by(whale_id, part) |>
    summarise(do_union = FALSE, .groups = "drop") |>
    st_cast("LINESTRING")
}
paths <- function(d, v, colour, width = 0.5, alpha = 0.7) {
  list(geom_sf(data = to_lines(d, v), colour = colour, linewidth = width, alpha = alpha),
       geom_sf(data = to_points(d, v), colour = colour, size = width))
}
starts <- function(d, v) {
  first <- slice_head(group_by(d, whale_id), n = 1)
  geom_sf(data = to_points(first, v), shape = 21, colour = background, fill = ink, size = 2.8, stroke = 0.5)
}
names_on_map <- function(d, v, colour = land_text) {
  geom_sf_text(data = to_points(d, v), aes(label = name), family = "Lexend Deca Light", size = 4.6, colour = colour, lineheight = 1)
}
scale_bar <- function(v, km) {
  x <- v$width / 2 * 0.94
  y <- -v$height / 2 * 0.93
  list(annotate("rect", xmin = x - km - v$width * 0.02, xmax = x + v$width * 0.02, ymin = y - v$height * 0.02, ymax = y + v$height * 0.05, fill = background),
       annotate("segment", x = x - km, xend = x, y = y, yend = y, colour = ink, linewidth = 0.8),
       annotate("text", x = x - km / 2, y = y + v$height * 0.025, label = paste(scales::comma(km), "km"),
                family = "Lexend Deca Light", size = 4.2, colour = ink))
}
save_map <- function(name, v, title, subtitle, ...) {
  plot <- ggplot() +
    geom_sf(data = v$land, fill = land_fill, colour = land_line, linewidth = 0.2) +
    list(...) +
    coord_sf(crs = v$crs, xlim = c(-1, 1) * v$width / 2, ylim = c(-1, 1) * v$height / 2, expand = FALSE) +
    map_theme + labs(title = title, subtitle = subtitle)
  save_figure(plot, name, 7.6, 7.6 * v$height / v$width + 0.85)
}
# Farthest distance of each whale from its first location
farthest_chart <- function(m, colour) {
  m <- arrange(m, farthest_km) |> mutate(order = row_number())
  ggplot(m, aes(farthest_km, order)) +
    geom_segment(aes(x = 0, xend = farthest_km, yend = order), colour = chart_line, linewidth = 0.5) +
    geom_point(colour = colour, size = 3.8) +
    geom_text(aes(label = paste0(round(track_days), " days, ", region)), hjust = 0, nudge_x = max(m$farthest_km) * 0.03,
              family = "Lexend Deca Light", size = 4.2, colour = ink) +
    scale_x_continuous(limits = c(0, max(m$farthest_km) * 1.62), expand = c(0, 0), labels = scales::comma,
                       breaks = \(x) scales::breaks_extended(4)(c(0, max(m$farthest_km)))) +
    scale_y_continuous(breaks = NULL, expand = expansion(add = 0.7)) +
    labs(title = "Farthest distance from the first location", x = "Distance (km)", y = NULL) +
    chart_theme
}

# ---- Humpback whales ----

color <- species_colors[["Humpback"]]
v <- view(152, -45, 5600, 6900)
places <- names_on_map(data.frame(lon = c(139, 167, 135), lat = c(-27, -38.5, -70.5), name = c("Australia", "New\nZealand", "Antarctica")), v, c(land_text, gray_text, land_text))
areas <- read_clean("humpback_suitable_locations")
latitude <- function(degrees) {
  lines <- lapply(degrees, function(y) st_linestring(cbind(seq(90, 230, 1), -y)))
  list(geom_sf(data = st_transform(st_sfc(lines, crs = 4326), v$crs), colour = middle_line, linetype = "dashed", linewidth = 0.4),
       names_on_map(data.frame(lon = c("25" = 132, "45" = 126, "60" = 116)[as.character(degrees)], lat = -degrees + 1.4,
                               name = paste0(degrees, "\u00b0S")), v, ifelse(degrees == 25, land_text, gray_text)))
}
area_map <- function(name, title, subtitle, shown, colour, degrees) {
  save_map(name, v, title, subtitle, latitude(degrees), paths(humpback, v, other_tracks, alpha = 1),
           geom_sf(data = to_points(shown, v), colour = colour, size = 0.8), places)
}
save_map("humpback_all", v, "50 humpback whales", "2008 to 2011", paths(humpback, v, color), places)
area_map("humpback_migration", "Migration area", "25 to 60\u00b0S, October to December", filter(areas, area == "Migration"), orange, c(25, 60))
area_map("humpback_feeding", "Feeding area", "South of 60\u00b0S, November to May", filter(areas, area == "Feeding"), blue, 60)
area_map("humpback_check_area", "Smaller migration area", "45 to 60\u00b0S, October to December",
         filter(areas, area == "Migration", lat <= -45), orange, c(45, 60))

values <- read_csv("data/processed/humpback_comparison_whales.csv", show_col_types = FALSE)
titles <- c(distance = "Distance each day (km)", g = "Move persistence (0 to 1)", straightness = "Straightness (0 to 1)")
area_chart <- function(which_rule, columns) {
  d <- filter(values, rule == which_rule) |>
    pivot_longer(all_of(columns), names_to = "measure") |>
    mutate(measure = factor(titles[measure], titles))
  means <- summarise(group_by(d, measure, area), value = mean(value), .groups = "drop") |>
    mutate(label = ifelse(value > 1, sprintf("%.0f", value), sprintf("%.2f", value)))
  ggplot(d, aes(area, value)) +
    geom_line(aes(group = whale_id), colour = color, alpha = 0.35, linewidth = 0.6) +
    geom_point(colour = color, alpha = 0.35, size = 2) +
    geom_line(data = means, aes(group = 1), colour = color, linewidth = 1.6) +
    geom_point(data = means, colour = color, size = 5) +
    geom_text(data = means, aes(label = label, hjust = ifelse(area == "Feeding", 1.45, -0.45)),
              family = "Lexend Deca Medium", size = 5.4, colour = ink) +
    facet_wrap(~measure, scales = "free_y") +
    expand_limits(y = 0) +
    scale_y_continuous(expand = expansion(mult = c(0, 0.05))) +
    scale_x_discrete(labels = c("Feeding\narea", "Migration\narea")) +
    labs(x = NULL, y = NULL) +
    chart_theme +
    theme(strip.text = element_text(family = "Lexend Deca Medium", size = 15, colour = ink, hjust = 0, margin = margin(0, 0, 10, 0)),
          panel.grid.major.x = element_blank(), panel.grid.major.y = element_line(colour = grid_line, linewidth = 0.3),
          axis.text.x = element_text(size = 14, colour = ink), panel.spacing = unit(24, "pt"))
}
save_figure(area_chart("main", "distance"), "humpback_distance", 6.6, 6.2)
save_figure(area_chart("main", "g"), "humpback_persistence", 6.6, 6.2)
save_figure(area_chart("check", c("distance", "g")), "humpback_check", 7.6, 6.2)
cat("\nHumpback whales: mean of each area\n")
values |>
  group_by(rule, area) |>
  summarise(across(c(distance, g, straightness), mean), whales = n(), .groups = "drop") |>
  as.data.frame() |>
  print(digits = 3)

# ---- Fin whales ----

color <- species_colors[["Fin"]]
fine_land <- st_make_valid(st_geometry(ne_countries(scale = 10, returnclass = "sf")))
v <- view(-115.5, 31.5, 2300, 2200)
save_map("fin_all", v, "13 fin whales", "2001, 2014 and 2015", paths(fin, v, color), scale_bar(v, 500),
         names_on_map(data.frame(lon = c(-113, -105.5, -117.6), lat = c(37, 27, 29), name = c("United States", "Mexico", "Pacific\nOcean")), v,
                      c(land_text, land_text, gray_text)))
farthest <- slice_max(measures$Fin, farthest_km, n = 1)
gulf <- view(-110.6, 27.2, 1000, 1000, fine_land)
california <- view(-121, 35.8, 1000, 1000, fine_land)
fin_map <- function(name, v, shown, title, subtitle, rest = NULL) {
  save_map(name, v, title, subtitle, if (!is.null(rest)) paths(rest, v, other_tracks, alpha = 1),
           paths(shown, v, color, width = if (is.null(rest)) 0.6 else 1), starts(shown, v), scale_bar(v, 200))
}
fin_map("fin_gulf", gulf, filter(fin, region == "Gulf of California"), "Gulf of California", "8 whales, 2001")
fin_map("fin_california", california, filter(fin, region == "California"), "California", "5 whales, 2014 and 2015")
fin_map("fin_far", california, filter(fin, whale_id == farthest$whale_id), "The farthest distance",
        paste0("One whale off California, ", round(farthest$track_days), " days"), filter(fin, whale_id != farthest$whale_id))
print(as.data.frame(farthest))
print(range(fin$time[fin$whale_id == farthest$whale_id]))
save_figure(farthest_chart(measures$Fin, color), "fin_farthest", 7.2, 6)

# ---- Pygmy blue whales ----

color <- species_colors[["Pygmy blue"]]
v <- view(125, -21, 5000, 5000)
places <- names_on_map(data.frame(lon = c(134, 107), lat = c(-24, -11.5), name = c("Australia", "Indonesia")), v, c(land_text, gray_text))
areas <- add_pygmy_area(pygmy)
pygmy_map <- function(name, title, subtitle, shown, colour) {
  save_map(name, v, title, subtitle, paths(pygmy, v, other_tracks, alpha = 1),
           geom_sf(data = to_points(shown, v), colour = colour, size = 0.8), places)
}
save_map("pygmy_all", v, "24 pygmy blue whales", "2009 to 2016", paths(pygmy, v, color), places)
pygmy_map("pygmy_feeding", "Feeding areas", "Near Perth and off south Australia", filter(areas, area == "Feeding"), blue)
pygmy_map("pygmy_migration", "Migration area", "Between the feeding areas and 10\u00b0S, April to June", filter(areas, area == "Migration"), orange)
save_map("pygmy_indonesia", v, "Indonesia", "5 whales that went north of 10\u00b0S",
         paths(filter(pygmy, !whale_id %in% north_whales), v, other_tracks, alpha = 1),
         paths(filter(pygmy, whale_id %in% north_whales), v, color, width = 0.8), places)
save_figure(day_chart(measures$`Pygmy blue`, color, 75), "pygmy_day", 6.6, 5.8)

five <- read_csv("data/processed/pygmy_whales.csv", show_col_types = FALSE, col_types = cols(whale_id = "c")) |>
  filter(version == source("R/model_version.R")$value, tracks == "all locations")
stopifnot(n_distinct(five$whale_id) == 5, nrow(five) == 10)
order <- five |> group_by(whale_id) |> summarise(change = diff(g[order(area)])) |> arrange(change) |>
  left_join(number_whales(pygmy), by = "whale_id")
stopifnot(!anyNA(order$number))
five_chart <- function(column, limit) {
  d <- mutate(five, value = .data[[column]], row = match(whale_id, order$whale_id))
  wide <- d |> group_by(row) |> summarise(from = value[area == "Feeding"], to = value[area == "Migration"])
  ggplot(d, aes(value, row)) +
    geom_segment(data = wide, aes(x = from, xend = to, yend = row), colour = other_dots, linewidth = 1.2) +
    geom_point(aes(colour = area), size = 5.5) +
    scale_colour_manual(values = c(Feeding = blue, Migration = orange), labels = c("Feeding area", "Migration area"), name = NULL) +
    scale_x_continuous(limits = c(0, limit), expand = expansion(mult = c(0.02, 0.03))) +
    scale_y_continuous(breaks = 1:5, labels = paste("Whale", order$number), expand = expansion(add = 0.6)) +
    labs(title = titles[[column]], x = NULL, y = NULL) +
    chart_theme +
    theme(legend.position = "top", legend.justification = "left", legend.text = element_text(size = 14, colour = ink))
}
save_figure(five_chart("straightness", 1), "pygmy_straightness", 6.6, 5.4)
save_figure(five_chart("distance", 120), "pygmy_distance", 6.6, 5.4)
save_figure(five_chart("g", 1), "pygmy_persistence", 6.6, 5.4)

# ---- Southern right whales ----

color <- species_colors[["Southern right"]]
v <- view(139, -49.5, 5700, 4900)
places <- names_on_map(data.frame(lon = c(133, 164.5, 137), lat = c(-29.5, -42, -68.3), name = c("Australia", "New\nZealand", "Antarctica")), v, c(land_text, gray_text, land_text))
right_map <- function(name, title, subtitle, place) {
  shown <- filter(right, region == place)
  save_map(name, v, title, subtitle, paths(filter(right, region != place), v, other_tracks, alpha = 1),
           paths(shown, v, color, width = 1, alpha = 1), starts(shown, v), places)
}
save_map("right_all", v, "6 southern right whales", "2009 to 2014", paths(right, v, color, width = 0.8, alpha = 1), starts(right, v), places)
right_map("right_auckland", "Auckland Islands", "2 whales, July 2009 to January 2010", "Auckland Islands")
right_map("right_bight", "Head of Bight", "3 whales, September to November 2014", "Head of Bight")
right_map("right_tasmania", "Tasmania", "1 whale, October 2010 to February 2011", "Tasmania")
save_figure(farthest_chart(measures$`Southern right`, color), "right_farthest", 7.2, 4.8)
