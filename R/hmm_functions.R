# Functions for the test of the hidden Markov model (docs/hmm_test.md). You do not run this file directly.

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(crawl)
  library(momentuHMM)
})
source("R/model_functions.R")
source("R/comparison_functions.R")
source("R/simulation_functions.R")

possible_tracks <- 5  # number of possible tracks for each whale
class_error_km <- c("G" = 0.01, "3" = 0.49, "2" = 1.01, "1" = 1.20, "0" = 4.18, "A" = 6.19, "B" = 10.28)

# ---- Simulated whales ----

# Times, gaps, classes and areas of the humpback whales with both areas. The real places are not used.
read_real_humpbacks <- function() {
  read_csv("data/processed/humpback_suitable_locations.csv", show_col_types = FALSE,
           col_types = cols(whale_id = "c", argos_class = "c")) |>
    group_by(whale_id) |>
    filter(n_distinct(as.Date(time)[area == "Feeding"]) >= 5, n_distinct(as.Date(time)[area == "Migration"]) >= 5) |>
    ungroup() |>
    transmute(whale_id, id = paste(whale_id, part, sep = "_part"), date = time, area,
              lc = if_else(is.na(argos_class), "B", argos_class)) |>
    arrange(whale_id, id, date)
}

# As simulate_set(), but move persistence changes slowly between 0.3 and 0.9 and there are no types of movement
simulate_slow_set <- function(case, number, real) {
  set.seed(500000 + 1000 * match(case, names(chance)) + number)
  step_km <- 13.6
  keep <- exp(-12 / (10 * 24))  # it needs about 10 days to follow a change of area
  whale_ids <- unique(real$whale_id)
  middle_feeding <- setNames(qlogis(chance[[case]][1]) + rnorm(length(whale_ids), 0, 0.6), whale_ids)
  middle_migration <- setNames(qlogis(chance[[case]][2]) + rnorm(length(whale_ids), 0, 0.6), whale_ids)
  tracks <- lapply(split(real, real$id), function(d) {
    hours <- as.numeric(difftime(d$date, d$date[1], units = "hours"))
    n <- ceiling(max(hours) / 12) + 1
    grid <- (seq_len(n) - 1) * 12
    area <- d$area[pmax(1, findInterval(grid, hours))]
    whale <- d$whale_id[1]
    # In simulate_set(), "chance" is the chance to turn often. Here a high value of z also gives many turns.
    middle <- c("Feeding" = middle_feeding[[whale]], "Migration" = middle_migration[[whale]], "Not used" = 0)[area]
    z <- numeric(n)
    z[1] <- middle[1] + rnorm(1)
    for (i in seq_len(n)[-1]) z[i] <- middle[i] + keep * (z[i - 1] - middle[i]) + rnorm(1, 0, sqrt(1 - keep^2))
    g <- 0.9 - 0.6 * plogis(z)
    repeat {
      move <- matrix(0, n, 2)
      move[1, ] <- rnorm(2, 0, step_km)
      for (i in 2:n) move[i, ] <- g[i] * move[i - 1, ] + rnorm(2, 0, step_km)
      path <- apply(move, 2, cumsum)
      if (max(abs(path[, 2])) < 3500) break
    }
    sd_km <- class_error_km[d$lc] / 1.52
    x <- approx(grid, path[, 1], hours)$y + sd_km * rt(length(hours), df = 5) / sqrt(5 / 3)
    y <- approx(grid, path[, 2], hours)$y + sd_km * rt(length(hours), df = 5) / sqrt(5 / 3)
    lat <- 28 + y / 111.3
    list(data = data.frame(id = d$id[1], date = d$date, lc = d$lc, lon = -125 + x / (111.3 * cos(lat * pi / 180)), lat = lat),
         truth = data.frame(whale_id = whale, id = d$id[1], area = area, g = g))
  })
  list(tracks = tracks, truth = bind_rows(lapply(tracks, `[[`, "truth")))
}

make_set <- function(group, case, number, real) {
  if (group == "slow change") simulate_slow_set(case, number, real) else simulate_set(case, number, real)
}

# ---- Hidden Markov model ----

quiet <- function(code) suppressWarnings(suppressMessages({ capture.output(value <- code); value }))

# Possible daily tracks of one track part. The result is NULL if the package crawl cannot fit the track.
daily_tracks <- function(d) {
  lat <- d$lat
  h <- as.numeric(difftime(d$date, d$date[1], units = "hours"))
  # Simulated tracks have no x and y. Real tracks have them in km.
  if (is.null(d$x)) {
    d$x <- (d$lon + 125) * 111.3 * cos(lat * pi / 180)
    d$y <- (lat - 28) * 111.3
  }
  data <- data.frame(time = h, x = d$x, y = d$y,
                     ln_sd = log(class_error_km[d$lc] / 1.52))
  grid <- seq(0, max(h), by = 24)
  if (length(grid) < 4) return(NULL)
  tryCatch({
    fit <- quiet(crwMLE(mov.model = ~1, err.model = list(x = ~ln_sd - 1, y = ~ln_sd - 1), data = data,
                        coord = c("x", "y"), Time.name = "time", time.scale = "hours", fixPar = c(1, 1, NA, NA),
                        theta = c(1, -2), method = "Nelder-Mead", attempts = 5))
    if (!inherits(fit, "crwFit")) return(NULL)
    simulator <- quiet(crwSimulator(fit, predTime = grid, parIS = 0))
    draw <- function() {
      s <- tryCatch(quiet(crwPostIS(simulator, fullPost = TRUE)), error = function(e) quiet(crwPostIS(simulator, fullPost = FALSE)))
      at <- match(round(grid, 4), round(s$time, 4))
      data.frame(ID = d$id[1], hours = grid, x = s$alpha.sim[at, "mu.x"], y = s$alpha.sim[at, "mu.y"])
    }
    tracks <- lapply(seq_len(possible_tracks), function(i) draw())
    if (any(!is.finite(unlist(lapply(tracks, `[`, c("x", "y")))))) return(NULL)
    tracks
  }, error = function(e) NULL)
}

