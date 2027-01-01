# Draw the figures and make the data file for the Movement Model page (movement-model.qmd).
# Input:  data/processed/blue_suitable_locations.csv
# Output: website/story/model_*.png, website/map/model.json
# Run from the project folder: source("R/41_model_page.R")
# The simulation runs the movement model 360 times and needs about 10 minutes.

library(jsonlite)
source("R/model_functions.R")
source("R/model_version.R")
source("R/page_figures.R")

# ---- One real whale ----

# The same example whale as on the Methods page. The maps show 20 days: the end of feeding and the start of migration.
whale <- "2007CA-Bmu-10838"
from <- as.POSIXct("2007-10-20", tz = "UTC")
to <- as.POSIXct("2007-11-09", tz = "UTC")
locations <- read_csv("data/processed/blue_suitable_locations.csv", show_col_types = FALSE) |>
  filter(whale_id == whale) |> group_by(part) |> filter(n() >= 20, min(time) < from) |> ungroup()
data <- to_model_data(locations)
fit <- fit_ssm(data, spdf = FALSE, model = "mp", time.step = time_step_hours, control = ssm_control(verbose = 0))
stopifnot(isTRUE(fit$converged), isTRUE(fit$pdHess))
model <- as.data.frame(grab(fit, "predicted"))
saved <- read_csv("data/processed/blue_move_persistence.csv", show_col_types = FALSE) |> filter(id == data$id[1]) |> arrange(date)
stopifnot(nrow(saved) == nrow(model), all(abs(saved$g - model$g) < 0.01))   # the same result as in the analysis
numbers <- fit$ssm[[1]]$par[, 1]
print(round(numbers, 3))

# The model uses a Mercator map in km. All figures use the same map, so the sizes of the errors are correct.
crs <- "+proj=merc +lon_0=0 +datum=WGS84 +units=km"
place <- function(d) { p <- st_coordinates(st_transform(st_as_sf(d, coords = c("lon", "lat"), crs = 4326), crs)); mutate(d, x = p[, 1], y = p[, 2]) }
groups <- c("3" = "Class 3, 2 or 1", "2" = "Class 3, 2 or 1", "1" = "Class 3, 2 or 1", "0" = "Class 0", "A" = "Class A or B", "B" = "Class A or B")
seen <- place(data) |> filter(date >= from, date < to) |>
  left_join(emf(), by = "lc") |>
  mutate(name = factor(groups[lc], unique(groups)), sd_x = numbers[["tau_x"]] * emf.x, sd_y = numbers[["tau_y"]] * emf.y)
shown <- place(model) |> filter(date >= from, date < to)
cat("Locations in the maps:", nrow(seen), " model locations:", nrow(shown), "\n")
print(count(seen, lc))

ellipses <- function(x, y, sd_x, sd_y, id, name = NA, times = 1.96) {
  turn <- seq(0, 2 * pi, length.out = 60)
  bind_rows(lapply(seq_along(x), function(i) data.frame(id = id[i], name = name[if (length(name) > 1) i else 1],
    x = x[i] + times * sd_x[i] * cos(turn), y = y[i] + times * sd_y[i] * sin(turn))))
}
all_x <- range(c(seen$x - 45, seen$x + 45)); all_y <- range(c(seen$y - 45, seen$y + 45))
half <- max(diff(all_x) / 2 / 6.2, diff(all_y) / 2 / 6.6)
xlim <- mean(all_x) + c(-1, 1) * half * 6.2; ylim <- mean(all_y) + c(-1, 1) * half * 6.6
land <- ne_countries(scale = 10, returnclass = "sf") |> st_geometry() |> st_make_valid() |>
  st_crop(xmin = -130, xmax = -105, ymin = 20, ymax = 42) |> st_transform(crs)
bar <- 100 / cos(31.5 * pi / 180)   # 100 km at 31.5 degrees north on this map
bar_x <- xlim[1] + 30; bar_y <- ylim[1] + 35
step_map <- function(title, subtitle, colors, ...) {
  ggplot() + geom_sf(data = land, fill = land_fill, colour = land_line, linewidth = 0.25) + list(...) +
    annotate("segment", x = bar_x, xend = bar_x + bar, y = bar_y, yend = bar_y, colour = ink, linewidth = 0.9) +
    annotate("text", x = bar_x + bar / 2, y = bar_y + 17, label = "100 km", family = "Lexend Deca Light", size = 4.4, colour = ink) +
    coord_sf(crs = crs, xlim = xlim, ylim = ylim, expand = FALSE) +
    scale_fill_manual(values = colors, drop = FALSE) + scale_colour_manual(values = colors, drop = FALSE, guide = "none") +
    guides(fill = guide_legend(override.aes = list(size = 4, alpha = 1))) +
    labs(title = title, subtitle = subtitle) + map_theme +
    theme(legend.position = "bottom", legend.title = element_blank(), legend.margin = margin(4, 0, 8, 0), legend.text = element_text(size = 13, colour = ink))
}
save_step <- function(plot, name) save_figure(plot, paste0("model_", name), 6.2, 8)
points <- function(d, size = 2.6) geom_point(data = d, aes(x, y, fill = name), shape = 21, colour = background, stroke = 0.3, size = size, show.legend = TRUE)
class_colors <- setNames(c("#3fc48a", "#f5dc5a", "#ff86cf"), levels(seen$name))
save_step(step_map("Locations from the tag", sprintf("%d locations in 20 days", nrow(seen)), class_colors,
                   geom_path(data = seen, aes(x, y), colour = other_tracks, linewidth = 0.4), points(seen)), "locations")
