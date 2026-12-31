# Themes and functions for the maps and charts of the story pages (scripts 28 and 29).
# You do not run this file directly.

library(readr)
library(sf)
library(ggplot2)
library(rnaturalearth)
source("R/font.R")
source("R/colors.R")
source("R/measure_functions.R")

sf_use_s2(FALSE)
folder <- "website/story"

map_theme <- theme_void(base_family = "Lexend Deca Light", base_size = 14) +
  theme(plot.background = element_rect(fill = background, colour = NA),
        plot.title = element_text(family = "Lexend Deca Medium", size = 16, colour = ink, margin = margin(8, 0, 4, 10)),
        plot.subtitle = element_text(size = 13, colour = gray_text, margin = margin(0, 0, 8, 10)))
chart_theme <- theme_minimal(base_family = "Lexend Deca Light", base_size = 14) +
  theme(plot.title = element_text(family = "Lexend Deca Medium", size = 15, colour = ink), plot.title.position = "plot",
        axis.text = element_text(colour = gray_text), axis.title = element_text(colour = ink),
        panel.grid.minor = element_blank(), panel.grid.major.y = element_blank(),
        panel.grid.major.x = element_line(colour = grid_line, linewidth = 0.3),
        plot.margin = margin(12, 14, 12, 12), plot.background = element_rect(fill = background, colour = NA))

read_clean <- function(name) {
  read_csv(file.path("data/processed", paste0(name, ".csv")), show_col_types = FALSE,
           col_types = cols(whale_id = "c", argos_class = "c")) |>
    arrange(whale_id, time)
}
save_figure <- function(plot, name, width, height) {
  ggsave(file.path(folder, paste0(name, ".png")), plot, width = width, height = height, dpi = 200,
         device = ragg::agg_png, bg = background)
}

# Chart with one dot for each whale: the mean distance each day
day_chart <- function(measures, colour, limit) {
  kept <- filter(measures, measured_days >= min_days) |> arrange(km_each_day) |> mutate(order = row_number())
  average <- mean(kept$km_each_day)
  ggplot(kept, aes(km_each_day, order)) +
    geom_segment(aes(x = 0, xend = km_each_day, yend = order), colour = chart_line, linewidth = 0.5) +
    geom_vline(xintercept = average, colour = ink, linewidth = 0.5, linetype = "dashed") +
    geom_point(colour = colour, size = 3.4) +
    annotate("text", x = average - limit / 70, y = nrow(kept) + 0.6, label = sprintf("Mean: %.0f km", average), hjust = 1,
             family = "Lexend Deca Medium", size = 4.6, colour = ink) +
    scale_x_continuous(limits = c(0, limit), expand = c(0, 0)) +
    scale_y_continuous(breaks = NULL, expand = expansion(add = c(0.7, 1.2))) +
    labs(title = sprintf("Distance each day, %d whales", nrow(kept)), x = "Mean distance each day (km)", y = NULL) +
    chart_theme
}
