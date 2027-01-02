# Test if uneven numbers of locations in two areas cause false differences in movement (docs/uneven_locations.md).
# The days and the areas come from the real blue whales. The number of locations each day is set, and the movement is simulated.
# 2,000 sets: 200 without a difference and 50 with a medium difference, for each of the 8 combinations.
# It takes about 10 hours with 14 processors. It continues from the same place if you start it again.
# Output: data/processed/uneven_sets/ (one file for each set), data/processed/uneven_location_test.csv, tables in the console
# Run from the project folder: source("R/36_test_uneven_locations.R")

source("R/uneven_functions.R")

real_whales <- read_real_whales()
folder <- "data/processed/uneven_sets"
dir.create(folder, showWarnings = FALSE, recursive = TRUE)
combinations <- function(numbers, case) {
  expand.grid(number = numbers, ratio = c(1, 1.5, 2, 3), migration_rate = c(3, 7), case = case, stringsAsFactors = FALSE)
}
jobs <- bind_rows(combinations(1:200, "no difference"), combinations(1:50, "medium difference")) |>
  arrange(number)

cluster <- parallel::makePSOCKcluster(max(1, parallel::detectCores() - 2))
invisible(parallel::clusterCall(cluster, function(path) { setwd(path); source("R/uneven_functions.R"); NULL }, getwd()))
result <- bind_rows(parallel::clusterMap(cluster, run_uneven_set, jobs$case, jobs$migration_rate, jobs$ratio, jobs$number,
                                         MoreArgs = list(real_whales = real_whales, folder = folder), .scheduling = "dynamic"))
parallel::stopCluster(cluster)
write_csv(result, "data/processed/uneven_location_test.csv")

# The difference is "feeding minus migration". The simulated medium difference is negative.
# false: % of the sets without a difference that have p < 0.05
# found: % of the sets with a difference that have p < 0.05 and the correct trend. opposite: the same with the opposite trend
summary_table <- result |>
  mutate(significant = !is.na(p) & p < 0.05, same = case == "no difference") |>
  group_by(measure, correction, migration_rate, ratio) |>
  summarise(false = 100 * mean(significant[same]),
            found = 100 * mean((significant & difference < 0)[!same]),
            opposite = 100 * mean((significant & difference > 0)[!same]), .groups = "drop")
cat("\nSimulated sets, %\n")
print(as.data.frame(summary_table))

cat("\nA ratio is safe if at most 10% of the sets have a false difference, for 3 and for 7 locations each day\n")
summary_table |>
  group_by(measure, correction, ratio) |>
  summarise(highest_false = max(false), safe = max(false) <= 10, .groups = "drop") |>
  as.data.frame() |>
  print()

cat("\nCorrections: the minimum is 80% of the value at ratio 1 without a correction\n")
base <- summary_table |>
  filter(measure == "move persistence", correction == "none", ratio == 1) |>
  transmute(migration_rate, minimum = 0.8 * found)
corrections <- summary_table |>
  filter(correction != "none") |>
  inner_join(base, by = "migration_rate")
corrections |>
  transmute(correction, migration_rate, ratio, false, found, minimum, enough_found = found >= minimum) |>
  as.data.frame() |>
  print()
corrections |>
  group_by(correction) |>
  summarise(found_all_sets = mean(found), minimum_all_sets = mean(minimum)) |>
  as.data.frame() |>
  print()
