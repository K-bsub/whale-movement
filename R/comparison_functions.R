# Functions that measure the difference between the feeding area and the migration area.
# You do not run this file directly.
# The input "e" has one row for each estimated location, with the columns
#   whale_id, id (track part), date, x, y (km), g (move persistence), area
# Each function returns the difference "feeding minus migration" with its 95 percent interval.
# A negative difference in move persistence means that the whales turn more often in the feeding area.

suppressPackageStartupMessages({
  library(dplyr)
  library(mpmm)
})

# One value for each whale and area, then a paired t-test. Each whale is compared with itself.
paired <- function(e, column) {
  whales <- e |>
    filter(area != "Not used", !is.na(.data[[column]])) |>
    group_by(whale_id) |>
    summarise(feeding = mean(.data[[column]][area == "Feeding"]),
              migration = mean(.data[[column]][area == "Migration"])) |>
    filter(is.finite(feeding), is.finite(migration))
  test <- t.test(whales$feeding, whales$migration, paired = TRUE)
  data.frame(difference = unname(test$estimate), low = test$conf.int[1], high = test$conf.int[2],
             p = test$p.value, whales = nrow(whales), slope = NA)
}

# Simple measures that do not use the movement model.
# Distance: km for each day. Straightness: the direct distance over 3 days divided by the path length.
add_simple_measures <- function(e, hours) {
  k <- 36 / hours  # number of steps on each side of a location
  e |>
    arrange(whale_id, id, date) |>
    group_by(id) |>
    mutate(step = sqrt((x - lag(x))^2 + (y - lag(y))^2),
           distance = step * 24 / hours,
           path = cumsum(coalesce(step, 0)),
           straightness = sqrt((lead(x, ceiling(k)) - lag(x, floor(k)))^2 + (lead(y, ceiling(k)) - lag(y, floor(k)))^2) /
             (lead(path, ceiling(k)) - lag(path, floor(k)))) |>
    ungroup()
}

# The area is in the model (package mpmm, Jonsen et al. 2019). All whales are in one model.
# Each whale can have its own level and its own difference between the areas.
# If the model cannot estimate the second part, each whale has only its own level.
area_model <- function(e) {
  d <- e |>
    arrange(whale_id, id, date) |>
    group_by(id) |>
    filter(n() >= 5) |>
    ungroup() |>
    # mpmm needs names that sort in the same order as the data. The unit is 10 km.
    transmute(tid = sprintf("t%04d", match(id, unique(id))),
              id = sprintf("w%04d", match(whale_id, unique(whale_id))),
              date, lon = x / 10, lat = y / 10,
              migration = as.numeric(area == "Migration"), other = as.numeric(area == "Not used")) |>
    as.data.frame()
  fit_formula <- function(f) {
    tryCatch(suppressWarnings({
      invisible(capture.output(m <- mpmm(f, data = d, control = mpmm_control(verbose = 0))))
      if (m$opt$convergence != 0) return(NULL)
      b <- which(names(m$opt$par) == "beta")
      # The errors come from the curve of the likelihood near the best values
      h <- optimHess(m$opt$par, m$tmb$fn, m$tmb$gr)
      cov <- tryCatch(solve(h), error = function(err) matrix(NA, nrow(h), ncol(h)))
      if (any(!is.finite(diag(cov))) || any(diag(cov) <= 0)) {
        # The variation between whales is almost zero, or has no clear value. Keep it at its best value.
        keep <- which(names(m$opt$par) != "theta")
        cov[] <- NA
        cov[keep, keep] <- solve(h[keep, keep])
      }
      if (any(!is.finite(diag(cov)[b])) || any(diag(cov)[b] <= 0)) return(NULL)
      list(value = m$opt$par[b], cov = cov[b, b])
    }), error = function(err) NULL)
  }
  own_difference <- ~ migration + other + (migration | id)
  own_level <- ~ migration + other + (1 | id)
  m <- fit_formula(own_difference)
  slope <- !is.null(m)
  if (!slope) m <- fit_formula(own_level)
  if (is.null(m)) return(data.frame(difference = NA, low = NA, high = NA, p = NA, whales = n_distinct(d$id), slope = NA))
  # Change the result from the logit scale to the scale from 0 to 1
  feeding <- plogis(m$value[1])
  migration <- plogis(m$value[1] + m$value[2])
  gradient <- c(feeding * (1 - feeding) - migration * (1 - migration), -migration * (1 - migration))
  error <- sqrt(drop(t(gradient) %*% m$cov[1:2, 1:2] %*% gradient))
  difference <- unname(feeding - migration)
  data.frame(difference = difference, low = difference - 1.96 * error, high = difference + 1.96 * error,
             p = unname(2 * pnorm(-abs(m$value[2] / sqrt(m$cov[2, 2])))), whales = n_distinct(d$id), slope = slope)
}

# Use all methods on the same estimates
all_methods <- function(e, hours) {
  e <- add_simple_measures(e, hours)
  bind_rows(
    cbind(method = "two steps", paired(e, "g")),
    cbind(method = "area in the model", area_model(e)),
    cbind(method = "straightness", paired(e, "straightness")),
    cbind(method = "distance for each day", paired(e, "distance"))
  ) |>
    mutate(hours = hours)
}
