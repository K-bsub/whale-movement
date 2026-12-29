# Test the three versions of the model on simulated tracks, where we know the correct answer.
# Each simulated whale changes between two types of movement:
#   travel (move persistence 0.9) and turns (move persistence 0.3)
# The times and the Argos classes come from the real tracks, so the gaps are realistic.
# Output: data/processed/simulation_checks.csv and tables in the console
# Run from the project folder: source("R/06b_simulate_tracks.R")   (about 2 minutes)

library(readr)
source("R/model_functions.R")
set.seed(2027)

number_of_tracks <- 90
persistence_travel <- 0.9
persistence_turns <- 0.3
step_km <- 13.6  # gives a speed of about 3.7 km/h for travel and 1.7 km/h for turns

# Typical location error (km, 68 percent of the locations) from Costa et al. (2010)
error_km <- c("G" = 0.01, "3" = 0.49, "2" = 1.01, "1" = 1.20, "0" = 4.18, "A" = 6.19, "B" = 10.28)

simulate_track <- function(real, name) {
  hours <- as.numeric(difftime(real$date, real$date[1], units = "hours"))
  n <- ceiling(max(hours) / time_step_hours) + 1
  # The type of movement changes after 5 to 15 days
  type <- character(0)
  current <- sample(c("travel", "turns"), 1)
  while (length(type) < n) {
    type <- c(type, rep(current, sample(10:30, 1)))
    current <- setdiff(c("travel", "turns"), current)
  }
  type <- type[1:n]
  g <- ifelse(type == "travel", persistence_travel, persistence_turns)
  move <- matrix(0, n, 2)
  move[1, ] <- rnorm(2, 0, step_km)
  for (i in 2:n) move[i, ] <- g[i] * move[i - 1, ] + rnorm(2, 0, step_km)
  path <- apply(move, 2, cumsum)
  grid <- (seq_len(n) - 1) * time_step_hours
  # Add a location error. A few errors are large, as in real Argos data.
  sd_km <- error_km[real$lc] / 1.52
  x <- approx(grid, path[, 1], hours)$y + sd_km * rt(length(hours), df = 5) / sqrt(5 / 3)
  y <- approx(grid, path[, 2], hours)$y + sd_km * rt(length(hours), df = 5) / sqrt(5 / 3)
  lat <- 28 + y / 111.3
  list(
    data = data.frame(id = name, date = real$date, lc = real$lc,
                      lon = -125 + x / (111.3 * cos(lat * pi / 180)), lat = lat),
    truth = data.frame(id = name, date = real$date[1] + grid * 3600, type = type)
  )
}

model_data <- to_model_data(read_csv("data/processed/blue_suitable_locations.csv", show_col_types = FALSE))
track_parts <- Filter(function(d) nrow(d) >= 20, split(model_data, model_data$id))
tracks <- list()
while (length(tracks) < number_of_tracks) {
  track <- simulate_track(track_parts[[sample(length(track_parts), 1)]], paste0("sim", length(tracks) + 1))
  # Use only tracks that stay in normal latitudes and have both types of movement
  if (all(abs(track$data$lat) < 60) && n_distinct(track$truth$type) == 2) tracks[[length(tracks) + 1]] <- track
}

jobs <- list()
for (version in versions) {
  for (track in tracks) jobs[[length(jobs) + 1]] <- list(d = track$data, version = version)
}
results <- fit_many(jobs)
truth <- bind_rows(lapply(tracks, `[[`, "truth"))
estimates <- bind_rows(lapply(results, `[[`, "estimates"))
checks <- bind_rows(lapply(results, `[[`, "checks"))

# Match each estimate with the correct type at the nearest time
scored <- estimates |>
  inner_join(select(checks, id, version, usable, locations), by = c("id", "version")) |>
  filter(usable) |>
  group_by(id, version) |>
  group_modify(function(d, key) {
    t <- truth[truth$id == key$id, ]
    d$type <- t$type[findInterval(as.numeric(d$date) + 6 * 3600, as.numeric(t$date), all.inside = TRUE)]
    d
  }) |>
  ungroup()

# "correct": how often a travel location has a higher value than a turns location of the same whale
# (50 percent is only chance, 100 percent is always correct)
by_track <- scored |>
  group_by(version, id) |>
  filter(n_distinct(type) == 2) |>
  summarise(
    travel = mean(g[type == "travel"]), turns = mean(g[type == "turns"]),
    correct = mean(outer(g[type == "travel"], g[type == "turns"], ">")), .groups = "drop"
  )
write_csv(by_track, "data/processed/simulation_checks.csv")

report <- function(d) {
  d |>
    group_by(version = factor(version, versions)) |>
    summarise(tracks = n(), travel = round(mean(travel), 2), turns = round(mean(turns), 2),
              difference = round(mean(travel - turns), 2), correct_percent = round(100 * mean(correct)),
              direction_correct_percent = round(100 * mean(travel > turns)), .groups = "drop") |>
    as.data.frame() |>
    print()
}
cat("\nCorrect values: travel", persistence_travel, "and turns", persistence_turns, "\n")
cat("\nUsable tracks of", number_of_tracks, "\n")
print(tapply(checks$usable, checks$version, sum))
cat("\nAll usable tracks of each version\n")
report(by_track)
cat("\nOnly the tracks that are usable for all three versions\n")
report(by_track |> group_by(id) |> filter(n() == length(versions)) |> ungroup())
