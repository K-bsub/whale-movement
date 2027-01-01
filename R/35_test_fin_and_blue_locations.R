# Check if different numbers of locations each day can change three results:
#   1. Fin whales minus California blue whales, 2014 and 2015 (docs/fin_study.md)
#   2. New minus older blue whales in the feeding area, July and August (docs/fin_and_blue_whales.md)
#   3. Migration area minus feeding area, the main blue whale result (docs/blue_result.md)
# It also compares the humpback whales with the blue whales when both have one location in 16 hours.
# The model runs with all locations, and with the best location in each period of 8 hours and of 16 hours.
# 16 hours is the value for the humpback whales. 8 hours is also used because the fin whale tracks are short.
# Results 1 and 2 are also tested with simulated whales. The main blue whale result has this test in R/08b_test_one_step.R.
# Output: data/processed/fin_blue_location_test.csv, fin_blue_location_result.csv,
#         fin_blue_location_species.csv, tables in the console
# Run from the project folder: source("R/35_test_fin_and_blue_locations.R")

source("R/hmm_functions.R")
source("R/clean_functions.R")
source("R/area_functions.R")

version <- "mp, one step"
read_locations <- function(file) read_csv(file, show_col_types = FALSE, col_types = cols(whale_id = "c", argos_class = "c"))
add_lc <- function(d) mutate(d, id = paste(whale_id, part, sep = "_part"), date = time, month = as.integer(format(time, "%m")),
                             lc = case_when(source %in% c("tagging position", "gps") ~ "G", is.na(argos_class) ~ "B", TRUE ~ argos_class))
california <- read_locations("data/processed/fin_and_blue_whales.csv") |>
  filter(region == "California") |>
  suitable_parts() |>
  add_lc() |>
  mutate(group = ifelse(species == "Balaenoptera physalus", "Fin", "New blue"))
older <- read_locations("data/processed/blue_suitable_locations.csv") |>
  add_lc() |>
  group_by(id) |>
  filter(n() >= 20) |>
  ungroup() |>
  mutate(group = "Older blue")

# ---- Locations each day ----

each_day <- function(d, ...) {
  d |>
    group_by(..., whale_id) |>
    summarise(rate = n() / n_distinct(as.Date(date)), .groups = "drop_last") |>
    summarise(whales = n(), middle = round(median(rate), 1), lowest = round(min(rate), 1), highest = round(max(rate), 1), .groups = "drop") |>
    as.data.frame()
}
main_whales <- unique(read_csv("data/processed/blue_comparison_whales.csv", show_col_types = FALSE)$whale_id)
older <- add_area(older, rule)
cat("\nLocations for each day with locations\n")
print(each_day(bind_rows(california, filter(older, area == "Feeding", month %in% 7:8)), group))
print(each_day(filter(older, whale_id %in% main_whales, area != "Not used"), area))

# ---- Shared functions ----

periods <- c("all locations" = NA, "one in 8 hours" = 8, "one in 16 hours" = 16)
fewer <- function(d, hours) {
  if (is.na(hours)) return(d)
  quality <- match(d$lc, c("G", "3", "2", "1", "0", "A", "B"))
  d[sort(tapply(seq_along(quality), floor(as.numeric(d$date) / (hours * 3600)), function(i) i[which.min(quality[i])])), ]
}
welch <- function(x, y) {
  if (length(x) < 2 || length(y) < 2) return(data.frame(first = NA, second = NA, n_first = length(x), n_second = length(y), low = NA, high = NA, p = NA))
  t <- t.test(x, y)
  data.frame(first = mean(x), second = mean(y), n_first = length(x), n_second = length(y), low = t$conf.int[1], high = t$conf.int[2], p = t$p.value)
}

# ---- Real whales ----

