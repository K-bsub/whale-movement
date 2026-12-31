# Functions that make the simulated sets of whales for the tests of the methods. You do not run this file directly.
#   The times, the gaps, the Argos classes and the areas come from the real blue whales with both areas.
#   The movement is simulated, so the correct answer is known.

library(dplyr)
library(readr)

# Chance that a whale turns often in the feeding area and in the migration area
chance <- list("no difference" = c(0.5, 0.5), "small difference" = c(0.6, 0.4), "medium difference" = c(0.75, 0.25))

read_real_whales <- function() {
  read_csv("data/processed/blue_suitable_locations.csv", show_col_types = FALSE) |>
    mutate(id = paste(whale_id, part, sep = "_part")) |>
    group_by(id) |>
    filter(n() >= 20) |>
    group_by(whale_id) |>
    filter(n_distinct(as.Date(time)[area == "Feeding"]) >= 5, n_distinct(as.Date(time)[area == "Migration"]) >= 5) |>
    ungroup() |>
    transmute(whale_id, id, date = time, area,
              lc = case_when(source == "tagging position" ~ "G", is.na(argos_class) ~ "B", TRUE ~ argos_class)) |>
    arrange(whale_id, id, date)
}

# The same case and number always give the same set
simulate_set <- function(case, number, real) {
  set.seed(1000 * match(case, names(chance)) + number)
  step_km <- 13.6
  error_km <- c("G" = 0.01, "3" = 0.49, "2" = 1.01, "1" = 1.20, "0" = 4.18, "A" = 6.19, "B" = 10.28)
  # Each whale is a little different
  whale_ids <- unique(real$whale_id)
  chance_feeding <- plogis(qlogis(chance[[case]][1]) + rnorm(length(whale_ids), 0, 0.6))
  chance_migration <- plogis(qlogis(chance[[case]][2]) + rnorm(length(whale_ids), 0, 0.6))
  names(chance_feeding) <- names(chance_migration) <- whale_ids

  tracks <- lapply(split(real, real$id), function(d) {
    hours <- as.numeric(difftime(d$date, d$date[1], units = "hours"))
    n <- ceiling(max(hours) / 12) + 1
    grid <- (seq_len(n) - 1) * 12
    area <- d$area[pmax(1, findInterval(grid, hours))]
    p <- c("Feeding" = chance_feeding[[d$whale_id[1]]], "Migration" = chance_migration[[d$whale_id[1]]], "Not used" = 0.5)
    # The type of movement continues for 5 to 15 days. The area changes only the chance of each type.
    g <- numeric(0)
    while (length(g) < n) {
      turns <- runif(1) < p[[area[length(g) + 1]]]
      g <- c(g, rep(if (turns) 0.3 else 0.9, sample(10:30, 1)))
    }
    g <- g[1:n]
    repeat {
      move <- matrix(0, n, 2)
      move[1, ] <- rnorm(2, 0, step_km)
      for (i in 2:n) move[i, ] <- g[i] * move[i - 1, ] + rnorm(2, 0, step_km)
      path <- apply(move, 2, cumsum)
      if (max(abs(path[, 2])) < 3500) break
    }
    sd_km <- error_km[d$lc] / 1.52
    x <- approx(grid, path[, 1], hours)$y + sd_km * rt(length(hours), df = 5) / sqrt(5 / 3)
    y <- approx(grid, path[, 2], hours)$y + sd_km * rt(length(hours), df = 5) / sqrt(5 / 3)
    lat <- 28 + y / 111.3
    list(data = data.frame(id = d$id[1], date = d$date, lc = d$lc, lon = -125 + x / (111.3 * cos(lat * pi / 180)), lat = lat),
         truth = data.frame(whale_id = d$whale_id[1], id = d$id[1], area = area, g = g))
  })
  truth <- bind_rows(lapply(tracks, `[[`, "truth"))
  list(tracks = tracks, truth = truth)
}
