# Clean the sperm whale tracks (Gulf of California 2007-2008, Gulf of Mexico 2011-2013).
# Input:  data/raw/sperm_gulf_california/, sperm_gulf_mexico_gps/, sperm_gulf_mexico_argos/
# Output: data/processed/sperm_whales.csv
# Run from the project folder: source("R/12_clean_sperm.R")

source("R/clean_functions.R")

max_speed_kmh <- 11   # the highest speed in Irvine et al. (2017) is 10.9 km/h

raw <- bind_rows(
  read_dataset("sperm_gulf_california", "Gulf of California", "gps"),
  read_dataset("sperm_gulf_mexico_gps", "Gulf of Mexico", "gps"),
  read_dataset("sperm_gulf_mexico_argos", "Gulf of Mexico", "argos")
)
tagging <- bind_rows(
  read_tagging("sperm_gulf_california", "Gulf of California"),
  read_tagging("sperm_gulf_mexico_gps", "Gulf of Mexico"),
  read_tagging("sperm_gulf_mexico_argos", "Gulf of Mexico")
)

limits <- c(8, 11, 15, 20)
results <- lapply(limits, function(limit) clean_tracks(raw, tagging, limit))
cat("Locations left for each speed limit (km/h):\n")
print(cbind(limit = limits, t(sapply(results, function(r) r$steps[nrow(r$steps), ]))))

result <- results[[which(limits == max_speed_kmh)]]
print(result$steps)
write_csv(result$data, "data/processed/sperm_whales.csv")
summarise_tracks(result$data)
