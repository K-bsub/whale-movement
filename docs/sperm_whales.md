# Sperm whale data

The clean data has **43 sperm whales** from two places. The tracks are short, so they describe where the whales move. They are not part of the comparison of feeding and migration.

![Sperm whale tracks](../figures/sperm_tracks.png)

| Place | Years | Whales | Locations | Middle track length | Tracks longer than 6 days |
|---|---|---:|---:|---:|---:|
| Gulf of California | 2007 to 2008 | 26 | 4,495 | 2 days | 9 |
| Gulf of Mexico | 2011 to 2013 | 17 | 7,727 | 25 days | 16 |

## Two types of location

- **GPS:** errors are usually small.
- **Argos:** errors are often several kilometers. For the lowest class (B), [Irvine et al. (2020)](https://doi.org/10.1186/s40317-020-00207-x) found that 68% of the errors for sperm whales were smaller than 10.6 km.

The two datasets from the Gulf of Mexico contain the same 17 whales. One has the GPS locations and the other has the Argos locations. They are put together into one track for each whale.

## Cleaning rules

1. Remove the locations that the data owners marked as wrong.
2. Remove Argos class Z.
3. Keep one location for each whale and time.
4. Remove GPS locations that need a speed of more than 11 km/h.
5. Use an Argos location only if there is no GPS location within 3 hours.
6. Remove locations that need a speed of more than 11 km/h from the complete track.

| Step | Gulf of California | Gulf of Mexico |
|---|---:|---:|
| All locations | 4,507 | 11,123 |
| Marked by the owners | 4,506 | 11,107 |
| Class Z | 4,506 | 11,099 |
| Same time | 4,506 | 11,079 |
| GPS speed | 4,495 | 10,977 |
| Argos near GPS | 4,495 | 7,808 |
| Speed of the complete track | 4,495 | 7,727 |

The numbers show the locations that are left after each step.

## The speed rule

**Why 11 km/h:** [Irvine et al. (2017)](https://doi.org/10.1002/ece3.3322) used the same tags from the Gulf of California. The highest speed between two dives was 10.9 km/h. This paper was found through PubMed.

**How it works:** the rule keeps the largest set of locations in which no step is faster than the limit. Short steps are always possible, because small errors can look like a high speed. The length is 1 km for GPS and 5 km for the complete track.

**Example:** a whale is at point A. The next two locations are 50 km away and near each other. Then the whale is at point A again. All of this happens in two hours. The rule removes the two locations in the middle.

| Limit | Gulf of California | Gulf of Mexico |
|---|---:|---:|
| 8 km/h | 4,476 | 7,691 |
| **11 km/h** | **4,495** | **7,727** |
| 15 km/h | 4,499 | 7,774 |
| 20 km/h | 4,502 | 7,798 |

The limits give similar numbers of locations.

## Distance for each day

The mean distance is **31 km each day**. The lowest mean of one whale is 7 km and the highest is 50 km.

![Distance for each day](../figures/sperm_distance.png)

- **Whales:** 22 of the 43 whales have 5 or more measured days.
- **Measure:** a day starts at the time of the first location. The distance is the straight line between the locations nearest to the start and the end of the day. Each location must be within 3 hours of this time.
- The true path is longer than the straight line.

## Move persistence

Move persistence is a value from 0 to 1. A higher value means a straighter path. The [model of all species](model_choice.md) gives a result for 25 of the 43 whales. The other tracks are too short.

- The mean is **0.71**. The lowest mean of one whale is 0.32 and the highest is 0.93.
- The two places have almost the same mean: 0.72 in the Gulf of California (9 whales) and 0.71 in the Gulf of Mexico (16 whales).

The code is in [26_model_sperm.R](../R/26_model_sperm.R).

## Limits

- The tracks are short. They do not show the movement of a full year.
- 27 whales were tagged in the Gulf of California. One of them has no locations, so 26 whales are left.
- The limit of 3 hours and the short steps of 1 km and 5 km were chosen for this project.
- Some Argos locations can still be wrong by kilometers.

## Data

All data is free to use (CC0).

- Irvine LM, Mate BR, Palacios DM, Follett TM (2019), Gulf of California, [doi:10.5441/001/1.rj857167](https://doi.org/10.5441/001/1.rj857167)
- Irvine LM, Winsor MH, Mate BR, Follett TM, Palacios DM (2020), Gulf of Mexico, GPS, [doi:10.5441/001/1.44cb3946](https://doi.org/10.5441/001/1.44cb3946)
- Irvine LM, Winsor MH, Follett TM, Mate BR, Palacios DM (2020), Gulf of Mexico, Argos, [doi:10.5441/001/1.tj291471](https://doi.org/10.5441/001/1.tj291471)

The code is in [12_clean_sperm.R](../R/12_clean_sperm.R), [13_map_sperm.R](../R/13_map_sperm.R) and [23_sperm_measures.R](../R/23_sperm_measures.R).
