# Humpback Whale Data

The clean data has **50 humpback whales** and 15,375 locations from October 2008 to July 2011. The tags were attached to 36 whales off east Australia and to 14 whales near the Antarctic. **11 whales have 5 or more days in both areas**, so they can answer the main question.

**Status:** the area rule was fixed on December 30, 2026, before the model ran. See the [result](humpback_result.md).

## Area Rule

The rule uses only place and month, as for the [blue whales](area_rule.md). It does not change after the model runs.

| Area | Place | Months |
|---|---|---|
| Feeding | south of 60°S | November to May |
| Migration (main result) | 25 to 60°S | October to December |
| Migration (sensitivity check) | 45 to 60°S | October to December |

All other locations are not used.

![Feeding and migration areas of humpback whales](../figures/humpback_areas.png)

**Reasons**

- **Feeding:** [Andrews-Goff et al. (2018)](https://doi.org/10.1038/s41598-018-30748-4) used the line of 60°S for the Antarctic feeding grounds of these whales. The first whales arrived in November, and the last locations are from May.
- **Migration, main result:** the area includes places where some whales stop to feed. The migration area of the blue whales has the same property, because it includes Baja California. Thus the two species are treated in the same way.
- **Migration, sensitivity check:** the same study found search movement in 10 of 21 whales north of 60°S: off Eden, near Tasmania and near New Zealand. Seven whales were seen feeding off Eden. The zone from 45 to 60°S is south of these places. This area shows how much the feeding stops change the result.
- **Months:** the whales swim south from October to December. The tracks of the whales that swim north in June and July start near 29°S, so they have no feeding area.

**Movement in each zone**

| Zone, October to December | Movement to the south each day |
|---|---:|
| 35 to 45°S | 30 km |
| 45 to 60°S | 88 km |
| South of 60°S | 12 km |

These are middle values. They were calculated before the rule was final. The limit of 45°S was proposed after this step, so it is used only for the sensitivity check.

## Whale Counts

| Test | Whales |
|---|---:|
| Rule as given | 11 |
| Sensitivity check: migration from 45 to 60°S | 11 |
| Limits 5 degrees north | 11 |
| Limits 5 degrees south | 4 |
| Months 1 month earlier | 11 |
| Months 1 month later | 9 |

A whale must have 5 or more days in each area. The track parts must be longer than 6 days, have 20 or more locations and have no gap longer than 3 days. 40 of the 50 whales have a suitable part.

## Cleaning Steps

| Step | Locations left |
|---|---:|
| All locations | 30,388 |
| Model estimates of the authors removed | 17,077 |
| Marked by the owners | 16,718 |
| Speed limit of 12 km/h | 15,375 |

- **Model estimates:** the file has 13,311 locations that the authors estimated with a model. They are not measurements.
- **Tagging positions:** they are not used, because the file gives the date and no time.

**Why 12 km/h:** [Garrigue et al. (2015)](https://doi.org/10.1098/rsos.150489) used this limit for humpback whales of the South Pacific. It agrees with this data. Between accurate locations (class 2 or 3) that are 1 to 12 hours apart, the highest speed is 10.3 km/h.

| Speed limit | Locations left |
|---|---:|
| 8 km/h | 14,840 |
| 10 km/h | 15,194 |
| **12 km/h** | **15,375** |
| 15 km/h | 15,537 |
| 18 km/h | 15,651 |
| 20 km/h | 15,717 |
| 36 km/h | 16,016 |

Other studies used 18 km/h ([Derville et al. 2020](https://doi.org/10.1038/s41598-020-61771-z)) and 36 km/h ([Andrews-Goff et al. 2023](https://doi.org/10.3897/BDJ.11.e114729)).

## Limits

- 11 humpback whales are a small sample size. The blue whale result has 24 whales.
- 8 of the 11 whales were tagged off Eden in 2008.
- One of the 11 whales has only 5 days in the feeding area.
- Some whales feed in the migration area. The measured difference can be too small.
- The result describes movement in the migration area. It includes travel and stops.

## Data

Andrews-Goff V, Gales N, Childerhouse S, Laverick S, Polanowski A, Double M (2023), [doi:10.5441/001/1.294](https://doi.org/10.5441/001/1.294) (CC0). The studies on this page were found through PubMed.

The code is in [17_clean_humpback.R](../R/17_clean_humpback.R) and [18_humpback_areas.R](../R/18_humpback_areas.R).
