# Test 1: does the speed limit change the model results of the fin whales?
# Test 2: do the California blue whales of 2014-2015 move like the older blue whales in the feeding area?
# The model version, the time step and the minimum of 20 locations are the same as before (docs/model_choice.md).
# Input:  data/processed/fin_and_blue_whales.csv, blue_suitable_locations.csv, blue_model_checks.csv,
#         blue_model_estimates.csv, the raw files of the fin whales
# Output: data/processed/new_whales_model.csv, data/processed/blue_feeding_test.csv
# Run from the project folder: source("R/16_test_new_whales.R")

source("R/clean_functions.R")
source("R/area_functions.R")
source("R/model_functions.R")
source("R/comparison_functions.R")

source("R/model_version.R")
version <- chosen_version
min_area_days <- 5

# Run the model on each track part of a clean dataset
run_model <- function(d) {
  parts <- suitable_parts(d)
  data <- to_model_data(parts)
  fits <- fit_many(lapply(split(data, data$id), function(p) list(d = p, version = version)))
  checks <- bind_rows(lapply(fits, `[[`, "checks"))
  cat("Track parts:", nrow(checks), " usable:", sum(checks$usable), "\n")
  print(select(mutate(checks, error = round(error, 2)), id, locations, usable, error))
  estimates <- bind_rows(lapply(fits, `[[`, "estimates"))
  filter(estimates, id %in% checks$id[checks$usable]) |>
    mutate(whale_id = sub("_part.*", "", id), month = as.integer(format(date, "%m")))
}

# Add positions in km and the distance for each day
add_km <- function(e) {
  xy <- st_as_sf(e, coords = c("lon", "lat"), crs = 4326) |>
    st_transform("+proj=laea +lat_0=30 +lon_0=-120 +datum=WGS84 +units=km") |>
    st_coordinates()
  mutate(e, x = xy[, 1], y = xy[, 2]) |> add_simple_measures(time_step_hours)
}

# ---- Test 1: speed limits for the fin whales ----

raw <- bind_rows(
  read_dataset("fin_gulf_california", "Gulf of California", "argos"),
  read_dataset("california_2014_gps", "California", "gps"),
  read_dataset("california_2014_argos", "California", "argos")
) |>
  filter(species == "Balaenoptera physalus",
         !(region == "Gulf of California" & !in_gulf(lon, lat)))
tagging <- bind_rows(
  read_tagging("fin_gulf_california", "Gulf of California"),
  read_tagging("california_2014_gps", "California"),
  read_tagging("california_2014_argos", "California")
)
fin <- lapply(c(15, 20, 25, 28), function(limit) {
  cat("\nFin whales, speed limit", limit, "km/h\n")
  run_model(clean_tracks(raw, tagging, limit)$data) |> add_km() |> mutate(limit = limit)
}) |>
  bind_rows()
cat("\nFin whales: move persistence and km for each day, for each speed limit\n")
fin |>
  group_by(whale_id, limit) |>
  summarise(g = round(mean(g), 2), km = round(mean(distance, na.rm = TRUE)), .groups = "drop") |>
  tidyr::pivot_wider(names_from = limit, values_from = c(g, km)) |>
  as.data.frame() |>
  print()

# ---- Test 2: the blue whales of 2014-2015 in the feeding area ----

clean <- read_csv("data/processed/fin_and_blue_whales.csv", show_col_types = FALSE, col_types = cols(argos_class = "c")) |>
  filter(region == "California", species == "Balaenoptera musculus")
argos_raw <- filter(read_dataset("california_2014_argos", "California", "argos"), species == "Balaenoptera musculus")
argos_only <- clean_tracks(argos_raw, tagging = filter(read_tagging("california_2014_argos", "California")), 15)$data

cat("\nCalifornia blue whales, GPS and Argos\n")
new_gps <- run_model(clean) |> add_km() |> mutate(group = "2014-2015, GPS and Argos")
cat("\nCalifornia blue whales, Argos only\n")
new_argos <- run_model(argos_only) |> add_km() |> mutate(group = "2014-2015, Argos only")

checks <- read_csv("data/processed/blue_model_checks.csv", show_col_types = FALSE)
usable <- checks$id[checks$version == version & checks$usable & checks$locations >= 20]
old <- read_csv("data/processed/blue_model_estimates.csv", show_col_types = FALSE)
old <- old[old$version == version & old$id %in% usable, ] |>
  mutate(whale_id = sub("_part.*", "", id), month = as.integer(format(date, "%m"))) |>
  add_km()
both_areas <- unique(read_csv("data/processed/blue_comparison_whales.csv", show_col_types = FALSE)$whale_id)
old_25 <- filter(old, whale_id %in% both_areas) |> mutate(group = "1994-2008, the 25 whales of the main result")
old_all <- mutate(old, group = "1994-2008, all whales")

# One value for each whale. The new whales have locations in July and August, so these months are also compared alone.
feeding <- function(e, months) {
  add_area(e, rule) |>
    filter(area == "Feeding", month %in% months) |>
    group_by(group, whale_id) |>
    summarise(days = n_distinct(as.Date(date)), g = mean(g), distance = mean(distance, na.rm = TRUE),
              straightness = mean(straightness, na.rm = TRUE), .groups = "drop") |>
    filter(days >= min_area_days)
}
all <- bind_rows(new_gps, new_argos, old_25, old_all)
result <- bind_rows(
  mutate(feeding(all, 7:10), months = "July to October"),
  mutate(feeding(all, 7:8), months = "July and August")
)
write_csv(result, "data/processed/blue_feeding_test.csv")
write_csv(bind_rows(mutate(fin, group = "fin"), new_gps, new_argos) |>
            select(group, limit, whale_id, id, date, lon, lat, g, g.se, distance), "data/processed/new_whales_model.csv")

cat("\nFeeding area: mean of the whales with its 95% interval\n")
interval <- function(v) if (length(v) > 2) sprintf("%.2f (%.2f to %.2f)", mean(v), t.test(v)$conf.int[1], t.test(v)$conf.int[2]) else "-"
result |>
  group_by(months, group) |>
  summarise(whales = n(), g = interval(g), distance = interval(distance), straightness = interval(straightness), .groups = "drop") |>
  as.data.frame() |>
  print()
cat("\nThe new whales\n")
print(as.data.frame(filter(result, grepl("2014", group), months == "July to October")), digits = 2)

cat("\nNew whales minus older whales (all, same months)\n")
for (new in c("2014-2015, GPS and Argos", "2014-2015, Argos only")) for (column in c("g", "distance")) {
  d <- filter(result, months == "July and August")
  test <- t.test(d[[column]][d$group == new], d[[column]][d$group == "1994-2008, all whales"])
  cat(new, column, sprintf("%.2f (%.2f to %.2f)\n", -diff(test$estimate), test$conf.int[1], test$conf.int[2]))
}
