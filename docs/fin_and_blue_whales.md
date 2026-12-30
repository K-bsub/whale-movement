# Fin whales and more blue whales

The clean data has **13 fin whales and 10 blue whales** from three places.

![Fin whale and blue whale tracks](../figures/fin_and_blue_tracks.png)

| Place | Year | Species | Whales | Locations | Middle track length | Longest track |
|---|---|---|---:|---:|---:|---:|
| Gulf of California | 2001 | Fin | 8 | 533 | 38 days | 158 days |
| California | 2014 to 2015 | Fin | 5 | 2,414 | 13 days | 16 days |
| California | 2014 to 2015 | Blue | 8 | 15,149 | 22 days | 29 days |
| Antarctic | 2013 | Blue | 2 | 595 | 44 days | 74 days |

## Can the new blue whales test the main result?

**No.** The [blue whale result](blue_result.md) compares the feeding area with the migration area. The new blue whales have no locations in the migration area.

- **California:** the 8 whales have 16 to 30 days in the feeding area. The last locations are from August. The migration months start in October.
- **Antarctic:** the 2 whales were tracked on their feeding ground, from February to April.

The [area rule](area_rule.md) is the same as before.

## Can the fin whales test the method?

**Only partly.** 8 of the 13 fin whales have a track part that is long enough for the model (more than 6 days and 20 or more locations). Of these, 4 are from California and 4 are from the Gulf of California.

- [Irvine et al. (2025)](https://doi.org/10.1186/s40462-025-00542-9) studied blue and fin whales off the US west coast. Only the 4 whales from California are from the same area.
- According to [Jiménez-López et al. (2019)](https://doi.org/10.1371/journal.pone.0209324), the fin whales of the Gulf of California are probably a resident population. No tagged whale left the Gulf.

## Cleaning rules

The steps are the same as for the [sperm whales](sperm_whales.md). The speed limit is 15 km/h, as for the other [blue whales](cleaning_rules.md). Irvine et al. (2025) used this limit for both species.

| Step | Gulf of California | California | Antarctic |
|---|---:|---:|---:|
| All locations | 572 | 21,472 | 835 |
| West of the Gulf of California | 566 | 21,472 | 835 |
| Marked by the owners, or empty | 566 | 21,427 | 808 |
| Same time | 566 | 21,413 | 744 |
| GPS speed | 566 | 21,401 | 744 |
| Argos near GPS | 566 | 17,610 | 744 |
| Speed of the complete track | 533 | 17,563 | 595 |

The numbers show the locations that are left after each step. The data has no locations of Argos class Z.

**New step:** 6 fin whale locations are west of the middle of the Baja California peninsula. They were removed, because a whale cannot cross the land.

| Speed limit | Gulf of California | California | Antarctic |
|---|---:|---:|---:|
| 10 km/h | 526 | 17,504 | 544 |
| **15 km/h** | **533** | **17,563** | **595** |
| 20 km/h | 542 | 17,583 | 613 |
| 25 km/h | 545 | 17,590 | 629 |

The rule removes 20% of the Antarctic locations. [Andrews-Goff et al. (2022)](https://doi.org/10.3897/BDJ.10.e94228) removed 15% and 22% of the locations of the same two whales with a different method.

## Limits

- 10% of the fin whale locations in the Gulf of California are on land. The Gulf is narrow, and Argos errors are often several kilometers. The model will estimate these errors.
- The Antarctic blue whales are a different subspecies. One of the two tracks has a gap of 25 days.
- The dive data from California was not downloaded, because this project uses locations only.

## Data

All data is free to use (CC0). The studies of Jiménez-López et al. and Andrews-Goff et al. were found through PubMed.

- Mate BR, Palacios DM, Follett T (2019), fin whales, Gulf of California, [doi:10.5441/001/1.65h5s5p2](https://doi.org/10.5441/001/1.65h5s5p2)
- Irvine LM, Palacios DM, Lagerquist BA, Mate BR, Follett TM (2019), California, GPS, [doi:10.5441/001/1.47h576f2](https://doi.org/10.5441/001/1.47h576f2)
- Irvine LM, Follett TM, Winsor MH, Mate BR, Palacios DM (2020), California, Argos, [doi:10.5441/001/1.98f5r6d0](https://doi.org/10.5441/001/1.98f5r6d0)
- Andrews-Goff V, Bell EM, Miller BS, Wotherspoon SJ, Double MC (2022), Antarctic, [doi:10.5441/001/1.vr276ns3](https://doi.org/10.5441/001/1.vr276ns3)

The code is in [14_clean_fin_and_blue.R](../R/14_clean_fin_and_blue.R) and [15_map_fin_and_blue.R](../R/15_map_fin_and_blue.R).
