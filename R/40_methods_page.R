# Draw the figures and make the data file for the Methods page (methods.qmd).
# The page follows one blue whale through the steps of the method.
# Input:  data/raw/blue_ne_pacific/, data/processed/ (scripts 02, 04, 07, 09 and 20)
# Output: website/story/method_*.png, website/map/methods.json
# Run from the project folder: source("R/40_methods_page.R")

library(tidyr)
library(jsonlite)
source("R/clean_functions.R")
source("R/area_functions.R")
source("R/page_figures.R")

# ---- Data of the example whale ----

# The example is the whale with the most days in both areas. The blue whale page shows the same whale.
by_whale <- read_csv("data/processed/blue_comparison_whales.csv", show_col_types = FALSE)
whale <- by_whale |> group_by(whale_id) |> summarise(days = min(days)) |> slice_max(days, n = 1, with_ties = FALSE) |> pull(whale_id)

everything <- read_csv("data/raw/blue_ne_pacific/locations.csv", show_col_types = FALSE) |>
  transmute(whale_id = `individual-local-identifier`, time = timestamp, lon = `location-long`, lat = `location-lat`,
            argos_class = `argos:lc`) |>
  filter(whale_id == whale, !is.na(lon), !is.na(lat))
checked <- read_blue()                                     # all whales after cleaning steps 1 to 3
one <- filter(checked, whale_id == whale)
clean <- filter(read_clean("blue_ne_pacific"), whale_id == whale)
parts <- filter(read_clean("blue_suitable_locations"), whale_id == whale) |> group_by(part) |> filter(n() >= 20) |> ungroup()
model <- read_csv("data/processed/blue_move_persistence.csv", show_col_types = FALSE) |>
  filter(whale_id == whale, locations >= 20) |>
  arrange(date) |>
  mutate(month = as.integer(format(date, "%m"))) |>
  add_area(rule)
gaps <- as.numeric(diff(clean$time), units = "days")
values <- filter(by_whale, whale_id == whale)
cat("Example whale:", whale, "\n")
print(c(raw = nrow(everything), after_step_3 = nrow(one), clean = nrow(clean), gaps_over_3_days = sum(gaps > 3),
        longest_gap = round(max(gaps), 1), parts = n_distinct(parts$part), in_parts = nrow(parts), model_locations = nrow(model)))
print(as.data.frame(values), digits = 3)
print(table(model$area))

# ---- Maps ----

crs <- "+proj=laea +lat_0=28 +lon_0=-116 +datum=WGS84 +units=km"
place <- function(d) st_transform(st_as_sf(d, coords = c("lon", "lat"), crs = 4326), crs)
track <- function(d, ...) {
  place(d) |> group_by(...) |> filter(n() > 1) |> summarise(do_union = FALSE, .groups = "drop") |> st_cast("LINESTRING")
}
land <- ne_countries(scale = 50, returnclass = "sf") |>
  st_geometry() |>
  st_crop(xmin = -170, xmax = -60, ymin = -10, ymax = 70) |>
  st_transform(crs)
names_of_places <- place(data.frame(name = c("United States", "Mexico", "California"), lon = c(-111, -106, -119.6), lat = c(38, 27.5, 36.6)))
# All maps have the same size and place, so that they change smoothly on the page
view <- st_coordinates(place(clean))
middle <- c(mean(range(view[, 1])), mean(range(view[, 2])))
half <- max(diff(range(view[, 2])) / 2 * 1.12, diff(range(view[, 1])) / 2 * 1.12 * 7.1 / 6.2)
outside <- st_coordinates(place(everything))
outside <- abs(outside[, 1] - middle[1]) > half * 6.2 / 7.1 | abs(outside[, 2] - middle[2]) > half
cat("Raw locations outside the map:", sum(outside), "\n")