real_fits <- function() {
  parts <- lapply(split(bind_rows(california, older), ~id), function(d) as.data.frame(select(d, id, date, lc, lon, lat)))
  jobs <- list()
  for (p in names(periods)) for (d in parts) {
    d <- fewer(d, periods[[p]])
    if (nrow(d) >= 20) jobs[[length(jobs) + 1]] <- list(d = mutate(d, id = paste(p, id, sep = "|")), version = version)
  }
  results <- fit_many(jobs, workers = 12)
  usable <- results[sapply(results, function(r) r$checks$usable)]
  cat("\nFitted parts:", length(results), " usable:", length(usable), "\n")
  e <- bind_rows(lapply(usable, `[[`, "estimates"))
  km <- st_coordinates(st_transform(st_as_sf(e, coords = c("lon", "lat"), crs = 4326, remove = FALSE),
                                    "+proj=laea +lat_0=30 +lon_0=-120 +datum=WGS84 +units=km"))
  e |>
    mutate(tracks = sub("\\|.*", "", id), id = sub(".*\\|", "", id), whale_id = sub("_part.*", "", id),
           month = as.integer(format(date, "%m")), x = km[, 1], y = km[, 2])
}
e <- real_fits()
groups <- distinct(bind_rows(california, older), whale_id, group)
# add_simple_measures() needs each version of the tracks separately
e <- bind_rows(lapply(split(e, e$tracks), add_simple_measures, hours = 12)) |>
  left_join(groups, by = "whale_id") |>
  add_area(rule)
measures <- c("g", "straightness", "distance")
result <- bind_rows(lapply(names(periods), function(p) {
  d <- filter(e, tracks == p)
  whale <- function(d) summarise(group_by(d, group, whale_id), days = n_distinct(as.Date(date)),
                                 across(all_of(measures), \(v) mean(v, na.rm = TRUE)), .groups = "drop")
  all_days <- whale(d)
  summer <- filter(whale(filter(d, area == "Feeding", month %in% 7:8)), days >= 5)
  # The same rule as in R/09_compare_areas.R: 5 days with locations in each area, in the usable parts
  both_areas <- older |>
    filter(id %in% d$id) |>
    group_by(whale_id) |>
    filter(n_distinct(as.Date(date)[area == "Feeding"]) >= 5, n_distinct(as.Date(date)[area == "Migration"]) >= 5) |>
    pull(whale_id) |>
    unique()
  both <- filter(d, whale_id %in% both_areas)
  bind_rows(lapply(measures, function(m) {
    get <- function(d, g) { v <- d[[m]][d$group == g]; v[is.finite(v)] }
    w <- both |>
      filter(!is.na(.data[[m]])) |>
      group_by(whale_id) |>
      summarise(feeding = mean(.data[[m]][area == "Feeding"]), migration = mean(.data[[m]][area == "Migration"])) |>
      filter(is.finite(feeding), is.finite(migration))
    t <- t.test(w$migration, w$feeding, paired = TRUE)
    bind_rows(
      cbind(comparison = "fin minus blue", welch(get(all_days, "Fin"), get(all_days, "New blue"))),
      cbind(comparison = "new minus older", welch(get(summer, "New blue"), get(summer, "Older blue"))),
      data.frame(comparison = "migration minus feeding", first = mean(w$migration), second = mean(w$feeding), n_first = nrow(w),
                 n_second = nrow(w), low = t$conf.int[1], high = t$conf.int[2], p = t$p.value, higher = sum(w$migration > w$feeding))
    ) |>
      mutate(measure = m, tracks = .env$p)
  }))
})) |>
  mutate(difference = first - second) |>
  arrange(comparison, measure)
write_csv(result, "data/processed/fin_blue_location_result.csv")
cat("\nReal whales\n")
print(select(result, comparison, measure, tracks, n_first, n_second, higher, first, second, difference, low, high, p), digits = 2, row.names = FALSE)

# ---- Humpback whales minus blue whales ----

# The change is "migration minus feeding" for each whale. The humpback whales always have one location in 16 hours.
humpback <- read_csv("data/processed/humpback_comparison_whales.csv", show_col_types = FALSE, col_types = cols(whale_id = "c")) |>
  filter(rule == "main")
changes <- function(d, m) {
  d |>
    filter(area != "Not used", !is.na(.data[[m]])) |>
    group_by(whale_id) |>
    summarise(change = mean(.data[[m]][area == "Migration"]) - mean(.data[[m]][area == "Feeding"])) |>
    filter(is.finite(change)) |>
    pull(change)
}
species_result <- bind_rows(lapply(names(periods), function(p) {
  used <- older |>
    filter(id %in% e$id[e$tracks == p]) |>
    group_by(whale_id) |>
    filter(n_distinct(as.Date(date)[area == "Feeding"]) >= 5, n_distinct(as.Date(date)[area == "Migration"]) >= 5)
  blue <- filter(e, tracks == p, whale_id %in% used$whale_id)
  bind_rows(lapply(measures, function(m) cbind(measure = m, blue_tracks = p, welch(changes(humpback, m), changes(blue, m)))))
})) |>
  mutate(difference = first - second) |>
  arrange(measure)
