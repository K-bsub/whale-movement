# Make the data files of the interactive maps: one file with the tracks and one file with the land for each page.
# Input:  data/processed/ (all clean datasets, blue_comparison_whales.csv, humpback_comparison_whales.csv, pygmy_whales.csv)
# Output: website/map/*.json, tables in the console
# Run from the project folder: source("R/30_map_data.R")
# The page script website/map/whale-map.js reads these files.
# Install the package first: install.packages("jsonlite")

library(dplyr)
library(readr)
library(sf)
library(rnaturalearth)
library(jsonlite)
source("R/colors.R")
source("R/area_functions.R")
source("R/measure_functions.R")

sf_use_s2(FALSE)
folder <- "website/map"
dir.create(folder, showWarnings = FALSE, recursive = TRUE)

read_clean <- function(name) {
  read_csv(file.path("data/processed", paste0(name, ".csv")), show_col_types = FALSE,
           col_types = cols(whale_id = "c", argos_class = "c")) |>
    arrange(whale_id, time) |>
    mutate(month = as.integer(format(time, "%m")))
}
whales_in <- function(file) {
  unique(read_csv(file.path("data/processed", file), show_col_types = FALSE, col_types = cols(whale_id = "c"))$whale_id)
}

# ---- Tracks ----

# Longitudes go from 0 to 360 in all files, so that no map is cut at 180 degrees
east <- function(lon) ifelse(lon < 0, lon + 360, lon)
area_codes <- c("Not used" = 0, "Feeding" = 1, "Migration" = 2)

# Each whale gets a number, the group in the list, simple measures and its locations.
# "gap" is the longest gap in days that a line can connect.
make_whales <- function(d, group, gap = Inf, daily = FALSE) {
  measures <- measure_all(d)
  numbers <- number_whales(d)
  d$group <- group(d)
  lapply(numbers$whale_id, function(id) {
    x <- filter(d, whale_id == id)
    m <- filter(measures, whale_id == id)
    n <- nrow(x)
    if (daily) x <- slice_head(group_by(x, day = as.Date(time)), n = 1) |> ungroup()
    days <- as.numeric(difftime(x$time, lag(x$time), units = "days"))
    whale <- list(number = numbers$number[numbers$whale_id == id], group = x$group[1], start = format(x$time[1], "%Y-%m-%d"),
                  days = round(m$track_days), km = round(m$farthest_km), locations = n,
                  # The locations are steps of 0.01 degrees from the location before
                  lon = I(diff(c(0, round(east(x$lon) * 100)))), lat = I(diff(c(0, round(x$lat * 100)))),
                  cuts = I(which(coalesce(days > gap, FALSE)) - 1))
    if (!is.null(x$area)) whale$area <- paste(area_codes[x$area], collapse = "")
    whale
  })
}
save_whales <- function(name, whales, ...) {
  write_json(list(..., whales = whales), file.path(folder, paste0(name, ".json")), auto_unbox = TRUE, digits = NA)
}

blue <- read_clean("blue_ne_pacific") |> add_area(rule)
humpback <- read_clean("humpback_whales") |> add_humpback_area()
pygmy <- read_clean("pygmy_blue_whales") |> add_pygmy_area()
fin_and_blue <- read_clean("fin_and_blue_whales")
fin <- filter(fin_and_blue, species == "Balaenoptera physalus")
other_blue <- filter(fin_and_blue, species != "Balaenoptera physalus")
sperm <- read_clean("sperm_whales")
right <- read_clean("southern_right_whales")
stopifnot(nrow(fin) + nrow(other_blue) == nrow(fin_and_blue))

