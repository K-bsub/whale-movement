# Second check of the main question: run the hidden Markov model on the real blue and humpback whales.
# The plan is in docs/hmm_test.md. It was written before this script ran.
# Input:  data/processed/blue_suitable_locations.csv, humpback_suitable_locations.csv
# Output: data/processed/hmm_real_result.csv, data/processed/hmm_real_whales.csv, tables in the console
# Run from the project folder: source("R/33_hmm_real_whales.R")

source("R/hmm_functions.R")
library(sf)

read_real <- function(file, center) {
  d <- read_csv(file.path("data/processed", file), show_col_types = FALSE,
                col_types = cols(whale_id = "c", argos_class = "c")) |>
    mutate(id = paste(whale_id, part, sep = "_part")) |>
    group_by(id) |>
    filter(n() >= 20) |>
    group_by(whale_id) |>
    filter(n_distinct(as.Date(time)[area == "Feeding"]) >= 5, n_distinct(as.Date(time)[area == "Migration"]) >= 5) |>
    ungroup() |>
    arrange(whale_id, id, time)
  km <- st_as_sf(d, coords = c("lon", "lat"), crs = 4326) |>
    st_transform(paste0("+proj=laea ", center, " +datum=WGS84 +units=km")) |>
    st_coordinates()
  transmute(d, whale_id, id, date = time, area, lon, lat, x = km[, 1], y = km[, 2],
            lc = case_when(source == "tagging position" ~ "G", is.na(argos_class) ~ "B", TRUE ~ argos_class))
}

# The steps are the same as in run_hmm(), but the values of each whale are kept
analyze <- function(species, real) {
  set.seed(20261231)
  daily <- lapply(split(as.data.frame(real), real$id), daily_tracks)
  good <- daily[!sapply(daily, is.null)]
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
  km <- rowMeans(sapply(fits, `[[`, "means"))
  result <- paired(e, "travel")
  whales <- e |>
    filter(area != "Not used") |>
    group_by(species = species, whale_id, area) |>
    summarise(travel = mean(travel), days = n(), .groups = "drop")
  both <- whales |> group_by(whale_id) |> filter(n() == 2) |> ungroup()
  change <- both |> group_by(whale_id) |> summarise(change = travel[area == "Migration"] - travel[area == "Feeding"])
  list(whales = whales, result = data.frame(
    species = species, whales = result$whales, parts = length(daily), usable_parts = length(good),
    feeding = mean(both$travel[both$area == "Feeding"]), migration = mean(both$travel[both$area == "Migration"]),
    change = -result$difference, low = -result$high, high = -result$low, p = result$p, higher = sum(change$change > 0),
    search_km = km[1], travel_km = km[2]))
}

blue <- analyze("Blue whales", read_real("blue_suitable_locations.csv", "+lat_0=30 +lon_0=-120"))
humpback <- analyze("Humpback whales", read_real("humpback_suitable_locations.csv", "+lat_0=-50 +lon_0=155"))
result <- bind_rows(blue$result, humpback$result)
write_csv(result, "data/processed/hmm_real_result.csv")
write_csv(bind_rows(blue$whales, humpback$whales), "data/processed/hmm_real_whales.csv")
cat("\nChance of travel: migration area minus feeding area\n")
print(mutate(result, across(where(is.numeric), \(v) signif(v, 3))))
