# Find the stops of blue, humpback and pygmy blue whales in the migration area, with one definition (docs/stops.md).
# The rule was fixed before the test. First, the definition is checked with simulated whales.
# Stop: 3 days or more in which all daily locations are within 30 km of their middle point.
# Input:  the clean tracks in data/processed/
# Output: data/processed/stops.csv, figures/stops_map.png, tables in the console
# Run from the project folder: source("R/38_stops.R") (about 5 minutes)

library(readr)
library(ggplot2)
library(patchwork)
library(rnaturalearth)
source("R/font.R")
source("R/area_functions.R")
source("R/measure_functions.R")

# ---- Daily locations in the migration area ----

read_locations <- function(name) {
  read_csv(file.path("data/processed", paste0(name, ".csv")), show_col_types = FALSE, col_types = cols(whale_id = "c", argos_class = "c")) |>
    mutate(day = as.Date(time), month = as.integer(format(time, "%m")))
}
# The best location of each day is used. The first 3 days after tagging are not used.
# A run has no gap of two or more days. Each whale has a run with 10 or more daily locations.
daily <- bind_rows(
  mutate(add_area(read_locations("blue_ne_pacific"), rule), group = "Blue"),
  mutate(add_humpback_area(read_locations("humpback_whales")), group = "Humpback"),
  mutate(add_pygmy_area(read_locations("pygmy_blue_whales")), group = "Pygmy blue")) |>
  group_by(group, whale_id) |>
  filter(day >= min(day) + 3) |>
  ungroup() |>
  filter(area == "Migration") |>
  mutate(lc = if_else(source == "argos", coalesce(argos_class, "B"), "G"),
         quality = match(lc, c("G", "3", "2", "1", "0", "A", "B")),
         from_noon = abs(as.numeric(time) %% 86400 - 43200)) |>
  arrange(group, whale_id, day, quality, from_noon) |>
  distinct(group, whale_id, day, .keep_all = TRUE) |>
  group_by(group, whale_id) |>
  mutate(run = cumsum(c(1, as.numeric(diff(day)) > 2))) |>
  group_by(group, whale_id, run) |>
  mutate(n = n()) |>
  group_by(group, whale_id) |>
  filter(max(n) >= 10, n >= 3) |>
  ungroup() |>
  select(group, whale_id, run, day, lon, lat, lc)

# ---- Definition of a stop ----

# The longest stop of a run is found first, then the stops before and after it.
# Fixed before the check: a stop has 3 or more daily locations (2 or more for the limit of 2 days).
find_stops <- function(d, limit_km, limit_days) {
  least <- min(3, limit_days)
  n <- nrow(d)
  if (n < least) return(NULL)
  day <- as.numeric(d$day)
  best <- NULL
  for (i in 1:(n - least + 1)) {
    for (j in n:(i + least - 1)) {
      days <- day[j] - day[i] + 1
      if (days < limit_days || (!is.null(best) && days < best$days)) break
      k <- i:j
      lon <- mean(d$lon[k])
      lat <- mean(d$lat[k])
      radius <- max(distance_km(lon, lat, d$lon[k], d$lat[k]))
      if (radius <= limit_km) {
        if (is.null(best) || days > best$days || radius < best$radius) {
          best <- list(i = i, j = j, days = days, lon = lon, lat = lat, radius = radius)
        }
        break
      }
    }
  }
  if (is.null(best)) return(NULL)
  bind_rows(
    if (best$i > least) find_stops(d[1:(best$i - 1), ], limit_km, limit_days),
    data.frame(start = d$day[best$i], end = d$day[best$j], days = best$days, lon = best$lon, lat = best$lat, radius = best$radius),
    if (best$j <= n - least) find_stops(d[(best$j + 1):n, ], limit_km, limit_days))
}
all_stops <- function(d, limit_km = 30, limit_days = 3) {
  bind_rows(lapply(split(d, paste(d$group, d$whale_id, d$run)), function(x) {
    stops <- find_stops(x, limit_km, limit_days)
    if (is.null(stops)) return(NULL)
    cbind(group = x$group[1], whale_id = x$whale_id[1], run = x$run[1], stops)
  }))
}

