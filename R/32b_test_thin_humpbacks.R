# Test the current model with fewer humpback locations: the best one in each period of 16 hours, as in R/19_model_humpback.R.
# This check was added after the test in R/32_test_hmm.R. It is not a part of the pass rule (docs/hmm_test.md).
# Output: data/processed/hmm_test_thin.csv, tables in the console
# Run from the project folder: source("R/32b_test_thin_humpbacks.R")

source("R/hmm_functions.R")
all <- read_csv("data/processed/hmm_test.csv", show_col_types = FALSE) |> filter(group == "humpback gaps")

run_thin <- function(case, number) {
  real <- read_real_humpbacks()
  simulated <- simulate_set(case, number, real)
  simulated$tracks <- lapply(simulated$tracks, function(track) {
    quality <- match(track$data$lc, c("G", "3", "2", "1", "0", "A", "B"))
    period <- floor(as.numeric(track$data$date) / (16 * 3600))
    keep <- sort(tapply(seq_along(quality), period, function(i) i[which.min(quality[i])]))
    list(data = track$data[keep, ])
  })
  mutate(run_current(simulated, real), case = case, number = number, model = "current, fewer locations",
         true_difference = paired(simulated$truth, "g")$difference)
}

jobs <- distinct(all, case, number)
cluster <- parallel::makePSOCKcluster(min(12, max(1, parallel::detectCores() - 2)))
invisible(parallel::clusterCall(cluster, function(path) { setwd(path); source("R/hmm_functions.R"); NULL }, getwd()))
thin_sets <- bind_rows(parallel::clusterMap(cluster, run_thin, jobs$case, jobs$number, .scheduling = "dynamic"))
parallel::stopCluster(cluster)
write_csv(thin_sets, "data/processed/hmm_test_thin.csv")

both <- bind_rows(all, thin_sets) |> mutate(correct = !is.na(p) & p < 0.05 & difference < 0, found = !is.na(p) & p < 0.05)
both |>
  group_by(model, case) |>
  summarise(sets = n(), gave_result = 100 * mean(!is.na(p)), found_percent = 100 * mean(found), correct_percent = 100 * mean(correct),
            true = round(mean(true_difference), 3), measured = round(mean(difference, na.rm = TRUE), 3), .groups = "drop") |>
  as.data.frame() |> print()
cat("\nTrue difference found, small and medium sets together (%)\n")
both |> filter(case != "no difference") |> group_by(model) |> summarise(percent = 100 * mean(correct)) |> as.data.frame() |> print()
pair <- inner_join(filter(both, model == "hmm"), filter(both, model == "current, fewer locations"), by = c("case", "number")) |>
  filter(case != "no difference")
cat("\nSets found only by the hidden Markov model:", sum(pair$correct.x & !pair$correct.y),
    " only by the current model with fewer locations:", sum(!pair$correct.x & pair$correct.y), "\n")