# Two types of movement for one possible track of all whales. The result has the chance of travel for each day.
fit_types <- function(tracks, start = NULL) {
  p <- quiet(prepData(tracks, type = "UTM", coordNames = c("x", "y")))
  steps <- p$step[is.finite(p$step)]
  starts <- if (!is.null(start)) list(start) else lapply(list(c(0.3, 0.8), c(0.15, 0.6)), function(q) {
    m <- unname(quantile(steps, q))
    list(step = c(m, m / 2), angle = c(0.5, 3))
  })
  fits <- lapply(starts, function(s) {
    tryCatch(quiet(fitHMM(p, nbStates = 2, dist = list(step = "gamma", angle = "vm"), Par0 = s, formula = ~1,
                          nlmPar = list(hessian = FALSE))), error = function(e) NULL)
  })
  fits <- fits[!sapply(fits, is.null)]
  if (length(fits) == 0) return(NULL)
  best <- fits[[which.min(sapply(fits, function(f) f$mod$minimum))]]
  travel <- which.max(best$mle$step["mean", ])
  list(chance = data.frame(id = as.character(p$ID), hours = p$hours, travel = quiet(stateProbs(best))[, travel],
                           last = is.na(p$step)),
       start = list(step = c(best$mle$step["mean", ], best$mle$step["sd", ]), angle = best$mle$angle["concentration", ]),
       means = sort(best$mle$step["mean", ]))
}

no_result <- data.frame(difference = NA_real_, low = NA_real_, high = NA_real_, p = NA_real_, whales = NA_integer_, slope = NA)

run_hmm <- function(simulated, real) {
  daily <- lapply(simulated$tracks, function(track) daily_tracks(track$data))
  good <- daily[!sapply(daily, is.null)]
  result <- mutate(no_result, usable_parts = length(good), parts = length(daily), short_step = NA_real_, long_step = NA_real_)
  tryCatch({
    fits <- list(); start <- NULL
    for (i in seq_len(possible_tracks)) {
      fits[[i]] <- fit_types(bind_rows(lapply(good, `[[`, i)), start)
      start <- fits[[i]]$start
    }
    e <- bind_rows(lapply(fits, `[[`, "chance")) |>
      filter(!last) |>
      group_by(id, hours) |>
      summarise(travel = mean(travel), .groups = "drop") |>
      mutate(whale_id = sub("_part.*", "", id), area = NA_character_)
    for (i in unique(e$id)) {
      d <- real[real$id == i, ]
      h <- as.numeric(difftime(d$date, d$date[1], units = "hours"))
      e$area[e$id == i] <- d$area[pmax(1, findInterval(e$hours[e$id == i], h))]
    }
    means <- rowMeans(sapply(fits, `[[`, "means"))
    mutate(paired(e, "travel"), usable_parts = length(good), parts = length(daily), short_step = means[1], long_step = means[2])
  }, error = function(err) result)
}

# ---- Current model (as in R/08b_test_one_step.R) ----

run_current <- function(simulated, real) {
  fits <- lapply(simulated$tracks, function(track) fit_part(track$data, "mp, one step", hours = 12))
  usable <- sapply(fits, function(f) f$checks$usable)
  result <- tryCatch({
    e <- bind_rows(lapply(fits[usable], `[[`, "estimates"))
    e$whale_id <- sub("_part.*", "", e$id)
    e$area <- NA_character_
    for (i in unique(e$id)) {
      d <- real[real$id == i, ]
      e$area[e$id == i] <- d$area[pmax(1, findInterval(as.numeric(e$date[e$id == i]), as.numeric(d$date)))]
    }
    paired(e, "g")
  }, error = function(err) no_result)
  mutate(result, usable_parts = sum(usable), parts = length(fits))
}

run_job <- function(model, group, case, number, reals, folder) {
  file <- file.path(folder, paste0(gsub(" ", "_", paste(model, group, case, number)), ".csv"))
  if (file.exists(file)) return(read.csv(file))
  started <- Sys.time()
  real <- reals[[if (group == "humpback gaps") "humpback" else "blue"]]
  simulated <- make_set(group, case, number, real)
  result <- (if (model == "hmm") run_hmm else run_current)(simulated, real)
  result <- mutate(result, model = model, group = group, case = case, number = number,
                   true_difference = paired(simulated$truth, "g")$difference,
                   seconds = as.numeric(difftime(Sys.time(), started, units = "secs")))
  write.csv(result, file, row.names = FALSE)
  result
}
