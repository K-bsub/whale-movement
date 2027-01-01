# Main question for the humpback whales: how much does their movement change
# between the feeding area and the migration area?
# The method is the same as for the blue whales (R/09_compare_areas.R).
# The main result uses the thin tracks: the best location in each period of 16 hours. The reason is in docs/hmm_test.md.
# Input:  data/processed/humpback_suitable_locations.csv, humpback_model_checks.csv, humpback_model_estimates.csv
# Output: data/processed/humpback_comparison.csv, data/processed/humpback_comparison_whales.csv,
#         figures/humpback_comparison.png
# Run from the project folder: source("R/20_compare_humpback_areas.R")

library(dplyr)
library(readr)
library(sf)
library(ggplot2)
library(patchwork)
source("R/font.R")
source("R/area_functions.R")
source("R/comparison_functions.R")
source("R/model_version.R")

min_area_days <- 5  # a whale needs this number of days in each area

locations <- read_csv("data/processed/humpback_suitable_locations.csv", show_col_types = FALSE,
                      col_types = cols(whale_id = "c", argos_class = "c")) |>
  mutate(id = paste(whale_id, part, sep = "_part"), day = as.Date(time), month = as.integer(format(time, "%m")))
checks <- read_csv("data/processed/humpback_model_checks.csv", show_col_types = FALSE)
estimates <- read_csv("data/processed/humpback_model_estimates.csv", show_col_types = FALSE) |>
  mutate(whale_id = sub("_part.*", "", id), month = as.integer(format(date, "%m")))
km <- st_as_sf(estimates, coords = c("lon", "lat"), crs = 4326) |>
  st_transform("+proj=laea +lat_0=-50 +lon_0=155 +datum=WGS84 +units=km") |>
  st_coordinates()
estimates$x <- km[, 1]
estimates$y <- km[, 2]

# Get the estimates of the whales with enough days in both areas
select_whales <- function(version = chosen_version, tracks = "thin", area_rule = humpback_rule,
                          move_south = 0, move_month = 0, whales = NULL) {
  usable <- checks$id[checks$version == version & checks$tracks == tracks & checks$usable]
  days <- add_humpback_area(filter(locations, id %in% usable), area_rule, move_south, move_month) |>
    group_by(whale_id) |>
    summarise(feeding = n_distinct(day[area == "Feeding"]), migration = n_distinct(day[area == "Migration"])) |>
    filter(feeding >= min_area_days, migration >= min_area_days)
  if (!is.null(whales)) days <- filter(days, whale_id %in% whales)
  estimates[estimates$version == version & estimates$tracks == tracks & estimates$id %in% usable &
              estimates$whale_id %in% days$whale_id, ] |>
    add_humpback_area(area_rule, move_south, move_month) |>
    add_simple_measures(12)
}

main <- select_whales()
tests <- list(
  "Main result" = list(),
  "Check: migration from 45\u00b0S" = list(area_rule = humpback_check_rule),
  "All locations" = list(tracks = "all locations"),
  "Correlated random walk" = list(version = "crw, two steps"),
  "Random walk" = list(version = "rw, two steps"),
  "Limits 5 degrees north" = list(move_south = -5),
  "Limits 5 degrees south" = list(move_south = 5),
  "Months 1 month earlier" = list(move_month = -1),
  "Months 1 month later" = list(move_month = 1)
)
comparison <- bind_rows(lapply(names(tests), function(name) {
  e <- do.call(select_whales, tests[[name]])
  bind_rows(
    cbind(measure = "move persistence", paired(e, "g")),
    cbind(measure = "straightness", paired(e, "straightness")),
    cbind(measure = "distance (km for each day)", paired(e, "distance"))
  ) |>
    mutate(test = name)
})) |>
  select(test, measure, whales, difference, low, high, p)
write_csv(comparison, "data/processed/humpback_comparison.csv")
cat("\nFeeding minus migration\n")
comparison |>
  mutate(across(c(difference, low, high), \(v) signif(v, 2)), p = signif(p, 2)) |>
  as.data.frame() |>
  print()

# One value for each whale and area, for the main rule and for the check
values <- function(e) {
  e |>
    filter(area != "Not used") |>
    group_by(whale_id, area) |>
    summarise(g = mean(g), straightness = mean(straightness, na.rm = TRUE), distance = mean(distance, na.rm = TRUE),
              days = n_distinct(as.Date(date)), .groups = "drop")
}
by_whale <- values(main)
by_whale_check <- values(select_whales(area_rule = humpback_check_rule))
write_csv(bind_rows(mutate(by_whale, rule = "main"), mutate(by_whale_check, rule = "check")),
          "data/processed/humpback_comparison_whales.csv")
