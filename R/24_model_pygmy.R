# Run the model on the pygmy blue whales, check that it fits, and show each whale that has both areas.
# Only 5 whales have both areas. For this reason, no mean is calculated and these whales are not in the main comparison.
# The main result uses the thin tracks: the best location in each period of 16 hours. The reason is in docs/pygmy_location_check.md.
# The version, the time step and the minimums are the same as for the other species (docs/model_choice.md).
# Input:  data/processed/pygmy_blue_whales.csv
# Output: data/processed/pygmy_model_checks.csv, data/processed/pygmy_model_estimates.csv,
#         data/processed/pygmy_whales.csv, figures/pygmy_whales.png
# Run from the project folder: source("R/24_model_pygmy.R")

library(readr)
library(sf)
library(ggplot2)
library(patchwork)
source("R/font.R")
source("R/clean_functions.R")
source("R/area_functions.R")
source("R/model_functions.R")
source("R/comparison_functions.R")
source("R/model_version.R")

min_area_days <- 5  # a whale needs this number of days in each area
thin_hours <- 16    # the thin tracks have a similar number of locations each day as the blue whale tracks

locations <- read_csv("data/processed/pygmy_blue_whales.csv", show_col_types = FALSE,
                      col_types = cols(whale_id = "c", argos_class = "c")) |>
  suitable_parts() |>
  mutate(id = paste(whale_id, part, sep = "_part"), day = as.Date(time), month = as.integer(format(time, "%m")))
locations_thin <- thin(locations, thin_hours) |>
  group_by(whale_id, part) |>
  filter(n() >= 20) |>
  ungroup()

# ---- Model ----

parts <- function(d) {
  d <- to_model_data(d)
  split(d, d$id)
}
# The residual check is slow for long tracks. It is done for track parts with 200 locations or less.
job <- function(d, version) list(d = d, version = version, residuals = nrow(d) <= 200)
jobs <- list()
for (version in versions) for (d in parts(locations)) jobs[[length(jobs) + 1]] <- job(d, version)
results <- fit_many(jobs)
thin_jobs <- list()
for (version in versions) for (d in parts(locations_thin)) thin_jobs[[length(thin_jobs) + 1]] <- job(d, version)
thin_results <- fit_many(thin_jobs)
collect <- function(item) {
  bind_rows(
    mutate(bind_rows(lapply(results, `[[`, item)), tracks = "all locations"),
    mutate(bind_rows(lapply(thin_results, `[[`, item)), tracks = "thin")
  )
}
checks <- collect("checks")
estimates <- collect("estimates")
write_csv(checks, "data/processed/pygmy_model_checks.csv")
write_csv(estimates, "data/processed/pygmy_model_estimates.csv")

cat("\nModel checks\n")
checks |>
  mutate(ok = abs(residual_x) < residual_limit & abs(residual_y) < residual_limit) |>
  group_by(tracks, version) |>
  summarise(parts = n(), usable = sum(usable), middle_error = round(median(error, na.rm = TRUE), 2),
            residuals_checked = sum(!is.na(ok)), residuals_ok = sum(ok, na.rm = TRUE), .groups = "drop") |>
  as.data.frame() |>
  print()
cat("\nParts with no usable result\n")
print(as.data.frame(select(filter(checks, !usable), tracks, id, version, locations, error)))
cat("\nHow often each version has the lowest AICc\n")
checks |>
  filter(tracks == "thin", !is.na(aicc)) |>
  group_by(id) |>
  filter(n() == length(versions)) |>
  slice_min(aicc, n = 1, with_ties = FALSE) |>
  ungroup() |>
  count(version) |>
  as.data.frame() |>
  print()

# ---- Each whale ----

estimates <- mutate(estimates, whale_id = sub("_part.*", "", id), month = as.integer(format(date, "%m")))
km <- st_as_sf(estimates, coords = c("lon", "lat"), crs = 4326) |>
  st_transform("+proj=laea +lat_0=-25 +lon_0=125 +datum=WGS84 +units=km") |>
  st_coordinates()
estimates$x <- km[, 1]
estimates$y <- km[, 2]

