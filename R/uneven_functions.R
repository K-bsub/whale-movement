# Functions for the test of uneven numbers of locations (docs/uneven_locations.md). You do not run this file directly.
# The rule was fixed before the test. Choices that the rule did not give are marked "fixed before the test".

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
})
source("R/model_functions.R")
source("R/comparison_functions.R")
source("R/simulation_functions.R")
source("R/measure_functions.R")
source("R/clean_functions.R")

# Make new times for the days of the real whales.
# Fixed before the test: the same number of locations each day (4.5 gives 4 or 5), random times in the day, and
# random classes from the real blue whales. Days that are in no area have the number of the migration area.
make_times <- function(real, migration_rate, ratio, seed) {
  set.seed(seed)
  classes <- real$lc[real$lc != "G"]
  days <- real |>
    mutate(day = as.Date(date)) |>
    count(whale_id, id, day, area) |>
    group_by(whale_id, id, day) |>
    slice_max(n, n = 1, with_ties = FALSE) |>
    ungroup()
  rate <- if_else(days$area == "Feeding", migration_rate * ratio, migration_rate)
  n <- floor(rate) + rbinom(length(rate), 1, rate - floor(rate))
  out <- days[rep(seq_len(nrow(days)), n), c("whale_id", "id", "day", "area")]
  out$date <- as.POSIXct(out$day, tz = "UTC") + round(runif(nrow(out), 0, 86399))
  out$lc <- sample(classes, nrow(out), replace = TRUE)
  out |>
    distinct(id, date, .keep_all = TRUE) |>
    arrange(whale_id, id, date) |>
    select(whale_id, id, date, area, lc)
}

# Keep the best location in each period
best_in <- function(d, hours) {
  period <- floor(as.numeric(d$date) / (hours * 3600))
  quality <- match(d$lc, c("G", "3", "2", "1", "0", "A", "B"))
  d[sort(unlist(tapply(seq_along(quality), period, function(i) i[which.min(quality[i])]))), ]
}

no_result <- data.frame(difference = NA_real_, low = NA_real_, high = NA_real_, p = NA_real_, whales = NA_integer_, slope = NA)
area_at <- function(times, r) r$area[pmax(1, findInterval(as.numeric(times), as.numeric(r$date)))]

# Move persistence: feeding minus migration for all whales of one set
persistence_result <- function(tracks, real) {
  fits <- lapply(tracks, function(d) fit_part(d, "mp, one step", hours = 12))
  ok <- sapply(fits, function(f) f$checks$usable)
  out <- tryCatch({
    e <- bind_rows(lapply(fits[ok], `[[`, "estimates"))
    e$whale_id <- sub("_part.*", "", e$id)
    e$area <- NA_character_
    for (i in unique(e$id)) e$area[e$id == i] <- area_at(e$date[e$id == i], real[real$id == i, ])
    paired(e, "g")
  }, error = function(err) no_result)
  mutate(out, usable = sum(ok), parts = length(ok))
}

# Distance: the straight line between the locations nearest to the start of each 24 hours, as in measure_whale().
# Straightness: the direct distance divided by the path through all locations, in periods of 3 days.
simple_measures <- function(d) {
  t <- as.numeric(d$date) / 86400
  starts <- seq(t[1], max(t), by = 1)
  nearest <- sapply(starts, function(s) which.min(abs(t - s)))
  near <- abs(t[nearest] - starts) <= max_hours / 24
  a <- nearest[-length(nearest)]
  b <- nearest[-1]
  ok <- near[-length(near)] & near[-1] & b > a
  distance <- NULL
  if (any(ok)) {
    km <- distance_km(d$lon[a], d$lat[a], d$lon[b], d$lat[b])
    distance <- data.frame(time = t[a[ok]] + 0.5, km = km[ok] / (t[b] - t[a])[ok])
  }
  straightness <- bind_rows(lapply(split(seq_along(t), floor(t - t[1]) %/% 3), function(i) {
    if (length(i) < 3 || max(t[i]) - min(t[i]) < 1.5) return(NULL)
    k <- i[-length(i)]
    path <- sum(distance_km(d$lon[k], d$lat[k], d$lon[k + 1], d$lat[k + 1]))
    direct <- distance_km(d$lon[i[1]], d$lat[i[1]], d$lon[max(i)], d$lat[max(i)])
    data.frame(time = mean(range(t[i])), straight = direct / path)
  }))
  list(distance = distance, straightness = straightness)
}
simple_result <- function(tracks, real, measure, column) {
  out <- tryCatch({
    e <- bind_rows(lapply(names(tracks), function(i) {
      v <- simple_measures(tracks[[i]])[[measure]]
      if (is.null(v) || !nrow(v)) return(NULL)
      mutate(v, id = i, whale_id = sub("_part.*", "", i), area = area_at(time * 86400, real[real$id == i, ]))
    }))
    paired(e, column)
  }, error = function(err) no_result)
  mutate(out, usable = NA, parts = NA)
}

# One simulated set of whales. A finished set is saved, so the test can continue after a stop.
run_uneven_set <- function(case, migration_rate, ratio, number, real_whales, folder) {
  file <- file.path(folder, paste0(gsub(" ", "_", paste(case, migration_rate, ratio, number)), ".csv"))
  if (file.exists(file)) return(read.csv(file))
  seed <- 7e6 + 1e5 * match(case, names(chance)) + 1e4 * match(ratio, c(1, 1.5, 2, 3)) * (1 + (migration_rate == 7) * 4) + number
  real <- make_times(real_whales, migration_rate, ratio, seed)
  simulated <- simulate_set(case, number, real)
  tracks <- lapply(simulated$tracks, `[[`, "data")
  result <- bind_rows(
    cbind(measure = "move persistence", correction = "none", persistence_result(tracks, real)),
    cbind(measure = "move persistence", correction = "16 hours", persistence_result(lapply(tracks, best_in, 16), real)),
    cbind(measure = "move persistence", correction = "24 hours", persistence_result(lapply(tracks, best_in, 24), real)),
    cbind(measure = "distance", correction = "none", simple_result(tracks, real, "distance", "km")),
    cbind(measure = "straightness", correction = "none", simple_result(tracks, real, "straightness", "straight")))
  result$case <- case
  result$migration_rate <- migration_rate
  result$ratio <- ratio
  result$number <- number
  result$true <- paired(simulated$truth, "g")$difference
  write.csv(result, file, row.names = FALSE)
  result
}
