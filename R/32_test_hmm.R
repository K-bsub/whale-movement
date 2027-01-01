# Test the hidden Markov model with simulated whales. The pass rule is in docs/hmm_test.md. It was written before this test.
# Input:  data/processed/blue_suitable_locations.csv and humpback_suitable_locations.csv (only times, gaps, classes and areas),
#         data/processed/method_test_one_step.csv (the current model on the current sets)
# Output: data/processed/hmm_test.csv, tables in the console
# Run from the project folder: source("R/32_test_hmm.R")   (about 40 minutes)
# If you stop the script, it continues from the same place when you start it again.

source("R/hmm_functions.R")
folder <- file.path(getwd(), "data/processed/hmm_test")
dir.create(folder, showWarnings = FALSE)
sets <- c("no difference" = 100, "small difference" = 40, "medium difference" = 40)
groups <- c("current sets", "humpback gaps", "slow change")
reals <- list(blue = read_real_whales(), humpback = read_real_humpbacks())

cases <- bind_rows(lapply(names(sets), function(case) data.frame(case = case, number = seq_len(sets[[case]]))))
jobs <- bind_rows(lapply(groups, function(group) {
  bind_rows(lapply(c("hmm", "current"), function(model) mutate(cases, model = model, group = group)))
})) |>
  filter(!(model == "current" & group == "current sets")) |>  # this result exists
  arrange(number)

cluster <- parallel::makePSOCKcluster(min(12, max(1, parallel::detectCores() - 2)))
invisible(parallel::clusterCall(cluster, function(path) { setwd(path); source("R/hmm_functions.R"); NULL }, getwd()))
new <- parallel::clusterMap(cluster, run_job, jobs$model, jobs$group, jobs$case, jobs$number,
                            MoreArgs = list(reals = reals, folder = folder), .scheduling = "dynamic") |>
  bind_rows()
parallel::stopCluster(cluster)
old <- read_csv("data/processed/method_test_one_step.csv", show_col_types = FALSE) |>
  mutate(model = "current", group = "current sets")
all <- bind_rows(new, old)
write_csv(all, "data/processed/hmm_test.csv")

# Both models must have the same sets
pairs <- inner_join(filter(all, model == "hmm"), filter(all, model == "current"), by = c("group", "case", "number"))
cat("Sets that both models have:", nrow(pairs), "\nLargest difference between the correct answers:",
    max(abs(pairs$true_difference.x - pairs$true_difference.y)), "\n\n")

all <- mutate(all, found = !is.na(p) & p < 0.05, correct = found & difference < 0)
# "share" is the measured difference divided by the correct difference. The chance of travel (0 to 1) is compared with
# move persistence, which changes from 0.3 to 0.9. Thus the correct difference is divided by 0.6 for the hidden Markov model.
all |>
  mutate(group = factor(group, groups), case = factor(case, names(sets)), scale = if_else(model == "hmm", 0.6, 1)) |>
  group_by(group, model, case) |>
  summarise(sets = n(), gave_result = round(100 * mean(!is.na(p)), 1), found_percent = round(100 * mean(found), 1),
            correct_percent = round(100 * mean(correct), 1), whale_number = round(mean(whales, na.rm = TRUE), 1),
            usable = round(100 * sum(usable_parts) / sum(parts)), true = round(mean(true_difference), 3),
            measured = round(mean(difference, na.rm = TRUE), 3),
            share = round(mean(difference, na.rm = TRUE) / mean(true_difference / scale), 2), .groups = "drop") |>
  mutate(share = if_else(case == "no difference", NA, share)) |>
  as.data.frame() |>
  print()

rule <- all |>
  group_by(group, model) |>
  summarise(result = 100 * mean(!is.na(p)), false = 100 * mean(found[case == "no difference"]),
            true_found = 100 * mean(correct[case != "no difference"]), .groups = "drop")
rule <- inner_join(filter(rule, model == "hmm"), filter(rule, model == "current"), by = "group", suffix = c("", "_current")) |>
  mutate(part_1 = result >= 90, part_2 = false <= 10, part_3 = true_found > true_found_current,
         pass = part_1 & part_2 & part_3) |>
  select(-model, -model_current)
cat("\nThe pass rule\n")
print(as.data.frame(mutate(rule, across(where(is.numeric), \(x) round(x, 1)))))
cat("\nThe hidden Markov model", if (all(rule$pass)) "PASSES" else "DOES NOT PASS", "in all three groups\n")
