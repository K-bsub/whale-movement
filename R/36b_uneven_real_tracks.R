# Test uneven numbers of locations with real tracks (docs/uneven_locations.md).
# Each track is divided into two halves. Locations are removed at random from one half, and then from the other half.
# The movement does not change, so each change of the measured difference is false.
# It takes about 1.5 hours with 3 processors. It continues from the same place if you start it again.
# Output: data/processed/uneven_real/ (one file for each run), data/processed/uneven_real_tracks.csv, tables in the console
# Run from the project folder: source("R/36b_uneven_real_tracks.R")

source("R/uneven_functions.R")

folder <- "data/processed/uneven_real"
dir.create(folder, showWarnings = FALSE, recursive = TRUE)
read_locations <- function(name) {
  read_csv(file.path("data/processed", paste0(name, ".csv")), show_col_types = FALSE, col_types = cols(whale_id = "c", argos_class = "c"))
}
fin_and_blue <- read_locations("fin_and_blue_whales")
groups <- list(
  Blue = read_locations("blue_ne_pacific"),
  Humpback = read_locations("humpback_whales"),
  Pygmy = read_locations("pygmy_blue_whales"),
  BlueCA = filter(fin_and_blue, region == "California", species != "Balaenoptera physalus"),
  BlueAnt = filter(fin_and_blue, region == "Antarctic"),
  FinCA = filter(fin_and_blue, region == "California", species == "Balaenoptera physalus"),
  FinGulf = filter(fin_and_blue, region == "Gulf of California"),
  Sperm = read_locations("sperm_whales"),
  Right = read_locations("southern_right_whales"))
parts <- bind_rows(lapply(names(groups), function(n) {
  suitable_parts(groups[[n]]) |>
    mutate(group = n) |>
    select(group, whale_id, part, time, lon, lat, argos_class, source)
}))

# 20 or more days, and 6 or more locations on at least 90% of the days.
# Fixed before the test: the longest such part of each whale.
dense <- parts |>
  count(group, whale_id, part, day = as.Date(time)) |>
  group_by(group, whale_id, part) |>
  summarise(days = n(), share = mean(n >= 6), .groups = "drop") |>
  filter(days >= 20, share >= 0.9) |>
  group_by(group, whale_id) |>
  slice_max(days, n = 1, with_ties = FALSE) |>
  ungroup()
cat("Whales with many locations:", nrow(dense), "\n")
print(as.data.frame(count(dense, group)))
tracks <- lapply(seq_len(nrow(dense)), function(i) {
  to_model_data(semi_join(parts, dense[i, ], by = c("group", "whale_id", "part")))
})

# Mean value of each half of a track
measure_halves <- function(d, middle) {
  simple <- simple_measures(d)
  fit <- fit_part(d, "mp, one step", hours = 12)
  halves <- function(t, v) c(mean(v[t <= middle], na.rm = TRUE), mean(v[t > middle], na.rm = TRUE))
  none <- c(NA, NA)
  rbind(
    "move persistence" = if (fit$checks$usable) halves(as.numeric(fit$estimates$date), fit$estimates$g) else none,
    distance = if (is.null(simple$distance)) none else halves(simple$distance$time * 86400, simple$distance$km),
    straightness = if (!nrow(simple$straightness)) none else halves(simple$straightness$time * 86400, simple$straightness$straight))
}

# half: the half that loses locations (0 = none)
run_track <- function(whale, half, ratio, repetition, folder) {
  file <- file.path(folder, paste0(paste(whale, half, ratio, repetition, sep = "_"), ".csv"))
  if (file.exists(file)) return(read.csv(file))
  d <- tracks[[whale]]
  middle <- mean(range(as.numeric(d$date)))
  if (ratio > 1) {
    set.seed(1e6 + 1e4 * whale + 1000 * half + 100 * ratio + repetition)
    in_half <- (as.numeric(d$date) > middle) == (half == 2)
    keep <- sample(which(in_half), round(sum(in_half) / ratio))
    d <- d[sort(c(which(!in_half), keep)), ]
  }
  m <- measure_halves(d, middle)
  out <- data.frame(whale, half, ratio, repetition, measure = rownames(m), first = m[, 1], second = m[, 2])
  write.csv(out, file, row.names = FALSE)
  out
}

jobs <- bind_rows(data.frame(whale = seq_along(tracks), half = 0, ratio = 1, repetition = 0),
                  expand.grid(whale = seq_along(tracks), half = 1:2, ratio = 2:3, repetition = 1:20))
cluster <- parallel::makePSOCKcluster(max(1, parallel::detectCores() - 2))
invisible(parallel::clusterCall(cluster, function(path) { setwd(path); source("R/uneven_functions.R"); NULL }, getwd()))
parallel::clusterExport(cluster, c("tracks", "measure_halves"))
result <- bind_rows(parallel::clusterMap(cluster, run_track, jobs$whale, jobs$half, jobs$ratio, jobs$repetition,
                                         MoreArgs = list(folder = folder), .scheduling = "dynamic"))
parallel::stopCluster(cluster)
write_csv(result, "data/processed/uneven_real_tracks.csv")

# Change of "half with fewer locations minus other half". The mean of the repeats is one value for each whale.
complete <- result |>
  filter(half == 0) |>
  select(whale, measure, first_complete = first, second_complete = second)
cat("\nFalse change in the half with fewer locations\n")
result |>
  filter(half > 0) |>
  inner_join(complete, by = c("whale", "measure")) |>
  mutate(change = (second - first) - (second_complete - first_complete),
         change = if_else(half == 1, -change, change)) |>
  group_by(measure, ratio, whale) |>
  summarise(change = mean(change, na.rm = TRUE), .groups = "drop") |>
  filter(is.finite(change)) |>
  group_by(measure, ratio) |>
  summarise(whales = n(), mean = mean(change), low = t.test(change)$conf.int[1], high = t.test(change)$conf.int[2], .groups = "drop") |>
  mutate(across(mean:high, function(v) round(v, 3))) |>
  as.data.frame() |>
  print()
