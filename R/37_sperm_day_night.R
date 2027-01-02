# Compare the travel speed of sperm whales during the day and the night (docs/sperm_day_night.md).
# The rule was fixed before the test. Only GPS locations are used. First, the method is checked with simulated whales.
# Input:  data/processed/sperm_whales.csv
# Output: data/processed/sperm_day_night.csv (one row for each whale), tables in the console
# Run from the project folder: source("R/37_sperm_day_night.R") (about 1 minute)

library(readr)
source("R/measure_functions.R")

# Height of the sun above the horizon, in degrees
sun_height <- function(time, lon, lat) {
  p <- pi / 180
  days <- as.numeric(time) / 86400 + 2440587.5 - 2451545
  mean_lon <- (280.46 + 0.9856474 * days) %% 360
  anomaly <- ((357.528 + 0.9856003 * days) %% 360) * p
  sun_lon <- (mean_lon + 1.915 * sin(anomaly) + 0.02 * sin(2 * anomaly)) * p
  tilt <- 23.439 * p
  ascension <- atan2(cos(tilt) * sin(sun_lon), cos(sun_lon))
  declination <- asin(sin(tilt) * sin(sun_lon))
  star_time <- (18.697374558 + 24.06570982441908 * days) %% 24
  hour_angle <- (star_time * 15 + lon) * p - ascension
  asin(sin(lat * p) * sin(declination) + cos(lat * p) * cos(declination) * cos(hour_angle)) / p
}

# Steps of 1.5 to 2.5 hours without overlap. Each step uses the location that is nearest to 2 hours later.
# Day: the sun is above the horizon at both ends. Night: it is more than 6 degrees below the horizon at both ends.
make_steps <- function(x) {
  t <- as.numeric(x$time) / 3600
  i <- 1
  steps <- list()
  while (i < length(t)) {
    later <- t - t[i]
    possible <- which(later >= 1.5 & later <= 2.5)
    if (length(possible)) {
      j <- possible[which.min(abs(later[possible] - 2))]
      steps[[length(steps) + 1]] <- c(i, j)
      i <- j
    } else {
      i <- i + 1
    }
  }
  if (!length(steps)) return(NULL)
  a <- sapply(steps, `[`, 1)
  b <- sapply(steps, `[`, 2)
  sun <- sun_height(x$time, x$lon, x$lat)
  middle <- x$time[a] + (t[b] - t[a]) * 1800
  data.frame(whale_id = x$whale_id[1], region = x$region[1], start = a, end = b, hours = t[b] - t[a],
             date = as.Date(middle + x$lon[a] * 240), # local date, from the longitude
             period = case_when(sun[a] > 0 & sun[b] > 0 ~ "Day", sun[a] < -6 & sun[b] < -6 ~ "Night"))
}

# One value for each step. The steps of each whale use the locations of this whale in the list.
for_each_step <- function(steps, whales, f) {
  out <- numeric(nrow(steps))
  for (id in unique(steps$whale_id)) {
    k <- steps$whale_id == id
    x <- whales[[id]]
    out[k] <- f(x$lon[steps$start[k]], x$lat[steps$start[k]], x$lon[steps$end[k]], x$lat[steps$end[k]])
  }
  out
}
speed <- function(steps, whales) for_each_step(steps, whales, distance_km) / steps$hours

# Mean of each whale by day and by night, then a 95% confidence interval for the difference
whale_means <- function(steps, value) {
  steps |>
    mutate(value = value) |>
    group_by(region, whale_id) |>
    summarise(day = mean(value[period == "Day"]), night = mean(value[period == "Night"]), .groups = "drop")
}
compare <- function(w) {
  test <- t.test(w$day, w$night, paired = TRUE)
  data.frame(number = nrow(w), day = mean(w$day), night = mean(w$night), difference = unname(test$estimate),
             low = test$conf.int[1], high = test$conf.int[2], p = test$p.value)
}

locations <- read_csv("data/processed/sperm_whales.csv", show_col_types = FALSE, col_types = cols(whale_id = "c", argos_class = "c")) |>
  filter(source == "gps") |>
  arrange(whale_id, time)
whales <- split(locations, locations$whale_id)
all_steps <- bind_rows(lapply(whales, make_steps)) |>
  filter(!is.na(period)) |>
  arrange(whale_id, start)

# Whales with 5 or more dates that have a day step and a night step. Only these dates are used.
steps <- all_steps |>
  group_by(whale_id, date) |>
  filter(all(c("Day", "Night") %in% period)) |>
  group_by(whale_id) |>
  filter(n_distinct(date) >= 5) |>
  ungroup()
