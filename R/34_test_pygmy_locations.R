# Check if the uneven number of locations each day can change the pygmy blue whale result (docs/pygmy_result.md).
# The times, gaps, classes and areas come from the 5 real whales with both areas. The movement is simulated.
# The current model runs with all locations, and with the best location in each period of 16 hours.
# Output: data/processed/pygmy_location_test.csv, tables in the console
# Run from the project folder: source("R/34_test_pygmy_locations.R")

source("R/hmm_functions.R")
source("R/clean_functions.R")
source("R/area_functions.R")

real <- read_csv("data/processed/pygmy_blue_whales.csv", show_col_types = FALSE,
                 col_types = cols(whale_id = "c", argos_class = "c")) |>
  suitable_parts() |>
  mutate(month = as.integer(format(time, "%m"))) |>
  add_pygmy_area() |>
  group_by(whale_id) |>
  filter(n_distinct(as.Date(time)[area == "Feeding"]) >= 5, n_distinct(as.Date(time)[area == "Migration"]) >= 5) |>
  ungroup() |>
  transmute(whale_id, id = paste(whale_id, part, sep = "_part"), date = time, area,
            lc = case_when(source == "tagging position" ~ "G", is.na(argos_class) ~ "B", TRUE ~ argos_class)) |>
  arrange(whale_id, id, date)
cat("\nLocations for each day with locations\n")
real |>
  filter(area != "Not used") |>
  group_by(whale_id, area) |>
  summarise(each_day = round(n() / n_distinct(as.Date(date)), 1), .groups = "drop") |>
  as.data.frame() |>
  print()

# One row for each whale: the measured and the correct value of "migration minus feeding"
run_set <- function(case, number, tracks, real) {
  simulated <- simulate_set(case, number, real)
  d <- lapply(simulated$tracks, `[[`, "data")
  if (tracks == "fewer locations") {
    d <- lapply(d, function(x) {
      quality <- match(x$lc, c("G", "3", "2", "1", "0", "A", "B"))
      x[sort(tapply(seq_along(quality), floor(as.numeric(x$date) / (16 * 3600)), function(i) i[which.min(quality[i])])), ]
    })
    d <- d[sapply(d, nrow) >= 20]
  }
  fits <- lapply(d, fit_part, version = "mp, one step", hours = 12)
  e <- bind_rows(lapply(fits[sapply(fits, function(f) f$checks$usable)], `[[`, "estimates"))
  e$area <- NA_character_
  for (i in unique(e$id)) {
    r <- real[real$id == i, ]
    e$area[e$id == i] <- r$area[pmax(1, findInterval(as.numeric(e$date[e$id == i]), as.numeric(r$date)))]
  }
  change <- function(x) {
    x |>
      group_by(whale_id) |>
      summarise(change = mean(g[area == "Migration"]) - mean(g[area == "Feeding"])) |>
      filter(is.finite(change))
  }
  inner_join(change(mutate(e, whale_id = sub("_part.*", "", id))), change(simulated$truth), by = "whale_id",
             suffix = c("", "_true")) |>
    mutate(case = case, number = number, tracks = tracks)
}

jobs <- bind_rows(expand.grid(number = 1:60, tracks = c("all locations", "fewer locations"), case = "no difference", stringsAsFactors = FALSE),
                  expand.grid(number = 1:40, tracks = c("all locations", "fewer locations"), case = "medium difference", stringsAsFactors = FALSE)) |>
  arrange(tracks)
cluster <- parallel::makePSOCKcluster(min(12, max(1, parallel::detectCores() - 2)))
invisible(parallel::clusterCall(cluster, function(path) { setwd(path); source("R/hmm_functions.R"); NULL }, getwd()))
result <- bind_rows(parallel::clusterMap(cluster, run_set, jobs$case, jobs$number, jobs$tracks,
                                         MoreArgs = list(real = real), .scheduling = "dynamic"))
parallel::stopCluster(cluster)
write_csv(result, "data/processed/pygmy_location_test.csv")

# With no difference, about 50% of the results of each whale are higher in the migration area
cat("\nMigration minus feeding, each whale\n")
result |>
  group_by(case, tracks, whale_id) |>
  summarise(results = n(), higher_percent = round(100 * mean(change > 0)), true_higher_percent = round(100 * mean(change_true > 0)),
            same_trend_percent = round(100 * mean(sign(change) == sign(change_true))),
            measured = round(mean(change), 3), true = round(mean(change_true), 3), .groups = "drop") |>
  as.data.frame() |>
  print()
cat("\nAll whales\n")
result |>
  group_by(case, tracks) |>
  summarise(results = n(), higher_percent = round(100 * mean(change > 0)), true_higher_percent = round(100 * mean(change_true > 0)),
            same_trend_percent = round(100 * mean(sign(change) == sign(change_true))),
            measured = round(mean(change), 3), true = round(mean(change_true), 3), .groups = "drop") |>
  as.data.frame() |>
  print()