# ---- First check: simulated whales on the real days ----

# Fixed before the check: 50 to 100 km each day, a daily change of 20% in speed and 15 degrees in heading.
# In a stop, a whale moves around one place (standard deviation 8 km on each axis).
# A true stop is found if a measured stop has half of its days or more.
error_km <- c(G = 0.01, "3" = 0.49, "2" = 1.01, "1" = 1.2, "0" = 4.18, A = 6.19, B = 10.28) / 1.52
simulate_stop <- function(x, with_stop) {
  first <- min(x$day)
  n <- as.numeric(max(x$day) - first) + 1
  km <- runif(1, 50, 100) * exp(rnorm(n, -0.02, 0.2))
  heading <- runif(1, 0, 2 * pi) + cumsum(rnorm(n, 0, 15 * pi / 180))
  if (with_stop) {
    longest <- names(which.max(table(x$run)))
    limits <- range(as.numeric(x$day[x$run == longest] - first) + 1)
    days <- min(sample(3:10, 1), diff(limits) + 1)
    start <- limits[1] + sample.int(diff(limits) + 2 - days, 1) - 1
    km[intersect((start + 1):(start + days), 1:n)] <- 0
  }
  east <- cumsum(km * cos(heading))
  north <- cumsum(km * sin(heading))
  if (with_stop) {
    k <- start:(start + days - 1)
    east[k] <- east[start] + rnorm(days, 0, 8)
    north[k] <- north[start] + rnorm(days, 0, 8)
  }
  i <- as.numeric(x$day - first) + 1
  e <- error_km[x$lc]
  # Near the equator, 1 degree is about 111 km on both axes
  x$lon <- (east[i] + e * rt(nrow(x), 5) / sqrt(5 / 3)) / 111.2
  x$lat <- (north[i] + e * rt(nrow(x), 5) / sqrt(5 / 3)) / 111.2
  stops <- all_stops(x)
  if (!with_stop) return(nrow(stops) > 0)
  if (!nrow(stops)) return(FALSE)
  true_start <- first + start - 1
  shared <- as.numeric(pmin(stops$end, true_start + days - 1) - pmax(stops$start, true_start)) + 1
  max(shared, 0) >= days / 2
}
whales <- split(daily, paste(daily$group, daily$whale_id))
set.seed(31)
false_stops <- replicate(60, sapply(whales, simulate_stop, with_stop = FALSE))
true_stops <- replicate(60, sapply(whales, simulate_stop, with_stop = TRUE))
cat("\nSimulated travelling whales with a false stop, %:", round(100 * mean(false_stops), 1),
    "\nTrue stops found, %:", round(100 * mean(true_stops), 1), "\n")

# ---- Real whales ----

track_days <- daily |>
  group_by(group, whale_id, run) |>
  summarise(days = as.numeric(max(day) - min(day)) + 1, .groups = "drop_last") |>
  summarise(track_days = sum(days), .groups = "drop")
