# Fin Whales and Blue Whales: Check of the Number of Locations

**Date:** December 31, 2026.

The tags of some whales sent more locations each day than the tags of other whales. For the [humpback whales](humpback_result.md) and the [pygmy blue whales](pygmy_location_check.md), this changed the move persistence. This check shows if it also changes four other results.

| Result | Is it sensitive to the number of locations? |
|---|---|
| Main blue whale result, 24 whales | Straightness and distance: no. Move persistence: the trend is the same, but the difference is smaller and less certain |
| Fin whales and California blue whales | Yes, for move persistence |
| New and older blue whales in the feeding area | Yes, for move persistence |
| Humpback whales minus blue whales | Straightness: no. Move persistence and distance: yes |

## Earlier Check of the Main Blue Whale Result

**Simulated whales: yes.** The [method test](method_choice.md) used the times and gaps of the real blue whales, so it included the uneven numbers of locations. The model found a false difference in 2% of the sets. The expected number is 5%.

**Real whales with fewer locations: no.** This was done now for the first time.

## Number of Locations

The table shows the locations for each day with locations. The middle value is the median of the whales.

| Group | Whales | Middle value | Range |
|---|---:|---:|---:|
| Main result, feeding area | 24 | 2.3 | 1.5 to 3.9 |
| Main result, migration area | 24 | 1.9 | 1.3 to 3.9 |
| Older blue whales, July and August | 40 | 2.1 | 1.0 to 3.5 |
| California blue whales, 2014 to 2015 | 8 | 72 | 13 to 134 |
| California fin whales, 2014 to 2015 | 4 | 11 | 9 to 102 |

The numbers are similar in the two areas of the main result. They are very different between the other groups, because many of the new tags used GPS.

## Method

- The model used all locations, then the best location in each period of 8 hours, and then in each period of 16 hours.
- Track parts with fewer than 20 locations were not used. For this reason, some whales have no result with fewer locations.
- The two comparisons between groups were also tested with simulated whales.

## Move Persistence of the Real Whales

The numbers in parentheses are the 95% confidence intervals.

| Difference | All locations | One in 8 hours | One in 16 hours |
|---|---|---|---|
| Migration minus feeding, main result | 0.07 (0.02 to 0.12), 24 whales | 0.03 (-0.02 to 0.07), 21 whales | 0.03 (0.00 to 0.06), 19 whales |
| Fin minus California blue | -0.06 (-0.30 to 0.19), 4 and 8 whales | 0.14 (0.05 to 0.24), 4 and 8 whales | 0.06 (0.00 to 0.13), 3 and 8 whales |
| New minus older blue | -0.04 (-0.14 to 0.06), 8 and 34 whales | -0.14 (-0.22 to -0.06), 8 and 32 whales | -0.05 (-0.10 to 0.00), 8 and 30 whales |

In the first two rows, the lowest value with one location in 16 hours is a little below 0. A positive value indicates higher move persistence in the migration area, or for the fin whales. A negative value indicates the opposite.

**Main result**

- Move persistence was higher in the migration area for 18 of 24 whales with all locations, 14 of 21 with one in 8 hours, and 11 of 19 with one in 16 hours.
- The smaller difference does not come from the missing whales. The same 19 whales have a difference of 0.08 with all locations.
- The version with one in 16 hours has about 40% fewer locations. A possible reason for the smaller difference is that the model has less data.
- Straightness and distance are higher in the migration area in all three versions, and all values in the intervals are increases. The distance difference is 17, 20 and 22 km each day. The straightness difference is 0.10, 0.09 and 0.11.

**The other two comparisons**

- For straightness and distance, the difference can be negative or positive in all three versions.

## Humpback Whales and Blue Whales

The [species comparison](humpback_result.md) uses one location in 16 hours for the humpback whales and all locations for the blue whales. This sensitivity check uses one location in 16 hours for both species. It does not replace the main version.

The table shows the change of the humpback whales minus the change of the blue whales. The change is the value in the migration area minus the value in the feeding area. The numbers in parentheses are the 95% confidence intervals. A positive value indicates a larger change in humpback whales, and a negative value indicates a larger change in blue whales.

| Measure | Main version, 11 and 24 whales | One in 16 hours for both, 11 and 19 whales |
|---|---|---|
| Move persistence | 0.03 (-0.03 to 0.10) | 0.08 (0.03 to 0.13) |
| Straightness | 0.03 (-0.08 to 0.13) | 0.02 (-0.09 to 0.13) |
| Distance (km each day) | 28 (4 to 51) | 23 (-2 to 48) |

- **Move persistence:** the result is not the same. All values in the new interval are positive, so the change is larger in humpback whales. The reason is the smaller change of the blue whales, which is 0.03 with fewer locations and 0.07 with all locations.
- **Distance:** the result is also less certain. The new interval includes some negative values, so a larger change in blue whales is also possible.
- **Straightness:** the result is the same. Either species can have the larger change.

**The same rule does not give the same number of locations.** The table shows the median of the track parts, for each day of the track.

| Tracks | Blue whales | Humpback whales |
|---|---:|---:|
| All locations | 1.6 | 9.5 |
| One in 16 hours | 1.2 | 1.5 |

The main version compares 1.6 with 1.5 locations each day. These numbers are more similar than in the sensitivity check, so this supports the main version.

## Simulated Whales

With no difference between the groups, a correct method finds a false difference in about 5% of the sets. The limit of this project is 10%.

| Comparison | Tracks | Found a false difference | Found a medium difference |
|---|---|---:|---:|
| Fin and California blue | One in 8 hours | 10% | 45% |
| Fin and California blue | One in 16 hours | 13% | 37% |
| New and older blue | One in 8 hours | 11% | 95% |
| New and older blue | One in 16 hours | 32% | 95% |

- **Fewer locations do not fully correct these two comparisons.** Only one of the four tests is within the limit. A possible reason is that GPS locations are more accurate than Argos locations.
- **All locations could not be tested well.** The model gave no usable result for most of the simulated whales with many GPS locations. Only 12 sets were calculated.
- Straightness and distance were not tested with simulated whales.

## Conclusions

- **Main blue whale result:** all locations can stay the main version. The numbers of locations are similar in the two areas, and the simulation found few false differences. The smaller difference in move persistence is one of its limits.
- **Fin whales and California blue whales:** the move persistence of the two species cannot be compared reliably with this data. The conclusion "not confirmed" stays the same. With one location in 8 hours, the fin whales have higher values, but the sample size is small.
- **New and older blue whales:** the move persistence of the two groups cannot be compared reliably.
- **Humpback whales and blue whales:** the main version stays the same. The move persistence and distance results depend on the selection of locations.

## Code

[35_test_fin_and_blue_locations.R](../R/35_test_fin_and_blue_locations.R)
