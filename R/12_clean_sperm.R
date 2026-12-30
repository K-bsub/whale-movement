# Clean the sperm whale tracks (Gulf of California 2007-2008, Gulf of Mexico 2011-2013).
# Input:  data/raw/sperm_gulf_california/, sperm_gulf_mexico_gps/, sperm_gulf_mexico_argos/
# Output: data/processed/sperm_whales.csv
# Run from the project folder: source("R/12_clean_sperm.R")

source("R/clean_functions.R")

max_speed_kmh <- 11   # the highest speed in Irvine et al. (2017) is 10.9 km/h
argos_gap_hours <- 3  # an Argos location is used only if no GPS location is this near in time

read_dataset <- function(folder, region, source) {
  read_csv(file.path("data/raw", folder, "locations.csv"), show_col_types = FALSE, guess_max = 1e5) |>
    transmute(
      region = region,
      whale_id = as.character(`individual-local-identifier`),
      time = timestamp, lon = `location-long`, lat = `location-lat`,
      argos_class = if ("argos:lc" %in% names(pick(everything()))) `argos:lc` else NA_character_,
      source = source, visible
    )
}

# The place where each tag was attached
read_tagging <- function(folder, region) {
  read_csv(file.path("data/raw", folder, "reference.csv"), show_col_types = FALSE) |>
    transmute(region = region, whale_id = as.character(`animal-id`), time = `deploy-on-date`,
              lon = `deploy-on-longitude`, lat = `deploy-on-latitude`,
              argos_class = NA_character_, source = "tagging position", visible = TRUE) |>
    filter(!is.na(lon), !is.na(lat))
}

raw <- bind_rows(
  read_dataset("sperm_gulf_california", "Gulf of California", "gps"),
  read_dataset("sperm_gulf_mexico_gps", "Gulf of Mexico", "gps"),
  read_dataset("sperm_gulf_mexico_argos", "Gulf of Mexico", "argos")
)
# A whale without locations gets no tagging position
tagging <- bind_rows(
  read_tagging("sperm_gulf_california", "Gulf of California"),
  read_tagging("sperm_gulf_mexico_gps", "Gulf of Mexico"),
  read_tagging("sperm_gulf_mexico_argos", "Gulf of Mexico")
) |>
  distinct(whale_id, time, .keep_all = TRUE) |>
  filter(whale_id %in% raw$whale_id)

clean_sperm <- function(max_speed) {
  count <- function(d) c(table(factor(d$region, c("Gulf of California", "Gulf of Mexico"))))
  steps <- list("All locations" = count(raw))
  d <- filter(raw, visible)
  steps[["Owner outliers removed"]] <- count(d)
  d <- filter(d, is.na(argos_class) | argos_class != "Z")
  steps[["Class Z removed"]] <- count(d)
  # GPS comes before Argos at the same time
  d <- bind_rows(tagging, d) |>
    arrange(whale_id, time, match(source, c("tagging position", "gps", "argos"))) |>
    distinct(whale_id, time, .keep_all = TRUE)
  steps[["Duplicate times removed"]] <- count(filter(d, source != "tagging position"))

  # Clean the GPS locations first. Then add Argos locations where there is no GPS.
  # GPS errors are small, so only GPS steps shorter than 1 km are always possible
  gps <- filter_path_all(filter(d, source != "argos"), max_speed, tolerance_km = 1)
  steps[["GPS speed filter"]] <- count(filter(d, source == "argos")) + count(filter(gps, source == "gps"))
  argos <- filter(d, source == "argos") |>
    group_by(whale_id) |>
    filter({
      g <- as.numeric(gps$time[gps$whale_id == cur_group()$whale_id & gps$source == "gps"])
      vapply(as.numeric(time), function(t) !any(abs(g - t) < argos_gap_hours * 3600), logical(1))
    }) |>
    ungroup()
  d <- bind_rows(gps, argos) |> arrange(whale_id, time)
  steps[["Argos near GPS removed"]] <- count(filter(d, source != "tagging position"))
  d <- filter_path_all(d, max_speed)
  steps[["Speed filter for all locations"]] <- count(filter(d, source != "tagging position"))
  list(data = select(d, -visible), steps = do.call(rbind, steps))
}

limits <- c(8, 11, 15, 20)
results <- lapply(limits, clean_sperm)
cat("Locations left for each speed limit (km/h):\n")
print(cbind(limit = limits, t(sapply(results, function(r) r$steps[nrow(r$steps), ]))))

result <- results[[which(limits == max_speed_kmh)]]
print(result$steps)
write_csv(result$data, "data/processed/sperm_whales.csv")

tracks <- result$data |>
  group_by(region, whale_id) |>
  summarise(locations = sum(source != "tagging position"), argos = sum(source == "argos"),
            days = as.numeric(difftime(max(time), min(time), units = "days")),
            longest_gap = max(as.numeric(diff(time), units = "days")),
            lat = paste(round(range(lat), 1), collapse = " to "), lon = paste(round(range(lon), 1), collapse = " to "),
            .groups = "drop")
print(as.data.frame(mutate(tracks, across(where(is.double), \(x) round(x, 1)))))
tracks |>
  group_by(region) |>
  summarise(whales = n(), locations = sum(locations), median_days = median(days), longest_days = max(days),
            over_6_days = sum(days > 6)) |>
  as.data.frame() |>
  print()