# 95% confidence interval: the whales are resampled 5,000 times
interval <- function(w, f) {
  set.seed(1)
  limits <- quantile(replicate(5000, f(w[sample(nrow(w), replace = TRUE), ])), c(0.025, 0.975), na.rm = TRUE)
  sprintf("%.2f (%.2f to %.2f)", f(w), limits[1], limits[2])
}
count_stops <- function(stops) {
  track_days |>
    left_join(summarise(stops, stops = n(), stop_days = sum(days), .by = c(group, whale_id)), by = c("group", "whale_id")) |>
    mutate(across(c(stops, stop_days), function(v) coalesce(v, 0)))
}
summarise_stops <- function(limit_km, limit_days) {
  stops <- all_stops(daily, limit_km, limit_days)
  w <- count_stops(stops)
  bind_rows(lapply(split(w, w$group), function(v) {
    share <- 100 * binom.test(sum(v$stops > 0), nrow(v))$conf.int
    length_days <- stops$days[stops$group == v$group[1]]
    data.frame(group = v$group[1], limit_km, limit_days, whales = nrow(v), with_stop = sum(v$stops > 0),
               percent = sprintf("%.0f (%.0f to %.0f)", 100 * mean(v$stops > 0), share[1], share[2]),
               stops_in_10_days = interval(v, function(x) 10 * sum(x$stops) / sum(x$track_days)),
               percent_of_time = interval(v, function(x) 100 * sum(x$stop_days) / sum(x$track_days)),
               mean_days = round(mean(length_days), 1), longest_days = max(length_days))
  }))
}
cat("\nMain definition\n")
print(summarise_stops(30, 3), row.names = FALSE)
cat("\nOther limits\n")
bind_rows(summarise_stops(20, 3), summarise_stops(50, 3), summarise_stops(30, 2), summarise_stops(30, 5)) |>
  arrange(group, limit_km, limit_days) |>
  print(row.names = FALSE)

stops <- all_stops(daily)
write_csv(stops, "data/processed/stops.csv")
cat("\nMean length of a stop, days\n")
for (g in unique(stops$group)) {
  by_whale <- split(stops$days[stops$group == g], factor(stops$whale_id[stops$group == g], unique(stops$whale_id[stops$group == g])))
  set.seed(2)
  means <- replicate(3000, mean(unlist(sample(by_whale, replace = TRUE))))
  cat(g, round(mean(unlist(by_whale)), 1), "(", round(quantile(means, c(0.025, 0.975)), 1), ")\n")
}

# This comparison was added after the rule, so it is a description
w <- count_stops(stops)
blue_whales <- filter(w, group == "Blue")
humpbacks <- filter(w, group == "Humpback")
share <- function(v) 100 * sum(v$stop_days) / sum(v$track_days)
set.seed(3)
differences <- replicate(5000, share(slice_sample(blue_whales, prop = 1, replace = TRUE)) - share(slice_sample(humpbacks, prop = 1, replace = TRUE)))
cat("\nTime in stops, blue minus humpback, percentage points:", round(share(blue_whales) - share(humpbacks)),
    "(", round(quantile(differences, c(0.025, 0.975))), ")\n")

# ---- Map ----

land <- ne_countries(scale = 50, returnclass = "sf")
draw_map <- function(name, lon, lat, lon_labels, color) {
  ggplot() +
    geom_sf(data = land, fill = "#e4e3df", colour = "#c9c8c2", linewidth = 0.2) +
    geom_point(data = filter(stops, group == name), aes(lon, lat, size = days), shape = 21, fill = color,
               colour = "white", alpha = 0.75, stroke = 0.4) +
    coord_sf(xlim = lon, ylim = lat, expand = FALSE) +
    scale_x_continuous(breaks = lon_labels) +
    scale_size_area(max_size = 9, limits = c(0, 25), breaks = c(3, 7, 14, 25), name = "Length of the stop (days)",
                    guide = if (name == "Humpback") guide_legend(override.aes = list(fill = "#777777")) else "none") +
    labs(title = name, x = NULL, y = NULL) +
    theme_minimal(base_size = 11) +
    theme(panel.grid = element_line(colour = "#eeeeea"), plot.title = element_text(face = "bold", size = 11))
}
map <- draw_map("Blue", c(-124, -108), c(20, 35), c(-120, -112), "#2a78d6") +
  draw_map("Humpback", c(140, 175), c(-62, -28), c(145, 155, 165), "#1b8a6b") +
  draw_map("Pygmy blue", c(106, 132), c(-38, -10), c(110, 120, 130), "#b8741a") +
  plot_layout(guides = "collect") &
  theme(legend.position = "bottom")
ggsave("figures/stops_map.png", map, width = 10, height = 4.6, dpi = 200, bg = "white")
