# Compare the fin whales with the published study of Irvine et al. (2025).
# The study found that move persistence was generally higher for blue whales than for fin whales,
# and that the fin whales had values from 0.01 to 0.99.
# Test: is this also true for the fin whales and blue whales that were tagged off California in 2014 and 2015?
# The test uses the version of this project and a version that is similar to the version of the study
# (correlated random walk, all whales with a limit of 15 km/h, Argos locations only).
# The study probably also used the GPS locations of some tags, so "Correlated random walk" shows the result with GPS.
# Input:  data/processed/fin_and_blue_whales.csv, the raw files of the whales
# Output: data/processed/fin_study_checks.csv, data/processed/fin_study_whales.csv, figures/fin_study.png
# Run from the project folder: source("R/25_compare_fin_study.R")

library(ggplot2)
source("R/font.R")
source("R/clean_functions.R")
source("R/model_functions.R")
source("R/comparison_functions.R")
source("R/model_version.R")

# ---- Data ----

clean <- read_csv("data/processed/fin_and_blue_whales.csv", show_col_types = FALSE, col_types = cols(argos_class = "c"))
gulf_fin <- filter(clean, region == "Gulf of California", species == "Balaenoptera physalus")
california <- filter(clean, region == "California")
# The study describes Argos locations only, and a limit of 15 km/h for both species
argos_only <- clean_tracks(read_dataset("california_2014_argos", "California", "argos"),
                           read_tagging("california_2014_argos", "California"), 15)$data

sets <- list(
  list(name = "Main version", data = california, version = chosen_version),
  list(name = "Main version, Argos only", data = argos_only, version = chosen_version),
  list(name = "Random walk", data = california, version = "rw, two steps"),
  list(name = "Correlated random walk", data = california, version = "crw, two steps"),
  list(name = "Similar to the study", data = argos_only, version = "crw, two steps"),
  list(name = "Main version, Gulf of California", data = gulf_fin, version = chosen_version)
)

# ---- Model ----

run_set <- function(set) {
  parts <- to_model_data(suitable_parts(set$data))
  fits <- fit_many(lapply(split(parts, parts$id), function(d) list(d = d, version = set$version)))
  checks <- bind_rows(lapply(fits, `[[`, "checks")) |> mutate(test = set$name)
  estimates <- bind_rows(lapply(fits, `[[`, "estimates")) |>
    filter(id %in% checks$id[checks$usable]) |>
    mutate(whale_id = sub("_part.*", "", id), test = set$name)
  km <- st_as_sf(estimates, coords = c("lon", "lat"), crs = 4326) |>
    st_transform("+proj=laea +lat_0=30 +lon_0=-118 +datum=WGS84 +units=km") |>
    st_coordinates()
  estimates <- mutate(estimates, x = km[, 1], y = km[, 2]) |> add_simple_measures(time_step_hours)
  list(checks = checks, estimates = estimates)
}
results <- lapply(sets, run_set)
checks <- bind_rows(lapply(results, `[[`, "checks"))
estimates <- bind_rows(lapply(results, `[[`, "estimates"))
species <- distinct(clean, whale_id, species) |>
  mutate(species = ifelse(species == "Balaenoptera physalus", "Fin", "Blue"))
write_csv(checks, "data/processed/fin_study_checks.csv")

whales <- estimates |>
  left_join(species, by = "whale_id") |>
  group_by(test, species, whale_id) |>
  summarise(days = n_distinct(as.Date(date)), g = mean(g), error = median(logit_g.se),
            straightness = mean(straightness, na.rm = TRUE), distance = mean(distance, na.rm = TRUE), .groups = "drop")
ranges <- estimates |>
  left_join(species, by = "whale_id") |>
  group_by(test, species) |>
  summarise(from = min(g), to = max(g), .groups = "drop")
write_csv(whales, "data/processed/fin_study_whales.csv")

cat("\nUsable track parts\n")
checks |>
  mutate(whale_id = sub("_part.*", "", id)) |>
  left_join(species, by = "whale_id") |>
  group_by(test, species) |>
  summarise(parts = n(), usable = sum(usable), .groups = "drop") |>
  as.data.frame() |>
  print()
