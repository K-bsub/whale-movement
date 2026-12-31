# Test the methods that measure the difference between feeding and migration.
# The test uses simulated whales, because we know the correct answer.
#   The times, the gaps, the Argos classes and the areas come from the 27 real whales with both areas.
#   The movement is simulated. This script does not use the real movement.
#   Three cases: no difference, a small difference and a medium difference between the areas.
#   The type of movement does not follow the area exactly, as in real whales.
# The rule for the choice is in docs/method_choice.md. We wrote it before this test.
# Output: data/processed/method_test.csv
# Run from the project folder: source("R/08_test_methods.R")   (about 45 minutes)
# If you stop the script, it continues from the same place when you start it again.

library(readr)
source("R/model_functions.R")
source("R/comparison_functions.R")
source("R/simulation_functions.R")

sets <- c("no difference" = 100, "small difference" = 40, "medium difference" = 40)
folder <- "data/processed/method_test"
dir.create(folder, showWarnings = FALSE)

real <- read_real_whales()

run_set <- function(case, number, real, folder) {
  file <- file.path(folder, paste0(gsub(" ", "_", case), "_", number, ".csv"))
  if (file.exists(file)) return(read.csv(file))
  simulated <- simulate_set(case, number, real)
  tracks <- simulated$tracks
  true_difference <- paired(simulated$truth, "g")$difference

  result <- bind_rows(lapply(c(12, 24), function(hours) {
    fits <- lapply(tracks, function(track) fit_part(track$data, "rw, two steps", hours = hours))
    usable <- sapply(fits, function(f) f$checks$usable)
    e <- bind_rows(lapply(fits[usable], `[[`, "estimates"))
    e$whale_id <- sub("_part.*", "", e$id)
    e$y <- (e$lat - 28) * 111.3
    e$x <- (e$lon + 125) * 111.3 * cos(e$lat * pi / 180)
    e$area <- NA
    for (i in unique(e$id)) {
      d <- real[real$id == i, ]
      e$area[e$id == i] <- d$area[pmax(1, findInterval(as.numeric(e$date[e$id == i]), as.numeric(d$date)))]
    }
    mutate(all_methods(e, hours), usable_parts = sum(usable))
  }))
  result <- mutate(result, case = case, number = number, true_difference = true_difference)
  write.csv(result, file, row.names = FALSE)
  result
}

jobs <- bind_rows(lapply(names(sets), function(case) data.frame(case = case, number = seq_len(sets[[case]]))))
if (exists("only_first")) jobs <- filter(jobs, number <= only_first)  # for a short trial
jobs <- arrange(jobs, number)

cluster <- parallel::makePSOCKcluster(min(10, max(1, parallel::detectCores() - 2)))
parallel::clusterCall(cluster, function(path) {
  source(file.path(path, "R/model_functions.R"))
  source(file.path(path, "R/comparison_functions.R"))
  source(file.path(path, "R/simulation_functions.R"))
}, getwd())
results <- parallel::clusterMap(cluster, run_set, jobs$case, jobs$number,
                                MoreArgs = list(real = real, folder = file.path(getwd(), folder)),
                                .scheduling = "dynamic")
parallel::stopCluster(cluster)
results <- bind_rows(results)
write_csv(results, "data/processed/method_test.csv")

cat("Whales in each set:", n_distinct(real$whale_id), "\n\n")
results |>
  mutate(case = factor(case, names(sets))) |>
  group_by(case, method, hours) |>
  summarise(sets = n(), worked = sum(!is.na(p)),
            found_percent = round(100 * mean(p < 0.05, na.rm = TRUE)),
            correct_direction_percent = round(100 * mean(p < 0.05 & difference < 0, na.rm = TRUE)),
            true = round(mean(true_difference), 3), measured = round(mean(difference, na.rm = TRUE), 3),
            own_slope = sum(slope, na.rm = TRUE), .groups = "drop") |>
  as.data.frame() |>
  print()
