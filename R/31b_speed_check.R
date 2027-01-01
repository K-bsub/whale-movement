# Check if a continuous-time model (R package ctmm) can measure the speed of the whales.
# It uses complete tracks. It does NOT compare the feeding area with the migration area.
# Input:  data/processed/method_data_fit_whales.csv and method_data_fit_tracks.rds (from R/31_method_data_fit.R)
# Output: data/processed/method_data_fit_speed.csv, tables in the console
# Run from the project folder: source("R/31b_speed_check.R")

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
})
# Typical error for each location class, in km (the same values as in R/simulation_functions.R)
error_km <- c("G" = 0.01, "3" = 0.49, "2" = 1.01, "1" = 1.20, "0" = 4.18, "A" = 6.19, "B" = 10.28)

# Half of the track time is in gaps longer than this. It shows long pauses that the middle gap hides.
half_time_gap <- function(t) {
  gaps <- sort(diff(t))
  gaps[which(cumsum(gaps) >= sum(gaps) / 2)[1]]
}

tracks <- readRDS("data/processed/method_data_fit_tracks.rds")
whales <- read_csv("data/processed/method_data_fit_whales.csv", show_col_types = FALSE)
group_names <- unique(tracks$group)


# ctmm measures speed only if the direction and speed of one location still affect the next location.
# This time is tau. If the gaps are much longer than tau, the speed is lost between the locations.
# Here, a model of the same type is fitted to each complete track part (both areas together).

# Distances in km along the track. This also works across 180 degrees of longitude.
to_km <- function(lon, lat) {
  dlon <- (diff(lon) + 180) %% 360 - 180
  middle <- (lat[-1] + lat[-length(lat)]) / 2
  cbind(c(0, cumsum(111.3 * cos(middle * pi / 180) * dlon)), 111.3 * (lat - lat[1]))
}

# Minus log-likelihood. p = log(tau in hours), log(speed), log(error scale)
speed_model <- function(p, h, xy, sd) {
  tau <- exp(p[1]); s2 <- exp(2 * p[2]); k <- exp(2 * p[3])
  n <- length(h); total <- 0
  dt <- diff(h); e <- exp(-dt / tau)
  qxx <- s2 * tau^2 * (2 * dt / tau - 3 + 4 * e - e^2); qxv <- s2 * tau * (1 - e)^2; qvv <- s2 * (1 - e^2)
  f <- tau * (1 - e); r <- k * sd^2
  m <- xy[1, ]; v <- c(0, 0); pxx <- r[1]; pxv <- 0; pvv <- s2
  for (i in 2:n) {
    j <- i - 1
    m <- m + f[j] * v; v <- e[j] * v
    a <- pxx + 2 * f[j] * pxv + f[j]^2 * pvv + qxx[j]
    b <- e[j] * (pxv + f[j] * pvv) + qxv[j]
    c <- e[j]^2 * pvv + qvv[j]
    s <- a + r[i]; d <- xy[i, ] - m
    total <- total + log(2 * pi * s) + sum(d^2) / (2 * s)
    m <- m + a / s * d; v <- v + b / s * d
    pxx <- a * r[i] / s; pxv <- b * r[i] / s; pvv <- c - b^2 / s
  }
  total
}
# The same without a speed: a random walk. p = log(spread), log(error scale)
walk_model <- function(p, h, xy, sd) {
  q <- exp(2 * p[1]) * diff(h); r <- exp(2 * p[2]) * sd^2
  m <- xy[1, ]; v <- r[1]; total <- 0
  for (i in 2:length(h)) {
    a <- v + q[i - 1]; s <- a + r[i]; d <- xy[i, ] - m
    total <- total + log(2 * pi * s) + sum(d^2) / (2 * s)
    m <- m + a / s * d; v <- a * r[i] / s
  }
  total
}
aicc <- function(value, k, n) 2 * value + 2 * k + 2 * k * (k + 1) / (n - k - 1)

fit_speed <- function(h, xy, sd) {
  low <- c(log(0.2), log(0.05), log(0.2)); high <- c(log(2000), log(20), log(5))
  fits <- lapply(log(c(3, 15, 60)), function(start) {
    tryCatch(optim(c(start, log(2), 0), speed_model, h = h, xy = xy, sd = sd, method = "L-BFGS-B",
                   lower = low, upper = high, hessian = TRUE), error = function(e) NULL)
  })
  fits <- fits[!sapply(fits, is.null)]
  walk <- optim(c(log(5), 0), walk_model, h = h, xy = xy, sd = sd, method = "L-BFGS-B",
                lower = c(-5, log(0.2)), upper = c(5, log(5)))
  if (length(fits) == 0) return(data.frame(tau = NA, se = NA, better = NA))
  best <- fits[[which.min(sapply(fits, `[[`, "value"))]]
  se <- tryCatch(suppressWarnings(sqrt(solve(best$hessian)[1, 1])), error = function(e) NA)
  n <- 2 * length(h)
  data.frame(tau = exp(best$par[1]), se = se, better = aicc(walk$value, 2, n) - aicc(best$value, 3, n))
}

