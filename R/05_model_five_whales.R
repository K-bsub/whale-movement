# Fit the movement model to 5 blue whales. This is a test before we use all whales.
# Step 1: a state-space model estimates one location every 12 hours.
# Step 2: a second model calculates move persistence (0 to 1) from these locations.
#         Near 1: the whale continues in the same direction. Near 0: it turns often.
# Input:  data/processed/blue_suitable_locations.csv
# Output: data/processed/blue_model_test.csv, figures/blue_model_test.png, tables in the console
# Run from the project folder: source("R/05_model_five_whales.R")

library(dplyr)
library(readr)
library(sf)
library(ggplot2)
library(rnaturalearth)
library(aniMotum)
source("R/font.R")

time_step_hours <- 12  # Irvine et al. (2025) used the same step
max_error <- 3          # on the logit scale. With a larger error, the value can be almost any number from 0 to 1.
locations <- read_csv("data/processed/blue_suitable_locations.csv", show_col_types = FALSE)

# Choose 5 whales: the most days in both areas, and not more than one whale for each year
five <- locations |>
  mutate(day = as.Date(time)) |>
  group_by(whale_id) |>
  summarise(feeding_days = n_distinct(day[area == "Feeding"]),
            migration_days = n_distinct(day[area == "Migration"]),
            parts = n_distinct(part)) |>
  mutate(year = substr(whale_id, 1, 4), fewest_days = pmin(feeding_days, migration_days)) |>
  arrange(desc(fewest_days), whale_id) |>
  distinct(year, .keep_all = TRUE) |>
  slice_head(n = 5)
cat("The 5 whales\n")
print(as.data.frame(select(five, whale_id, feeding_days, migration_days, parts)))

# The model uses the Argos class to decide how much to trust each location.
# Class G is for the tagging position, which is known. A location with no class gets class B.
model_data <- locations |>
  filter(whale_id %in% five$whale_id) |>
  transmute(
    id = paste(whale_id, part, sep = "_part"),
    date = time,
    lc = case_when(source == "tagging position" ~ "G", is.na(argos_class) ~ "B", TRUE ~ argos_class),
    lon, lat
  ) |>
  as.data.frame()

# Step 1. The speed filter of aniMotum is off because the data is already clean.
fit <- fit_ssm(model_data, spdf = FALSE, model = "crw", time.step = time_step_hours,
               control = ssm_control(verbose = 0))

# Step 2
persistence <- fit_mpm(fit, what = "predicted", model = "mpm",
                       control = mpm_control(verbose = 0))

estimates <- grab(persistence[persistence$converged, ], "fitted", normalise = FALSE) |>
  as.data.frame()

# Check each track part
errors <- estimates |>
  group_by(id) |>
  summarise(error = round(median(logit_g.se), 1))
checks <- data.frame(
  id = fit$id,
  locations = as.integer(table(model_data$id)[fit$id]),
  step1_ok = fit$converged & fit$pdHess
) |>
  left_join(errors, by = "id") |>
  mutate(usable = step1_ok & !is.na(error) & error <= max_error)
cat("\nDid the model work for each track part?\n")
print(checks)

# Use only the parts where the model worked and the error is small enough
result <- grab(fit, "predicted") |>
  as.data.frame() |>
  select(id, date, lon, lat, x.se, y.se) |>
  inner_join(select(estimates, id, date, g, logit_g.se), by = c("id", "date")) |>
  filter(id %in% checks$id[checks$usable]) |>
  # The model gives the error on the logit scale. This changes it to the scale from 0 to 1.
  mutate(g.se = g * (1 - g) * logit_g.se, whale_id = sub("_part.*", "", id))
write_csv(result, "data/processed/blue_model_test.csv")

cat("\nEstimated locations:", nrow(result),
    "\nTypical error of a location (km):", round(median(c(result$x.se, result$y.se)), 1),
    "\nMove persistence, lowest, middle and highest:", round(quantile(result$g, c(0, .5, 1)), 2),
    "\nTypical error of move persistence:", round(median(result$g.se, na.rm = TRUE), 2), "\n")

# ---- Map ----

crs_map <- "+proj=laea +lat_0=30 +lon_0=-120 +datum=WGS84 +units=m"
points <- result |>
  mutate(class = cut(g, c(0, 0.5, 0.75, 0.9, 1),
                     labels = c("0 to 0.5", "0.5 to 0.75", "0.75 to 0.9", "0.9 to 1"))) |>
  arrange(desc(g)) |>
  st_as_sf(coords = c("lon", "lat"), crs = 4326) |>
  st_transform(crs_map)

sf_use_s2(FALSE)
land <- ne_countries(scale = 50, returnclass = "sf") |>
  st_geometry() |>
  st_crop(xmin = -180, xmax = -60, ymin = -10, ymax = 75) |>
  st_transform(crs_map)
box <- st_bbox(points)

p <- ggplot() +
  geom_sf(data = land, fill = "#e4e3df", colour = "#c9c8c2", linewidth = 0.2) +
  geom_sf(data = points, aes(colour = class), size = 0.8) +
  facet_wrap(~whale_id, nrow = 1) +
  scale_colour_manual(values = c("#0d2f57", "#1c5cab", "#5598e7", "#9ec5f4"), name = "Move persistence") +
  guides(colour = guide_legend(override.aes = list(size = 3))) +
  coord_sf(xlim = box[c("xmin", "xmax")], ylim = box[c("ymin", "ymax")]) +
  labs(
    title = "Move persistence of 5 blue whales",
    subtitle = "Light: the whale continues in the same direction. Dark: the whale turns often.",
    caption = "Data: Mate et al. (2019), doi:10.5441/001/1.5ph88fk2 (CC0). Land: Natural Earth."
  ) +
  theme_minimal(base_size = 11, base_family = "Lexend Deca Light") +
  theme(
    plot.background = element_rect(fill = "#fcfcfb", colour = NA),
    panel.grid = element_line(colour = "#e9e8e4", linewidth = 0.25),
    axis.text = element_blank(),
    legend.position = "top", legend.justification = "left",
    strip.text = element_text(hjust = 0, size = 8),
    plot.title = element_text(family = "Lexend Deca Medium"),
    plot.subtitle = element_text(colour = "#52514e"),
    plot.caption = element_text(colour = "#52514e", size = 7.5, hjust = 0)
  )

ggsave("figures/blue_model_test.png", p, width = 11, height = 4.2, dpi = 200, device = ragg::agg_png)
