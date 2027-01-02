# Whale Movement

This project uses open satellite tracking data to compare how whale species move. The result is a public story-map website, made in R.

**Website:** https://k-bsub.github.io/whale-movement/

**Study focus:** How much do blue and humpback whales change their movement between migration and feeding areas?

![Map of 289 whales from 12 open datasets](website/story/species_all.png)

## Status

**Version 1.1.1, January 1, 2027.** The 12 datasets of this project are cleaned, and the main comparison is done. Each species page has an interactive map. The website has a [comparison of the species](https://k-bsub.github.io/whale-movement/species.html) with a map of all 289 whales, a page for each species, a [Methods page](https://k-bsub.github.io/whale-movement/methods.html), a [Movement Model page](https://k-bsub.github.io/whale-movement/movement-model.html) and a [More Results page](https://k-bsub.github.io/whale-movement/more-results.html). The changes since version 1.0 are in the [release notes](https://github.com/K-bsub/whale-movement/releases). The possible next step is to add data from other research groups.

## Run the Code

You need R 4.5 or later.

```r
install.packages(c("dplyr", "tidyr", "readr", "ggplot2", "sf", "rnaturalearth", "rnaturalearthdata",
                   "systemfonts", "ragg", "patchwork", "jsonlite"))

# Detailed land for the sperm whale map
install.packages("rnaturalearthhires", repos = "https://ropensci.r-universe.dev")

# The movement model packages
install.packages("momentuHMM")  # hidden Markov model
install.packages(c("aniMotum", "mpmm"), repos = c("https://ianjonsen.r-universe.dev", "https://cloud.r-project.org"))

source("R/01_download.R")    # download the data and check the files
source("R/02_clean_blue.R")  # clean the blue whale tracks
source("R/03_map_blue.R")    # draw the map
source("R/04_tracks_and_areas.R")  # find suitable tracks and set the areas
source("R/05_model_five_whales.R") # test the movement model on 5 whales
source("R/06_compare_models.R")     # compare three versions of the model (about 3 minutes)
source("R/06b_simulate_tracks.R")   # test the versions on simulated tracks
source("R/06c_check_residuals.R")   # check the residuals
source("R/07_final_estimates.R")    # save the estimates of the chosen version
source("R/08_test_methods.R")       # test how to measure a difference (about 45 minutes, optional)
source("R/08b_test_one_step.R")     # test the one-step version of the model (about 25 minutes, optional)
source("R/09_compare_areas.R")      # compare the feeding and migration areas
source("R/10_compare_studies.R")    # calculate numbers to compare with published studies
source("R/11_story_figures.R")      # draw the maps and charts of the blue whale page
source("R/12_clean_sperm.R")          # clean the sperm whale tracks
source("R/13_map_sperm.R")            # draw the sperm whale map
source("R/14_clean_fin_and_blue.R")    # clean the fin whale tracks and the other blue whale tracks
source("R/15_map_fin_and_blue.R")      # draw the map of these whales
source("R/16_test_new_whales.R")       # run the model on these whales (about 2 minutes)
source("R/17_clean_humpback.R")        # clean the humpback whale tracks
source("R/18_humpback_areas.R")        # set the areas of the humpback whales and draw the map
source("R/19_model_humpback.R")        # run the model on the humpback whales (about 1 minute)
source("R/19b_check_humpback_residuals.R")  # check the residuals (about 10 minutes)
source("R/20_compare_humpback_areas.R")     # compare the areas of the humpback whales
source("R/21_clean_pygmy_and_right.R")       # clean the pygmy blue whale and southern right whale tracks
source("R/22_map_pygmy_and_right.R")         # draw the map of these whales
source("R/23_sperm_measures.R")            # calculate the distance for each day of the sperm whales
source("R/24_model_pygmy.R")               # run the model on the pygmy blue whales and show 4 whales (about 2 minutes)
source("R/25_compare_fin_study.R")          # compare the fin whales with a published study
source("R/26_model_sperm.R")               # run the model on the sperm whales
source("R/27_compare_species.R")            # compare the species and draw the map of all datasets
source("R/28_species_pages.R")             # draw the maps and charts of the humpback, fin, pygmy blue and southern right whale pages
source("R/29_scroll_figures.R")            # draw the maps and charts of the sperm whale page and the comparison page
source("R/30_map_data.R")                 # make the data files of the interactive maps
source("R/31_method_data_fit.R")          # check if the tracks fit three other methods (optional)
source("R/31b_speed_check.R")             # check if the speed can be estimated (about 1 minute, optional)
source("R/32_test_hmm.R")                 # test the hidden Markov model with simulated whales (about 40 minutes, optional)
source("R/32b_test_thin_humpbacks.R")     # test the model with fewer humpback locations (about 7 minutes, optional)
source("R/33_hmm_real_whales.R")          # run the hidden Markov model on the blue and humpback whales (about 2 minutes)
source("R/34_test_pygmy_locations.R")     # check the number of pygmy blue whale locations with simulated whales (optional)
source("R/35_test_fin_and_blue_locations.R") # check the number of fin and blue whale locations (about 45 minutes, optional)
source("R/36_test_uneven_locations.R")    # test uneven numbers of locations with simulated whales (about 10 hours, optional)
source("R/36b_uneven_real_tracks.R")      # test uneven numbers of locations with real tracks (about 1 hour, optional)
source("R/37_sperm_day_night.R")          # compare the speed of sperm whales by day and night (about 1 minute)
source("R/38_stops.R")                    # find the stops during migration and draw the map (about 5 minutes)
source("R/40_methods_page.R")             # draw the figures and make the data file of the Methods page
source("R/41_model_page.R")                # draw the figures and make the data file of the Movement Model page (about 10 minutes)
source("R/42_results_page.R")              # make the data file of the More Results page
```

Three datasets are downloaded by hand, because their website asks for an email address. The first script shows the pages.

The scripts save the data in `data/` and the maps in `figures/`. The maps and charts of the scroll pages are in `website/story/`. The data and the code of the interactive maps are in `website/map/`. The colors of all maps on the website are in `R/colors.R`.

The [cleaning steps](docs/cleaning_rules.md) show which locations are removed and why. The [area rule](docs/area_rule.md) explains the feeding and migration areas. The [model choice](docs/model_choice.md) explains the movement model. The [method choice](docs/method_choice.md) explains how a difference is measured. The [test of the hidden Markov model](docs/hmm_test.md) describes the second check.

## Results

Blue whales swim straighter and farther each day in the migration area. Their increase in move persistence is less certain when [fewer locations](docs/fin_and_blue_location_check.md) are used. See the [blue whale page](https://k-bsub.github.io/whale-movement/blue-whales.html), the [blue whale result](docs/blue_result.md) and the [comparison with published studies](docs/published_studies.md).

## Other Species

- **Sperm whales:** 43 whales from the Gulf of California and the Gulf of Mexico. See the [sperm whale page](https://k-bsub.github.io/whale-movement/sperm-whales.html) and the [sperm whale data](docs/sperm_whales.md).
- **Fin and blue whales:** 13 fin whales and 10 more blue whales from the Gulf of California, California and the Antarctic. See the [fin whale page](https://k-bsub.github.io/whale-movement/fin-whales.html), the [fin and blue whale data](docs/fin_and_blue_whales.md) and the [comparison with a published study](docs/fin_study.md).
- **Humpback whales:** 50 whales from east Australia. See the [humpback whale page](https://k-bsub.github.io/whale-movement/humpback-whales.html), the [humpback whale data and areas](docs/humpback_whales.md) and the [humpback whale result](docs/humpback_result.md). They also swim straighter and farther each day in the migration area.
- **Pygmy blue whales and southern right whales:** 24 and 6 whales from the waters near Australia and New Zealand. See the [pygmy blue whale page](https://k-bsub.github.io/whale-movement/pygmy-blue-whales.html), the [southern right whale page](https://k-bsub.github.io/whale-movement/southern-right-whales.html), the [data and the areas](docs/pygmy_and_right_whales.md) and the [pygmy blue whale result](docs/pygmy_result.md).

## Three More Questions

The rule of each test was fixed before the test.

- **[Uneven numbers of locations](docs/uneven_locations.md):** they can cause false differences in move persistence and straightness. Daily distance is safe. No published number changes.
- **[Sperm whales, day and night](docs/sperm_day_night.md):** no difference in travel speed was shown. The sample size is small (15 whales).
- **[Stops during migration](docs/stops.md):** about 3 of 4 whales stop for 3 days or more. Blue whales spend 49% of their time in stops, and humpback whales 24%. The cause is not known.

## Build the Website

The website uses [Quarto](https://quarto.org), which RStudio includes. The scroll pages use the Quarto extension [Closeread](https://closeread.netlify.app) (MIT License), which is in the folder `_extensions/`. The interactive maps use [Leaflet](https://leafletjs.com) (BSD 2-Clause License). Run these commands in the RStudio terminal.

```
quarto preview
quarto publish gh-pages
```

The first command shows the website on your computer. The second command puts it online.

## Limits

- Satellite locations can be inaccurate by kilometers.
- The tracks are approximate.
- Most of the 143 blue whales were tagged off California.

## Data Source

Mate BR, Palacios DM, Irvine LM, Bailey H, Follett TM (2019) Data from: Behavioural estimation of blue whale movements in the Northeast Pacific from state-space model analysis of satellite tracks. Movebank Data Repository. https://doi.org/10.5441/001/1.5ph88fk2 (CC0 1.0)

The [sperm whale data](docs/sperm_whales.md) page names the three sperm whale datasets (CC0 1.0). The [fin and blue whale data](docs/fin_and_blue_whales.md) page names four more datasets (CC0 1.0). The [humpback whale data](docs/humpback_whales.md) page names one dataset (CC0 1.0). The [pygmy blue whale and southern right whale data](docs/pygmy_and_right_whales.md) page names three datasets (CC BY 4.0).

## Reference

[Blue Corridors](https://bluecorridors.org) gave the idea for this website. This project is independent.

## Cite This Project

Balasubramanian, K. (2027). Whale Movement: a comparison of whale species with open satellite tracking data. Zenodo. <https://doi.org/10.5281/zenodo.25861281>

Please also cite the datasets that you use. See [Credits and Licenses](CREDITS.md).

## License

The code has the [MIT License](LICENSE). It covers only the code. Each dataset and each photograph keeps its own license. See [Credits and Licenses](CREDITS.md).
