# Functions that the model scripts share. You do not run this file directly.
#
# There are three versions of the model. All of them estimate one location every 12 hours
# and a value of move persistence (0 to 1) for each location.
#   "crw, two steps": the first step expects that a whale continues at a similar speed and direction
#   "rw, two steps":  the first step has no such expectation
#   "mp, one step":   estimates the locations and move persistence together

suppressPackageStartupMessages({
  library(dplyr)
  library(aniMotum)
})

versions <- c("crw, two steps", "rw, two steps", "mp, one step")
time_step_hours <- 12  # Irvine et al. (2025) used the same step
max_error <- 3         # on the logit scale. With a larger error, the value can be almost any number from 0 to 1.

# Change the locations to the format of aniMotum.
# Class G is for GPS locations and for the tagging position, which is known. A location with no class gets class B.
to_model_data <- function(locations) {
  locations |>
    transmute(
      id = paste(whale_id, part, sep = "_part"),
      date = time,
      lc = case_when(source %in% c("tagging position", "gps") ~ "G", is.na(argos_class) ~ "B", TRUE ~ argos_class),
      lon, lat
    ) |>
    as.data.frame()
}

# Keep one location in each period. The location with the best class is kept.
thin <- function(d, hours) {
  d |>
    mutate(quality = match(argos_class, c("3", "2", "1", "0", "A", "B")),
           period = floor(as.numeric(time) / (hours * 3600))) |>
    group_by(whale_id, part, period) |>
    slice_min(quality, n = 1, with_ties = FALSE) |>
    ungroup() |>
    arrange(whale_id, part, time) |>
    select(-quality, -period)
}

# Fit one version to one track part. The result has the estimates and the checks.
# If the first numerical method does not work, the function tries a second one.
fit_part <- function(d, version, residuals = FALSE, hours = time_step_hours) {
  result <- fit_once(d, version, residuals, "nlminb", hours)
  if (!result$checks$usable) {
    second_try <- fit_once(d, version, residuals, "optim", hours)
    if (second_try$checks$usable) result <- second_try
  }
  result
}

fit_once <- function(d, version, residuals, method, hours = time_step_hours) {
  failed <- list(estimates = NULL, checks = data.frame(
    id = d$id[1], version = version, locations = nrow(d), usable = FALSE, error = NA, aicc = NA,
    residual_x = NA, residual_y = NA, residual_limit = 2 / sqrt(nrow(d))))
  tryCatch(suppressWarnings(suppressMessages({
    first <- switch(version, "crw, two steps" = "crw", "rw, two steps" = "rw", "mp, one step" = "mp")
    # The speed filter of aniMotum is off because the data is already clean
    fit <- fit_ssm(d, spdf = FALSE, model = first, time.step = hours,
                   control = ssm_control(optim = method, verbose = 0))
    if (!isTRUE(fit$converged) || !isTRUE(fit$pdHess)) return(failed)
    locations <- as.data.frame(grab(fit, "predicted"))
    if (first == "mp") {
      persistence <- select(locations, date, g, logit_g.se)
    } else {
      second <- fit_mpm(fit, what = "predicted", model = "mpm", control = mpm_control(optim = method, verbose = 0))
      if (!isTRUE(second$converged)) return(failed)
      persistence <- as.data.frame(grab(second, "fitted", normalise = FALSE)) |>
        select(date, g, logit_g.se)
    }
    estimates <- select(locations, id, date, lon, lat, x.se, y.se) |>
      inner_join(persistence, by = "date") |>
      # The model gives the error on the logit scale. This changes it to the scale from 0 to 1.
      mutate(version = version, g.se = g * (1 - g) * logit_g.se)
    checks <- failed$checks
    checks$error <- median(estimates$logit_g.se)
    checks$usable <- !is.na(checks$error) && checks$error <= max_error
    checks$aicc <- fit$ssm[[1]]$AICc
    if (residuals) {
      # Residuals that follow each other must not be similar
      r <- as.data.frame(osar(fit))
      similar <- function(v) acf(v[is.finite(v)], plot = FALSE)$acf[2]
      checks$residual_x <- similar(r$residual[r$coord == "x"])
      checks$residual_y <- similar(r$residual[r$coord == "y"])
    }
    list(estimates = estimates, checks = checks)
  })), error = function(e) failed)
}

# Do many fits at the same time. "jobs" is a list of lists with the arguments of fit_part().
fit_many <- function(jobs, workers = min(8, max(1, parallel::detectCores() - 2))) {
  # Start with the longest tracks, so that all workers finish at almost the same time
  jobs <- jobs[order(-sapply(jobs, function(job) nrow(job$d)))]
  cluster <- parallel::makePSOCKcluster(workers)
  on.exit(parallel::stopCluster(cluster))
  parallel::clusterCall(cluster, function(path) source(path), file.path(getwd(), "R/model_functions.R"))
  parallel::parLapplyLB(cluster, jobs, function(job) do.call(fit_part, job), chunk.size = 1)
}
