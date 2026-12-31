# The feeding area and the migration area of the NE Pacific blue whales (docs/area_rule.md).
# You do not run this file directly.

library(dplyr)

# Do not change this rule after the model runs.
rule <- list(
  feed_south = 32, feed_months = 7:10,
  mig_south = 23, mig_north = 32, mig_months = 10:12
)

# The Gulf of California is east of a line along the middle of the Baja California peninsula
peninsula <- data.frame(
  lat = c(22.9, 24.2, 25.5, 27, 28.5, 30, 31.5, 32.5),
  lon = c(-109.9, -110.9, -111.6, -112.7, -113.5, -114.6, -115.2, -115.5)
)
in_gulf <- function(lon, lat) {
  lat > 22.9 & lat < 32.5 & lon > approx(peninsula$lat, peninsula$lon, lat, rule = 2)$y
}
# The Costa Rica Dome and the water near it
in_dome <- function(lon, lat) lat < 15 & lon > -105

# Move the months of a rule. Example: month 12 plus 1 is month 1.
move_months <- function(months, by) (months + by - 1) %% 12 + 1

add_area <- function(d, rule, move_lat = 0, move_month = 0) {
  pacific <- !in_gulf(d$lon, d$lat) & !in_dome(d$lon, d$lat)
  feeding <- pacific & d$lat >= rule$feed_south + move_lat &
    d$month %in% move_months(rule$feed_months, move_month)
  # The north limit of migration moves with the south limit of feeding
  migration <- pacific & d$lat >= rule$mig_south & d$lat < rule$mig_north + move_lat &
    d$month %in% move_months(rule$mig_months, move_month)
  mutate(d, area = case_when(feeding ~ "Feeding", migration ~ "Migration", TRUE ~ "Not used"))
}

# ---- Humpback whales of east Australia (docs/humpback_whales.md) ----

# Latitudes are in degrees south. Do not change these rules after the model runs.
humpback_rule <- list(
  feed_north = 60, feed_months = c(11:12, 1:5),
  mig_north = 25, mig_south = 60, mig_months = 10:12
)
# The check: a smaller migration area without the places where these whales are known to feed
humpback_check_rule <- modifyList(humpback_rule, list(mig_north = 45))

# "move_south" moves all limits to the south by this number of degrees
add_humpback_area <- function(d, rule = humpback_rule, move_south = 0, move_month = 0) {
  south <- -d$lat
  feeding <- south >= rule$feed_north + move_south & d$month %in% move_months(rule$feed_months, move_month)
  migration <- south >= rule$mig_north + move_south & south < rule$mig_south + move_south &
    d$month %in% move_months(rule$mig_months, move_month)
  mutate(d, area = case_when(feeding ~ "Feeding", migration ~ "Migration", TRUE ~ "Not used"))
}

# ---- Pygmy blue whales of west Australia (docs/pygmy_and_right_whales.md) ----

# This rule is a proposal. Latitudes are in degrees south.
pygmy_rule <- list(
  feed_north = 31, feed_south = 36, feed_months = 3:5,
  mig_north = 10, mig_south = 31, mig_months = 4:6
)

# "move_south" moves the limit between the two areas
add_pygmy_area <- function(d, rule = pygmy_rule, move_south = 0, move_month = 0) {
  south <- -d$lat
  feeding <- south >= rule$feed_north + move_south & south < rule$feed_south &
    d$month %in% move_months(rule$feed_months, move_month)
  migration <- south >= rule$mig_north & south < rule$mig_south + move_south &
    d$month %in% move_months(rule$mig_months, move_month)
  mutate(d, area = case_when(feeding ~ "Feeding", migration ~ "Migration", TRUE ~ "Not used"))
}