write_csv(species_result, "data/processed/fin_blue_location_species.csv")
cat("\nChange of the humpback whales (first) minus change of the blue whales (second)\n")
print(species_result, digits = 3, row.names = FALSE)

# ---- Simulated whales ----

# simulate_set() gives more turns to "Feeding" than to "Migration". Here the new blue whales have the label "Feeding".
# The fin whales and the older blue whales have the label "Migration", so the two comparisons have a true difference.
summer_whales <- unique(older$whale_id[older$area == "Feeding" & older$month %in% 7:8])
real <- bind_rows(mutate(california, area = ifelse(group == "New blue", "Feeding", "Migration")),
                  filter(older, whale_id %in% summer_whales) |>
                    mutate(area = ifelse(area == "Feeding" & month %in% 7:8, "Migration", "Not used"))) |>
  select(whale_id, group, id, date, area, lc) |>
  arrange(whale_id, id, date)

run_set <- function(case, number, tracks, real, periods, fewer, welch) {
  simulated <- simulate_set(case, number, real)
  d <- lapply(simulated$tracks, function(track) fewer(track$data, periods[[tracks]]))
  d <- d[sapply(d, nrow) >= 20]
  fits <- lapply(d, fit_part, version = "mp, one step", hours = 12)
  e <- bind_rows(lapply(fits[sapply(fits, function(f) f$checks$usable)], `[[`, "estimates"))
  e$area <- NA_character_
  for (i in unique(e$id)) {
    r <- real[real$id == i, ]
    e$area[e$id == i] <- r$area[pmax(1, findInterval(as.numeric(e$date[e$id == i]), as.numeric(r$date)))]
  }
  e$whale_id <- sub("_part.*", "", e$id)
  values <- function(x) {
    x <- x[x$area != "Not used", ]
    m <- tapply(x$g, x$whale_id, mean)
    split(unname(m), real$group[match(names(m), real$whale_id)])
  }
  v <- values(e); true <- values(simulated$truth)
  bind_rows(cbind(comparison = "fin minus blue", welch(v$Fin, v[["New blue"]]), true = mean(true$Fin) - mean(true[["New blue"]])),
            cbind(comparison = "new minus older", welch(v[["New blue"]], v[["Older blue"]]), true = mean(true[["New blue"]]) - mean(true[["Older blue"]]))) |>
    mutate(case = case, number = number, tracks = tracks)
}
# With all locations, one set needs about 9 minutes, and the model often gives no usable result for the simulated whales
# with many GPS locations. The simulated path is a straight line for 12 hours, which does not agree with GPS locations
# every few minutes. For this reason, only 12 sets use all locations.
jobs <- bind_rows(data.frame(number = 1:12, tracks = "all locations", case = "no difference"),
                  expand.grid(number = 1:100, tracks = names(periods)[-1], case = "no difference", stringsAsFactors = FALSE),
                  expand.grid(number = 1:40, tracks = names(periods)[-1], case = "medium difference", stringsAsFactors = FALSE))
cluster <- parallel::makePSOCKcluster(12)
invisible(parallel::clusterCall(cluster, function(path) { setwd(path); source("R/hmm_functions.R"); NULL }, getwd()))
started <- Sys.time()
test <- bind_rows(parallel::clusterMap(cluster, run_set, jobs$case, jobs$number, jobs$tracks,
                                       MoreArgs = list(real = real, periods = periods, fewer = fewer, welch = welch), .scheduling = "dynamic"))
parallel::stopCluster(cluster)
cat("\nMinutes for the simulation:", round(as.numeric(difftime(Sys.time(), started, units = "mins")), 1), "\n")
write_csv(test, "data/processed/fin_blue_location_test.csv")
cat("\nSimulated whales\n")
test |>
  mutate(difference = first - second) |>
  group_by(comparison, case, tracks) |>
  summarise(sets = n(), result = sum(!is.na(p)), mean_first = round(mean(n_first), 1), mean_second = round(mean(n_second), 1),
            found_percent = round(100 * mean(p < 0.05 & (case == "no difference" | sign(difference) == sign(true)), na.rm = TRUE)),
            wrong_direction_percent = round(100 * mean(p < 0.05 & sign(difference) != sign(true), na.rm = TRUE)),
            measured = round(mean(difference, na.rm = TRUE), 3), true = round(mean(true), 3), .groups = "drop") |>
  as.data.frame() |>
  print()