cat("\nRange of move persistence of all locations\n")
print(as.data.frame(ranges), digits = 2)
cat("\nEach whale, main version\n")
print(as.data.frame(filter(whales, grepl("^Main", test))), digits = 2)

cat("\nFin minus blue, with the 95% interval (Welch t-test)\n")
differences <- bind_rows(lapply(setdiff(unique(whales$test), "Main version, Gulf of California"), function(name) {
  bind_rows(lapply(c("g", "straightness", "distance"), function(column) {
    d <- filter(whales, test == name)
    fin <- d[[column]][d$species == "Fin"]
    blue <- d[[column]][d$species == "Blue"]
    if (length(fin) < 2) return(NULL)
    t <- t.test(fin, blue)
    data.frame(test = name, measure = column, fin_whales = length(fin), blue_whales = length(blue),
               fin = mean(fin), blue = mean(blue), difference = mean(fin) - mean(blue),
               low = t$conf.int[1], high = t$conf.int[2])
  }))
}))
print(differences, digits = 2)

cat("\nMean number of locations each day of the track parts, 2014-2015\n")
rate <- function(d, name) {
  suitable_parts(d) |>
    left_join(select(species, whale_id, group = species), by = "whale_id") |>
    group_by(group, year = substr(whale_id, 1, 4), whale_id, part) |>
    summarise(rate = n() / as.numeric(difftime(max(time), min(time), units = "days")), .groups = "drop_last") |>
    group_by(group, year) |>
    summarise(parts = n(), rate = mean(rate), .groups = "drop") |>
    mutate(data = name)
}
print(as.data.frame(bind_rows(rate(california, "GPS and Argos"), rate(argos_only, "Argos only"))), digits = 3)

# ---- Figure ----

shown <- c("Main version" = "Version of this project\n(one step)",
           "Correlated random walk" = "Correlated random walk\n(as in the study)",
           "Similar to the study" = "Correlated random walk,\nArgos locations only")
plot_data <- filter(whales, test %in% names(shown)) |>
  mutate(test = factor(shown[test], shown), species = factor(species, c("Fin", "Blue"), c("Fin whales (4)", "Blue whales (8)")))
means <- summarise(group_by(plot_data, test, species), g = mean(g), .groups = "drop")
figure <- ggplot(plot_data, aes(g, species, colour = species)) +
  geom_point(size = 3, alpha = 0.6) +
  geom_point(data = means, shape = "|", size = 9, colour = "#0b0b0b") +
  facet_wrap(~test, nrow = 1) +
  scale_colour_manual(values = c("Fin whales (4)" = "#f47230", "Blue whales (8)" = "#257de0"), guide = "none") +
  scale_x_continuous(limits = c(0, 1), breaks = c(0, 0.5, 1)) +
  labs(title = "Move persistence of fin and blue whales off California, 2014 to 2015",
       subtitle = "Each point is one whale. The black line is the mean. A higher value indicates a straighter path.",
       caption = "Data: Irvine et al. (2019, 2020), doi:10.5441/001/1.47h576f2 and doi:10.5441/001/1.98f5r6d0 (CC0).",
       x = "Move persistence", y = NULL) +
  theme_minimal(base_size = 12, base_family = "Lexend Deca Light") +
  theme(plot.title = element_text(family = "Lexend Deca Medium", size = 16), plot.title.position = "plot",
        plot.subtitle = element_text(colour = "#52514e"), plot.caption = element_text(size = 9, colour = "#52514e", hjust = 0),
        plot.caption.position = "plot", strip.text = element_text(size = 11), panel.spacing = unit(24, "pt"),
        panel.grid.minor = element_blank(), panel.grid.major.y = element_blank(),
        plot.background = element_rect(fill = "#fcfcfb", colour = NA), plot.margin = margin(12, 16, 12, 12))
ggsave("figures/fin_study.png", figure, width = 10, height = 4, dpi = 200, device = ragg::agg_png)
