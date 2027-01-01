# Check if the whale tracks fit three methods of the AniMove course:
# hidden Markov models, step selection functions and continuous-time models (R package ctmm).
# The script measures gaps, track length, location accuracy and the number of whales with both areas.
# It does NOT compare the movement in the feeding area with the movement in the migration area.
# Input:  the clean tracks in data/processed/
# Output: data/processed/method_data_fit_whales.csv, tables in the console
# Run from the project folder: source("R/31_method_data_fit.R")

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
})
source("R/clean_functions.R")
source("R/area_functions.R")
source("R/measure_functions.R")

step_hours <- 12      # the time step of the current model
min_area_days <- 5    # as in the current comparison
# Typical error for each location class, in km (the same values as in R/simulation_functions.R)
error_km <- c("G" = 0.01, "3" = 0.49, "2" = 1.01, "1" = 1.20, "0" = 4.18, "A" = 6.19, "B" = 10.28)

read_tracks <- function(file) {
  read_csv(file.path("data/processed", file), show_col_types = FALSE,
           col_types = cols(whale_id = "c", argos_class = "c"))
}
no_area <- function(d) mutate(d, area = "Not used")
fin_and_blue <- read_tracks("fin_and_blue_whales.csv")
groups <- list(
  "Blue (NE Pacific)" = list(d = read_tracks("blue_ne_pacific.csv"), area = function(d) add_area(d, rule)),
  "Humpback" = list(d = read_tracks("humpback_whales.csv"), area = add_humpback_area),
  "Pygmy blue" = list(d = read_tracks("pygmy_blue_whales.csv"), area = add_pygmy_area),
  "Blue (other datasets)" = list(d = filter(fin_and_blue, species != "Balaenoptera physalus"), area = no_area),
  "Fin" = list(d = filter(fin_and_blue, species == "Balaenoptera physalus"), area = no_area),
  "Sperm" = list(d = read_tracks("sperm_whales.csv"), area = no_area),
  "Southern right" = list(d = read_tracks("southern_right_whales.csv"), area = no_area)
)

# ---- Gaps, length and accuracy of each whale ----

# Times on a regular grid, and the hours to the nearest real location
grid_check <- function(t, hours) {
  grid <- seq(t[1], max(t), by = hours)
  sapply(grid, function(g) min(abs(t - g)))
}

# Half of the track time is in gaps longer than this. It shows long pauses that the middle gap hides.
half_time_gap <- function(t) {
  gaps <- sort(diff(t))
  gaps[which(cumsum(gaps) >= sum(gaps) / 2)[1]]
}

fit_of_part <- function(x) {
  t <- as.numeric(x$time) / 3600
  near <- grid_check(t, step_hours)
  near_day <- grid_check(t, 24)
  lc <- ifelse(x$source %in% c("gps", "tagging position"), "G", ifelse(is.na(x$argos_class), "B", x$argos_class))
  real <- near <= 3
  data.frame(
    group = x$group[1], whale_id = x$whale_id[1], part = x$part[1], locations = nrow(x),
    days = (max(t) - min(t)) / 24, median_gap = median(diff(t)), long_gap = half_time_gap(t), accurate = sum(lc %in% c("G", "3", "2", "1")),
    # A point of the grid is supported if a real location is within half a step
    grid = length(near), supported = sum(near <= step_hours / 2),
    grid_day = length(near_day), supported_day = sum(near_day <= 12),
    # A real step has a real location within 3 hours of its start and of its end
    steps = length(near) - 1, real_steps = sum(real[-1] & real[-length(real)]),
    steps_day = length(near_day) - 1,
    real_steps_day = sum(near_day[-1] <= 3 & near_day[-length(near_day)] <= 3),
    error = median(error_km[lc])
  )
}

tracks <- bind_rows(lapply(names(groups), function(name) {
  suitable_parts(groups[[name]]$d) |>
    mutate(group = name, month = as.integer(format(time, "%m")), day = as.Date(time)) |>
    groups[[name]]$area() |>
    select(group, whale_id, part, time, day, lon, lat, argos_class, source, area)
}))
parts <- bind_rows(lapply(split(tracks, paste(tracks$group, tracks$whale_id, tracks$part)), fit_of_part))

# Days and locations in each area. This is the amount of data, not the movement.
areas <- tracks |>
  group_by(group, whale_id) |>
  summarise(feed_days = n_distinct(day[area == "Feeding"]), mig_days = n_distinct(day[area == "Migration"]),
            feed_locations = sum(area == "Feeding"), mig_locations = sum(area == "Migration"), .groups = "drop") |>
  mutate(both = feed_days >= min_area_days & mig_days >= min_area_days)

whales <- parts |>
  group_by(group, whale_id) |>
  summarise(parts = n(), median_gap = weighted.mean(median_gap, locations), long_gap = weighted.mean(long_gap, locations), days = sum(days),
            accurate = sum(accurate) / sum(locations), supported = sum(supported) / sum(grid),
            supported_day = sum(supported_day) / sum(grid_day),
            real_steps = sum(real_steps), real_step_share = sum(real_steps) / sum(steps),
            real_steps_day = sum(real_steps_day), real_step_share_day = sum(real_steps_day) / sum(steps_day),
            error = weighted.mean(error, locations), locations = sum(locations), .groups = "drop") |>
  left_join(areas, by = c("group", "whale_id")) |>
  mutate(group = factor(group, names(groups)))

show <- function(d) {
  d |>
    group_by(group) |>
    summarise(whales = n(), gap_hours = round(median(median_gap), 1), long_gap = round(median(long_gap), 1), per_day = round(median(locations / days), 1),
              track_days = round(median(days)), accurate_share = round(median(accurate), 2), supported_share = round(median(supported), 2),
              supported_80 = sum(supported >= 0.8), day_share = round(median(supported_day), 2),
              day_80 = sum(supported_day >= 0.8), real_12h = round(median(real_step_share), 2),
              real_24h = round(median(real_step_share_day), 2), steps_30 = sum(real_steps >= 30),
              steps_day_30 = sum(real_steps_day >= 30), error_km = round(median(error), 1),
              loc_20_each = sum(feed_locations >= 20 & mig_locations >= 20)) |>
    as.data.frame() |>
    print()
}
cat("\nAll whales with a suitable track part\n")
show(whales)
cat("\nOnly whales with", min_area_days, "or more days in both areas\n")
show(filter(whales, both))

write_csv(whales, "data/processed/method_data_fit_whales.csv")
saveRDS(tracks, "data/processed/method_data_fit_tracks.rds")
