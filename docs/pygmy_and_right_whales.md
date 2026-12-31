# Pygmy and Right Whale Data

The clean data has **24 pygmy blue whales** and **6 southern right whales** from the waters near Australia and New Zealand.

- **Pygmy blue whales:** an area rule is possible, but only 5 whales have 5 or more days in both areas.
- **Southern right whales:** an area rule is not possible with this data.

**Status:** the area rule was fixed on December 30, 2026, before the model ran. See the [result](pygmy_result.md).

![Tracks of pygmy blue whales and southern right whales](../figures/pygmy_and_right_tracks.png)

| | Pygmy blue whales | Southern right whales |
|---|---:|---:|
| Whales | 24 | 6 |
| Years | 2009 to 2016 | 2009 to 2014 |
| Locations | 13,269 | 3,308 |
| Longest track | 384 days | 169 days |
| Whales with a track part that is long enough for the model | 21 | 6 |

## Pygmy Blue Whale Areas

| Area | Place | Months |
|---|---|---|
| Feeding, west Australia | 31 to 36°S, west of 116°E | March and April |
| Feeding, south Australia | south of 31°S, east of 125°E | January to July |
| Migration | between the feeding areas and 10°S | April to June |

All other locations are not used.

**Reasons**

- **Feeding, west Australia:** [Double et al. (2014)](https://doi.org/10.1371/journal.pone.0093578) used the tracks of the 11 whales from west Australia. The whales stayed near the Perth Canyon and the Naturaliste Plateau in March and April. Blue whales feed there.
- **Feeding, south Australia:** [Möller et al. (2020)](https://doi.org/10.1038/s41598-020-78143-2) used the tracks of the other 13 whales. They set the feeding area east of 125°E, and whales were there from January to July.
- **Migration:** in both studies, the whales swam north along west Australia from April to June.
- **Indonesia is not used:** the whales can feed or breed there. The purpose is not known.

| Test | Whales with both areas |
|---|---:|
| Rule as given | 5 |
| Perth limit 1 degree north | 5 |
| Perth limit 1 degree south | 3 |
| South Australia limit 5 degrees west | 6 |
| South Australia limit 5 degrees east | 6 |
| Months 1 month earlier | 3 |
| Months 1 month later | 2 |

**How the rule can be used**

- The sample size of 5 whales is too small to calculate a mean difference. The result can show the trend for each whale.
- One of the 5 whales stayed near 30°S during its days in the migration area.
- Only 1 of the 13 whales from south Australia has both areas. Most of the other tags stopped before the whales left the feeding area.

## Southern Right Whales

- The six whales were tagged in three places in winter, and they swam in different directions.
- [Mackay et al. (2020)](https://doi.org/10.1371/journal.pone.0231577) named several possible feeding places for these whales, from southwest Australia to the Antarctic.
- The Auckland Islands (50°S) are a winter area, but other whales possibly feed north and south of this latitude. Thus one rule with place and month does not fit all six whales.

These whales can be used for a map and for simple measures.

## Cleaning Steps

| Step | Pygmy blue whales | Southern right whales |
|---|---:|---:|
| All locations | 14,285 | 6,254 |
| Class Z removed | 14,241 | 6,254 |
| Same time removed | 14,236 | 3,757 |
| Speed limit | 13,269 | 3,308 |

The southern right whale file has many rows two times. This is the reason for the large decrease.

The file from south Australia is the result of a model. It also has the measured locations, and only these are used.

**Speed limits**

- **Pygmy blue whales, 15 km/h:** this is the limit for the other blue whales. Between accurate locations (class 2 or 3) that are 1 to 12 hours apart, the highest speed is 9.1 km/h (412 steps).
- **Southern right whales, 10 km/h:** [Sprogis et al. (2026)](https://doi.org/10.1002/ece3.74741) tracked 14 whales near southwest Australia. 99% of the speeds were lower than 9.6 km/h. In this data, the highest speed between accurate locations is 6.9 km/h.

| Speed limit | Pygmy blue whales | Speed limit | Southern right whales |
|---|---:|---|---:|
| 7.2 km/h | 11,645 | 5.5 km/h | 2,996 |
| 10 km/h | 12,684 | 8 km/h | 3,236 |
| 12 km/h | 12,982 | **10 km/h** | **3,308** |
| **15 km/h** | **13,269** | 12 km/h | 3,357 |
| 20 km/h | 13,522 | 15 km/h | 3,402 |

The authors of the data from west Australia used 7.2 km/h in their filter. The numbers show the locations that are left.

## Limits

- 24 pygmy blue whales and 6 southern right whales are a small sample size.
- Some locations are inaccurate. One pygmy blue whale location is far inside Australia. The model will estimate these errors.
- Some tracks of the pygmy blue whales have long gaps. The longest gap is 180 days.
- The speed limit removes 29% of the locations of the whale from Tasmania. Most of its locations have a low quality.
- The data page gives the year 2015 for the tags at Head of Bight. The dates in the file are from 2014.

## Other Open Datasets

These datasets are free to use. They are not downloaded.

| Data | Whales | Possible use |
|---|---:|---|
| [Humpback whales, New Caledonia](https://doi.org/10.5061/dryad.hh205) (CC0) | 34 | Migration only |
| [Humpback whales, Madagascar](https://doi.org/10.5061/dryad.73h36) (CC0) | 25 | Breeding area only |
| [Fin whales, Mediterranean Sea](https://doi.org/10.5061/dryad.h18931zsv) (CC0) | 11 | Feeding area only |
| [Fin whales, Elephant Island](https://doi.org/10.5061/dryad.4qrfj6qcg) (CC0) | 4 | Start of the migration |

The search used Movebank, Dryad, Zenodo and the Australian Antarctic Data Centre.

## Data

All three datasets have the license [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The locations were cleaned for this project. The studies on this page were found through PubMed.

- Andrews-Goff V, Double M, Gales N (2018) Filtered Argos location data for pygmy blue whales 2009 and 2011, Ver. 1. Australian Antarctic Data Centre. [doi:10.4225/15/5af3cbf350bf0](https://doi.org/10.4225/15/5af3cbf350bf0)
- Andrews-Goff V, Double M, Moller L, Attard C, Bilgmann K, Jonsen I, Paton D (2020) Switching state space model for pygmy blue whale satellite tag derived locations, Ver. 1. Australian Antarctic Data Centre. [doi:10.26179/5e671120e52b4](https://doi.org/10.26179/5e671120e52b4)
- Andrews-Goff V, Double M, McKay A, Bailleul F (2019) Argos location data for southern right whales satellite tagged off New Zealand and South Australia, Ver. 1. Australian Antarctic Data Centre. [doi:10.26179/5d37c13fe2ff4](https://doi.org/10.26179/5d37c13fe2ff4)

**Download:** the data centre asks for an email address. Run [01_download.R](../R/01_download.R) to see the three pages and the correct file names.

The code is in [21_clean_pygmy_and_right.R](../R/21_clean_pygmy_and_right.R) and [22_map_pygmy_and_right.R](../R/22_map_pygmy_and_right.R).
