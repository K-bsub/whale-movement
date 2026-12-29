# Store your Movebank login in the Windows credential store (one time only).
# The other scripts do not need a login at this time.
# Run in RStudio: source("R/00_movebank_login.R")
# A window opens for the password. Do not write the password in this file.

if (!requireNamespace("keyring", quietly = TRUE)) install.packages("keyring")
if (!interactive()) stop("Run this script in RStudio, not from the command line.")

username <- readline("Movebank username: ")
keyring::key_set(service = "movebank", username = username)

# Show the stored username. This does not show the password.
print(keyring::key_list(service = "movebank")$username)