compared <- function(file, text = "whales in the comparison") {
  ids <- whales_in(file)
  function(d) ifelse(d$whale_id %in% ids, paste(length(ids), text), "Other whales")
}
by_region <- function(d) d$region
pages <- list(
  blue = make_whales(blue, compared("blue_comparison_whales.csv")),
  humpback = make_whales(humpback, compared("humpback_comparison_whales.csv"), gap = 3),
  pygmy = make_whales(pygmy, compared("pygmy_whales.csv", "whales with enough days in both areas"), gap = 3),
  fin = make_whales(fin, by_region, gap = 3),
  sperm = make_whales(sperm, by_region),
  right = make_whales(right, by_region, gap = 3)
)
species <- c(blue = "Blue", humpback = "Humpback", pygmy = "Pygmy blue", fin = "Fin", sperm = "Sperm", right = "Southern right")
for (name in names(pages)) save_whales(name, pages[[name]], color = species_colors[[species[[name]]]])

# The map of all species has one location for each day, so that its file is small
named <- function(name) function(d) rep(name, nrow(d))
all <- c(
  make_whales(select(blue, -area), named("Blue"), daily = TRUE),
  make_whales(other_blue, named("Other blue"), gap = 3, daily = TRUE),
  make_whales(select(humpback, -area), named("Humpback"), gap = 3, daily = TRUE),
  make_whales(select(pygmy, -area), named("Pygmy blue"), gap = 3, daily = TRUE),
  make_whales(fin, named("Fin"), gap = 3, daily = TRUE),
  make_whales(sperm, named("Sperm"), daily = TRUE),
  make_whales(right, named("Southern right"), gap = 3, daily = TRUE)
)
stopifnot(length(all) == 289)
save_whales("species", all, colors = as.list(c(species_colors, "Other blue" = species_colors[["Blue"]])), daily = TRUE)

# ---- Land ----

# "smallest" is the area in square km of the smallest island, "tolerance" is the detail in degrees
save_land <- function(name, west, east, south, north, scale = 50, tolerance = 0.02, smallest = 20) {
  world <- st_set_crs(st_make_valid(st_geometry(ne_countries(scale = scale, returnclass = "sf"))), NA)
  piece <- function(shift) {
    box <- c(xmin = max(-180, west - shift), xmax = min(180, east - shift), ymin = south, ymax = north)
    if (box[["xmin"]] >= box[["xmax"]]) return(NULL)
    st_crop(world, st_bbox(box)) + c(shift, 0)
  }
  pieces <- do.call(c, Filter(length, lapply(c(0, 360), piece)))
  # On a map that crosses 180 degrees, countries become one land area, so that no line is visible there
  if (west < 180 && east > 180) pieces <- st_union(st_make_valid(pieces))
  land <- st_cast(st_cast(pieces, "MULTIPOLYGON"), "POLYGON")
  middle <- st_coordinates(suppressWarnings(st_centroid(land)))[, 2]
  land <- land[as.numeric(st_area(land)) * 111.2^2 * cos(middle * pi / 180) > smallest]
  land <- st_simplify(land, dTolerance = tolerance, preserveTopology = TRUE)
  rings <- lapply(land, function(p) lapply(unclass(p), function(r) unname(round(r[, 2:1], 2))))
  write_json(rings, file.path(folder, paste0("land_", name, ".json")), digits = 2)
}
save_land("blue", 180, 310, -20, 75)
save_land("humpback", 20, 290, -82, 5, tolerance = 0.03)
save_land("pygmy", 80, 179, -60, 20)
save_land("right", 20, 290, -82, 0, tolerance = 0.03)
save_land("fin", 225, 270, 14, 48, scale = 10, tolerance = 0.008, smallest = 3)
save_land("sperm", 235, 290, 14, 42, scale = 10, tolerance = 0.008, smallest = 3)
save_land("species", 0, 360, -82, 75, tolerance = 0.05, smallest = 200)

files <- list.files(folder, pattern = "json$", full.names = TRUE)
print(data.frame(file = basename(files), kb = round(file.size(files) / 1024)))
print(sapply(pages, length))
for (name in names(pages)) {
  w <- pages[[name]]
  cat("\n", name, "\n", sep = "")
  print(table(sapply(w, `[[`, "group")))
  cat("Farthest distance (km):", max(sapply(w, `[[`, "km")), " Longest track (days):", max(sapply(w, `[[`, "days")), "\n")
}