errors <- ellipses(seen$x, seen$y, seen$sd_x, seen$sd_y, seq_len(nrow(seen)), as.character(seen$name)) |> mutate(name = factor(name, levels(seen$name)))
save_step(step_map("Location errors", "The true location is probably inside the ellipse", class_colors,
                   geom_polygon(data = errors, aes(x, y, group = id, colour = name, fill = name), alpha = 0.10, linewidth = 0.4, show.legend = FALSE), points(seen, 2)), "errors")
two <- c("Locations from the tag" = other_dots, "Model locations" = "#fdf6b2")
certain <- ellipses(shown$x, shown$y, shown$x.se, shown$y.se, seq_len(nrow(shown)))
both <- bind_rows(mutate(seen, name = names(two)[1]), mutate(shown, name = names(two)[2])) |> mutate(name = factor(name, names(two)))
save_step(step_map("Model locations", "One location for each 12 hours. Ellipses: 95% confidence intervals.", two,
                   geom_polygon(data = certain, aes(x, y, group = id), fill = "#fdf6b2", colour = "#fdf6b2", alpha = 0.08, linewidth = 0.3),
                   geom_path(data = shown, aes(x, y), colour = "#fdf6b2", linewidth = 0.5), points(both, 2.3)), "estimates")
classes <- c("0 to 0.25", "0.25 to 0.5", "0.5 to 0.75", "0.75 to 1")
colored <- mutate(shown, name = cut(g, c(0, 0.25, 0.5, 0.75, 1), include.lowest = TRUE, labels = classes))
save_step(step_map("Move persistence", "Blue: turns often. Yellow: swims straight.", setNames(c("#5a9be6", "#53b8c4", "#a8dfa6", "#fdf6b2"), classes),
                   geom_path(data = shown, aes(x, y), colour = gray_text, linewidth = 0.4), points(colored, 3)), "persistence")

band <- mutate(model, low = plogis(logit_g - 1.96 * logit_g.se), high = plogis(logit_g + 1.96 * logit_g.se))
cat("Width of the 95% interval of move persistence, middle value:", round(median(band$high - band$low), 2), "\n")
uncertain <- ggplot(band, aes(date, g)) +
  annotate("rect", xmin = from, xmax = to, ymin = 0, ymax = 1, fill = "#1d4f7f", alpha = 0.7) +
  geom_ribbon(aes(ymin = low, ymax = high), fill = "#fdf6b2", alpha = 0.22) +
  geom_line(colour = "#fdf6b2", linewidth = 1.1) +
  annotate("text", x = from + (to - from) / 2, y = 0.05, label = "Days of the maps", family = "Lexend Deca Light", size = 4.2, colour = ink) +
  scale_y_continuous(limits = c(0, 1), breaks = seq(0, 1, 0.25)) + scale_x_datetime(date_labels = "%b", date_breaks = "1 month") +
  labs(title = "Move persistence with its 95% confidence interval", x = NULL, y = NULL) + chart_theme +
  theme(panel.grid.major.x = element_blank(), panel.grid.major.y = element_line(colour = grid_line, linewidth = 0.3))
save_figure(uncertain, "model_uncertainty", 6.2, 5.6)

# ---- Simulated whales with a known answer ----

# Each whale travels for 15 days (0.9), turns for 15 days (0.3) and travels again for 15 days (0.9).
# The tag sends 1, 3 or 10 locations each day, and the locations have a good, a mixed or a low quality.
blue_classes <- read_csv("data/processed/blue_suitable_locations.csv", show_col_types = FALSE) |>
  filter(!is.na(argos_class)) |> count(argos_class) |> mutate(share = n / sum(n))
