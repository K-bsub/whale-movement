# Pygmy blue whales and southern right whales

The clean data has **11 pygmy blue whales** and **6 southern right whales** from the waters near Australia and New Zealand.

- **Pygmy blue whales:** an area rule is possible, but only 4 whales have 5 or more days in both areas.
- **Southern right whales:** an area rule is not possible with this data.

**Status:** the area rule is a proposal. The movement model has not been used on these whales.

![Tracks of pygmy blue whales and southern right whales](../figures/pygmy_and_right_tracks.png)

| | Pygmy blue whales | Southern right whales |
|---|---:|---:|
| Whales | 11 | 6 |
| Years | 2009 to 2012 | 2009 to 2014 |
| Locations | 1,431 | 3,308 |
| Longest track | 308 days | 169 days |
| Whales with a track part that is long enough for the model | 9 | 6 |

## Proposed area rule for pygmy blue whales

| Area | Place | Months |
|---|---|---|
| Feeding | 31 to 36°S | March to May |
| Migration | 10 to 31°S | April to June |

All other locations are not used.

**Reasons**

- **Feeding:** [Double et al. (2014)](https://doi.org/10.1371/journal.pone.0093578) used the same tracks. The whales stayed near the Perth Canyon and the Naturaliste Plateau in March and April. Blue whales feed there.
- **Migration:** in the same study, the whales swam north along west Australia in April and May, and reached Indonesia in June.
- **Indonesia is not used:** the whales can feed or breed there. The purpose is not known.

| Test | Whales with both areas |
|---|---:|
| Proposed rule | 4 |
| Limit 1 degree north | 4 |
| Limit 1 degree south | 2 |
| Months 1 month earlier | 4 |
| Months 1 month later | 1 |

A result from 4 whales is too weak for a mean difference. One of the 4 whales stayed near 30°S during its days in the migration area.

## Southern right whales

- The six whales were tagged in three places in winter, and they swam in different directions.
- [Mackay et al. (2020)](https://doi.org/10.1371/journal.pone.0231577) named several possible feeding places for these whales, from southwest Australia to the Antarctic.
- The Auckland Islands (50°S) are a winter area, but other whales possibly feed north and south of this latitude. Thus one rule with place and month does not fit all six whales.

These whales can be used for a map and for simple measures.

## Cleaning rules

| Step | Pygmy blue whales | Southern right whales |
|---|---:|---:|
| All locations | 1,641 | 6,254 |
| Class Z removed | 1,613 | 6,254 |
| Same time removed | 1,608 | 3,757 |
| Speed limit | 1,431 | 3,308 |

The southern right whale file has many rows two times. This is the reason for the large decrease.

**Speed limits**

- **Pygmy blue whales, 15 km/h:** this is the limit for the other blue whales. Between good locations (class 2 or 3) that are 1 to 12 hours apart, the highest speed is 9.1 km/h. There are only 27 of these steps.
- **Southern right whales, 10 km/h:** [Sprogis et al. (2026)](https://doi.org/10.1002/ece3.74741) tracked 14 whales near southwest Australia. 99% of the speeds were lower than 9.6 km/h. In this data, the highest speed between good locations is 6.9 km/h.

| Speed limit | Pygmy blue whales | Speed limit | Southern right whales |
|---|---:|---|---:|
| 7.2 km/h | 1,303 | 5.5 km/h | 2,996 |
| 10 km/h | 1,388 | 8 km/h | 3,236 |
| 12 km/h | 1,409 | **10 km/h** | **3,308** |
| **15 km/h** | **1,431** | 12 km/h | 3,357 |
| 20 km/h | 1,458 | 15 km/h | 3,402 |

The authors of the pygmy blue whale data used 7.2 km/h in their filter. The numbers show the locations that are left.

## Limits

- The number of whales is small.
- Some locations are clearly wrong. One pygmy blue whale location is far inside Australia. The model will estimate these errors.
- Many tags of the pygmy blue whales sent locations only on some days. The longest gap is 96 days.
- The rule removes 29% of the locations of the whale from Tasmania. Most of its locations have a low quality.
- The data page gives the year 2015 for the tags at Head of Bight. The dates in the file are from 2014.

## Other open tracks

These datasets are free to use. They are not downloaded.

| Data | Whales | Possible use |
|---|---:|---|
| [Pygmy blue whales, south Australia, 2015](https://doi.org/10.26179/5e671120e52b4) (CC BY 4.0) | 13 | More whales for the comparison. At least 4 left the feeding area. |
| [Humpback whales, New Caledonia](https://doi.org/10.5061/dryad.hh205) (CC0) | 34 | Migration only |
| [Humpback whales, Madagascar](https://doi.org/10.5061/dryad.73h36) (CC0) | 25 | Breeding area only |
| [Fin whales, Mediterranean Sea](https://doi.org/10.5061/dryad.h18931zsv) (CC0) | 11 | Feeding area only |
| [Fin whales, Elephant Island](https://doi.org/10.5061/dryad.4qrfj6qcg) (CC0) | 4 | Start of the migration |

The search used Movebank, Dryad, Zenodo and the Australian Antarctic Data Centre.

## Data

Both datasets have the license [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The locations were cleaned for this project. The studies on this page were found through PubMed.

- Andrews-Goff V, Double M, Gales N (2018) Filtered Argos location data for pygmy blue whales 2009 and 2011, Ver. 1. Australian Antarctic Data Centre. [doi:10.4225/15/5af3cbf350bf0](https://doi.org/10.4225/15/5af3cbf350bf0)
- Andrews-Goff V, Double M, McKay A, Bailleul F (2019) Argos location data for southern right whales satellite tagged off New Zealand and South Australia, Ver. 1. Australian Antarctic Data Centre. [doi:10.26179/5d37c13fe2ff4](https://doi.org/10.26179/5d37c13fe2ff4)

**Download:** the data centre asks for an email address. Run [01_download.R](../R/01_download.R) to see the two pages and the correct file names.

The code is in [21_clean_pygmy_and_right.R](../R/21_clean_pygmy_and_right.R) and [22_map_pygmy_and_right.R](../R/22_map_pygmy_and_right.R).
