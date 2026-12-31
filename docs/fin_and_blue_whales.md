# Fin and Blue Whale Data

The clean data has **13 fin whales and 10 blue whales** from three places.

![Fin whale and blue whale tracks](../figures/fin_and_blue_tracks.png)

| Place | Year | Species | Whales | Locations | Middle track length | Longest track |
|---|---|---|---:|---:|---:|---:|
| Gulf of California | 2001 | Fin | 8 | 545 | 38 days | 158 days |
| California | 2014 to 2015 | Fin | 5 | 2,434 | 13 days | 16 days |
| California | 2014 to 2015 | Blue | 8 | 15,149 | 22 days | 29 days |
| Antarctic | 2013 | Blue | 2 | 595 | 44 days | 74 days |

## New Blue Whales

**These whales cannot test the main result.** The [blue whale result](blue_result.md) compares the feeding area with the migration area. The new blue whales have no locations in the migration area.

- **California:** the 8 whales have 16 to 30 days in the feeding area. The last locations are from August. The migration months start in October.
- **Antarctic:** the 2 whales were tracked on their feeding ground, from February to April.

The [area rule](area_rule.md) is the same as before.

**A smaller test is possible:** do the 8 California whales move like the older whales in the feeding area? The same model and settings were used.

| Feeding area, July and August | Whales | Move persistence | Distance each day |
|---|---:|---:|---:|
| Older whales, 1994 to 2008 | 34 | 0.80 | 55 km |
| New whales, 2014 to 2015 | 8 | 0.76 | 57 km |
| New whales, Argos locations only | 8 | 0.61 | 59 km |

- **Distance:** the mean of the new whales is 2 km higher. The 95% confidence interval is from 12 km lower to 15 km higher, so the new whales can have a lower or a higher distance.
- **Move persistence:** with all locations, the mean of the new whales is 0.04 lower. The 95% confidence interval is from 0.14 lower to 0.06 higher, so the new whales can have a lower or a higher value.
- **Move persistence with Argos locations only:** the mean of the new whales is 0.19 lower. All values in the 95% confidence interval are lower (0.08 to 0.29 lower). The older tags also used Argos, but they sent fewer locations each day. The reason is not known. It can be the tags, the years or the whales.
- Thus this test does not confirm the values of the older whales. 8 whales are also a small sample size.
- The 24 whales of the main result have 0.80 and 48 km, but from July to October.

## Fin Whales

**These whales can test only a part of the method.** The [comparison with the published study](fin_study.md) gives the result. 8 of the 13 fin whales have a track part that is long enough for the model (more than 6 days and 20 or more locations). The model gives a usable result for 7 of them: 4 from California and 3 from the Gulf of California.

- [Irvine et al. (2025)](https://doi.org/10.1186/s40462-025-00542-9) studied blue and fin whales off the US west coast. Only the 4 whales from California are from the same area. The same 4 whales are in the data of the study.
- According to [Jiménez López et al. (2019)](https://doi.org/10.1371/journal.pone.0209324), the fin whales of the Gulf of California are probably a resident population. No tagged whale left the Gulf.

## Cleaning Steps

The steps are the same as for the [sperm whales](sperm_whales.md). Each species has its own speed limit.

- **Blue whales: 15 km/h**, as for the [older blue whales](cleaning_rules.md).
- **Fin whales: 25 km/h.** Fin whales can swim faster than 15 km/h. [Clark et al. (2019)](https://doi.org/10.1098/rsos.180525) measured speeds up to 23 km/h between locations of singing fin whales. They also cite a study in which fin whales swam at 10 to 16 km/h for most of 4 days.

| Step | Fin, Gulf of California | Fin, California | Blue, California | Blue, Antarctic |
|---|---:|---:|---:|---:|
| All locations | 572 | 3,123 | 18,349 | 835 |
| West of the Gulf of California | 566 | 3,123 | 18,349 | 835 |
| Marked by the owners, or empty | 566 | 3,110 | 18,317 | 808 |
| Same time | 566 | 3,107 | 18,306 | 744 |
| GPS speed | 566 | 3,107 | 18,296 | 744 |
| Argos near GPS | 566 | 2,456 | 15,156 | 744 |
| Speed of the complete track | 545 | 2,434 | 15,149 | 595 |

The numbers show the locations that are left after each step. The data has no locations of Argos class Z.

**Additional step:** 6 fin whale locations are west of the middle of the Baja California peninsula. They were removed, because a whale cannot cross the land. The distance around the peninsula is too long for the time between the locations.

| Speed limit | Fin, Gulf of California | Fin, California | Blue, California | Blue, Antarctic |
|---|---:|---:|---:|---:|
| 10 km/h | 526 | 2,379 | 15,125 | 544 |
| 15 km/h | 533 | 2,414 | **15,149** | **595** |
| 20 km/h | 542 | 2,429 | 15,154 | 613 |
| 25 km/h | **545** | **2,434** | 15,156 | 629 |
| 28 km/h | 546 | 2,438 | 15,156 | 635 |

The bold numbers show the chosen limits.

## Fin Whale Speed Limit

**The first limit possibly removed correct fin whale locations.** It was 15 km/h for both species. This was corrected on December 29, 2026.

- With 25 km/h, 32 fin whale locations return (12 in the Gulf of California, 20 off California).
- These locations are not always correct. An Argos error can also look like a high speed.
- **The model results change little.** Move persistence changes by 0.06 or less between 15 and 25 km/h. One more whale gives a usable result only with 15 km/h.
- In the GPS data, no fin whale was faster than 12 km/h in steps of 15 minutes or more.
- The other steps do not use the speed of blue whales. The 5 km allowance is for Argos errors, which come from the tag.

The speed limit removes 20% of the Antarctic locations. [Andrews-Goff et al. (2022)](https://doi.org/10.3897/BDJ.10.e94228) removed 15% and 22% of the locations of the same two whales with a different method.

## Limits

- About 10% of the fin whale locations in the Gulf of California are on land. The Gulf is narrow, and Argos errors are often several kilometers. The model will estimate these errors.
- The Antarctic blue whales are a different subspecies. One of the two tracks has a gap of 25 days.
- The dive data from California was not downloaded, because this project uses locations only.

## Data

All data is free to use (CC0). The studies of Clark et al., Jiménez López et al. and Andrews-Goff et al. were found through PubMed.

- Mate BR, Palacios DM, Follett T (2019), fin whales, Gulf of California, [doi:10.5441/001/1.65h5s5p2](https://doi.org/10.5441/001/1.65h5s5p2)
- Irvine LM, Palacios DM, Lagerquist BA, Mate BR, Follett TM (2019), California, GPS, [doi:10.5441/001/1.47h576f2](https://doi.org/10.5441/001/1.47h576f2)
- Irvine LM, Follett TM, Winsor MH, Mate BR, Palacios DM (2020), California, Argos, [doi:10.5441/001/1.98f5r6d0](https://doi.org/10.5441/001/1.98f5r6d0)
- Andrews-Goff V, Bell EM, Miller BS, Wotherspoon SJ, Double MC (2022), Antarctic, [doi:10.5441/001/1.vr276ns3](https://doi.org/10.5441/001/1.vr276ns3)

The code is in [14_clean_fin_and_blue.R](../R/14_clean_fin_and_blue.R), [15_map_fin_and_blue.R](../R/15_map_fin_and_blue.R) and [16_test_new_whales.R](../R/16_test_new_whales.R).