for (item in list(list("Main rule", by_whale), list("Check", by_whale_check))) {
  cat("\n", item[[1]], ": mean of all whales\n", sep = "")
  item[[2]] |>
    group_by(area) |>
    summarise(whales = n(), g = mean(g), straightness = mean(straightness), distance = mean(distance)) |>
    as.data.frame() |>
    print(digits = 3)
  wide <- item[[2]] |>
    group_by(whale_id) |>
    summarise(feeding = g[area == "Feeding"], migration = g[area == "Migration"], change = migration - feeding)
  print(as.data.frame(wide), digits = 2)
  cat("Whales with a higher move persistence in the migration area:", sum(wide$change > 0), "of", nrow(wide), "\n")
}

# The whale with only 5 feeding days, and each other whale, is removed one time
ids <- unique(by_whale$whale_id)
one_removed <- sapply(ids, function(w) paired(filter(main, whale_id != w), "g")$difference)
cat("\nMain difference when one whale is removed:", round(range(one_removed), 2), "\n")

# ---- Figure ----

ink <- "#0b0b0b"
grey <- "#898781"
blue <- "#1c5cab"
base <- theme_minimal(base_family = "Lexend Deca Light", base_size = 12) +
  theme(
    plot.title = element_text(family = "Lexend Deca Medium", size = 13, colour = ink),
    plot.title.position = "plot",
    panel.grid.minor = element_blank(), panel.grid.major.x = element_blank(),
    panel.grid.major.y = element_line(colour = "#e1e0d9", linewidth = 0.3),
    axis.text = element_text(colour = "#52514e"), axis.title = element_text(colour = "#52514e")
  )

means <- summarise(group_by(by_whale, area), g = mean(g))
left <- ggplot(by_whale, aes(area, g)) +
  geom_line(aes(group = whale_id), colour = "#9ec5f4", linewidth = 0.5) +
  geom_point(colour = "#9ec5f4", size = 1.6) +
  geom_line(data = means, aes(group = 1), colour = blue, linewidth = 1.3) +
  geom_point(data = means, colour = blue, size = 4) +
  geom_text(data = means, aes(label = sprintf("%.2f", g), hjust = ifelse(area == "Feeding", 1.6, -0.6)),
            family = "Lexend Deca Medium", size = 4, colour = ink) +
  scale_y_continuous(limits = c(0, 1), breaks = seq(0, 1, 0.25)) +
  scale_x_discrete(labels = c("Feeding area", "Migration area")) +
  labs(title = "Each light line is one whale", x = NULL, y = "Move persistence") +
  base

repeats <- comparison |>
  filter(measure == "move persistence") |>
  mutate(label = factor(paste0(test, " (", whales, ")"), rev(paste0(test, " (", whales, ")"))),
         main = test == "Main result")
right <- ggplot(repeats, aes(-difference, label, colour = main)) +
  geom_vline(xintercept = 0, colour = grey, linewidth = 0.4) +
  geom_segment(aes(x = -high, xend = -low, yend = label), linewidth = 0.8) +
  geom_point(size = 3) +
  scale_colour_manual(values = c("TRUE" = blue, "FALSE" = grey), guide = "none") +
  labs(title = "The main result and eight repeated analyses", x = "Migration minus feeding, with 95% confidence interval", y = NULL) +
  base

figure <- left + right + plot_layout(widths = c(1, 1.1)) +
  plot_annotation(
    title = "Movement of humpback whales in the feeding and migration areas",
    subtitle = "A higher move persistence indicates a straighter path. The number of whales is in brackets.",
    caption = "Data: Andrews-Goff et al. (2023), doi:10.5441/001/1.294 (CC0).",
    theme = theme(
      text = element_text(family = "Lexend Deca Light"),
      plot.title = element_text(family = "Lexend Deca Medium", size = 17, colour = ink),
      plot.subtitle = element_text(size = 12, colour = "#52514e"),
      plot.caption = element_text(size = 9, colour = "#52514e", hjust = 0)
    )
  ) & theme(plot.background = element_rect(fill = "#fcfcfb", colour = NA))
ggsave("figures/humpback_comparison.png", figure, width = 11, height = 5.6, dpi = 200, device = ragg::agg_png)
