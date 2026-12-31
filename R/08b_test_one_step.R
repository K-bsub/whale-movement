# Test the one-step version of the model with the same simulated sets as in R/08_test_methods.R.
# The pass rule is in docs/method_choice.md. It was written before this test.
# Input:  data/processed/blue_suitable_locations.csv, data/processed/method_test.csv (results of the current version)
# Output: data/processed/method_test_one_step.csv
# Run from the project folder: source("R/08b_test_one_step.R")
# If you stop the script, it continues from the same place when you start it again.

library(readr)
source("R/model_functions.R")
source("R/comparison_functions.R")
source("R/simulation_functions.R")

folder <- "data/processed/method_test_one_step"
dir.create(folder, showWarnings = FALSE)
real <- read_real_whales()

run_set <- function(case, number, real, folder) {
  file <- file.path(folder, paste0(gsub(" ", "_", case), "_", number, ".csv"))
  if (file.exists(file)) return(read.csv(file))
  simulated <- simulate_set(case, number, real)
  fits <- lapply(simulated$tracks, function(track) fit_part(track$data, "mp, one step", hours = 12))
  usable <- sapply(fits, function(f) f$checks$usable)
  e <- bind_rows(lapply(fits[usable], `[[`, "estimates"))
  e$whale_id <- sub("_part.*", "", e$id)
  e$area <- NA
  for (i in unique(e$id)) {
    d <- real[real$id == i, ]
    e$area[e$id == i] <- d$area[pmax(1, findInterval(as.numeric(e$date[e$id == i]), as.numeric(d$date)))]
  }
  result <- tryCatch(paired(e, "g"), error = function(err) {
    data.frame(difference = NA, low = NA, high = NA, p = NA, whales = NA, slope = NA)
  })
  result <- mutate(result, usable_parts = sum(usable), parts = length(fits), case = case, number = number,
                   true_difference = paired(simulated$truth, "g")$difference)
  write.csv(result, file, row.names = FALSE)
  result
}

old <- read_csv("data/processed/method_test.csv", show_col_types = FALSE) |>
  filter(method == "two steps", hours == 12)
jobs <- arrange(distinct(old, case, number), number)
if (exists("only_first")) jobs <- filter(jobs, number <= only_first)  # for a short trial

cluster <- parallel::makePSOCKcluster(min(12, max(1, parallel::detectCores() - 2)))
parallel::clusterCall(cluster, function(path) {
  source(file.path(path, "R/model_functions.R"))
  source(file.path(path, "R/comparison_functions.R"))
  source(file.path(path, "R/simulation_functions.R"))
}, getwd())
new <- parallel::clusterMap(cluster, run_set, jobs$case, jobs$number,
                            MoreArgs = list(real = real, folder = file.path(getwd(), folder)), .scheduling = "dynamic") |>
  bind_rows()
parallel::stopCluster(cluster)
write_csv(new, "data/processed/method_test_one_step.csv")

both <- bind_rows(mutate(old, version = "random walk (current)"), mutate(new, version = "one step")) |>
  semi_join(jobs, by = c("case", "number"))
# The sets are the same if the correct differences are the same
same <- inner_join(old, new, by = c("case", "number"))
cat("Largest difference between the correct answers of the two tests:",
    max(abs(same$true_difference.x - same$true_difference.y)), "\n")
cat("Usable track parts of the one-step version:", round(100 * sum(new$usable_parts) / sum(new$parts)), "%\n\n")

both |>
  mutate(found = !is.na(p) & p < 0.05, correct = found & difference < 0) |>
  group_by(version, case) |>
  summarise(sets = n(), gave_result = round(100 * mean(!is.na(p))), found = round(100 * mean(found)),
            correct_direction = round(100 * mean(correct)), whales = round(mean(whales, na.rm = TRUE), 1),
            true = round(mean(true_difference), 3), measured = round(mean(difference, na.rm = TRUE), 3), .groups = "drop") |>
  as.data.frame() |>
  print()
cat("\nSets with a small or medium difference: found in the correct direction\n")
both |>
  filter(case != "no difference") |>
  group_by(version) |>
  summarise(sets = n(), percent = round(100 * mean(!is.na(p) & p < 0.05 & difference < 0)),
            measured_share = round(mean(difference, na.rm = TRUE) / mean(true_difference), 2)) |>
  as.data.frame() |>
  print()
