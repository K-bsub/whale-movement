# Whale movement

This project uses open satellite tracking data to show how whales move. The goal is a public story-map website, made in R.

![Satellite tracks of 143 blue whales](figures/blue_ne_pacific_tracks.png)

## Status

The first dataset (143 blue whales, northeast Pacific, 1993-2008) is downloaded, cleaned and mapped. Behavior models and the website are the next steps.

## Run the code

You need R 4.5 or later. No Movebank account is necessary.

```r
install.packages(c("dplyr", "readr", "ggplot2", "sf", "rnaturalearth", "rnaturalearthdata"))

source("R/01_download.R")    # download the data and check the files
source("R/02_clean_blue.R")  # remove bad locations
source("R/03_map_blue.R")    # draw the map
```

## Folders

- `R/`: the scripts, in the order that you run them
- `data/datasets.csv`: the list of files to download, with checksums
- `data/raw/`, `data/processed/`: made by the scripts, not stored in Git
- `figures/`: maps and charts

## Data source

Mate BR, Palacios DM, Irvine LM, Bailey H, Follett TM (2019) Data from: Behavioural estimation of blue whale movements in the Northeast Pacific from state-space model analysis of satellite tracks. Movebank Data Repository. https://doi.org/10.5441/001/1.5ph88fk2 (CC0 1.0)

## Limits

- Argos satellite locations can be wrong by kilometers.
- The lines on the map join the locations. They are not the exact paths of the whales.
- Most of these whales were tagged off California, so the map does not show all blue whales in the Pacific.

## Reference

- [Blue Corridors](https://bluecorridors.org): the website that gave the idea for this project. This project is independent and does not use Blue Corridors data.

## License

The code has the [MIT License](LICENSE). The whale data is not part of this license. Each dataset keeps its own license, which is shown in "Data source".