cat("Whales:", n_distinct(steps$whale_id), " steps:", nrow(steps), "\n")

# ---- First check: simulated whales at the real times ----

# Fixed before the check: slow (1.5 km/h) and fast (4 km/h) periods of 6 hours on average, a change of heading
# in each 10 minutes, and a GPS error of 50 m. night_speed is the night speed divided by the day speed.
simulate_whale <- function(x, night_speed) {
  t <- as.numeric(x$time) / 600
  grid <- seq(floor(min(t)), ceiling(max(t)))
  n <- length(grid)
  change <- runif(n) < 1 / 36
  fast <- (cumsum(change) + (runif(1) < 0.5)) %% 2
  km <- c(1.5, 4)[fast + 1] / 6 * exp(rnorm(1, 0, 0.2))
  if (night_speed < 1) {
    sun <- sun_height(as.POSIXct(grid * 600, origin = "1970-01-01", tz = "UTC"), mean(x$lon), mean(x$lat))
    km <- km * ifelse(sun < 0, night_speed, 1)
  }
  heading <- runif(1, 0, 2 * pi) + cumsum(rnorm(n, 0, c(40, 15)[fast + 1] * pi / 180))
  east <- approx(grid, cumsum(km * cos(heading)), t)$y + rnorm(length(t), 0, 0.05)
  north <- approx(grid, cumsum(km * sin(heading)), t)$y + rnorm(length(t), 0, 0.05)
  lat <- mean(x$lat)
  list(lon = mean(x$lon) + east / (111.2 * cos(lat * pi / 180)), lat = lat + north / 111.2)
}
cat("\nSimulated sets with a difference (p < 0.05), %\n")
used <- whales[unique(steps$whale_id)]
for (night_speed in c(1, 0.9, 0.8)) {
  p <- sapply(1:200, function(k) {
    set.seed(5e5 + 1e4 * night_speed * 10 + k)
    compare(whale_means(steps, speed(steps, lapply(used, simulate_whale, night_speed))))$p
  })
  cat("night speed", 100 * night_speed, "% of the day speed:", 100 * mean(p < 0.05), "\n")
}

# ---- Real whales ----

result <- whale_means(steps, speed(steps, whales)) |>
  left_join(summarise(locations, first_day = as.Date(min(time)), .by = whale_id), by = "whale_id")
write_csv(result, "data/processed/sperm_day_night.csv")
groups <- result |>
  group_by(region, first_day) |>
  summarise(day = mean(day), night = mean(night), .groups = "drop")
cat("\nSpeed in km/h. The first row is the main value. The other rows are descriptions.\n")
bind_rows("All whales" = compare(result),
          "Gulf of California" = compare(filter(result, region == "Gulf of California")),
          "Gulf of Mexico" = compare(filter(result, region == "Gulf of Mexico")),
          "Same first day and place" = compare(groups), .id = "whales") |>
  mutate(across(where(is.numeric), function(v) round(v, 2))) |>
  print()
cat("\nWhales that were faster at night\n")
print(as.data.frame(summarise(result, faster_at_night = sum(night > day), whales = n(), .by = region)))
cat("\nTrue difference that is found in 80% of such tests, km/h:",
    round(power.t.test(n = nrow(result), power = 0.8, type = "paired", sd = sd(result$day - result$night))$delta, 2), "\n")

# Turning angle: the change of heading between two steps in a row in the same period (0 = straight).
# Whales with 5 or more days and 5 or more nights with such steps.
heading <- function(lon1, lat1, lon2, lat2) {
  p <- pi / 180
  atan2(sin((lon2 - lon1) * p) * cos(lat2 * p),
        cos(lat1 * p) * sin(lat2 * p) - sin(lat1 * p) * cos(lat2 * p) * cos((lon2 - lon1) * p)) / p
}
turns <- all_steps |>
  mutate(heading = for_each_step(all_steps, whales, heading)) |>
  group_by(whale_id) |>
  mutate(next_step = lead(start) == end & lead(period) == period,
         turn = abs((lead(heading) - heading + 180) %% 360 - 180)) |>
  filter(next_step) |>
  filter(n_distinct(date[period == "Day"]) >= 5, n_distinct(date[period == "Night"]) >= 5) |>
  ungroup()
cat("\nTurning angle, degrees\n")
print(mutate(compare(whale_means(turns, turns$turn)), across(where(is.numeric), function(v) round(v, 1))))