run_speed <- function(x) {
  h <- as.numeric(x$time) / 3600
  lc <- ifelse(x$source %in% c("gps", "tagging position"), "G", ifelse(is.na(x$argos_class), "B", x$argos_class))
  sd <- pmax(error_km[lc] / 1.52, 0.05)
  cbind(data.frame(group = x$group[1], whale_id = x$whale_id[1], part = x$part[1], locations = nrow(x),
                   median_gap = median(diff(h)), long_gap = half_time_gap(h)), fit_speed(h, to_km(x$lon, x$lat), sd))
}

# Test of this check: simulated movement with a known tau at the real times and classes of the blue whales
test_speed <- function(x, tau, speed = 2) {
  h <- as.numeric(x$time) / 3600
  lc <- ifelse(x$source %in% c("gps", "tagging position"), "G", ifelse(is.na(x$argos_class), "B", x$argos_class))
  sd <- pmax(error_km[lc] / 1.52, 0.05)
  fine <- seq(h[1], max(h) + 0.25, by = 0.25)
  e <- exp(-0.25 / tau)
  path <- replicate(2, {
    v <- as.numeric(stats::filter(rnorm(length(fine), 0, speed * sqrt(1 - e^2)), e, "recursive", init = rnorm(1, 0, speed)))
    approx(fine, cumsum(v) * 0.25, h)$y
  })
  xy <- path + matrix(rnorm(2 * length(h), 0, sd), ncol = 2)
  cbind(data.frame(true_tau = tau, median_gap = median(diff(h)), long_gap = half_time_gap(h)), fit_speed(h, xy, sd))
}

pieces <- split(tracks, paste(tracks$group, tracks$whale_id, tracks$part))
blue_pieces <- pieces[grepl("NE Pacific", names(pieces))]
cluster <- parallel::makePSOCKcluster(min(12, max(1, parallel::detectCores() - 2)))
parallel::clusterExport(cluster, c("error_km", "half_time_gap", "to_km", "speed_model", "walk_model", "aicc", "fit_speed", "run_speed", "test_speed"))
parallel::clusterSetRNGStream(cluster, 20261231)
jobs <- c(lapply(pieces, function(x) list(x = x)),
          unlist(lapply(c(3, 6, 12, 24, 48), function(tau) lapply(blue_pieces, function(x) list(x = x, tau = tau))), recursive = FALSE))
jobs <- jobs[order(-sapply(jobs, function(job) nrow(job$x)))]
results <- parallel::parLapplyLB(cluster, jobs, function(job) {
  if (is.null(job$tau)) run_speed(job$x) else test_speed(job$x, job$tau)
}, chunk.size = 1)
is_test <- sapply(jobs, function(job) !is.null(job$tau))
speed <- bind_rows(results[!is_test])
test <- bind_rows(results[is_test])
parallel::stopCluster(cluster)

# The speed is measurable if tau is known within a factor of about 3 and the model is better than a random walk
judge <- function(d) mutate(d, measurable = !is.na(se) & se < 0.55 & better > 2 & tau < 1500, ratio = long_gap / tau)
speed <- judge(speed)
test <- judge(test)

cat("\nTest with simulated tracks at the real times of the blue whales (hours)\n")
test |>
  group_by(true_tau) |>
  summarise(parts = n(), share = round(mean(measurable), 2),
            tau_low = round(quantile(tau[measurable], 0.25), 1), tau_middle = round(median(tau[measurable]), 1),
            tau_high = round(quantile(tau[measurable], 0.75), 1)) |>
  as.data.frame() |>
  print()

cat("\nReal whales, complete track parts, both areas together\n")
speed |>
  mutate(group = factor(group, group_names)) |>
  group_by(group) |>
  summarise(parts = n(), parts_measurable = sum(measurable), whales = n_distinct(whale_id),
            whales_measurable = n_distinct(whale_id[measurable]), gap = round(median(long_gap), 1),
            tau_low = round(quantile(tau[measurable], 0.25), 1), tau_high = round(quantile(tau[measurable], 0.75), 1),
            tau_middle = round(median(tau[measurable]), 1), middle_ratio = round(median(ratio[measurable]), 2),
            whales_short_gap = n_distinct(whale_id[measurable & ratio <= 3])) |>
  as.data.frame() |>
  print()
both_ids <- filter(whales, both) |> transmute(key = paste(group, whale_id)) |> pull(key)
cat("\nWhales with both areas and a measurable part\n")
speed |>
  filter(paste(group, whale_id) %in% both_ids) |>
  group_by(group) |>
  summarise(whales = n_distinct(whale_id), speed_found = n_distinct(whale_id[measurable]),
            gap_short_enough = n_distinct(whale_id[measurable & ratio <= 3])) |>
  as.data.frame() |>
  print()

write_csv(speed, "data/processed/method_data_fit_speed.csv")
