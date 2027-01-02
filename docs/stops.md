# Stops During Migration

**Date:** January 1, 2027. The rule was fixed before the test.

**How often, how long and where do whales stop in the migration area?** About 3 of 4 whales stop for 3 days or more. Blue whales spend more of their time in stops than humpback whales in these data.

![Map of the stops](../figures/stops_map.png)

## What Is Already Known

- **Blue whales:** [Bailey et al. (2009)](https://doi.org/10.3354/esr00239) found areas with search movement in these tracks.
- **Humpback whales:** [Andrews-Goff et al. (2018)](https://doi.org/10.1038/s41598-018-30748-4) studied 30 whales of the same project. North of 60°S, they used a mean of 14% of their time for search movement. This paper was found through PubMed.
- **Pygmy blue whales:** [Thums et al. (2022)](https://doi.org/10.1016/j.gecco.2022.e02054) found short periods of low move persistence. Only the summary was read.
- No study with one definition for these three species was found.

## Rule

**Definition:** a stop is a period of 3 days or more in which all daily locations are within 30 km of their middle point.

**Example:** a whale that travels 100 km each day leaves this circle in less than one day. A whale that stays near one bay for 5 days has one stop of 5 days.

- **Locations:** the best location of each day is used. A stop cannot include two or more days in a row without a location.
- **Start of the track:** the first 3 days after tagging are not used, because whales are often tagged where they stay.
- **Whales:** each whale has a period of 10 days or more in the [migration area](area_rule.md) without a long gap.

**First check:** 0.1% of the simulated travelling whales had a false stop (limit 10%). 98% of the true stops were found (minimum 80%).

## Result

The numbers in parentheses are the 95% confidence intervals.

| Value | Blue | Humpback | Pygmy blue |
|---|---|---|---|
| Whales with a stop | 19 of 25 | 15 of 19 | 4 of 5 |
| Percentage of whales | 76% (55 to 91) | 79% (54 to 94) | Small sample size |
| Stops in 10 days | 0.7 (0.5 to 0.9) | 0.5 (0.3 to 0.6) | 0.6 |
| Mean length of a stop, days | 6.9 (5.2 to 8.8) | 5.3 (4.3 to 6.1) | 3.7 |
| Longest stop, days | 25 | 17 | 7 |
| Time in stops | 49% (35 to 60) | 24% (13 to 36) | 23% |

- **Blue and humpback whales:** a similar percentage of whales stop. The time in stops is 25 percentage points higher for blue whales (6 to 40). This comparison was added after the rule, so it is a description.
- **Cause:** it is not known. Each species has its own migration area, so species and place cannot be separated.

## Places

- **Blue:** along the west coast of Baja California, from 23 to 32°N. The longest stop is near 28°N.
- **Humpback:** near Eden, east of Tasmania and west of New Zealand. Andrews-Goff et al. (2018) found search movement in the same places.
- **Pygmy blue:** near the west coast of Australia and near Indonesia.

## Other Limits for a Stop

| Limit | Time in stops, blue | Time in stops, humpback | Time in stops, pygmy blue |
|---|---:|---:|---:|
| 20 km, 3 days | 36% | 20% | 12% |
| **30 km, 3 days** | **49%** | **24%** | **23%** |
| 50 km, 3 days | 65% | 36% | 41% |
| 30 km, 2 days | 67% | 46% | 53% |
| 30 km, 5 days | 39% | 15% | 7% |

The percentage depends on the limit. The value is higher for blue whales than for humpback whales with all limits. With a limit of 2 days, all whales have a stop. The first check did not include this limit.

## Limits

- The pygmy blue whales have a small sample size. Their result is only a description.
- A stop does not show that a whale feeds. It can also rest.

## Code

[38_stops.R](../R/38_stops.R)