step_map <- function(title, subtitle, ...) {
  ggplot() +
    geom_sf(data = land, fill = land_fill, colour = land_line, linewidth = 0.25) +
    list(...) +
    geom_sf_text(data = names_of_places, aes(label = name), family = "Lexend Deca Light", size = 4.6, colour = land_text) +
    coord_sf(crs = crs, xlim = middle[1] + c(-1, 1) * half * 6.2 / 7.1, ylim = middle[2] + c(-1, 1) * half, expand = FALSE) +
    labs(title = title, subtitle = subtitle) + map_theme +
    theme(legend.position = "bottom", legend.title = element_blank(), legend.margin = margin(4, 0, 8, 0),
          legend.text = element_text(size = 13, colour = ink))
}
save_step <- function(plot, name) save_figure(plot, name, 6.2, 8)
dots <- function(d, colour, size = 1.9) geom_sf(data = place(d), shape = 21, fill = colour, colour = background, stroke = 0.3, size = size)
# Dots with a list of the colors below the map. "name" is the group of each dot.
dots_with_key <- function(d, colors, size = 2.1) list(
  geom_sf(data = place(mutate(d, name = factor(name, names(colors)))), aes(fill = name), shape = 21, colour = background, stroke = 0.3, size = size, show.legend = "point"),
  scale_fill_manual(values = colors, drop = FALSE), guides(fill = guide_legend(override.aes = list(size = 4))))
path <- function(d, colour = other_dots) geom_sf(data = track(d, whale_id), colour = colour, linewidth = 0.35)

count <- function(n, word) paste(format(n, big.mark = ","), word)
save_step(step_map("The data from the tag", count(nrow(everything), "locations"), path(everything), dots_with_key(mutate(everything, name = "Locations from the tag"), c("Locations from the tag" = ink))), "method_raw")

key <- function(d) anti_join(everything, d, by = c("time", "lon", "lat"))
removed <- key(clean)
both <- bind_rows(mutate(clean, name = "Kept"), mutate(removed, name = "Removed"))
save_step(step_map("After data cleaning", paste(nrow(clean), "locations kept,", nrow(removed), "removed"),
                   path(clean),
                   dots_with_key(both, c("Kept" = ink, "Removed" = "#ff86cf"))), "method_clean")

unused <- anti_join(clean, parts, by = "time")
in_parts <- mutate(parts, name = paste("Part", dense_rank(part)))
part_colors <- setNames(rep(c("#9ff0ff", "#f5dc5a", "#3fc48a", "#ff86cf", "#5cb0ff", "#ff9a5c"), length.out = n_distinct(in_parts$name)), unique(in_parts$name))
save_step(step_map("Parts of the track", paste0(n_distinct(parts$part), " part", if (n_distinct(parts$part) > 1) "s", " with enough locations"),
                   if (nrow(unused) > 0) dots(unused, other_tracks),
                   geom_sf(data = track(in_parts, name), aes(colour = name), linewidth = 0.4, show.legend = FALSE),
                   geom_sf(data = place(in_parts), aes(fill = name), shape = 21, colour = background, stroke = 0.3, size = 2.1),
                   scale_fill_manual(values = part_colors), scale_colour_manual(values = part_colors),
                   guides(fill = guide_legend(override.aes = list(size = 4)))), "method_parts")

model_path <- geom_sf(data = track(model, id), colour = gray_text, linewidth = 0.35)
cleaned_and_model <- bind_rows(mutate(parts, name = "Cleaned locations"), mutate(model, name = "Model locations"))
save_step(step_map("The movement model", paste("One location for each 12 hours,", nrow(model), "locations"), model_path,
                   dots_with_key(cleaned_and_model, c("Cleaned locations" = other_tracks, "Model locations" = "#fdf6b2"))), "method_model")

classes <- c("0 to 0.25", "0.25 to 0.5", "0.5 to 0.75", "0.75 to 1")
shown <- mutate(model, name = cut(g, c(0, 0.25, 0.5, 0.75, 1), include.lowest = TRUE, labels = classes))
save_step(step_map("Move persistence", "Blue: turns often. Yellow: swims straight.", model_path,
                   dots_with_key(shown, setNames(c("#5a9be6", "#53b8c4", "#a8dfa6", "#fdf6b2"), classes), 2.5)), "method_persistence")

area_colors <- c("Feeding area" = blue, "Migration area" = orange, "Not used" = other_dots)
named <- mutate(model, name = factor(c("Feeding" = "Feeding area", "Migration" = "Migration area", "Not used" = "Not used")[area], names(area_colors)))
save_step(step_map("The two areas", "The areas depend on the place and the month", model_path,
                   dots_with_key(named, area_colors, 2.5)), "method_areas")