each_whale <- function(version, tracks) {
  usable <- checks$id[checks$version == version & checks$tracks == tracks & checks$usable]
  days <- add_pygmy_area(filter(locations, id %in% usable)) |>
    group_by(whale_id) |>
    summarise(feeding_days = n_distinct(day[area == "Feeding"]), migration_days = n_distinct(day[area == "Migration"])) |>
    filter(feeding_days >= min_area_days, migration_days >= min_area_days)
  estimates[estimates$version == version & estimates$tracks == tracks & estimates$id %in% usable &
              estimates$whale_id %in% days$whale_id, ] |>
    add_pygmy_area() |>
    add_simple_measures(time_step_hours) |>
    filter(area != "Not used") |>
    group_by(whale_id, area) |>
    summarise(g = mean(g), error = median(logit_g.se), straightness = mean(straightness, na.rm = TRUE),
              distance = mean(distance, na.rm = TRUE), .groups = "drop") |>
    left_join(days, by = "whale_id") |>
    mutate(version = version, tracks = tracks)
}
whales <- bind_rows(each_whale(chosen_version, "thin"), each_whale(chosen_version, "all locations"),
                    each_whale("rw, two steps", "thin"), each_whale("crw, two steps", "thin"),
                    each_whale("rw, two steps", "all locations"), each_whale("crw, two steps", "all locations"))
write_csv(whales, "data/processed/pygmy_whales.csv")
cat("\nEach whale\n")
whales |>
  mutate(across(c(g, error, straightness), \(v) round(v, 2)), distance = round(distance)) |>
  as.data.frame() |>
  print()

# ---- Figure ----

main <- filter(whales, version == chosen_version, tracks == "thin")
order <- main |>
  group_by(whale_id) |>
  summarise(change = g[area == "Migration"] - g[area == "Feeding"], days = paste0(feeding_days[1], " and ", migration_days[1], " days")) |>
  arrange(change)
main <- mutate(main, label = factor(whale_id, order$whale_id, paste0("Whale ", order$whale_id, "\n", order$days)))
panel <- function(column, title, limits) {
  wide <- main |>
    group_by(label) |>
    summarise(from = .data[[column]][area == "Feeding"], to = .data[[column]][area == "Migration"])
  ggplot(main, aes(.data[[column]], label)) +
    geom_segment(data = wide, aes(x = from, xend = to, yend = label), colour = "#b9b8b2", linewidth = 1) +
    geom_point(aes(colour = area), size = 4) +
    scale_colour_manual(values = c("Feeding" = "#257de0", "Migration" = "#f47230"), name = NULL) +
    scale_x_continuous(limits = limits) +
    labs(title = title, x = NULL, y = NULL) +
    theme_minimal(base_size = 12, base_family = "Lexend Deca Light") +
    theme(plot.title = element_text(family = "Lexend Deca Medium", size = 13), plot.title.position = "plot",
          panel.grid.minor = element_blank(), panel.grid.major.y = element_blank(),
          panel.grid.major.x = element_line(colour = "#e1e0d9", linewidth = 0.3))
}
figure <- panel("g", "Move persistence (0 to 1)", c(0, 1)) +
  (panel("straightness", "Straightness (0 to 1)", c(0, 1)) + theme(axis.text.y = element_blank())) +
  (panel("distance", "Distance (km each day)", c(0, NA)) + theme(axis.text.y = element_blank())) +
  plot_layout(guides = "collect") +
  plot_annotation(
    title = "Four pygmy blue whales in the feeding and migration areas",
    subtitle = "Each row is one whale. The days are for the feeding area and the migration area.",
    caption = "Data: Andrews-Goff et al. (2018, 2020), Australian Antarctic Data Centre (CC BY 4.0).",
    theme = theme(text = element_text(family = "Lexend Deca Light"),
                  plot.title = element_text(family = "Lexend Deca Medium", size = 17),
                  plot.subtitle = element_text(size = 12, colour = "#52514e"),
                  plot.caption = element_text(size = 9, colour = "#52514e", hjust = 0))
  ) & theme(plot.background = element_rect(fill = "#fcfcfb", colour = NA), legend.position = "top")
ggsave("figures/pygmy_whales.png", figure, width = 11, height = 5.4, dpi = 200, device = ragg::agg_png)