print(as.data.frame(blue_classes), digits = 2)
error_km <- c("3" = 0.49, "2" = 1.01, "1" = 1.20, "0" = 4.18, "A" = 6.19, "B" = 10.28)   # as in R/simulation_functions.R
qualities <- list(good = c("3" = 1), mixed = setNames(blue_classes$share, blue_classes$argos_class), low = c("B" = 1))
days <- 45
true_g <- rep(c(0.9, 0.3, 0.9), each = 30)
simulate <- function(number) {
  set.seed(number)
  repeat {
    move <- matrix(rnorm(2, 0, 13.6), 1)
    for (i in seq_along(true_g)) move <- rbind(move, true_g[i] * move[i, ] + rnorm(2, 0, 13.6))
    path <- apply(move, 2, cumsum)
    if (max(abs(path)) < 1500) return(path)
  }
}
observe <- function(path, number, each_day, quality) {
  set.seed(1000 * number + each_day)
  hours <- sort(runif(each_day * days, 0, days * 24))
  lc <- sample(names(quality), length(hours), replace = TRUE, prob = quality)
  grid <- (seq_len(nrow(path)) - 1) * 12
  noise <- function() error_km[lc] / 1.52 * rt(length(hours), df = 5) / sqrt(5 / 3)
  x <- approx(grid, path[, 1], hours)$y + noise(); y <- approx(grid, path[, 2], hours)$y + noise()
  lat <- 28 + y / 111.3
  data.frame(id = paste0("sim", number), date = as.POSIXct("2007-07-01", tz = "UTC") + hours * 3600, lc,
             lon = -125 + x / (111.3 * cos(28 * pi / 180)), lat)
}
settings <- expand.grid(number = 1:40, each_day = c(1, 3, 10), quality = names(qualities), stringsAsFactors = FALSE)
jobs <- lapply(seq_len(nrow(settings)), function(i) {
  s <- settings[i, ]
  d <- observe(simulate(s$number), s$number, s$each_day, qualities[[s$quality]])
  d$id <- paste(s$number, s$each_day, s$quality)
  list(d = d, version = chosen_version)
})
results <- fit_many(jobs, workers = 4)
names(results) <- sapply(results, function(r) r$checks$id[1])
results <- results[sapply(jobs, function(j) j$d$id[1])]
to_km <- function(lon, lat) list(x = round((lon + 125) * 111.3 * cos(28 * pi / 180), 1), y = round((lat - 28) * 111.3, 1))
start <- as.POSIXct("2007-07-01", tz = "UTC")
day_of <- function(date) as.numeric(difftime(date, start, units = "days"))
summaries <- bind_rows(lapply(seq_along(results), function(i) {
  e <- results[[i]]$estimates
  if (!results[[i]]$checks$usable) return(mutate(settings[i, ], usable = FALSE))
  turns <- day_of(e$date) >= 15 & day_of(e$date) < 30
  mutate(settings[i, ], usable = TRUE, travel = mean(e$g[!turns]), turn = mean(e$g[turns]))
}))
table <- summaries |> group_by(each_day, quality) |>
  summarise(usable = sum(usable), correct = sum(travel > turn, na.rm = TRUE), travel = mean(travel, na.rm = TRUE), turn = mean(turn, na.rm = TRUE), .groups = "drop")
print(as.data.frame(table), digits = 2)

# The page shows the first simulated whale with a usable result for all settings
example <- summaries |> group_by(number) |> filter(all(usable)) |> pull(number) |> min()
cat("Example whale:", example, "\n")
path <- simulate(example)
cases <- lapply(which(settings$number == example), function(i) {
  s <- settings[i, ]; d <- jobs[[i]]$d; r <- results[[i]]
  t <- filter(table, each_day == s$each_day, quality == s$quality)
  out <- list(each_day = s$each_day, quality = s$quality, seen = to_km(d$lon, d$lat), usable = r$checks$usable,
              whales = list(usable = t$usable, correct = t$correct, travel = round(t$travel, 2), turn = round(t$turn, 2)))
  if (r$checks$usable) {
    e <- r$estimates
    logit <- qlogis(e$g); se <- e$logit_g.se
    out$model <- c(to_km(e$lon, e$lat), list(day = round(day_of(e$date), 2), g = round(e$g, 3),
                   low = round(plogis(logit - 1.96 * se), 3), high = round(plogis(logit + 1.96 * se), 3)))
  }
  out
})
classes <- emf() |> filter(lc %in% c("3", "2", "1", "0", "A", "B")) |> transmute(class = lc, factor = round((emf.x + emf.y) / 2, 1))
write_json(list(path = list(x = round(path[, 1], 1), y = round(path[, 2], 1)), cases = cases, classes = classes, whales = 40),
           "website/map/model.json", auto_unbox = TRUE, digits = NA)
cat("Size of the data file:", round(file.size("website/map/model.json") / 1024), "KB\n")
