# Test the methods that measure the difference between feeding and migration.
# The test uses simulated whales, because we know the correct answer.
#   The times, the gaps, the Argos classes and the areas come from the 28 real whales with both areas.
#   The movement is simulated. This script does not use the real movement.
#   Three cases: no difference, a small difference and a medium difference between the areas.
#   The type of movement does not follow the area exactly, as in real whales.
# The rule for the choice is in docs/method_choice.md. We wrote it before this test.
# Output: data/processed/method_test.csv
# Run from the project folder: source("R/08_test_methods.R")   (about 30 minutes)
# If you stop the script, it continues from the same place when you start it again.

library(readr)
source("R/model_functions.R")
source("R/comparison_functions.R")

sets <- c("no difference" = 100, "small difference" = 40, "medium difference" = 40)
# Chance that a whale turns often in the feeding area and in the migration area
chance <- list("no difference" = c(0.5, 0.5), "small difference" = c(0.6, 0.4), "medium difference" = c(0.75, 0.25))
folder <- "data/processed/method_test"
dir.create(folder, showWarnings = FALSE)

real <- read_csv("data/processed/blue_suitable_locations.csv", show_col_types = FALSE) |>
  mutate(id = paste(whale_id, part, sep = "_part")) |>
  group_by(id) |>
  filter(n() >= 20) |>
  group_by(whale_id) |>
  filter(n_distinct(as.Date(time)[area == "Feeding"]) >= 5, n_distinct(as.Date(time)[area == "Migration"]) >= 5) |>
  ungroup() |>
  transmute(whale_id, id, date = time, area,
            lc = case_when(source == "tagging position" ~ "G", is.na(argos_class) ~ "B", TRUE ~ argos_class)) |>
  arrange(whale_id, id, date)

run_set <- function(case, number, real, chance, folder) {
  file <- file.path(folder, paste0(gsub(" ", "_", case), "_", number, ".csv"))
  if (file.exists(file)) return(read.csv(file))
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
  true_difference <- paired(truth, "g")$difference

  result <- bind_rows(lapply(c(12, 24), function(hours) {
    fits <- lapply(tracks, function(track) fit_part(track$data, "rw, two steps", hours = hours))
    usable <- sapply(fits, function(f) f$checks$usable)
    e <- bind_rows(lapply(fits[usable], `[[`, "estimates"))
    e$whale_id <- sub("_part.*", "", e$id)
    e$y <- (e$lat - 28) * 111.3
    e$x <- (e$lon + 125) * 111.3 * cos(e$lat * pi / 180)
    e$area <- NA
    for (i in unique(e$id)) {
      d <- real[real$id == i, ]
      e$area[e$id == i] <- d$area[pmax(1, findInterval(as.numeric(e$date[e$id == i]), as.numeric(d$date)))]
    }
    mutate(all_methods(e, hours), usable_parts = sum(usable))
  }))
  result <- mutate(result, case = case, number = number, true_difference = true_difference)
  write.csv(result, file, row.names = FALSE)
  result
}

jobs <- bind_rows(lapply(names(sets), function(case) data.frame(case = case, number = seq_len(sets[[case]]))))
if (exists("only_first")) jobs <- filter(jobs, number <= only_first)  # for a short trial
jobs <- arrange(jobs, number)

cluster <- parallel::makePSOCKcluster(min(10, max(1, parallel::detectCores() - 2)))
parallel::clusterCall(cluster, function(path) {
  source(file.path(path, "R/model_functions.R"))
  source(file.path(path, "R/comparison_functions.R"))
}, getwd())
results <- parallel::clusterMap(cluster, run_set, jobs$case, jobs$number,
                                MoreArgs = list(real = real, chance = chance, folder = file.path(getwd(), folder)),
                                .scheduling = "dynamic")
parallel::stopCluster(cluster)
results <- bind_rows(results)
write_csv(results, "data/processed/method_test.csv")

cat("Whales in each set:", n_distinct(real$whale_id), "\n\n")
results |>
  mutate(case = factor(case, names(sets))) |>
  group_by(case, method, hours) |>
  summarise(sets = n(), worked = sum(!is.na(p)),
            found_percent = round(100 * mean(p < 0.05, na.rm = TRUE)),
            correct_direction_percent = round(100 * mean(p < 0.05 & difference < 0, na.rm = TRUE)),
            true = round(mean(true_difference), 3), measured = round(mean(difference, na.rm = TRUE), 3),
            own_slope = sum(slope, na.rm = TRUE), .groups = "drop") |>
  as.data.frame() |>
  print()