# ---- Chart with the values of the example whale ----

means <- named |> filter(area != "Not used") |> group_by(name) |>
  summarise(g = mean(g), start = min(date), end = max(date), .groups = "drop")
stopifnot(all(abs(means$g - values$g[match(sub(" area", "", means$name), values$area)]) < 1e-6))
chart <- ggplot(named, aes(date, g)) +
  geom_line(aes(group = id), colour = chart_line, linewidth = 0.4) +
  geom_point(aes(fill = name), shape = 21, colour = background, stroke = 0.3, size = 2.4, show.legend = TRUE) +
  geom_segment(data = means, aes(x = start, xend = end, y = g, yend = g), colour = ink, linewidth = 1.3) +
  geom_text(data = means, aes(x = start + (end - start) / 2, y = 1.07, label = sprintf("Mean: %.2f", g)),
            family = "Lexend Deca Medium", size = 4.8, colour = ink) +
  scale_fill_manual(values = area_colors, name = NULL, drop = FALSE) +
  scale_y_continuous(limits = c(0, 1.1), breaks = seq(0, 1, 0.25)) +
  scale_x_datetime(date_labels = "%b", date_breaks = "1 month") +
  guides(fill = guide_legend(override.aes = list(size = 4))) +
  labs(title = "Move persistence of this whale", x = NULL, y = NULL) +
  chart_theme + theme(legend.position = "bottom", panel.grid.major.x = element_blank(),
                      panel.grid.major.y = element_line(colour = grid_line, linewidth = 0.3),
                      legend.text = element_text(colour = ink))
save_figure(chart, "method_values", 6.2, 5.6)

# ---- Data of the interactive parts ----

# Speed limit: the locations of the example whale that each limit removes, and the count for all blue whales
limits <- c(5, 8, 10, 12, 15, 20, 25, 30)
speed <- lapply(limits, function(limit) {
  kept <- filter_path(one, limit)
  all <- nrow(filter_path_all(checked, limit))
  list(limit = limit, removed = I(which(!one$time %in% kept$time) - 1), all = nrow(checked) - all,
       percent = round(100 * (1 - all / nrow(checked)), 1))
})
stopifnot(nrow(one) - length(speed[[which(limits == 15)]]$removed) == nrow(clean))
print(sapply(speed, function(s) c(limit = s$limit, here = length(s$removed), all = s$all, percent = s$percent)))

# Area rule: one location for each day of the whales with a suitable track part, and its area with each test
tests <- list("Main result" = list(), "Limits 5 degrees north" = list(move_lat = 5), "Limits 5 degrees south" = list(move_lat = -5),
              "Months 1 month earlier" = list(move_month = -1), "Months 1 month later" = list(move_month = 1))
codes <- c("Not used" = 0, "Feeding" = 1, "Migration" = 2)
daily <- read_clean("blue_suitable_locations") |>
  group_by(whale_id, part) |> filter(n() >= 20) |>
  group_by(whale_id, day = as.Date(time)) |> slice_head(n = 1) |> ungroup() |>
  mutate(month = as.integer(format(time, "%m")))
areas <- lapply(tests, function(t) paste(codes[do.call(add_area, c(list(daily, rule), t))$area], collapse = ""))

# Sensitivity check: the result of each test. The files have "feeding minus migration", so the sign changes here.
read_tests <- function(name) {
  read_csv(file.path("data/processed", paste0(name, "_comparison.csv")), show_col_types = FALSE) |>
    transmute(test, measure = sub(" \\(.*", "", measure), whales, change = -difference, from = -high, to = -low) |>
    mutate(across(c(change, from, to), \(v) round(v, 4)))
}
write_json(list(
  whale = list(lon = round(one$lon, 2), lat = round(one$lat, 2)), speed = speed, checked = nrow(checked),
  days = list(lon = round(daily$lon, 1), lat = round(daily$lat, 1)), areas = areas,
  tests = list(blue = read_tests("blue"), humpback = read_tests("humpback"))
), "website/map/methods.json", auto_unbox = TRUE, digits = NA)
cat("Size of the data file:", round(file.size("website/map/methods.json") / 1024), "KB, days:", nrow(daily), "\n")
