# Calculate simple measures of the sperm whale tracks for the website and draw a chart.
# Input:  data/processed/sperm_whales.csv
# Output: figures/sperm_distance.png, tables in the console
# Run from the project folder: source("R/23_sperm_measures.R")

library(dplyr)
library(readr)
library(ggplot2)
source("R/font.R")

min_days <- 5       # a whale needs this number of measured days
max_hours <- 3      # a location must be this near to the start of a day

d <- read_csv("data/processed/sperm_whales.csv", show_col_types = FALSE,
              col_types = cols(argos_class = "c", whale_id = "c")) |>
  arrange(whale_id, time)

distance_km <- function(lon1, lat1, lon2, lat2) {
  p <- pi / 180
  h <- sin((lat2 - lat1) * p / 2)^2 + cos(lat1 * p) * cos(lat2 * p) * sin((lon2 - lon1) * p / 2)^2
  2 * 6371 * asin(pmin(1, sqrt(h)))
}

# A day starts at the time of the first location. The distance of a day is the straight line
# between the locations nearest to its start and its end. It is scaled to exactly 24 hours.
measure_whale <- function(x) {
  t <- as.numeric(x$time) / 86400
  starts <- seq(t[1], max(t), by = 1)
  nearest <- sapply(starts, function(s) which.min(abs(t - s)))
  near <- abs(t[nearest] - starts) <= max_hours / 24
  a <- nearest[-length(nearest)]
  b <- nearest[-1]
  ok <- near[-length(near)] & near[-1]
  km <- distance_km(x$lon[a], x$lat[a], x$lon[b], x$lat[b]) / (t[b] - t[a])
  data.frame(whale_id = x$whale_id[1], track_days = max(t) - min(t), measured_days = sum(ok),
             km_each_day = mean(km[ok]), farthest_km = max(distance_km(x$lon[1], x$lat[1], x$lon, x$lat)))
}
whales <- bind_rows(lapply(split(d, d$whale_id), measure_whale))
print(whales, digits = 3)

cat("\nWhales:", nrow(whales), " locations:", sum(d$source != "tagging position"), "\n")
cat("Track length in days, median:", round(median(whales$track_days), 1), " longest:", round(max(whales$track_days), 1),
    " longer than 6 days:", sum(whales$track_days > 6), "\n")
cat("Farthest distance from the first location, median:", round(median(whales$farthest_km)), " highest:", round(max(whales$farthest_km)), "km\n")
measured <- filter(whales, measured_days >= min_days)
cat("Whales with", min_days, "or more measured days:", nrow(measured), "\n")
cat("Distance for each day, mean:", round(mean(measured$km_each_day)), " lowest:", round(min(measured$km_each_day)),
    " highest:", round(max(measured$km_each_day)), "km\n")

average <- mean(measured$km_each_day)
p <- measured |>
  arrange(km_each_day) |>
  mutate(order = row_number()) |>
  ggplot(aes(km_each_day, order)) +
  geom_segment(aes(x = 0, xend = km_each_day, yend = order), colour = "#d9d8d3", linewidth = 0.5) +
  geom_vline(xintercept = average, colour = "#191919", linewidth = 0.5, linetype = "dashed") +
  geom_point(colour = "#2a78d6", size = 3.2) +
  annotate("text", x = average - 0.8, y = nrow(measured) + 1.3, label = paste("Mean:", round(average), "km"),
           family = "Lexend Deca Medium", size = 4, colour = "#191919", hjust = 1) +
  scale_x_continuous(limits = c(0, 55), breaks = seq(0, 50, 10), expand = c(0, 0)) +
  scale_y_continuous(breaks = NULL, limits = c(0.3, nrow(measured) + 1.8)) +
  labs(title = "Distance for each day",
       subtitle = paste("Each dot is one sperm whale.", nrow(measured), "whales with", min_days, "or more measured days."),
       x = "Kilometers for each day (straight line)", y = NULL,
       caption = "Data: Irvine et al. (2019, 2020), Movebank Data Repository (CC0).") +
  theme_minimal(base_size = 13, base_family = "Lexend Deca Light") +
  theme(panel.grid.minor = element_blank(), panel.grid.major.y = element_blank(),
        panel.grid.major.x = element_line(colour = "#e9e8e4", linewidth = 0.3),
        plot.background = element_rect(fill = "#fcfcfb", colour = NA),
        plot.title = element_text(family = "Lexend Deca Medium", colour = "#191919"),
        plot.subtitle = element_text(colour = "#52514e"),
        plot.caption = element_text(colour = "#52514e", size = 8, hjust = 0))
ggsave("figures/sperm_distance.png", p, width = 8, height = 5.6, dpi = 200, device = ragg::agg_png)
