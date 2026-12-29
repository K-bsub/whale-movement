# The font of the website and the maps. The map scripts run this file.
# R downloads the font if it is not on the computer.
library(systemfonts)
require_font("Lexend Deca")
register_variant("Lexend Deca Light", "Lexend Deca", weight = "light")
register_variant("Lexend Deca Medium", "Lexend Deca", weight = "medium")
